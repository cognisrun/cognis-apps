-- The read model of the family story and the research: ancestors, family lines, register
-- records, stories, research and facts worth telling. Plain SQL only, like views.sql; the
-- bodies use unqualified names. Columns named person, root or line_root hold readable IDs
-- (I0001) unless a comment says otherwise.
--
-- Privacy: every view a story page reads shows only what may be shared with family
-- readers. A living person (v_privacy) appears by name only; stories, records, research
-- and suggestions that concern a living person are left out, as are private stories and
-- research and internal notes. Counts (statistics, completeness) include everyone.

-- Notes shared with readers, of people who are not living.
CREATE OR REPLACE VIEW ft.v_public_note AS
WITH hidden AS (SELECT person FROM v_privacy WHERE living),
-- A note that is also attached to a living person, their family or their events stays in.
about_living AS (
  SELECT note FROM note_ref WHERE owner IN (SELECT person FROM hidden)
  UNION SELECT nr.note FROM note_ref nr JOIN parent_in pi ON pi.family = nr.owner
    WHERE pi.person IN (SELECT person FROM hidden)
  UNION SELECT nr.note FROM note_ref nr JOIN event_ref er ON er.event = nr.owner
    WHERE er.owner IN (SELECT person FROM hidden))
SELECT p.gramps_id AS person, n.gramps_id AS note, n.type, n.text, nr.ord
FROM note_ref nr JOIN person p ON p.handle = nr.owner JOIN note n ON n.handle = nr.note
JOIN note_visibility v ON v.note = n.handle AND v.public
WHERE n.handle NOT IN (SELECT note FROM about_living);

-- v_tree_person for story pages: a living person has a name and nothing else.
CREATE OR REPLACE VIEW ft.v_public_person AS
SELECT p.id, p.name, CASE WHEN NOT p.living THEN p.birth END AS birth,
       CASE WHEN NOT p.living THEN p.death END AS death, CASE WHEN NOT p.living THEN p.gender END AS gender,
       CASE WHEN NOT p.living THEN p.photo END AS photo,
       CASE WHEN NOT p.living THEN p.photo_crop END AS photo_crop, p.living,
       CASE WHEN NOT p.living THEN p.place END AS place, p.surname, p.given,
       CASE WHEN NOT p.living THEN p.birth_year END AS birth_year,
       CASE WHEN NOT p.living THEN p.death_year END AS death_year, p.name_uncertain,
       CASE WHEN NOT p.living THEN p.evidence END AS evidence,
       CASE WHEN NOT p.living THEN p.origin END AS origin
FROM v_tree_person p;

-- v_tree_parent for story pages. A living child's links read as plain birth: whether they
-- were adopted, fostered or a stepchild is theirs to tell. role is the parent's slot; sole means
-- the child has no other parent of any kind.
CREATE OR REPLACE VIEW ft.v_public_parent AS
WITH links AS (
  SELECT DISTINCT c.gramps_id AS child, p.gramps_id AS parent, v.role, v.rel = 'Birth' AS by_birth,
         CASE v.rel WHEN 'Birth' THEN 'birth' WHEN 'Adopted' THEN 'adopted' WHEN 'Stepchild' THEN 'step'
                    WHEN 'Foster' THEN 'foster' ELSE 'unknown' END AS relation, pv.living
  FROM v_parent v JOIN person c ON c.handle = v.child JOIN person p ON p.handle = v.parent
  JOIN v_privacy pv ON pv.person = v.child),
alone AS (SELECT child FROM links GROUP BY child HAVING count(DISTINCT parent) = 1)
SELECT DISTINCT l.child, l.parent, CASE WHEN l.living THEN 'birth' ELSE l.relation END AS relation, l.role,
       l.child IN (SELECT child FROM alone) AS sole
FROM links l
-- Another kind of link beside a living child's birth parent of that role is left out.
WHERE NOT l.living OR l.by_birth OR NOT EXISTS (
  SELECT 1 FROM links b WHERE b.child = l.child AND b.role = l.role AND b.by_birth);

-- Events that may be told: those of people who are not living, with their family events
-- when no partner of that family is living. person is a handle.
CREATE OR REPLACE VIEW ft.v_public_event AS
WITH shown AS MATERIALIZED (SELECT person FROM v_privacy WHERE NOT living),
closed AS (
  SELECT DISTINCT family FROM parent_in WHERE person NOT IN (SELECT person FROM shown)),
refs AS (
  SELECT er.owner AS person, er.event FROM event_ref er WHERE er.owner IN (SELECT person FROM shown)
  UNION ALL
  SELECT pi.person, er.event FROM parent_in pi JOIN event_ref er ON er.owner = pi.family
  WHERE pi.person IN (SELECT person FROM shown) AND pi.family NOT IN (SELECT family FROM closed))
SELECT r.person, e.handle AS event, e.type, e.place,
       TRY_CAST(split_part(CASE e.date_kind WHEN 'val' THEN e.date_val ELSE e.date_start END, '-', 1) AS INTEGER) AS year
FROM refs r JOIN event e ON e.handle = r.event LEFT JOIN event_type_label l ON l.type = e.type
WHERE l.technical IS NOT TRUE;

-- The ancestors of the home person through birth parents, by Ahnentafel (Kekulé) number:
-- 1 is the home person, the father of k is 2k and the mother 2k + 1. A person appears once
-- per number, so pedigree collapse repeats them. The family line (0..7, NULL for the first
-- three generations) is the great-grandparent (number 8 + line) the path goes through, in
-- the order of the fan chart's branch colours. 30 generations at most; a cycle stops.
CREATE OR REPLACE VIEW ft.v_ahnentafel AS
WITH RECURSIVE par AS (
  SELECT child, parent, role FROM (
    SELECT child, parent, role, row_number() OVER (PARTITION BY child, role ORDER BY ord, family) AS n
    FROM v_parent WHERE rel = 'Birth') x
  WHERE n = 1),
up(person, kekule, generation, line, root, path) AS (
  SELECT p.handle, CAST(1 AS HUGEINT), 0, CAST(NULL AS INTEGER), CAST(NULL AS VARCHAR), [p.handle]
  FROM person p WHERE p.gramps_id = (SELECT id FROM v_home)
  UNION ALL
  SELECT par.parent, up.kekule * 2 + CASE par.role WHEN 'mother' THEN 1 ELSE 0 END, up.generation + 1,
         CASE WHEN up.generation = 2
           THEN CAST(up.kekule * 2 + CASE par.role WHEN 'mother' THEN 1 ELSE 0 END - 8 AS INTEGER) ELSE up.line END,
         CASE WHEN up.generation = 2 THEN par.parent ELSE up.root END,
         list_append(up.path, par.parent)
  FROM up JOIN par ON par.child = up.person
  WHERE up.generation < 30 AND NOT list_contains(up.path, par.parent))
SELECT p.gramps_id AS person, coalesce(n.display_name, '${q:person_unknown}') AS name, u.kekule, u.generation,
       u.line, r.gramps_id AS line_root, u.person AS handle
FROM up u JOIN person p ON p.handle = u.person
LEFT JOIN person r ON r.handle = u.root
LEFT JOIN v_name n ON n.person = u.person AND n.is_primary;

-- Ancestors found on more than one path (their families intermarried).
CREATE OR REPLACE VIEW ft.v_pedigree_collapse AS
SELECT person, name, count(*) AS occurrences,
       string_agg(CAST(kekule AS VARCHAR), ', ' ORDER BY kekule) AS kekules, min(generation) AS generation
FROM v_ahnentafel GROUP BY person, name HAVING count(*) > 1;

-- Known ancestor places per generation, out of 2^generation ("18 of 32").
CREATE OR REPLACE VIEW ft.v_generation_completeness AS
SELECT generation, count(*) AS known, CAST(pow(2, generation) AS BIGINT) AS possible
FROM v_ahnentafel WHERE generation > 0 GROUP BY generation;

-- One row per family line with a known root. colour is the fan chart's hue of that branch. The
-- line of a living root has no title or summary here (family_line keeps them).
CREATE OR REPLACE VIEW ft.v_family_line AS
WITH a AS MATERIALIZED (
  SELECT handle, line, kekule, person, name FROM v_ahnentafel WHERE line IS NOT NULL),
members AS (SELECT line, count(DISTINCT handle) AS people FROM a GROUP BY line),
told AS (
  SELECT a.line, count(DISTINCT e.place) AS places, min(e.year) AS earliest_year
  FROM a JOIN v_public_event e ON e.person = a.handle GROUP BY a.line),
roots AS (SELECT DISTINCT line, handle, person, name FROM a WHERE kekule = 8 + line)
SELECT r.line, ['amber', 'orange', 'pink', 'violet', 'sky', 'teal', 'green', 'lime'][r.line + 1] AS colour,
       r.person AS root, r.name AS root_name, n.surname,
       CASE WHEN NOT pv.living THEN f.title END AS title,
       CASE WHEN NOT pv.living THEN f.summary END AS summary, m.people,
       coalesce(t.places, 0) AS places, t.earliest_year, pv.living AS root_living
FROM roots r JOIN members m ON m.line = r.line LEFT JOIN told t ON t.line = r.line
LEFT JOIN v_name n ON n.person = r.handle AND n.is_primary
LEFT JOIN family_line f ON f.person = r.handle
JOIN v_privacy pv ON pv.person = r.handle;

-- Where the ancestors lived: one row per place and family line, for the map. line and
-- colour are NULL for parents and grandparents, who belong to several lines.
CREATE OR REPLACE VIEW ft.v_ancestor_place AS
SELECT pl.gramps_id AS place, pl.label, pl.lat, pl.lon, a.line,
       ['amber', 'orange', 'pink', 'violet', 'sky', 'teal', 'green', 'lime'][a.line + 1] AS colour,
       count(DISTINCT a.handle) AS people, string_agg(DISTINCT a.name, ', ' ORDER BY a.name) AS names,
       min(e.year) AS earliest_year
FROM v_ahnentafel a JOIN v_public_event e ON e.person = a.handle JOIN v_place pl ON pl.handle = e.place
WHERE a.generation > 0
GROUP BY pl.gramps_id, pl.label, pl.lat, pl.lon, a.line;

-- The people a citation concerns: its own people, those of its events and families, and the
-- partners of a family event. person is a handle.
CREATE OR REPLACE VIEW ft.v_citation_person AS
SELECT cr.citation, cr.owner AS person FROM citation_ref cr WHERE cr.owner IN (SELECT handle FROM person)
UNION
SELECT cr.citation, er.owner FROM citation_ref cr JOIN event_ref er ON er.event = cr.owner
WHERE er.owner IN (SELECT handle FROM person)
UNION
SELECT cr.citation, pi.person FROM citation_ref cr JOIN event_ref er ON er.event = cr.owner
JOIN parent_in pi ON pi.family = er.owner
UNION
SELECT cr.citation, pi.person FROM citation_ref cr JOIN parent_in pi ON pi.family = cr.owner;

-- Everyone a transcribed citation concerns, for deciding whether its records may be shown:
-- its people and, for a citation of a family or of a family event, that family's parents and
-- children. person is a handle and may repeat.
CREATE OR REPLACE VIEW ft.v_citation_concern AS
WITH refs AS MATERIALIZED (
  SELECT owner, citation FROM citation_ref WHERE citation IN (SELECT citation FROM transcription)),
-- The owners a reference points at: itself and, for an event, everyone who has the event.
owners AS MATERIALIZED (
  SELECT citation, owner FROM refs
  UNION ALL SELECT r.citation, er.owner FROM refs r JOIN event_ref er ON er.event = r.owner)
SELECT citation, owner AS person FROM owners WHERE owner IN (SELECT handle FROM person)
UNION ALL SELECT o.citation, pi.person FROM owners o JOIN parent_in pi ON pi.family = o.owner
UNION ALL SELECT o.citation, c.child FROM owners o JOIN child_ref c ON c.family = o.owner;

-- The records family readers may see: those that concern at least one person and no living
-- one and are not marked hidden. citation is a handle.
CREATE OR REPLACE VIEW ft.v_shown_record AS
WITH concern AS MATERIALIZED (SELECT citation, person FROM v_citation_concern)
SELECT t.gramps_id AS id, t.handle, t.citation, t.status FROM transcription t
WHERE NOT t.hidden AND t.citation IN (SELECT citation FROM concern)
  AND t.citation NOT IN (
    SELECT citation FROM concern WHERE person IN (SELECT person FROM v_privacy WHERE living));

-- The records of v_shown_record with their source, crop image and people.
CREATE OR REPLACE VIEW ft.v_record AS
WITH cp AS MATERIALIZED (SELECT citation, person FROM v_citation_person),
who AS (
  SELECT cp.citation, string_agg(n.display_name, ', ' ORDER BY p.gramps_id) AS persons,
         string_agg(p.gramps_id, ',' ORDER BY p.gramps_id) AS person_ids
  FROM cp JOIN person p ON p.handle = cp.person LEFT JOIN v_name n ON n.person = p.handle AND n.is_primary
  GROUP BY cp.citation),
cited AS (
  SELECT cr.citation, string_agg(DISTINCT lower(coalesce(l.label, e.type)), ', ') AS events,
         arg_min(d.date_text, d.sort_key) AS event_date, min(d.sort_key) AS sort_key
  FROM citation_ref cr JOIN event e ON e.handle = cr.owner
  LEFT JOIN v_event_type_label l ON l.type = e.type LEFT JOIN v_date d ON d.handle = e.handle
  GROUP BY cr.citation)
SELECT t.gramps_id AS id, t.handle, c.gramps_id AS citation, s.gramps_id AS source, s.title AS source_title,
       c.page, t.volume, t.folio, t.image_no, t.url, t.language, t.text, t.translation, t.translation_lang,
       t.status, t.reader1, t.reader2, t.remarks, m.gramps_id AS media, m.artifact_id, m.mime,
       who.persons, who.person_ids, cited.events, cited.event_date, cited.sort_key, t.change
FROM transcription t JOIN citation c ON c.handle = t.citation JOIN source s ON s.handle = c.source
LEFT JOIN media m ON m.handle = t.media LEFT JOIN who ON who.citation = c.handle
LEFT JOIN cited ON cited.citation = c.handle
WHERE t.handle IN (SELECT handle FROM v_shown_record);

CREATE OR REPLACE VIEW ft.v_record_region AS
SELECT r.id AS record, g.ord, g.x, g.y, g.w, g.h, r.artifact_id
FROM v_record r JOIN transcription_region g ON g.transcription = r.handle;

CREATE OR REPLACE VIEW ft.v_record_person AS
SELECT r.id AS record, p.gramps_id AS person, n.display_name AS name
FROM v_shown_record r JOIN v_citation_person cp ON cp.citation = r.citation
JOIN person p ON p.handle = cp.person LEFT JOIN v_name n ON n.person = p.handle AND n.is_primary;

-- The figures of the home page. An ancestor is documented when a birth, baptism, marriage,
-- death or burial of theirs (or of their partnership) is cited by a record whose reading is
-- agreed, or when their own event or the parent link that makes them an ancestor is marked
-- documented. generations counts the generations above the home person. Records are those
-- the story pages show (v_shown_record).
CREATE OR REPLACE VIEW ft.v_home_stats AS
WITH a AS MATERIALIZED (SELECT handle, kekule, generation FROM v_ahnentafel),
ancestors AS (SELECT DISTINCT handle FROM a WHERE generation > 0),
read_events AS (
  SELECT cr.owner AS event FROM v_shown_record r JOIN citation_ref cr ON cr.citation = r.citation
  JOIN event e ON e.handle = cr.owner
  WHERE r.status = 'agreed'
    AND e.type IN ('Birth', 'Baptism', 'Christening', 'Marriage', 'Death', 'Burial', 'Cremation')),
own AS (
  SELECT er.owner AS person, er.owner AS ref_owner, er.event FROM event_ref er
  UNION ALL
  SELECT pi.person, er.owner, er.event FROM parent_in pi JOIN event_ref er ON er.owner = pi.family),
documented AS (
  SELECT o.person FROM own o WHERE o.event IN (SELECT event FROM read_events)
  UNION
  SELECT o.person FROM own o JOIN claim c ON c.kind = 'event' AND c.owner = o.ref_owner AND c.target = o.event
  WHERE c.evidence = 'documented'
  UNION
  SELECT up.handle FROM a child JOIN a up ON up.generation = child.generation + 1 AND up.kekule // 2 = child.kekule
  JOIN family f ON f.father = up.handle OR f.mother = up.handle
  JOIN claim c ON c.kind = 'parent' AND c.owner = f.handle AND c.target = child.handle
  WHERE c.evidence = 'documented')
SELECT (SELECT count(*) FROM ancestors) AS known_ancestors,
       (SELECT count(*) FROM ancestors WHERE handle IN (SELECT person FROM documented)) AS documented_ancestors,
       (SELECT coalesce(max(generation), 0) FROM a) AS generations,
       (SELECT count(*) FROM v_shown_record) AS records,
       -- The family name of the heading: the family_name setting, else the home person's surname.
       coalesce((SELECT nullif(value, '') FROM meta WHERE key = 'family_name'),
         (SELECT n.surname FROM person p JOIN v_name n ON n.person = p.handle AND n.is_primary
          WHERE p.gramps_id = (SELECT id FROM v_home))) AS family_name;

-- Public stories and facts that concern no living person.
CREATE OR REPLACE VIEW ft.v_public_story AS
WITH sp AS (
  SELECT sp.story, string_agg(n.display_name, ', ' ORDER BY sp.ord) AS persons,
         string_agg(p.gramps_id, ',' ORDER BY sp.ord) AS person_ids, bool_or(v.living) AS living
  FROM story_person sp JOIN person p ON p.handle = sp.person
  LEFT JOIN v_name n ON n.person = p.handle AND n.is_primary
  LEFT JOIN v_privacy v ON v.person = p.handle
  GROUP BY sp.story)
SELECT s.gramps_id AS id, s.handle, s.kind, s.title, s.text, s.ord, s.featured, sp.persons, sp.person_ids, s.change
FROM story s LEFT JOIN sp ON sp.story = s.handle
WHERE s.public AND sp.living IS NOT TRUE;

CREATE OR REPLACE VIEW ft.v_story AS
SELECT id, handle, title, text, ord, featured, persons, person_ids, change FROM v_public_story
WHERE kind = 'story' ORDER BY featured DESC, ord, id;

CREATE OR REPLACE VIEW ft.v_fact AS
SELECT id, handle, title, text, ord, featured, persons, person_ids, change FROM v_public_story
WHERE kind = 'fact' ORDER BY featured DESC, ord, id;

CREATE OR REPLACE VIEW ft.v_story_person AS
SELECT s.id AS story, s.kind, p.gramps_id AS person, n.display_name AS name, sp.ord
FROM v_public_story s JOIN story_person sp ON sp.story = s.handle JOIN person p ON p.handle = sp.person
LEFT JOIN v_name n ON n.person = p.handle AND n.is_primary;

CREATE OR REPLACE VIEW ft.v_research_question AS
WITH hidden AS (SELECT person FROM v_privacy WHERE living),
entries AS (
  SELECT question, count(*) AS n FROM research_log
  WHERE public AND (person IS NULL OR person NOT IN (SELECT person FROM hidden)) GROUP BY question)
SELECT q.gramps_id AS id, q.handle, q.kind, q.line,
       CASE WHEN regexp_full_match(q.line, '[0-7]') THEN TRY_CAST(q.line AS INTEGER) END AS line_no,
       q.priority, p.gramps_id AS person, n.display_name AS name, q.question, q.known, q.plan, q.status,
       q.answer, q.updated_at, coalesce(e.n, 0) AS log_entries
FROM research_question q LEFT JOIN person p ON p.handle = q.person
LEFT JOIN v_name n ON n.person = p.handle AND n.is_primary
LEFT JOIN entries e ON e.question = q.handle
WHERE q.public AND (q.person IS NULL OR q.person NOT IN (SELECT person FROM hidden))
ORDER BY CASE q.status WHEN 'in_progress' THEN 0 WHEN 'open' THEN 1 WHEN 'answered' THEN 2 ELSE 3 END,
         q.priority NULLS LAST, q.gramps_id;

-- The research diary, newest first. An entry of a private or hidden question stays out.
CREATE OR REPLACE VIEW ft.v_research_log AS
WITH hidden AS (SELECT person FROM v_privacy WHERE living)
SELECT g.gramps_id AS id, g.handle, g.ts, q.id AS question_id, q.question, p.gramps_id AS person,
       n.display_name AS name, g.repository, g.resource, g.query, g.result, g.finding, g.reliability,
       g.image_from, g.image_to, g.first_entry, g.last_entry, g.date_from, g.date_to, g.index_letters
FROM research_log g LEFT JOIN v_research_question q ON q.handle = g.question
LEFT JOIN person p ON p.handle = g.person LEFT JOIN v_name n ON n.person = p.handle AND n.is_primary
WHERE g.public AND (g.person IS NULL OR g.person NOT IN (SELECT person FROM hidden))
  AND (g.question IS NULL OR q.handle IS NOT NULL)
ORDER BY g.ts DESC, g.gramps_id DESC;

CREATE OR REPLACE VIEW ft.v_place_period AS
SELECT pl.gramps_id AS place, coalesce(nullif(pl.title, ''), pl.name) AS label, pp.ord, pp.from_year,
       pp.to_year, pp.name, pp.parish, ch.gramps_id AS parish_place,
       coalesce(nullif(ch.title, ''), ch.name) AS parish_label, pp.archive, pp.note
FROM place_period pp JOIN place pl ON pl.handle = pp.place LEFT JOIN place ch ON ch.handle = pp.parish_place;

-- Suggestions of facts worth telling, read from the tree; nothing is written. Living
-- people are left out. score orders the suggestions of one kind (higher is more telling).
CREATE OR REPLACE VIEW ft.v_fact_candidate AS
WITH shown AS MATERIALIZED (SELECT person FROM v_privacy WHERE NOT living),
who AS MATERIALIZED (
  SELECT p.handle, p.gramps_id, coalesce(n.display_name, '${q:person_unknown}') AS name, n.surname
  FROM person p LEFT JOIN v_name n ON n.person = p.handle AND n.is_primary
  WHERE p.handle IN (SELECT person FROM shown)),
ev AS MATERIALIZED (
  SELECT e.handle, e.type, e.place,
         TRY_CAST(split_part(CASE e.date_kind WHEN 'val' THEN e.date_val ELSE e.date_start END, '-', 1) AS INTEGER) AS y,
         CASE WHEN e.date_kind = 'val' AND e.date_type IS NULL AND e.date_quality IS NULL
           THEN TRY_CAST(nullif(split_part(e.date_val, '-', 2), '') AS INTEGER) END AS m,
         CASE WHEN e.date_kind = 'val' AND e.date_type IS NULL AND e.date_quality IS NULL
           THEN TRY_CAST(nullif(split_part(e.date_val, '-', 3), '') AS INTEGER) END AS d
  FROM event e LEFT JOIN event_type_label l ON l.type = e.type WHERE l.technical IS NOT TRUE),
own AS (
  SELECT er.owner AS person, er.ord, ev.type, ev.place, ev.y, ev.m, ev.d
  FROM event_ref er JOIN ev ON ev.handle = er.event
  WHERE coalesce(er.role, 'Primary') = 'Primary' AND er.owner IN (SELECT person FROM shown)),
life AS MATERIALIZED (
  SELECT person,
         arg_min(struct_pack(y := y, m := m, d := d), (CASE type WHEN 'Birth' THEN 1 WHEN 'Baptism' THEN 2 ELSE 3 END, ord))
           FILTER (WHERE type IN ('Birth', 'Baptism', 'Christening') AND y IS NOT NULL) AS birth,
         arg_min(struct_pack(y := y, m := m, d := d), (CASE type WHEN 'Death' THEN 1 WHEN 'Burial' THEN 2 ELSE 3 END, ord))
           FILTER (WHERE type IN ('Death', 'Burial', 'Cremation') AND y IS NOT NULL) AS death
  FROM own GROUP BY person),
couples AS (
  SELECT f.handle AS family, f.father, f.mother FROM family f
  WHERE (f.father IS NULL OR f.father IN (SELECT person FROM shown))
    AND (f.mother IS NULL OR f.mother IN (SELECT person FROM shown))),
kids AS (
  SELECT DISTINCT v.family, v.child FROM v_parent v
  WHERE v.rel = 'Birth' AND v.child IN (SELECT person FROM shown)),
weddings AS (
  SELECT er.owner AS family, arg_min(struct_pack(y := ev.y, m := ev.m), (ev.y, coalesce(ev.m, 13))) AS wed
  FROM event_ref er JOIN ev ON ev.handle = er.event WHERE ev.type = 'Marriage' AND ev.y IS NOT NULL
  GROUP BY er.owner),
firstborn AS (
  SELECT k.family, arg_min(struct_pack(child := k.child, y := l.birth.y, m := l.birth.m),
           (l.birth.y, coalesce(l.birth.m, 0))) AS first
  FROM kids k JOIN life l ON l.person = k.child WHERE l.birth.y IS NOT NULL GROUP BY k.family),
pair_names AS (
  SELECT c.family, concat_ws(' & ', fa.name, mo.name) AS names,
         concat_ws(',', fa.gramps_id, mo.gramps_id) AS ids
  FROM couples c LEFT JOIN who fa ON fa.handle = c.father LEFT JOIN who mo ON mo.handle = c.mother),
early AS (
  SELECT c.family, f.first.child AS child,
         f.first.y * 12 + f.first.m - (w.wed.y * 12 + w.wed.m) AS months
  FROM couples c JOIN weddings w ON w.family = c.family JOIN firstborn f ON f.family = c.family
  WHERE c.father IS NOT NULL AND c.mother IS NOT NULL),
ages AS (
  SELECT person, death.y - birth.y - CASE WHEN death.m < birth.m
           OR (death.m = birth.m AND death.d < birth.d) THEN 1 ELSE 0 END AS age
  FROM life WHERE birth.y IS NOT NULL AND death.y IS NOT NULL),
cluster AS (
  SELECT place, y, count(DISTINCT person) AS n, list(DISTINCT person) AS people
  FROM own WHERE type = 'Death' AND place IS NOT NULL AND y IS NOT NULL
  GROUP BY place, y HAVING count(DISTINCT person) >= 3),
lost AS (
  SELECT k.family, count(*) AS n FROM kids k JOIN life l ON l.person = k.child
  WHERE l.death.y - l.birth.y < 10 AND k.family IN (SELECT family FROM couples)
  GROUP BY k.family HAVING count(*) >= 3),
-- A family for residence: the birth father's surname, else the person's own.
clan AS (
  SELECT w.handle, coalesce(fa.surname, w.surname) AS surname
  FROM who w
  LEFT JOIN (SELECT child, arg_min(parent, (ord, family)) AS father FROM v_parent
             WHERE role = 'father' AND rel = 'Birth' GROUP BY child) v ON v.child = w.handle
  LEFT JOIN (SELECT person AS handle, arg_min(nullif(surname, ''), ord) AS surname
             FROM person_name GROUP BY person) fa ON fa.handle = v.father),
stays AS (
  SELECT person, place, y FROM own
  WHERE type IN ('Residence', 'Birth', 'Baptism', 'Christening', 'Death', 'Burial')
  UNION ALL
  SELECT unnest([c.father, c.mother]), ev.place, ev.y
  FROM couples c JOIN event_ref er ON er.owner = c.family JOIN ev ON ev.handle = er.event
  WHERE ev.type = 'Marriage'),
century AS (
  SELECT c.surname, s.place, min(s.y) AS first_year, max(s.y) AS last_year, list(DISTINCT s.person) AS people
  FROM stays s JOIN clan c ON c.handle = s.person
  WHERE s.place IS NOT NULL AND s.y IS NOT NULL AND c.surname IS NOT NULL
  GROUP BY c.surname, s.place HAVING count(DISTINCT s.person) >= 3 AND max(s.y) - min(s.y) > 100),
gaps AS (
  SELECT c.family, abs(a.birth.y - b.birth.y) AS years
  FROM couples c JOIN life a ON a.person = c.father JOIN life b ON b.person = c.mother
  WHERE abs(a.birth.y - b.birth.y) >= 15),
groups AS (
  SELECT 'death_cluster' AS kind, unnest(people) AS person, place || ':' || y::VARCHAR AS key FROM cluster
  UNION ALL
  SELECT 'long_residence', unnest(people), place || ':' || surname FROM century),
listed AS (
  SELECT g.kind, g.key, string_agg(w.name, ', ' ORDER BY w.gramps_id) AS names,
         string_agg(w.gramps_id, ',' ORDER BY w.gramps_id) AS ids
  FROM groups g JOIN who w ON w.handle = g.person GROUP BY g.kind, g.key)
SELECT 'early_child' AS kind, p.names AS persons, concat_ws(',', p.ids, w.gramps_id) AS person_ids,
       '${q:fact_early_child}' AS title, w.name || ' · ${q:fact_months}: ' || e.months::VARCHAR AS detail,
       CAST(9 - e.months AS BIGINT) AS score
FROM early e JOIN pair_names p ON p.family = e.family JOIN who w ON w.handle = e.child
WHERE e.months BETWEEN 0 AND 8
UNION ALL
SELECT 'long_life', w.name, w.gramps_id, '${q:fact_long_life}', '${q:fact_age}: ' || a.age::VARCHAR, a.age
FROM ages a JOIN who w ON w.handle = a.person WHERE a.age >= 90
UNION ALL
SELECT 'death_cluster', l.names, l.ids, '${q:fact_death_cluster}',
       coalesce(nullif(pl.title, ''), pl.name) || ' · ' || c.y::VARCHAR || ' · ${q:fact_deaths}: ' || c.n::VARCHAR, c.n
FROM cluster c JOIN listed l ON l.kind = 'death_cluster' AND l.key = c.place || ':' || c.y::VARCHAR
JOIN place pl ON pl.handle = c.place
UNION ALL
SELECT 'child_deaths', p.names, p.ids, '${q:fact_child_deaths}', '${q:fact_children_died}: ' || x.n::VARCHAR, x.n
FROM lost x JOIN pair_names p ON p.family = x.family
UNION ALL
SELECT 'long_residence', l.names, l.ids, '${q:fact_long_residence}',
       c.surname || ' · ' || coalesce(nullif(pl.title, ''), pl.name) || ' · ' || c.first_year::VARCHAR || '–'
         || c.last_year::VARCHAR, c.last_year - c.first_year
FROM century c JOIN listed l ON l.kind = 'long_residence' AND l.key = c.place || ':' || c.surname
JOIN place pl ON pl.handle = c.place
UNION ALL
SELECT 'age_gap', p.names, p.ids, '${q:fact_age_gap}', '${q:fact_age_gap_years}: ' || g.years::VARCHAR, g.years
FROM gaps g JOIN pair_names p ON p.family = g.family;
