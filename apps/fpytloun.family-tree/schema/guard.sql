-- Integrity of the family tree. One row per check with the number of offending rows.
-- cognis_guard turns any failing check into a refusal: data_sql evaluates it before a
-- write commits, so a dashboard action, an agent edit or a GEDCOM import that would
-- break the tree is rejected as a whole and nothing is saved.
CREATE OR REPLACE VIEW ft.v_integrity AS
WITH handles AS (
  SELECT handle FROM person UNION ALL SELECT handle FROM family UNION ALL SELECT handle FROM event
  UNION ALL SELECT handle FROM citation UNION ALL SELECT handle FROM source UNION ALL SELECT handle FROM place
  UNION ALL SELECT handle FROM media UNION ALL SELECT handle FROM note
  UNION ALL SELECT handle FROM transcription UNION ALL SELECT handle FROM story
  UNION ALL SELECT handle FROM research_question UNION ALL SELECT handle FROM research_log),
ids AS (
  SELECT 'person' AS t, gramps_id FROM person UNION ALL SELECT 'family', gramps_id FROM family
  UNION ALL SELECT 'event', gramps_id FROM event UNION ALL SELECT 'citation', gramps_id FROM citation
  UNION ALL SELECT 'source', gramps_id FROM source UNION ALL SELECT 'place', gramps_id FROM place
  UNION ALL SELECT 'media', gramps_id FROM media UNION ALL SELECT 'note', gramps_id FROM note
  UNION ALL SELECT 'transcription', gramps_id FROM transcription UNION ALL SELECT 'story', gramps_id FROM story
  UNION ALL SELECT 'question', gramps_id FROM research_question UNION ALL SELECT 'log', gramps_id FROM research_log),
regions AS (
  SELECT transcription, count(*) AS n, count(DISTINCT ord) AS ords, min(ord) AS first, max(ord) AS last
  FROM transcription_region GROUP BY transcription),
story_rows AS (
  SELECT story, count(*) AS n, count(DISTINCT ord) AS ords, min(ord) AS first, max(ord) AS last
  FROM story_person GROUP BY story),
periods AS (
  SELECT place, count(*) AS n, count(DISTINCT ord) AS ords, min(ord) AS first, max(ord) AS last
  FROM place_period GROUP BY place),
family_parents AS (
  SELECT father AS person, handle AS family FROM family WHERE father IS NOT NULL
  UNION ALL SELECT mother, handle FROM family WHERE mother IS NOT NULL),
dates AS (
  SELECT date_kind, date_val, date_start, date_stop, date_type, date_quality FROM event
  UNION ALL SELECT date_kind, date_val, date_start, date_stop, date_type, date_quality FROM citation)
SELECT 'schema version' AS problem,
  (SELECT count(*) FROM (SELECT 1) WHERE NOT EXISTS (SELECT 1 FROM meta WHERE key = 'schema_version' AND value = '3')) AS n
UNION ALL SELECT 'duplicate meta key', (SELECT count(*) FROM (SELECT key FROM meta GROUP BY key HAVING count(*) > 1))
UNION ALL SELECT 'unknown home person', (SELECT count(*) FROM meta WHERE key = 'home_person'
  AND value NOT IN (SELECT gramps_id FROM person))
UNION ALL SELECT 'duplicate handle', (SELECT count(*) FROM (SELECT handle FROM handles GROUP BY handle HAVING count(*) > 1))
UNION ALL SELECT 'invalid handle', (SELECT count(*) FROM handles WHERE NOT regexp_full_match(handle, '_[A-Za-z0-9_]+'))
UNION ALL SELECT 'duplicate ID', (SELECT count(*) FROM (SELECT t, gramps_id FROM ids GROUP BY ALL HAVING count(*) > 1))
UNION ALL SELECT 'invalid ID', (SELECT count(*) FROM ids WHERE NOT regexp_full_match(gramps_id, '[A-Z][0-9]+'))
UNION ALL SELECT 'invalid gender', (SELECT count(*) FROM person WHERE gender NOT IN ('M', 'F', 'U', 'X'))
UNION ALL SELECT 'person without name', (SELECT count(*) FROM person p
  WHERE NOT EXISTS (SELECT 1 FROM person_name n WHERE n.person = p.handle))
UNION ALL SELECT 'name without person', (SELECT count(*) FROM person_name WHERE person NOT IN (SELECT handle FROM person))
UNION ALL SELECT 'duplicate name position', (SELECT count(*) FROM (SELECT person, ord FROM person_name GROUP BY ALL HAVING count(*) > 1))
UNION ALL SELECT 'event place missing', (SELECT count(*) FROM event WHERE place IS NOT NULL
  AND place NOT IN (SELECT handle FROM place))
UNION ALL SELECT 'invalid date', (SELECT count(*) FROM dates WHERE NOT (
  (date_kind IS NULL AND date_val IS NULL AND date_start IS NULL AND date_stop IS NULL AND date_type IS NULL
   AND date_quality IS NULL)
  OR (date_kind = 'val' AND regexp_full_match(coalesce(date_val, ''), '[0-9]{1,4}(-[0-9]{2}(-[0-9]{2})?)?')
      AND date_start IS NULL AND date_stop IS NULL AND coalesce(date_type, 'about') IN ('about', 'before', 'after')
      AND coalesce(date_quality, 'estimated') IN ('estimated', 'calculated'))
  OR (date_kind IN ('range', 'span') AND date_val IS NULL AND date_type IS NULL AND date_quality IS NULL
      AND regexp_full_match(coalesce(date_start, ''), '[0-9]{1,4}(-[0-9]{2}(-[0-9]{2})?)?')
      AND regexp_full_match(coalesce(date_stop, ''), '[0-9]{1,4}(-[0-9]{2}(-[0-9]{2})?)?'))
  OR (date_kind = 'str' AND date_val IS NOT NULL AND date_start IS NULL AND date_stop IS NULL AND date_type IS NULL
      AND date_quality IS NULL)))
-- A date value with a month or day must be a real calendar date (no 31 February, no month 13).
UNION ALL SELECT 'impossible date', (SELECT count(*) FROM (
  SELECT unnest([date_val, date_start, date_stop]) AS v FROM dates WHERE date_kind IN ('val', 'range', 'span'))
  WHERE regexp_full_match(v, '[0-9]{1,4}-[0-9]{2}(-[0-9]{2})?') AND TRY_CAST(
    lpad(split_part(v, '-', 1), 4, '0') || '-' || split_part(v, '-', 2) || '-' || coalesce(nullif(split_part(v, '-', 3), ''), '01')
    AS DATE) IS NULL)
UNION ALL SELECT 'event reference owner missing', (SELECT count(*) FROM event_ref
  WHERE owner NOT IN (SELECT handle FROM person UNION ALL SELECT handle FROM family))
UNION ALL SELECT 'event reference target missing', (SELECT count(*) FROM event_ref WHERE event NOT IN (SELECT handle FROM event))
UNION ALL SELECT 'duplicate event reference', (SELECT count(*) FROM (SELECT owner, ord FROM event_ref GROUP BY ALL HAVING count(*) > 1))
UNION ALL SELECT 'event reference attribute orphan', (SELECT count(*) FROM event_ref_attribute a
  WHERE NOT EXISTS (SELECT 1 FROM event_ref r WHERE r.owner = a.owner AND r.ord = a.ref_ord))
UNION ALL SELECT 'attribute owner missing', (SELECT count(*) FROM attribute WHERE owner NOT IN
  (SELECT handle FROM person UNION ALL SELECT handle FROM family UNION ALL SELECT handle FROM event))
UNION ALL SELECT 'note reference owner missing', (SELECT count(*) FROM note_ref WHERE owner NOT IN (SELECT handle FROM person
  UNION ALL SELECT handle FROM family UNION ALL SELECT handle FROM event UNION ALL SELECT handle FROM citation
  UNION ALL SELECT handle FROM source UNION ALL SELECT handle FROM media))
UNION ALL SELECT 'note reference target missing', (SELECT count(*) FROM note_ref WHERE note NOT IN (SELECT handle FROM note))
UNION ALL SELECT 'citation reference owner missing', (SELECT count(*) FROM citation_ref WHERE owner NOT IN
  (SELECT handle FROM person UNION ALL SELECT handle FROM family UNION ALL SELECT handle FROM event))
UNION ALL SELECT 'citation reference target missing', (SELECT count(*) FROM citation_ref
  WHERE citation NOT IN (SELECT handle FROM citation))
UNION ALL SELECT 'citation source missing', (SELECT count(*) FROM citation WHERE source NOT IN (SELECT handle FROM source))
UNION ALL SELECT 'invalid confidence', (SELECT count(*) FROM citation WHERE coalesce(confidence, '2') NOT IN ('0', '1', '2', '3', '4'))
UNION ALL SELECT 'media reference owner missing', (SELECT count(*) FROM obj_ref WHERE owner NOT IN (SELECT handle FROM person))
UNION ALL SELECT 'media reference target missing', (SELECT count(*) FROM obj_ref WHERE media NOT IN (SELECT handle FROM media))
UNION ALL SELECT 'duplicate media reference', (SELECT count(*) FROM (SELECT owner, media FROM obj_ref GROUP BY ALL HAVING count(*) > 1))
UNION ALL SELECT 'photo region orphan', (SELECT count(*) FROM obj_ref_region g
  WHERE NOT EXISTS (SELECT 1 FROM obj_ref r WHERE r.owner = g.owner AND r.ord = g.ord))
UNION ALL SELECT 'invalid photo region', (SELECT count(*) FROM obj_ref_region WHERE least(x1, y1, x2, y2) < 0
  OR greatest(x1, y1, x2, y2) > 100 OR x2 <= x1 OR y2 <= y1)
UNION ALL SELECT 'duplicate media file', (SELECT count(*) FROM (SELECT filename FROM media GROUP BY filename HAVING count(*) > 1))
UNION ALL SELECT 'invalid media file name', (SELECT count(*) FROM media WHERE filename = '' OR filename LIKE '%/%'
  OR filename LIKE '%\%' OR filename LIKE '.%')
UNION ALL SELECT 'duplicate media artifact', (SELECT count(*) FROM (SELECT artifact_id FROM media
  WHERE artifact_id IS NOT NULL GROUP BY artifact_id HAVING count(*) > 1))
UNION ALL SELECT 'family parent missing', (SELECT count(*) FROM family_parents WHERE person NOT IN (SELECT handle FROM person))
UNION ALL SELECT 'same person as both parents', (SELECT count(*) FROM family WHERE father = mother)
UNION ALL SELECT 'invalid partner relation', (SELECT count(*) FROM family
  WHERE coalesce(rel_type, 'Unknown') NOT IN ('Married', 'Unmarried', 'Civil Union', 'Unknown'))
UNION ALL SELECT 'child missing', (SELECT count(*) FROM child_ref WHERE child NOT IN (SELECT handle FROM person))
UNION ALL SELECT 'child family missing', (SELECT count(*) FROM child_ref WHERE family NOT IN (SELECT handle FROM family))
UNION ALL SELECT 'duplicate child', (SELECT count(*) FROM (SELECT family, child FROM child_ref GROUP BY ALL HAVING count(*) > 1))
UNION ALL SELECT 'invalid child relation', (SELECT count(*) FROM child_ref
  WHERE coalesce(frel, 'Adopted') NOT IN ('Adopted', 'Stepchild', 'Foster', 'Unknown')
     OR coalesce(mrel, 'Adopted') NOT IN ('Adopted', 'Stepchild', 'Foster', 'Unknown'))
UNION ALL SELECT 'child is own parent', (SELECT count(*) FROM child_ref c JOIN family_parents fp
  ON fp.family = c.family AND fp.person = c.child)
UNION ALL SELECT 'child link not mirrored', (SELECT count(*) FROM (
  (SELECT person, family FROM child_of EXCEPT ALL SELECT child, family FROM child_ref)
  UNION ALL (SELECT child, family FROM child_ref EXCEPT ALL SELECT person, family FROM child_of)))
UNION ALL SELECT 'parent link not mirrored', (SELECT count(*) FROM (
  (SELECT person, family FROM parent_in EXCEPT ALL SELECT person, family FROM family_parents)
  UNION ALL (SELECT person, family FROM family_parents EXCEPT ALL SELECT person, family FROM parent_in)))
UNION ALL SELECT 'empty family', (SELECT count(*) FROM family f WHERE father IS NULL AND mother IS NULL
  AND NOT EXISTS (SELECT 1 FROM child_ref c WHERE c.family = f.handle))
UNION ALL SELECT 'person is own ancestor', (SELECT count(*) FROM (
  WITH RECURSIVE up(start, anc, depth) AS (
    SELECT child, parent, 1 FROM v_parent
    UNION SELECT up.start, p.parent, up.depth + 1 FROM up JOIN v_parent p ON p.child = up.anc WHERE up.depth < 100)
  SELECT DISTINCT start FROM up WHERE start = anc))
UNION ALL SELECT 'place coordinates orphan', (SELECT count(*) FROM place_coord WHERE place NOT IN (SELECT handle FROM place))
UNION ALL SELECT 'duplicate place coordinates', (SELECT count(*) FROM (SELECT place FROM place_coord GROUP BY place HAVING count(*) > 1))
UNION ALL SELECT 'invalid place coordinates', (SELECT count(*) FROM place_coord WHERE TRY_CAST(lat AS DOUBLE) IS NULL
  OR TRY_CAST(long AS DOUBLE) IS NULL OR abs(TRY_CAST(lat AS DOUBLE)) > 90 OR abs(TRY_CAST(long AS DOUBLE)) > 180)
UNION ALL SELECT 'reader person missing', (SELECT count(*) FROM reader WHERE person NOT IN (SELECT gramps_id FROM person))
UNION ALL SELECT 'duplicate reader', (SELECT count(*) FROM (SELECT email FROM reader GROUP BY email HAVING count(*) > 1))
UNION ALL SELECT 'invalid reader email', (SELECT count(*) FROM reader WHERE email <> lower(email) OR email NOT LIKE '%@%')
UNION ALL SELECT 'edit input left behind', (SELECT count(*) FROM action_input)
UNION ALL SELECT 'invalid living years', (SELECT count(*) FROM meta
  WHERE key = 'living_years' AND NOT coalesce(TRY_CAST(value AS INTEGER) > 0, false))
-- Register records.
UNION ALL SELECT 'transcription citation missing', (SELECT count(*) FROM transcription
  WHERE citation NOT IN (SELECT handle FROM citation))
UNION ALL SELECT 'transcription image missing', (SELECT count(*) FROM transcription
  WHERE media IS NOT NULL AND media NOT IN (SELECT handle FROM media))
UNION ALL SELECT 'invalid transcription', (SELECT count(*) FROM transcription
  WHERE status NOT IN ('first', 'second', 'agreed') OR trim(text) = '')
UNION ALL SELECT 'agreed reading without two readers', (SELECT count(*) FROM transcription
  WHERE status = 'agreed' AND NOT (trim(coalesce(reader1, '')) <> '' AND trim(coalesce(reader2, '')) <> ''
    AND lower(trim(reader1)) <> lower(trim(reader2))))
UNION ALL SELECT 'highlight without transcription', (SELECT count(*) FROM transcription_region
  WHERE transcription NOT IN (SELECT handle FROM transcription))
UNION ALL SELECT 'highlight order', (SELECT count(*) FROM regions WHERE NOT (ords = n AND first = 0 AND last = n - 1))
-- Fractions of the image; the rectangle stays inside it (with room for rounding).
UNION ALL SELECT 'invalid highlight', (SELECT count(*) FROM transcription_region
  WHERE NOT (x >= 0 AND y >= 0 AND w > 0 AND h > 0 AND x + w <= 1.000001 AND y + h <= 1.000001))
-- Evidence.
UNION ALL SELECT 'invalid evidence', (SELECT count(*) FROM claim
  WHERE kind NOT IN ('event', 'parent', 'partner')
     OR evidence NOT IN ('documented', 'probable', 'family', 'other_tree', 'unknown'))
UNION ALL SELECT 'probable without a reason', (SELECT count(*) FROM claim
  WHERE evidence = 'probable' AND trim(coalesce(note, '')) = '')
UNION ALL SELECT 'evidence for a missing link', (SELECT count(*) FROM claim c
  WHERE (c.kind = 'event' AND NOT EXISTS (SELECT 1 FROM event_ref r WHERE r.owner = c.owner AND r.event = c.target))
     OR (c.kind = 'parent' AND NOT EXISTS (SELECT 1 FROM child_ref r WHERE r.family = c.owner AND r.child = c.target))
     OR (c.kind = 'partner' AND (c.target IS NOT NULL OR c.owner NOT IN (SELECT handle FROM family))))
UNION ALL SELECT 'duplicate evidence', (SELECT count(*) FROM (
  SELECT kind, owner, target FROM claim GROUP BY kind, owner, target HAVING count(*) > 1))
-- Privacy.
UNION ALL SELECT 'living flag without person', (SELECT count(*) FROM person_privacy
  WHERE person NOT IN (SELECT handle FROM person))
UNION ALL SELECT 'duplicate living flag', (SELECT count(*) FROM (
  SELECT person FROM person_privacy GROUP BY person HAVING count(*) > 1))
UNION ALL SELECT 'visibility without note', (SELECT count(*) FROM note_visibility
  WHERE note NOT IN (SELECT handle FROM note))
UNION ALL SELECT 'duplicate note visibility', (SELECT count(*) FROM (
  SELECT note FROM note_visibility GROUP BY note HAVING count(*) > 1))
-- Family lines, stories and facts.
UNION ALL SELECT 'family line person missing', (SELECT count(*) FROM family_line
  WHERE person NOT IN (SELECT handle FROM person))
UNION ALL SELECT 'duplicate family line', (SELECT count(*) FROM (
  SELECT person FROM family_line GROUP BY person HAVING count(*) > 1))
UNION ALL SELECT 'invalid story', (SELECT count(*) FROM story
  WHERE kind NOT IN ('story', 'fact') OR trim(title) = '' OR trim(text) = '')
UNION ALL SELECT 'story link missing', (SELECT count(*) FROM story_person
  WHERE story NOT IN (SELECT handle FROM story) OR person NOT IN (SELECT handle FROM person))
UNION ALL SELECT 'duplicate story person', (SELECT count(*) FROM (
  SELECT story, person FROM story_person GROUP BY story, person HAVING count(*) > 1))
UNION ALL SELECT 'story person order', (SELECT count(*) FROM story_rows
  WHERE NOT (ords = n AND first = 0 AND last = n - 1))
-- Research.
UNION ALL SELECT 'invalid research question', (SELECT count(*) FROM research_question
  WHERE kind NOT IN ('question', 'hypothesis') OR status NOT IN ('open', 'in_progress', 'answered', 'dead_end')
    OR trim(question) = '')
UNION ALL SELECT 'research person missing', (SELECT count(*) FROM (
  SELECT person FROM research_question UNION ALL SELECT person FROM research_log)
  WHERE person IS NOT NULL AND person NOT IN (SELECT handle FROM person))
UNION ALL SELECT 'research question missing', (SELECT count(*) FROM research_log
  WHERE question IS NOT NULL AND question NOT IN (SELECT handle FROM research_question))
UNION ALL SELECT 'invalid research result', (SELECT count(*) FROM research_log
  WHERE result NOT IN ('found', 'not_found', 'partial', 'unreadable'))
-- Image numbers and dates of a search run forwards, when both ends compare.
UNION ALL SELECT 'research range reversed', (SELECT count(*) FROM research_log
  WHERE coalesce(TRY_CAST(image_from AS BIGINT) > TRY_CAST(image_to AS BIGINT), false)
     OR coalesce(regexp_full_match(date_from, '[0-9]{4}(-[0-9]{2}(-[0-9]{2})?)?')
       AND regexp_full_match(date_to, '[0-9]{4}(-[0-9]{2}(-[0-9]{2})?)?')
       AND left(date_from, least(length(date_from), length(date_to)))
         > left(date_to, least(length(date_from), length(date_to))), false))
-- Places over time.
UNION ALL SELECT 'place period place missing', (SELECT count(*) FROM place_period
  WHERE place NOT IN (SELECT handle FROM place)
     OR (parish_place IS NOT NULL AND parish_place NOT IN (SELECT handle FROM place)))
UNION ALL SELECT 'place period order', (SELECT count(*) FROM periods
  WHERE NOT (ords = n AND first = 0 AND last = n - 1))
UNION ALL SELECT 'invalid place period', (SELECT count(*) FROM place_period
  WHERE trim(name) = '' OR coalesce(from_year > to_year, false))
UNION ALL SELECT 'place detail place missing', (SELECT count(*) FROM place_detail
  WHERE place NOT IN (SELECT handle FROM place))
UNION ALL SELECT 'duplicate place detail', (SELECT count(*) FROM (
  SELECT place FROM place_detail GROUP BY place HAVING count(*) > 1))
UNION ALL SELECT 'invalid place detail', (SELECT count(*) FROM place_detail
  WHERE length(coalesce(name_in, '')) > 80 OR length(coalesce(country, '')) > 80
     OR trim(coalesce(name_in, '_')) = '' OR trim(coalesce(country, '_')) = '');

-- Read once per write: every check scans the tree, so the guard evaluates the view a single time.
CREATE OR REPLACE VIEW ft.cognis_guard AS
SELECT 'This change would break the family tree (' || string_agg(problem, ', ' ORDER BY problem)
       || '); nothing was saved.' AS problem
FROM v_integrity WHERE n > 0 HAVING count(*) > 0;
