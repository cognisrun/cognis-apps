# /// cognis-tool
# description = """Import a GEDCOM file (5.5 or 5.5.1, UTF-8 text) into the family tree. \
# People, names, families, events with dates and places (and their map coordinates), sources, \
# citations and notes are imported; photos (OBJE), repositories and submitters are skipped and \
# reported. A file exported by this app also restores transcriptions (with their crop image's \
# file name), evidence, living flags, public notes, stories, research, family lines and place \
# periods. Every record gets a stable identity from the import key and its GEDCOM xref, so \
# importing the same file again adds nothing, and a later version of the file adds only the \
# records that are new: changes to records already imported are not applied. Places are matched \
# by name. The import is one guarded write: if the result would break the tree, nothing is saved."""
# side_effects = true
# tools = ["builtin:data_sql", "builtin:artifact_get_content"]
# limits = { wall_seconds = 300, max_calls = 150 }
#
# [parameters]
# type = "object"
# required = ["ledger", "gedcom"]
# additionalProperties = false
# properties.ledger = { type = "string", pattern = "^art_[0-9a-f]{32}$", description = "Family tree ledger lineage ID." }
# properties.gedcom = { type = "string", pattern = "^art_[0-9a-f]{32}$", description = "The GEDCOM file (artifact)." }
# properties.key = { type = "string", minLength = 1, maxLength = 200, description = "Import key; default the GEDCOM artifact ID. Use the same key to import a later version of the same file." }
#
# [output_schema]
# type = "object"
# required = ["added", "skipped", "warnings"]
# ///
"""Import a GEDCOM file into the family tree ledger. The header is the contract.

The file is parsed here into rows of the ledger tables, staged in a data_sql session
in pieces below the tool-call argument limit, and written by one batch that inserts
the rows whose records are not in the ledger yet. Dates go through the ledger's
v_date_input view, the same parser the dashboard's forms use.
"""

import hashlib
import json
import re

# Arguments of one call stay below the 65536-character tool-call limit.
STAGE_CHARS = 48000
LINE = re.compile(r"^\s*(\d+)\s+(?:(@[^@]+@)\s+)?(\S+)(?:\s(.*))?$")
GENDER = {"M": "M", "F": "F", "U": "U", "X": "X"}
NAME_TYPE = {"birth": "Birth Name", "married": "Married Name", "aka": "Also Known As"}
PEDIGREE = {"adopted": "Adopted", "foster": "Foster", "unknown": "Unknown", "sealing": "Unknown"}
CHILD_REL = {"Adopted", "Stepchild", "Foster", "Unknown"}
PARTNER_REL = {"Married", "Unmarried", "Civil Union", "Unknown"}
RECORDS = {"INDI", "FAM", "SOUR", "NOTE", "OBJE", "_PLACE"}
# NOTE records with one of these markers are stories, research or family lines, not notes.
MARKERS = ("_STORY", "_RESEARCH", "_FAMILYLINE")
EVIDENCE = {"documented", "probable", "family", "other_tree", "unknown"}
READ_STATUS = {"first", "second", "agreed"}
QUESTION_STATUS = {"open", "in_progress", "answered", "dead_end"}
RESULTS = {"found", "not_found", "partial", "unreadable"}
IMAGE_TYPES = {
    "jpg": "image/jpeg",
    "jpeg": "image/jpeg",
    "png": "image/png",
    "webp": "image/webp",
    "gif": "image/gif",
    "tif": "image/tiff",
    "tiff": "image/tiff",
    "pdf": "application/pdf",
}


class Node:
    __slots__ = ("tag", "xref", "value", "children")

    def __init__(self, tag, xref, value):
        self.tag, self.xref, self.value, self.children = tag, xref, value, []

    def first(self, tag):
        return next((c for c in self.children if c.tag == tag), None)

    def text(self, tag):
        node = self.first(tag)
        return node.long_text() if node else None

    def word(self, tag):
        """A one-line value without surrounding spaces, or None."""
        return (self.text(tag) or "").strip() or None

    def all(self, tag):
        return [c for c in self.children if c.tag == tag]

    def long_text(self):
        """The value with its CONT (new line) and CONC (same line) continuations."""
        out = self.value or ""
        for child in self.children:
            if child.tag == "CONT":
                out += "\n" + (child.value or "")
            elif child.tag == "CONC":
                out += child.value or ""
        return out


def parse(text):
    """GEDCOM lines into a tree of nodes under a synthetic root."""
    root = Node("ROOT", None, None)
    stack = [root]
    bad = 0
    for raw in text.lstrip("\ufeff").splitlines():
        if not raw.strip():
            continue
        match = LINE.match(raw)
        if not match:
            bad += 1
            continue
        level = int(match[1])
        if level > len(stack) - 1:
            bad += 1
            continue
        del stack[level + 1 :]
        node = Node(match[3].upper(), match[2], match[4])
        stack[-1].children.append(node)
        stack.append(node)
    return root, bad


class Importer:
    def __init__(self, key, root):
        self.key = key
        self.rows = {
            name: []
            for name in (
                "person",
                "name",
                "event",
                "event_ref",
                "place",
                "source",
                "citation",
                "citation_ref",
                "note",
                "note_ref",
                "family",
                "child",
                "media",
                "transcription",
                "region",
                "claim",
                "privacy",
                "visibility",
                "line",
                "story",
                "story_person",
                "research_question",
                "research_log",
                "period",
            )
        }
        self.skipped = {}
        self.warnings = []
        self.places = {}
        self.seen = set()
        self.records = {tag: {} for tag in RECORDS}
        for node in root.children:
            if node.tag in RECORDS and node.xref:
                self.records[node.tag][node.xref] = node
            elif node.tag not in ("HEAD", "TRLR"):
                self.skip(node.tag)
        self.marked = {
            xref
            for xref, node in self.records["NOTE"].items()
            if any(node.first(marker) for marker in MARKERS)
        }

    def handle(self, *parts):
        digest = hashlib.md5("\x1f".join((self.key, *parts)).encode()).hexdigest()
        return "_" + digest[:25]

    def skip(self, what):
        self.skipped[what] = self.skipped.get(what, 0) + 1

    def ref(self, tag, xref, where):
        if xref in self.records[tag]:
            return self.handle(tag, xref)
        self.warnings.append(f"{where}: {xref} is not in the file; the reference was left out")
        return None

    # --- shared substructures

    def notes(self, owner, node, path):
        for i, note in enumerate(node.all("NOTE")):
            value = (note.value or "").strip()
            if note.first("_TRID") or note.first("_EVID") or value in self.marked:
                continue  # a translation, evidence, or a link to a story or research record
            if re.fullmatch(r"@[^@]+@", value):
                target = self.ref("NOTE", value, path)
            else:
                text = note.long_text().strip()
                if not text:
                    continue
                target = self.handle("inline-note", path, str(i))
                self.rows["note"].append({"handle": target, "text": text, "type": "General"})
            if target:
                self.rows["note_ref"].append({"owner": owner, "note": target})

    def claim(self, kind, owner, target, node, where):
        evidence = node.first("_EVID")
        if evidence is None:
            return
        value = (evidence.value or "").strip().lower()
        reason = (evidence.text("NOTE") or "").strip() or None
        if value not in EVIDENCE or (value == "probable" and reason is None):
            self.warnings.append(f"{where}: the evidence {value!r} was left out")
            return
        self.rows["claim"].append(
            {"kind": kind, "owner": owner, "target": target, "evidence": value, "note": reason}
        )

    def citations(self, owner, node, path):
        for i, sour in enumerate(node.all("SOUR")):
            value = (sour.value or "").strip()
            if re.fullmatch(r"@[^@]+@", value):
                source = self.ref("SOUR", value, path)
                if source is None:
                    continue
            else:
                title = sour.long_text().strip()
                if not title:
                    continue
                source = self.handle("inline-source", path, str(i))
                self.rows["source"].append({"handle": source, "title": title})
            # A transcribed citation keeps one identity however many people cite it.
            shared = sour.word("_CIT")
            key = ("citation", shared) if shared else ("citation", path, str(i))
            citation = self.handle(*key)
            self.rows["citation_ref"].append({"owner": owner, "citation": citation})
            if citation in self.seen:
                continue
            self.seen.add(citation)
            quay = sour.text("QUAY")
            data = sour.first("DATA")
            page = sour.first("PAGE")
            self.rows["citation"].append(
                {
                    "handle": citation,
                    "source": source,
                    # A page the export composed from a transcription is not the citation's.
                    "page": None if page is None or page.first("_GEN") else page.long_text(),
                    "confidence": str(int(quay) + 1) if quay and quay.strip() in "0123" else None,
                    "date": (data.text("DATE") if data else None) or None,
                }
            )
            for text in data.all("TEXT") if data else []:
                if text.word("_TRID"):
                    self.transcription(citation, sour, text)
            self.notes(citation, sour, f"{path}.SOUR{i}")

    def transcription(self, citation, sour, text):
        trid = text.word("_TRID")
        handle = self.handle("transcription", trid)
        verbatim = text.long_text()
        if handle in self.seen or not verbatim.strip():
            return
        self.seen.add(handle)
        readers = [(r.value or "").strip() for r in text.all("_READER")] + [None, None]
        status = (text.word("_TRSTAT") or "first").lower()
        if status not in READ_STATUS:
            status = "first"
        if status == "agreed" and (
            not readers[0] or not readers[1] or readers[0].lower() == readers[1].lower()
        ):
            self.warnings.append(f"{trid}: agreed needs two readers; imported as second")
            status = "second"
        translation = next((n for n in sour.all("NOTE") if n.word("_TRID") == trid), None)
        image = next((n for n in sour.all("OBJE") if n.word("_TRID") == trid), None)
        media = self.media((image.value or "").strip()) if image else None
        self.rows["transcription"].append(
            {
                "handle": handle,
                "citation": citation,
                "text": verbatim,
                "language": text.word("_LANG"),
                "translation": translation.long_text() if translation else None,
                "translation_lang": translation.word("_LANG") if translation else None,
                "volume": text.word("_VOL"),
                "image_no": text.word("_IMAGE"),
                "folio": text.word("_FOLIO"),
                "url": text.word("_URL"),
                "status": status,
                "reader1": readers[0],
                "reader2": readers[1],
                "media": media,
                "remarks": text.text("_REMARKS"),
                "hidden": (text.word("_TRHIDE") or "").upper() == "Y",
            }
        )
        n = 0
        for region in text.all("_REGION"):
            try:
                x, y, w, h = (float(v) for v in (region.value or "").split(","))
            except ValueError:
                x = y = w = h = -1.0
            if not (x >= 0 and y >= 0 and w > 0 and h > 0 and x + w <= 1 and y + h <= 1):
                self.warnings.append(f"{trid}: a highlight outside the image was left out")
                continue
            self.rows["region"].append(
                {"transcription": handle, "ord": n, "x": x, "y": y, "w": w, "h": h}
            )
            n += 1

    def media(self, xref):
        """The crop image of a transcription: only its file name travels in a GEDCOM file."""
        node = self.records["OBJE"].get(xref)
        filename = (node.word("FILE") or "") if node else ""
        filename = filename.replace("\\", "/").rsplit("/", 1)[-1].lstrip(".")
        if not filename:
            self.warnings.append(f"{xref}: the image of a transcription is not in the file")
            return None
        handle = self.handle("OBJE", xref)
        if handle not in self.seen:
            self.seen.add(handle)
            extension = filename.rsplit(".", 1)[-1].lower()
            self.rows["media"].append(
                {
                    "handle": handle,
                    "filename": filename,
                    "mime": IMAGE_TYPES.get(extension),
                    "description": node.word("TITL") or node.first("FILE").word("TITL"),
                }
            )
        return handle

    def place(self, plac):
        label = (plac.value or "").strip() if plac else ""
        if not label:
            return None
        lat = lon = None
        coordinates = plac.first("MAP")
        if coordinates:
            lat = coordinate(coordinates.text("LATI"), "N", "S")
            lon = coordinate(coordinates.text("LONG"), "E", "W")
        known = self.places.setdefault(label.lower(), {"label": label, "lat": None, "lon": None})
        if known["lat"] is None and lat is not None and lon is not None:
            known["lat"], known["lon"] = lat, lon
        return label

    def events(self, owner, node, path, types, role):
        n = 0
        for child in node.children:
            tag = child.tag
            if tag not in types:
                continue
            event = self.handle("event", path, str(n))
            event_type = types[tag]
            description = (child.text("TYPE") or "").strip() or None
            value = (child.value or "").strip()
            if value and value != "Y":
                description = value if description is None else f"{description}: {value}"
            if tag == "EVEN":
                event_type = "Unknown"
            self.rows["event"].append(
                {
                    "handle": event,
                    "type": event_type,
                    "description": description,
                    "place": self.place(child.first("PLAC")),
                    "date": child.text("DATE"),
                }
            )
            self.rows["event_ref"].append({"owner": owner, "event": event, "role": role})
            self.claim("event", owner, event, child, f"{path}.E{n}")
            self.citations(event, child, f"{path}.E{n}")
            self.notes(event, child, f"{path}.E{n}")
            n += 1

    # --- records

    def run(self, types, family_types):
        person_tags = set(types) | {
            "NAME",
            "SEX",
            "FAMC",
            "FAMS",
            "NOTE",
            "SOUR",
            "CHAN",
            "RIN",
            "_UID",
            "REFN",
            "RESN",
        }
        family_tags = set(family_types) | {
            "HUSB",
            "WIFE",
            "CHIL",
            "NOTE",
            "SOUR",
            "_REL",
            "CHAN",
            "RIN",
            "_UID",
            "REFN",
            "NCHI",
        }
        pedigree = {}
        for xref, node in self.records["INDI"].items():
            person = self.handle("INDI", xref)
            names = [c for c in node.children if c.tag == "NAME"]
            if not names:
                self.warnings.append(f"{xref} has no name; it was imported without one")
            sex = (node.text("SEX") or "U").strip().upper()[:1]
            self.rows["person"].append(
                {"handle": person, "xref": xref, "gender": GENDER.get(sex, "U")}
            )
            for i, name in enumerate(names or [Node("NAME", None, "")]):
                self.rows["name"].append(person_name(person, i, name))
            flag = next((n.word("_LIVING") for n in names if n.first("_LIVING")), "").upper()
            restricted = (node.word("RESN") or "").lower() in ("privacy", "confidential")
            # A private person of another program is treated as living, to be on the safe side.
            if flag in ("Y", "N") or restricted:
                self.rows["privacy"].append({"person": person, "living": flag != "N"})
            self.events(person, node, xref, types, "Primary")
            self.citations(person, node, xref)
            self.notes(person, node, xref)
            for famc in (c for c in node.children if c.tag == "FAMC"):
                rel = PEDIGREE.get((famc.text("PEDI") or "").strip().lower())
                if rel:
                    pedigree[(famc.value or "").strip(), xref] = rel
            for child in node.children:
                if child.tag not in person_tags:
                    self.skip(f"INDI.{child.tag}")
        for xref, node in self.records["FAM"].items():
            family = self.handle("FAM", xref)
            father = self.parent(node, "HUSB", xref)
            mother = self.parent(node, "WIFE", xref)
            if father and father == mother:
                self.warnings.append(
                    f"{xref}: the same person is both parents; the wife was left out"
                )
                mother = None
            children = []
            for chil in (c for c in node.children if c.tag == "CHIL"):
                child_xref = (chil.value or "").strip()
                child = self.ref("INDI", child_xref, xref)
                if child is None or child in (c["child"] for c in children):
                    continue
                if child in (father, mother):
                    self.warnings.append(
                        f"{xref}: {child_xref} is their own parent; the link was left out"
                    )
                    continue
                base = pedigree.get((xref, child_xref))
                frel = relation(chil.text("_FREL")) or base
                mrel = relation(chil.text("_MREL")) or base
                children.append({"family": family, "child": child, "frel": frel, "mrel": mrel})
                self.claim("parent", family, child, chil, f"{xref} {child_xref}")
            if not (father or mother or children):
                self.warnings.append(f"{xref} has no members; it was left out")
                continue
            rel = (node.text("_REL") or "").strip()
            if rel not in PARTNER_REL:
                rel = "Married" if node.first("MARR") else "Unknown"
            self.rows["family"].append(
                {"handle": family, "father": father, "mother": mother, "rel_type": rel}
            )
            self.rows["child"].extend(children)
            partnership = next((n for n in node.all("NOTE") if n.first("_EVID")), None)
            if partnership:
                self.claim("partner", family, None, partnership, xref)
            self.events(family, node, xref, family_types, "Family")
            self.citations(family, node, xref)
            self.notes(family, node, xref)
            for child in node.children:
                if child.tag not in family_tags:
                    self.skip(f"FAM.{child.tag}")
        for xref, node in self.records["SOUR"].items():
            self.rows["source"].append(
                {
                    "handle": self.handle("SOUR", xref),
                    "title": node.text("TITL") or (node.value or "").strip() or None,
                    "author": node.text("AUTH"),
                    "pubinfo": node.text("PUBL"),
                    "abbrev": node.text("ABBR"),
                }
            )
            self.notes(self.handle("SOUR", xref), node, xref)
        for xref, node in self.records["NOTE"].items():
            if xref in self.marked:
                self.marked_record(xref, node)
                continue
            note = self.handle("NOTE", xref)
            self.rows["note"].append({"handle": note, "text": node.long_text(), "type": "General"})
            if node.word("_PUBLIC") == "Y" and not node.first("RESN"):
                self.rows["visibility"].append({"note": note, "public": True})
        for node in self.records["_PLACE"].values():
            self.place_periods(node)
        used = {r["handle"] for r in self.rows["media"]}
        for xref in self.records["OBJE"]:
            if self.handle("OBJE", xref) not in used:
                self.skip("OBJE")
        self.rows["place"] = [
            {"handle": self.handle("PLAC", key), **place} for key, place in self.places.items()
        ]

    def people_of(self, node, xref):
        people = [self.ref("INDI", (p.value or "").strip(), xref) for p in node.all("_PERSON")]
        return list(dict.fromkeys(p for p in people if p))

    def marked_record(self, xref, node):
        """A story, fact, research question, log entry or family line."""
        body = node.long_text()
        people = self.people_of(node, xref)
        person = people[0] if people else None
        public = not node.first("RESN")
        handle = self.handle("NOTE", xref)
        if node.first("_FAMILYLINE"):
            if person:
                self.rows["line"].append(
                    {"person": person, "title": node.word("_TITL"), "summary": body or None}
                )
            return
        if node.first("_STORY"):
            title = node.word("_TITL") or body.strip().split("\n", 1)[0][:200]
            if not body.strip() or not title:
                self.warnings.append(f"{xref}: an empty story was left out")
                return
            order = node.word("_ORD")
            self.rows["story"].append(
                {
                    "handle": handle,
                    "kind": "fact" if node.word("_STORY") == "fact" else "story",
                    "title": title,
                    "text": body,
                    "ord": order,
                    "featured": node.word("_FEATURED") == "Y",
                    "public": public,
                }
            )
            self.rows["story_person"] += [
                {"story": handle, "ord": i, "person": p} for i, p in enumerate(people)
            ]
            return
        kind = node.word("_RESEARCH")
        if kind == "log":
            question = node.word("_QUESTION")
            result = node.word("_RESULT")
            entry = {
                "handle": handle,
                "ts": node.word("_TS"),
                "question": self.handle("NOTE", question) if question in self.marked else None,
                "person": person,
                "result": result if result in RESULTS else None,
                "finding": body or None,
                "public": public,
            }
            for column, tag in LOG_TAGS.items():
                entry[column] = node.word(tag)
            self.rows["research_log"].append(entry)
        elif body.strip():
            status = node.word("_STATUS")
            self.rows["research_question"].append(
                {
                    "handle": handle,
                    "kind": "hypothesis" if kind == "hypothesis" else "question",
                    "line": node.word("_LINE"),
                    "priority": node.word("_PRIORITY"),
                    "person": person,
                    "question": body,
                    "known": node.text("_KNOWN"),
                    "plan": node.text("_PLAN"),
                    "status": status if status in QUESTION_STATUS else "open",
                    "answer": node.text("_ANSWER"),
                    "public": public,
                    "updated_at": node.word("_UPDATED"),
                }
            )

    def place_named(self, label):
        if label:
            self.places.setdefault(label.lower(), {"label": label, "lat": None, "lon": None})
        return label

    def place_periods(self, node):
        label = self.place_named(node.word("NAME"))
        n = 0
        for period in node.all("_PERIOD"):
            name = period.word("_NAME")
            years = [period.word("_FROM"), period.word("_TO")]
            if not label or not name:
                continue
            start, end = (int(y) if y and y.lstrip("-").isdigit() else None for y in years)
            if start is not None and end is not None and start > end:
                start, end = end, start
            self.rows["period"].append(
                {
                    "place": label,
                    "ord": n,
                    "from_year": start,
                    "to_year": end,
                    "name": name,
                    "parish": period.word("_PARISH"),
                    "parish_place": self.place_named(period.word("_PARISH_PLACE")),
                    "archive": period.word("_ARCHIVE"),
                    "note": period.word("NOTE"),
                }
            )
            n += 1

    def parent(self, node, tag, xref):
        value = node.first(tag)
        return self.ref("INDI", value.value.strip(), xref) if value and value.value else None


def relation(value):
    value = (value or "").strip()
    if value in CHILD_REL:
        return value
    return PEDIGREE.get(value.lower())


def person_name(person, i, name):
    value = name.value or ""
    match = re.match(r"^(.*?)/(.*?)/(.*)$", value)
    given, surname, suffix = (match[1], match[2], match[3]) if match else (value, "", "")
    kind = (name.text("TYPE") or "").strip().lower()
    return {
        "person": person,
        "ord": i,
        "type": NAME_TYPE.get(kind, "Birth Name" if i == 0 else "Also Known As"),
        "alt": None if i == 0 else "1",
        "first": (name.text("GIVN") or given).strip() or None,
        "surname": (name.text("SURN") or surname).strip() or None,
        "suffix": (name.text("NSFX") or suffix).strip() or None,
        "title": (name.text("NPFX") or "").strip() or None,
    }


def coordinate(value, positive, negative):
    value = (value or "").strip().upper()
    if not value:
        return None
    sign = -1 if value[0] == negative else 1
    try:
        number = float(value.lstrip(positive + negative))
    except ValueError:
        return None
    return sign * number


def chunks(rows):
    """JSON arrays of rows, each small enough for one call's arguments."""
    batch, size = [], 2
    for row in rows:
        text = json.dumps(row, ensure_ascii=True)
        if batch and size + len(text) + 1 > STAGE_CHARS:
            yield "[" + ",".join(batch) + "]"
            batch, size = [], 2
        batch.append(text)
        size += len(text) + 1
    if batch:
        yield "[" + ",".join(batch) + "]"


NOW = "CAST(epoch(current_timestamp) AS BIGINT)"

# Research log columns and their tags.
LOG_TAGS = {
    "repository": "_REPO",
    "resource": "_RESOURCE",
    "query": "_QUERY",
    "reliability": "_RELIABILITY",
    "image_from": "_IMAGE_FROM",
    "image_to": "_IMAGE_TO",
    "first_entry": "_FIRST_ENTRY",
    "last_entry": "_LAST_ENTRY",
    "date_from": "_DATE_FROM",
    "date_to": "_DATE_TO",
    "index_letters": "_INDEX",
}

# Typed session tables over the staged JSON rows (column, type) per kind; n keeps file order.
KINDS = {
    "person": ("handle", "xref", "gender"),
    "name": ("person", "ord:INTEGER", "type", "alt", "first", "surname", "suffix", "title"),
    "event": ("handle", "type", "description", "place", "date"),
    "event_ref": ("owner", "event", "role"),
    "place": ("handle", "label", "lat:DOUBLE", "lon:DOUBLE"),
    "source": ("handle", "title", "author", "pubinfo", "abbrev"),
    "citation": ("handle", "source", "page", "confidence", "date"),
    "citation_ref": ("owner", "citation"),
    "note": ("handle", "text", "type"),
    "note_ref": ("owner", "note"),
    "family": ("handle", "father", "mother", "rel_type"),
    "child": ("family", "child", "frel", "mrel"),
    "media": ("handle", "filename", "mime", "description"),
    "transcription": (
        "handle",
        "citation",
        "text",
        "language",
        "translation",
        "translation_lang",
        "volume",
        "image_no",
        "folio",
        "url",
        "status",
        "reader1",
        "reader2",
        "media",
        "remarks",
        "hidden:BOOLEAN",
    ),
    "region": ("transcription", "ord:INTEGER", "x:DOUBLE", "y:DOUBLE", "w:DOUBLE", "h:DOUBLE"),
    "claim": ("kind", "owner", "target", "evidence", "note"),
    "privacy": ("person", "living:BOOLEAN"),
    "visibility": ("note", "public:BOOLEAN"),
    "line": ("person", "title", "summary"),
    "story": (
        "handle",
        "kind",
        "title",
        "text",
        "ord:INTEGER",
        "featured:BOOLEAN",
        "public:BOOLEAN",
    ),
    "story_person": ("story", "ord:INTEGER", "person"),
    "research_question": (
        "handle",
        "kind",
        "line",
        "priority:INTEGER",
        "person",
        "question",
        "known",
        "plan",
        "status",
        "answer",
        "public:BOOLEAN",
        "updated_at:TIMESTAMP",
    ),
    "research_log": (
        "handle",
        "ts:TIMESTAMP",
        "question",
        "person",
        "result",
        "finding",
        "public:BOOLEAN",
        *LOG_TAGS,
    ),
    "period": (
        "place",
        "ord:INTEGER",
        "from_year:INTEGER",
        "to_year:INTEGER",
        "name",
        "parish",
        "parish_place",
        "archive",
        "note",
    ),
}


def typed(kind):
    columns = ["CAST(r->>'n' AS INTEGER) AS n"]
    for spec in KINDS[kind]:
        name, _, sql_type = spec.partition(":")
        # A number or time another program wrote badly becomes NULL, not a failed import.
        columns.append(f"TRY_CAST(r->>'{name}' AS {sql_type or 'VARCHAR'}) AS {name}")
    return f"CREATE TABLE s_{kind} AS SELECT {', '.join(columns)} FROM stage WHERE kind = '{kind}'"


RECORD_TABLES = (
    "person",
    "event",
    "source",
    "citation",
    "note",
    "family",
    "transcription",
    "story",
    "research_question",
    "research_log",
)
# Records the ledger does not hold yet; every insert keys on this table, so what an
# earlier import (or the user) already holds is left as it is. New places are the
# names no place has yet.
FRESH = (
    "CREATE TABLE fresh AS "
    + " UNION ALL ".join(
        f"SELECT '{t}' AS kind, handle FROM s_{t} WHERE handle NOT IN (SELECT handle FROM ft.{t})"
        for t in RECORD_TABLES
    )
    + " UNION ALL SELECT 'place', min(handle) FROM s_place s WHERE NOT EXISTS (SELECT 1 FROM ft.v_place v "
    "WHERE lower(v.label) = lower(s.label)) GROUP BY lower(s.label)"
    # A crop image the ledger already has (by file name) is linked, not added again.
    " UNION ALL SELECT 'media', min(handle) FROM s_media s WHERE filename NOT IN "
    "(SELECT filename FROM ft.media) GROUP BY filename"
)

# Periods of places that have none yet, made before the write like the other working tables.
NEW_PERIOD = (
    "CREATE TABLE new_period AS SELECT * FROM s_period s WHERE NOT EXISTS (SELECT 1 FROM "
    "ft.v_place v JOIN ft.place_period p ON p.place = v.handle WHERE lower(v.label) = lower(s.place))"
)


def numbered(prefix, table, rows, order):
    """``rows`` with the next free readable IDs (gramps_id) in ``order``."""
    number = "CAST(base + row_number() OVER (ORDER BY " + order + ") AS VARCHAR)"
    return (
        f"SELECT x.*, '{prefix}' || lpad({number}, CAST(greatest(4, length({number})) AS INTEGER), '0') "
        f"AS gramps_id FROM ({rows}) x JOIN (SELECT coalesce(max(TRY_CAST(substr(gramps_id, 2) AS BIGINT)) "
        f"FILTER (WHERE regexp_full_match(gramps_id, '{prefix}[0-9]+')), 0) AS base FROM ft.{table}) b ON true"
    )


def fresh(kind, column="handle"):
    return f"{column} IN (SELECT handle FROM fresh WHERE kind = '{kind}')"


# Child links to add: those of new families, and new children of families already
# held. Working tables are made before the write, which may change only the ledger.
NEW_CHILD = (
    "CREATE TABLE new_child AS SELECT * FROM s_child c WHERE ("
    + fresh("family", "c.family")
    + " OR ("
    + fresh("person", "c.child")
    + " AND c.family IN (SELECT handle FROM ft.family))) "
    "AND NOT EXISTS (SELECT 1 FROM ft.child_ref r WHERE r.family = c.family AND r.child = c.child)"
)


def ordered(table, key, rows):
    """``rows`` (with key and n) numbered after the positions the owner already has."""
    return (
        f"SELECT x.*, coalesce((SELECT max(ord) + 1 FROM ft.{table} t WHERE t.{key} = x.{key}), 0) "
        f"+ row_number() OVER (PARTITION BY x.{key} ORDER BY x.n) - 1 AS ord FROM ({rows}) x"
    )


PLACE_OF = "(SELECT min(v.handle) FROM ft.v_place v WHERE lower(v.label) = lower(e.place))"
PERSON_OF = "(SELECT p.handle FROM ft.person p WHERE p.handle = x.person)"
WRITE = [
    "INSERT INTO ft.place SELECT handle, gramps_id, "
    + NOW
    + ", 'Unknown', label, label FROM ("
    + numbered("P", "place", "SELECT * FROM s_place WHERE " + fresh("place"), "lower(label)")
    + ")",
    "INSERT INTO ft.place_coord SELECT handle, printf('%.6f', lat), printf('%.6f', lon) FROM s_place "
    "WHERE " + fresh("place") + " AND lat BETWEEN -90 AND 90 AND lon BETWEEN -180 AND 180",
    "INSERT INTO ft.person SELECT handle, gramps_id, "
    + NOW
    + ", gender FROM ("
    + numbered("I", "person", "SELECT * FROM s_person WHERE " + fresh("person"), "n")
    + ")",
    "INSERT INTO ft.person_name SELECT person, ord, type, alt, first, surname, suffix, title FROM s_name "
    "WHERE " + fresh("person", "person"),
    "INSERT INTO ft.action_input SELECT handle, date FROM s_event WHERE date IS NOT NULL AND "
    + fresh("event")
    + " UNION ALL SELECT handle, date FROM s_citation WHERE date IS NOT NULL AND "
    + fresh("citation"),
    "INSERT INTO ft.event SELECT e.handle, e.gramps_id, "
    + NOW
    + ", e.type, e.description, "
    + PLACE_OF
    + ", "
    "d.date_kind, d.date_val, d.date_start, d.date_stop, d.date_type, d.date_quality FROM ("
    + numbered("E", "event", "SELECT * FROM s_event WHERE " + fresh("event"), "n")
    + ") e LEFT JOIN ft.v_date_input d ON d.name = e.handle",
    "INSERT INTO ft.event_ref SELECT owner, ord, event, role FROM ("
    + ordered("event_ref", "owner", "SELECT * FROM s_event_ref WHERE " + fresh("event", "event"))
    + ")",
    "INSERT INTO ft.source SELECT handle, gramps_id, "
    + NOW
    + ", title, author, pubinfo, abbrev FROM ("
    + numbered("S", "source", "SELECT * FROM s_source WHERE " + fresh("source"), "n")
    + ")",
    "INSERT INTO ft.citation SELECT c.handle, c.gramps_id, "
    + NOW
    + ", c.page, c.confidence, c.source, "
    "d.date_kind, d.date_val, d.date_start, d.date_stop, d.date_type, d.date_quality FROM ("
    + numbered("C", "citation", "SELECT * FROM s_citation WHERE " + fresh("citation"), "n")
    + ") c LEFT JOIN ft.v_date_input d ON d.name = c.handle",
    "INSERT INTO ft.citation_ref SELECT owner, ord, citation FROM ("
    + ordered(
        "citation_ref",
        "owner",
        "SELECT * FROM s_citation_ref WHERE " + fresh("citation", "citation"),
    )
    + ")",
    "INSERT INTO ft.note SELECT handle, gramps_id, "
    + NOW
    + ", type, text FROM ("
    + numbered("N", "note", "SELECT * FROM s_note WHERE " + fresh("note"), "n")
    + ")",
    # A shared note record gets a reference from every new owner.
    "INSERT INTO ft.note_ref SELECT owner, ord, note FROM ("
    + ordered(
        "note_ref",
        "owner",
        "SELECT * FROM s_note_ref WHERE owner IN (SELECT handle FROM fresh) AND note IN (SELECT handle FROM ft.note)",
    )
    + ")",
    "INSERT INTO ft.family SELECT handle, gramps_id, "
    + NOW
    + ", rel_type, father, mother FROM ("
    + numbered("F", "family", "SELECT * FROM s_family WHERE " + fresh("family"), "n")
    + ")",
    "INSERT INTO ft.parent_in SELECT person, ord, family FROM ("
    + ordered(
        "parent_in",
        "person",
        "SELECT father AS person, handle AS family, n FROM s_family WHERE father IS NOT NULL AND "
        + fresh("family")
        + " UNION ALL SELECT mother, handle, n FROM s_family WHERE mother IS NOT NULL AND "
        + fresh("family"),
    )
    + ")",
    "INSERT INTO ft.child_of SELECT person, ord, family FROM ("
    + ordered("child_of", "person", "SELECT child AS person, family, n FROM new_child")
    + ")",
    "INSERT INTO ft.child_ref SELECT family, ord, child, mrel, frel FROM ("
    + ordered("child_ref", "family", "SELECT * FROM new_child")
    + ")",
    "INSERT INTO ft.meta SELECT 'home_person', min(p.gramps_id) FROM ft.person p WHERE "
    + fresh("person", "p.handle")
    + " AND NOT EXISTS (SELECT 1 FROM ft.meta WHERE key = 'home_person') HAVING count(*) > 0",
    "DELETE FROM ft.action_input",
    "INSERT INTO ft.media SELECT handle, gramps_id, "
    + NOW
    + ", filename, mime, NULL, description, NULL, filename FROM ("
    + numbered("O", "media", "SELECT * FROM s_media WHERE " + fresh("media"), "n")
    + ")",
    "INSERT INTO ft.transcription SELECT x.handle, x.gramps_id, "
    + NOW
    + ", x.citation, x.text, x.language, x.translation, x.translation_lang, x.volume, x.image_no, "
    "x.folio, x.url, x.status, x.reader1, x.reader2, (SELECT min(m.handle) FROM ft.media m JOIN "
    "s_media s ON s.filename = m.filename WHERE s.handle = x.media), x.remarks, "
    "coalesce(x.hidden, false) FROM ("
    + numbered(
        "T",
        "transcription",
        "SELECT * FROM s_transcription WHERE "
        + fresh("transcription")
        + " AND citation IN (SELECT handle FROM ft.citation)",
        "n",
    )
    + ") x",
    "INSERT INTO ft.transcription_region SELECT transcription, ord, x, y, w, h FROM s_region WHERE "
    + fresh("transcription", "transcription")
    + " AND transcription IN (SELECT handle FROM ft.transcription)",
    "INSERT INTO ft.claim SELECT kind, owner, target, evidence, note FROM s_claim c WHERE "
    "(c.kind = 'event' AND "
    + fresh("event", "c.target")
    + ") OR (c.kind = 'parent' AND EXISTS (SELECT 1 FROM new_child n WHERE n.family = c.owner "
    "AND n.child = c.target)) OR (c.kind = 'partner' AND " + fresh("family", "c.owner") + ")",
    "INSERT INTO ft.person_privacy SELECT person, living FROM s_privacy WHERE "
    + fresh("person", "person"),
    "INSERT INTO ft.note_visibility SELECT note, public FROM s_visibility WHERE "
    + fresh("note", "note"),
    "INSERT INTO ft.family_line SELECT person, title, summary, "
    + NOW
    + " FROM s_line WHERE person IN (SELECT handle FROM ft.person) AND person NOT IN "
    "(SELECT person FROM ft.family_line)",
    "INSERT INTO ft.story SELECT handle, gramps_id, "
    + NOW
    + ", kind, title, text, ord, coalesce(featured, false), coalesce(public, true) FROM ("
    + numbered("Y", "story", "SELECT * FROM s_story WHERE " + fresh("story"), "n")
    + ")",
    "INSERT INTO ft.story_person SELECT story, row_number() OVER (PARTITION BY story ORDER BY ord) - 1, "
    "person FROM s_story_person WHERE "
    + fresh("story", "story")
    + " AND person IN (SELECT handle FROM ft.person)",
    "INSERT INTO ft.research_question SELECT x.handle, x.gramps_id, "
    + NOW
    + ", x.kind, x.line, x.priority, "
    + PERSON_OF
    + ", x.question, x.known, x.plan, x.status, x.answer, coalesce(x.public, true), x.updated_at FROM ("
    + numbered(
        "Q",
        "research_question",
        "SELECT * FROM s_research_question WHERE " + fresh("research_question"),
        "n",
    )
    + ") x",
    "INSERT INTO ft.research_log SELECT x.handle, x.gramps_id, "
    + NOW
    + ", coalesce(x.ts, CAST(current_timestamp AS TIMESTAMP)), (SELECT q.handle FROM "
    "ft.research_question q WHERE q.handle = x.question), "
    + PERSON_OF
    + ", x.repository, x.resource, x.query, x.result, x.finding, x.reliability, x.image_from, "
    "x.image_to, x.first_entry, x.last_entry, x.date_from, x.date_to, x.index_letters, "
    "coalesce(x.public, true) FROM ("
    + numbered(
        "L", "research_log", "SELECT * FROM s_research_log WHERE " + fresh("research_log"), "n"
    )
    + ") x",
    "INSERT INTO ft.place_period SELECT (SELECT min(v.handle) FROM ft.v_place v WHERE lower(v.label) "
    "= lower(x.place)), x.ord, x.from_year, x.to_year, x.name, x.parish, (SELECT min(v.handle) FROM "
    "ft.v_place v WHERE lower(v.label) = lower(x.parish_place)), x.archive, x.note FROM new_period x",
]
ADDED = "SELECT kind, count(*) AS added FROM fresh GROUP BY kind ORDER BY kind"


async def sql(session, statements, params=None, commit=None):
    arguments = {"session": session, "sql": statements}
    if params:
        arguments["params"] = params
    if commit:
        arguments["commit"] = commit
    return (await cognis.tools.data_sql(**arguments)).data


source = (await cognis.tools.artifact_get_content(artifact_id=inputs["gedcom"])).data
root, unreadable = parse(source["content"])
importer = Importer(inputs.get("key") or inputs["gedcom"], root)
types = {}
family_types = {}
labels = await cognis.tools.data_sql(
    sources={"ft": inputs["ledger"]},
    sql="SELECT type, gedcom, family FROM ft.event_type_label WHERE gedcom IS NOT NULL",
)
for row in labels.data["rows"]:
    (family_types if row["family"] else types)[row["gedcom"]] = row["type"]
importer.run(types, family_types)
if unreadable:
    importer.warnings.append(f"{unreadable} lines are not GEDCOM lines and were skipped")
if not importer.rows["person"]:
    raise RuntimeError("the file holds no people (INDI records); is it a GEDCOM file?")

opened = await cognis.tools.data_sql(open={"ft": inputs["ledger"]})
session = opened.data["session"]
try:
    await sql(session, "CREATE TABLE stage (kind VARCHAR, r JSON)")
    for kind, rows in importer.rows.items():
        for n, row in enumerate(rows):
            row["n"] = n
        for piece in chunks(rows):
            await sql(
                session,
                "INSERT INTO stage SELECT $kind, unnest(from_json($rows, '[\"json\"]'))",
                {"kind": kind, "rows": piece},
            )
    counted = await sql(
        session, [typed(kind) for kind in KINDS] + [FRESH, NEW_CHILD, NEW_PERIOD, ADDED]
    )
    added = {row["kind"]: row["added"] for row in counted["rows"]}
    revision = None
    # New child links always come with a new person or family, so nothing new means
    # nothing to write.
    if added:
        written = await sql(session, WRITE, commit="family tree: import GEDCOM")
        revision = ((written.get("revisions") or {}).get("ft") or {}).get("artifact_id")
finally:
    await cognis.tools.data_sql(session=session, close=True)

await cognis.emit(
    {
        "added": added,
        "skipped": importer.skipped,
        "warnings": importer.warnings[:50],
        "revision": revision,
    }
)
