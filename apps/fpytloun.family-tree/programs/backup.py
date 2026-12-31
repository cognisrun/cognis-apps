# /// cognis-tool
# description = """Write the family tree as a GEDCOM 5.5.1 file to a backup document. The \
# text comes from the ledger's v_gedcom view, so the same ledger head always gives the same \
# bytes. A new revision is written only when the text changed. Pass target to update an \
# existing backup document (the backup must own it: anything written there by hand is \
# replaced), or omit it to create a new one. Photos and documents stay Cognis files and are \
# not part of the GEDCOM file."""
# side_effects = true
# tools = ["builtin:data_sql", "builtin:artifact_get_content", "builtin:artifact_write"]
# limits = { wall_seconds = 300, max_calls = 150 }
#
# [parameters]
# type = "object"
# required = ["ledger"]
# additionalProperties = false
# properties.ledger = { type = "string", pattern = "^art_[0-9a-f]{32}$", description = "Family tree ledger lineage ID." }
# properties.target = { type = "string", pattern = "^art_[0-9a-f]{32}$", description = "Backup document (any revision); omit to create one." }
# properties.filename = { type = "string", default = "family-tree.ged", description = "File name of a new backup document." }
#
# [output_schema]
# type = "object"
# required = ["changed", "artifact_id"]
# ///
"""Export the family tree as GEDCOM. The header is the contract.

Also the program of the family-tree backup workflow, which the package fills from this file.
"""

import json

# A query result is capped in size, so read the text in pieces. Every piece must come
# from the same ledger revision; a write between pieces starts over.
PIECE = 4000
# A tool call's arguments are capped at 65536 characters of JSON with non-ASCII
# escaped (an accented letter counts six). A longer file is written as a private
# draft that grows by one chunk per call and is published once; every call stays
# below this budget.
ARGS_BUDGET = 60000
APPEND = "\n@@family-tree-export-continues@@\n"
PURPOSE = "fpytloun__family_tree__backup"


def args_size(args):
    return len(json.dumps(args, separators=(",", ":")))


def take(text, start, room):
    """End of the longest piece of text from start whose escaped length fits room."""
    used = 0
    for end in range(start, len(text)):
        ch = text[end]
        used += 1 if " " <= ch < "\x7f" and ch not in '"\\' else len(json.dumps(ch)) - 2
        if used > room:
            if end == start:
                raise RuntimeError("the export cannot be split below the argument limit")
            return end
    return len(text)


async def read_gedcom():
    revision, parts = None, []
    while True:
        page = await cognis.tools.data_sql(
            sources={"ft": inputs["ledger"]},
            sql=(
                f"SELECT substr(gedcom, k * {PIECE} + 1, {PIECE}) AS part FROM "
                f"ft.v_gedcom_text JOIN range($start, CAST(ceil(length(gedcom) / {PIECE}) AS BIGINT)) "
                "AS r(k) ON true ORDER BY k"
            ),
            params={"start": len(parts)},
        )
        seen = page.data["source_vector"]["ft"]["artifact_id"]
        if revision not in (None, seen):
            return None
        revision = seen
        if not page.data["rows"] and page.data.get("truncated"):
            raise RuntimeError("one export piece is larger than a query result")
        parts += [row["part"] for row in page.data["rows"]]
        if not page.data.get("truncated"):
            return "".join(parts)


async def write(text, supersedes):
    single = {"content": text, "purpose": PURPOSE}
    first = {"draft": True, "content": APPEND, "purpose": PURPOSE}
    for args in (single, first):
        if supersedes is None:
            args |= {
                "filename": inputs.get("filename", "family-tree.ged"),
                "mime_type": "text/plain",
            }
        else:
            args["supersedes"] = supersedes
    if args_size(single) <= ARGS_BUDGET:
        return await cognis.tools.artifact_write(**single)
    if APPEND in text:
        raise RuntimeError("the family tree contains the export's continuation marker")
    end = take(text, 0, ARGS_BUDGET - args_size(first))
    first["content"] = text[:end] + APPEND
    draft = (await cognis.tools.artifact_write(**first)).data["artifact_id"]
    room = ARGS_BUDGET - args_size(
        {
            "supersedes": draft,
            "edits": [{"old_string": APPEND, "new_string": APPEND}],
            "purpose": PURPOSE,
        }
    )
    while end < len(text):
        start, end = end, take(text, end, room)
        await cognis.tools.artifact_write(
            supersedes=draft,
            edits=[{"old_string": APPEND, "new_string": text[start:end] + APPEND}],
            purpose=PURPOSE,
        )
    await cognis.tools.artifact_write(
        supersedes=draft, edits=[{"old_string": APPEND, "new_string": ""}], purpose=PURPOSE
    )
    return await cognis.tools.artifact_write(supersedes=draft, publish=True, purpose=PURPOSE)


for _ in range(3):
    gedcom = await read_gedcom()
    if gedcom is not None:
        break
else:
    raise RuntimeError("the family tree kept changing during the export; try again later")

target = inputs.get("target")
if target is None:
    written = await write(gedcom, None)
    await cognis.emit({"changed": True, "artifact_id": written.data["artifact_id"]})
else:
    current = (await cognis.tools.artifact_get_content(artifact_id=target, latest=True)).data
    if current["content"] == gedcom:
        await cognis.emit({"changed": False, "artifact_id": current["artifact_id"]})
    else:
        written = await write(gedcom, current["artifact_id"])
        await cognis.emit({"changed": True, "artifact_id": written.data["artifact_id"]})
