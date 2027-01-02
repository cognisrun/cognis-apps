-- Read model of the family tree. The dashboard, the actions, the agent and the
-- GEDCOM tools all read these views, so a rule (how a date reads, who counts as
-- living, which name is primary) lives here once. Plain SQL only: a data_sql
-- batch cannot create macros, so these views are their own helpers. The views are
-- created in the ledger attached as `ft`; their bodies use unqualified names.

-- Every stored date (events and citations) as localized text and a sort key.
CREATE OR REPLACE VIEW ft.v_date AS
WITH d AS (
  SELECT handle, date_kind, date_val, date_start, date_stop, date_type, date_quality FROM event
  UNION ALL
  SELECT handle, date_kind, date_val, date_start, date_stop, date_type, date_quality FROM citation),
parts AS (
  SELECT handle, unnest([1, 2, 3]) AS k, unnest([date_val, date_start, date_stop]) AS v
  FROM d WHERE date_kind IS NOT NULL),
nums AS (
  SELECT handle, k, v, regexp_full_match(coalesce(v, ''), '[0-9]{1,4}(-[0-9]{2}(-[0-9]{2})?)?') AS is_date,
         TRY_CAST(split_part(v, '-', 1) AS INTEGER) AS y, TRY_CAST(nullif(split_part(v, '-', 2), '') AS INTEGER) AS m,
         TRY_CAST(nullif(split_part(v, '-', 3), '') AS INTEGER) AS dd
  FROM parts),
txt AS (
  SELECT handle, k,
         CASE WHEN NOT is_date THEN v ELSE concat_ws(' ', CASE WHEN dd > 0 THEN dd::VARCHAR || '${q:date_day_suffix}' END,
           CASE WHEN m BETWEEN 1 AND 12 THEN ['${q:date_january}', '${q:date_february}', '${q:date_march}',
             '${q:date_april}', '${q:date_may}', '${q:date_june}', '${q:date_july}', '${q:date_august}',
             '${q:date_september}', '${q:date_october}', '${q:date_november}', '${q:date_december}'][m] END,
           y::VARCHAR) END AS t,
         CASE WHEN is_date THEN lpad(y::VARCHAR, 4, '0') || '-' || lpad(coalesce(m, 0)::VARCHAR, 2, '0') || '-'
           || lpad(coalesce(dd, 0)::VARCHAR, 2, '0') END AS s,
         CASE WHEN is_date THEN y END AS y, CASE WHEN is_date THEN m END AS m, CASE WHEN is_date THEN dd END AS dd
  FROM nums),
p AS (
  SELECT handle, any_value(t) FILTER (WHERE k = 1) AS t1, any_value(t) FILTER (WHERE k = 2) AS t2,
         any_value(t) FILTER (WHERE k = 3) AS t3, any_value(s) FILTER (WHERE k = 1) AS s1,
         any_value(s) FILTER (WHERE k = 2) AS s2, any_value(y) FILTER (WHERE k = 1) AS y1,
         any_value(y) FILTER (WHERE k = 2) AS y2, any_value(m) FILTER (WHERE k = 1) AS m1,
         any_value(dd) FILTER (WHERE k = 1) AS d1
  FROM txt GROUP BY handle)
SELECT d.handle,
       CASE d.date_kind
         WHEN 'str' THEN d.date_val
         WHEN 'range' THEN '${q:date_between} ' || p.t2 || ' ${q:date_and} ' || p.t3
         WHEN 'span' THEN '${q:date_from} ' || p.t2 || ' ${q:date_to} ' || p.t3
         ELSE concat_ws(' ',
           CASE d.date_quality WHEN 'estimated' THEN '${q:date_estimated}' WHEN 'calculated' THEN '${q:date_calculated}' END,
           CASE d.date_type WHEN 'about' THEN '${q:date_about}' WHEN 'before' THEN '${q:date_before}'
             WHEN 'after' THEN '${q:date_after}' END, p.t1) END AS date_text,
       CASE WHEN d.date_kind = 'val' THEN p.s1 ELSE p.s2 END AS sort_key,
       CASE WHEN d.date_kind = 'val' THEN p.y1 ELSE p.y2 END AS year,
       -- An exact day and month, for anniversaries.
       CASE WHEN d.date_kind = 'val' AND d.date_type IS NULL AND d.date_quality IS NULL AND p.d1 > 0 THEN p.m1 END AS month,
       CASE WHEN d.date_kind = 'val' AND d.date_type IS NULL AND d.date_quality IS NULL AND p.d1 > 0 THEN p.d1 END AS day
FROM d JOIN p ON p.handle = d.handle;

-- Dates typed into the running edit (rows of action_input), parsed into the six date
-- columns. English (3 May 1890, May 3, 1890, May 1890, 1890, about/before/after,
-- estimated/calculated, between .. and .., from .. to ..), ISO (1890-05-03) and the
-- GEDCOM forms (3 MAY 1890, ABT, BEF, AFT, EST, CAL, BET .. AND .., FROM .. TO ..).
-- Text that is no date is kept as a text date, as Gramps does; empty text is no date.
CREATE OR REPLACE VIEW ft.v_date_input AS
WITH t AS (
  SELECT name, trim(regexp_replace(lower(coalesce(value, '')), '\s+', ' ', 'g')) AS s,
         trim(coalesce(value, '')) AS original
  FROM action_input),
q1 AS (
  SELECT *, CASE WHEN regexp_matches(s, '^(estimated|est\.?|odhad) ') THEN 'estimated'
                 WHEN regexp_matches(s, '^(calculated|cal\.?|vypočteno) ') THEN 'calculated' END AS quality,
         regexp_replace(s, '^(estimated|est\.?|odhad|calculated|cal\.?|vypočteno) ', '') AS r1
  FROM t),
q2 AS (
  SELECT *, CASE WHEN regexp_matches(r1, '^(about|abt\.?|circa|ca\.|c\.|kolem|asi) ') THEN 'about'
                 WHEN regexp_matches(r1, '^(before|bef\.?|před) ') THEN 'before'
                 WHEN regexp_matches(r1, '^(after|aft\.?|po) ') THEN 'after' END AS dtype,
         regexp_replace(r1, '^(about|abt\.?|circa|ca\.|c\.|kolem|asi|before|bef\.?|před|after|aft\.?|po) ', '') AS core
  FROM q1),
parts AS (
  SELECT name, unnest([1, 2, 3, 4, 5]) AS i, unnest([
    core,
    regexp_extract(s, '^(?:between|bet\.?|mezi) (.+) (?:and|a) (.+)$', 1), regexp_extract(s, '^(?:between|bet\.?|mezi) (.+) (?:and|a) (.+)$', 2),
    regexp_extract(s, '^(?:from|od) (.+) (?:to|do) (.+)$', 1), regexp_extract(s, '^(?:from|od) (.+) (?:to|do) (.+)$', 2)]) AS txt
  FROM q2),
fields AS (
  SELECT name, i, txt,
    CASE WHEN regexp_full_match(txt, '[0-9]{1,4}-[0-9]{1,2}(-[0-9]{1,2})?') THEN regexp_extract(txt, '^([0-9]+)', 1)
         WHEN regexp_full_match(txt, '[0-9]{1,2}\.? [^ ]+ [0-9]{1,4}') THEN regexp_extract(txt, '([0-9]+)$', 1)
         WHEN regexp_full_match(txt, '[a-z]+\.? [0-9]{1,2},? [0-9]{1,4}') THEN regexp_extract(txt, '([0-9]+)$', 1)
         WHEN regexp_full_match(txt, '[^ ]+ [0-9]{1,4}') THEN regexp_extract(txt, '([0-9]+)$', 1)
         WHEN regexp_full_match(txt, '[0-9]{1,4}') THEN txt END AS ys,
    CASE WHEN regexp_full_match(txt, '[0-9]{1,4}-[0-9]{1,2}(-[0-9]{1,2})?') THEN regexp_extract(txt, '^[0-9]+-([0-9]+)', 1)
         WHEN regexp_full_match(txt, '[0-9]{1,2}\.? [^ ]+ [0-9]{1,4}') THEN regexp_replace(regexp_extract(txt, '^[0-9]+\.? ([^ ]+)', 1), '\.$', '')
         WHEN regexp_full_match(txt, '[a-z]+\.? [0-9]{1,2},? [0-9]{1,4}') THEN regexp_extract(txt, '^([a-z]+)', 1)
         WHEN regexp_full_match(txt, '[^ ]+ [0-9]{1,4}') THEN regexp_replace(regexp_extract(txt, '^([^ ]+)', 1), '\.$', '') END AS ms,
    CASE WHEN regexp_full_match(txt, '[0-9]{1,4}-[0-9]{1,2}-[0-9]{1,2}') THEN regexp_extract(txt, '([0-9]+)$', 1)
         WHEN regexp_full_match(txt, '[0-9]{1,2}\.? [^ ]+ [0-9]{1,4}') THEN regexp_extract(txt, '^([0-9]+)', 1)
         WHEN regexp_full_match(txt, '[a-z]+\.? [0-9]{1,2},? [0-9]{1,4}') THEN regexp_extract(txt, '^[a-z]+\.? ([0-9]+)', 1)
         END AS ds
  FROM parts),
num AS (
  SELECT name, i, TRY_CAST(ys AS INTEGER) AS y,
    CASE WHEN regexp_full_match(coalesce(ms, ''), '[0-9]+') THEN TRY_CAST(ms AS INTEGER)
         WHEN ms IN ('leden','ledna','únor','února','březen','března','duben','dubna','květen','května',
                     'červen','června','červenec','července','srpen','srpna','září','říjen','října',
                     'listopad','listopadu','prosinec','prosince')
           THEN (list_position(['leden','ledna','únor','února','březen','března','duben','dubna','květen','května',
                     'červen','června','červenec','července','srpen','srpna','září','září','říjen','října',
                     'listopad','listopadu','prosinec','prosince'], ms) + 1) // 2
         WHEN length(ms) >= 3 THEN nullif(list_position(['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep',
           'oct', 'nov', 'dec'], left(ms, 3)), 0) END AS m,
    ms, TRY_CAST(ds AS INTEGER) AS dd
  FROM fields),
dv AS (
  SELECT name, i,
    CASE WHEN y IS NULL OR y < 1 THEN NULL
         WHEN ms IS NULL THEN y::VARCHAR
         -- A month name must be a prefix of the English name (sept, sep., september).
         WHEN m IS NULL OR m NOT BETWEEN 1 AND 12 OR (NOT regexp_full_match(ms, '[0-9]+') AND ms NOT IN
           ('leden','ledna','únor','února','březen','března','duben','dubna','květen','května',
            'červen','června','červenec','července','srpen','srpna','září','říjen','října',
            'listopad','listopadu','prosinec','prosince') AND NOT starts_with(
           ['january', 'february', 'march', 'april', 'may', 'june', 'july', 'august', 'september', 'october',
            'november', 'december'][m], ms)) THEN NULL
         WHEN dd IS NULL THEN y::VARCHAR || '-' || lpad(m::VARCHAR, 2, '0')
         WHEN TRY_CAST(lpad(y::VARCHAR, 4, '0') || '-' || lpad(m::VARCHAR, 2, '0') || '-' || lpad(dd::VARCHAR, 2, '0')
           AS DATE) IS NOT NULL THEN y::VARCHAR || '-' || lpad(m::VARCHAR, 2, '0') || '-' || lpad(dd::VARCHAR, 2, '0')
    END AS v
  FROM num),
k AS (
  SELECT q2.name, q2.original, q2.quality, q2.dtype,
         any_value(v) FILTER (WHERE i = 1) AS one, any_value(v) FILTER (WHERE i = 2) AS r_a,
         any_value(v) FILTER (WHERE i = 3) AS r_b, any_value(v) FILTER (WHERE i = 4) AS s_a,
         any_value(v) FILTER (WHERE i = 5) AS s_b
  FROM q2 JOIN dv ON dv.name = q2.name GROUP BY ALL),
kinds AS (
  SELECT *, CASE WHEN original = '' THEN NULL WHEN r_a IS NOT NULL AND r_b IS NOT NULL THEN 'range'
                 WHEN s_a IS NOT NULL AND s_b IS NOT NULL THEN 'span' WHEN one IS NOT NULL THEN 'val'
                 ELSE 'str' END AS date_kind
  FROM k)
SELECT name, date_kind,
       CASE date_kind WHEN 'val' THEN one WHEN 'str' THEN original END AS date_val,
       CASE date_kind WHEN 'range' THEN r_a WHEN 'span' THEN s_a END AS date_start,
       CASE date_kind WHEN 'range' THEN r_b WHEN 'span' THEN s_b END AS date_stop,
       CASE date_kind WHEN 'val' THEN dtype END AS date_type,
       CASE date_kind WHEN 'val' THEN quality END AS date_quality
FROM kinds;

CREATE OR REPLACE VIEW ft.v_place AS
SELECT p.handle, p.gramps_id, p.type, coalesce(nullif(p.title, ''), p.name) AS label,
       TRY_CAST(c.lat AS DOUBLE) AS lat, TRY_CAST(c.long AS DOUBLE) AS lon
FROM place p LEFT JOIN place_coord c ON c.place = p.handle;

-- How a story names a place: name_in with its preposition ("ve Slaném", "in Slaný") as the
-- agent filled it in place_detail, and the country it lies in today: the agent's value, else
-- the last part of a title with at least three parts ("Slaný, Kladno, Czechia").
CREATE OR REPLACE VIEW ft.v_place_wording AS
SELECT p.handle, p.gramps_id, d.name_in,
       coalesce(d.country, CASE WHEN len(string_split(p.label, ',')) >= 3
         THEN nullif(trim(string_split(p.label, ',')[-1]), '') END) AS country
FROM v_place p LEFT JOIN place_detail d ON d.place = p.handle;

-- Places that are one house of a village or town ("Mossbridge čp. 7", "Cinder Hill 51"):
-- base is the village name without the house number, house the number, grp_label the label
-- the places list groups them under. A first title part counts as a house when it ends in
-- a number after čp./č. p./no./nr./#, or in a plain number when the place type is a house
-- or a place with the name without the number exists in the same region.
CREATE OR REPLACE VIEW ft.v_place_house AS
WITH p AS (
  SELECT handle, gramps_id, type, label, trim(split_part(label, ',', 1)) AS head,
         CASE WHEN strpos(label, ',') > 0 THEN substr(label, strpos(label, ',')) ELSE '' END AS rest
  FROM v_place),
m AS (
  SELECT *,
         nullif(trim(regexp_extract(head, '^(.*?)[\s,]*(čp\.|č\.\s*p\.|no\.|nr\.|#)\s*[0-9]+[a-zA-Z]?$', 1, 'i')), '') AS marker_base,
         nullif(regexp_extract(head, '^(.*[^0-9\s])\s+[0-9]+[a-zA-Z]?$', 1), '') AS plain_base,
         regexp_extract(head, '([0-9]+[a-zA-Z]?)$', 1) AS num
  FROM p),
b AS (
  SELECT *, coalesce(marker_base, CASE WHEN lower(coalesce(type, '')) IN ('house', 'building', 'farm', 'address')
                                        OR lower(plain_base || rest) IN (SELECT lower(head || rest) FROM p)
                                   THEN plain_base END) AS base
  FROM m)
SELECT handle, gramps_id, label, base, CASE WHEN base IS NOT NULL THEN num END AS house,
       coalesce(base, head) || rest AS grp_label
FROM b;

CREATE OR REPLACE VIEW ft.v_name AS
SELECT n.person, n.ord, n.type, coalesce(n.alt = '1', false) AS alternate,
       nullif(n.first, '') AS first, nullif(n.surname, '') AS surname,
       nullif(n.title, '') AS title, nullif(n.suffix, '') AS suffix,
       coalesce(nullif(concat_ws(' ', nullif(n.title, ''), nullif(n.first, ''), nullif(n.surname, ''),
                                 nullif(n.suffix, '')), ''), '${q:person_unknown}') AS display_name,
       row_number() OVER (PARTITION BY n.person ORDER BY n.ord) = 1 AS is_primary
FROM person_name n;

-- One row per parent of a child: role father/mother, rel Birth/Adopted/Stepchild/Foster/Unknown.
CREATE OR REPLACE VIEW ft.v_parent AS
SELECT c.child, f.father AS parent, f.handle AS family, 'father' AS role, coalesce(c.frel, 'Birth') AS rel, c.ord
FROM child_ref c JOIN family f ON f.handle = c.family WHERE f.father IS NOT NULL
UNION ALL
SELECT c.child, f.mother, f.handle, 'mother', coalesce(c.mrel, 'Birth'), c.ord
FROM child_ref c JOIN family f ON f.handle = c.family WHERE f.mother IS NOT NULL;

CREATE OR REPLACE VIEW ft.v_partner AS
SELECT pi.person, CASE WHEN f.father = pi.person THEN f.mother ELSE f.father END AS partner,
       f.handle AS family, f.gramps_id AS family_gramps_id, coalesce(f.rel_type, 'Unknown') AS rel_type, pi.ord
FROM parent_in pi JOIN family f ON f.handle = pi.family;

-- Internal event types stay in English; only this view is translated at setup.
CREATE OR REPLACE VIEW ft.v_event_type_label AS
SELECT type, family, gedcom, technical, CASE label
 WHEN 'Birth' THEN '${q:event_birth}'
 WHEN 'Baptism' THEN '${q:event_baptism}'
 WHEN 'Christening' THEN '${q:event_christening}'
 WHEN 'Death' THEN '${q:event_death}'
 WHEN 'Burial' THEN '${q:event_burial}'
 WHEN 'Cremation' THEN '${q:event_cremation}'
 WHEN 'Residence' THEN '${q:event_residence}'
 WHEN 'Occupation' THEN '${q:event_occupation}'
 WHEN 'Education' THEN '${q:event_education}'
 WHEN 'Graduation' THEN '${q:event_graduation}'
 WHEN 'Religion' THEN '${q:event_religion}'
 WHEN 'Military service' THEN '${q:event_military_service}'
 WHEN 'Emigration' THEN '${q:event_emigration}'
 WHEN 'Immigration' THEN '${q:event_immigration}'
 WHEN 'Naturalization' THEN '${q:event_naturalization}'
 WHEN 'Census' THEN '${q:event_census}'
 WHEN 'Adoption' THEN '${q:event_adoption}'
 WHEN 'Confirmation' THEN '${q:event_confirmation}'
 WHEN 'First communion' THEN '${q:event_first_communion}'
 WHEN 'Retirement' THEN '${q:event_retirement}'
 WHEN 'Will' THEN '${q:event_will}'
 WHEN 'Probate' THEN '${q:event_probate}'
 WHEN 'Property' THEN '${q:event_property}'
 WHEN 'Other event' THEN '${q:event_other_event}'
 WHEN 'Marriage' THEN '${q:event_marriage}'
 WHEN 'Divorce' THEN '${q:event_divorce}'
 WHEN 'Engagement' THEN '${q:event_engagement}'
 WHEN 'Marriage banns' THEN '${q:event_marriage_banns}'
 ELSE label END AS label
FROM event_type_label;

-- Events of a person: their own and those of their families (marriage, divorce ...).
CREATE OR REPLACE VIEW ft.v_person_event AS
WITH refs AS (
  SELECT er.owner AS person, er.owner AS ref_owner, er.ord AS ref_ord, NULL::VARCHAR AS via_family, er.event,
         er.role, 0 AS grp
  FROM event_ref er WHERE er.owner IN (SELECT handle FROM person)
  UNION ALL
  SELECT pi.person, er.owner, er.ord, pi.family, er.event, er.role, 1 + pi.ord
  FROM parent_in pi JOIN event_ref er ON er.owner = pi.family)
SELECT r.person, r.ref_owner, r.ref_ord, r.via_family, f.gramps_id AS family_gramps_id, e.handle AS event,
       e.gramps_id, e.type, coalesce(l.label, e.type, 'Event') AS type_label, coalesce(l.family, false) AS is_family,
       d.date_text, d.sort_key, d.year, d.month, d.day, pl.label AS place_title, e.place, e.description, r.role, r.grp,
       (SELECT count(*) FROM citation_ref c WHERE c.owner = e.handle) AS citation_count,
       -- How sure it is that the event belongs to this person or family.
       cl.evidence, cl.note AS evidence_note,
       -- The kind of event for telling a life (person_profile life story): Gramps types folded.
       CASE WHEN e.type = 'Birth' THEN 'birth'
            WHEN e.type IN ('Baptism', 'Christening', 'Adult Christening') THEN 'baptism'
            WHEN e.type = 'Marriage' THEN 'marriage'
            WHEN e.type IN ('Divorce', 'Divorce Filing', 'Annulment') THEN 'divorce'
            WHEN e.type IN ('Residence', 'Census') THEN 'residence'
            WHEN e.type = 'Occupation' THEN 'occupation'
            WHEN e.type IN ('Education', 'Graduation', 'Degree') THEN 'education'
            WHEN lower(e.type) = 'military service' THEN 'military'
            WHEN e.type = 'Emigration' THEN 'emigration'
            WHEN e.type = 'Immigration' THEN 'immigration'
            WHEN e.type = 'Death' THEN 'death'
            WHEN e.type IN ('Burial', 'Cremation') THEN 'burial'
            ELSE 'other' END AS kind
FROM refs r JOIN event e ON e.handle = r.event
LEFT JOIN v_event_type_label l ON l.type = e.type
LEFT JOIN v_date d ON d.handle = e.handle
LEFT JOIN v_place pl ON pl.handle = e.place
LEFT JOIN family f ON f.handle = r.via_family
LEFT JOIN claim cl ON cl.kind = 'event' AND cl.owner = r.ref_owner AND cl.target = r.event
WHERE l.technical IS NOT TRUE;

-- The vital events of a person: the first birth-like and death-like event they own.
CREATE OR REPLACE VIEW ft.v_vital AS
WITH e AS (
  SELECT ve.*, CASE ve.type WHEN 'Birth' THEN 1 WHEN 'Baptism' THEN 2 WHEN 'Christening' THEN 3 END AS birth_prio,
         CASE ve.type WHEN 'Death' THEN 1 WHEN 'Burial' THEN 2 WHEN 'Cremation' THEN 3 END AS death_prio
  FROM v_person_event ve WHERE ve.via_family IS NULL AND coalesce(ve.role, 'Primary') = 'Primary')
SELECT p.handle AS person,
       arg_min(e.date_text, (e.birth_prio, e.ref_ord)) FILTER (WHERE e.birth_prio IS NOT NULL) AS birth_text,
       arg_min(e.type, (e.birth_prio, e.ref_ord)) FILTER (WHERE e.birth_prio IS NOT NULL) AS birth_type,
       arg_min(e.year, (e.birth_prio, e.ref_ord)) FILTER (WHERE e.birth_prio IS NOT NULL) AS birth_year,
       arg_min(e.place_title, (e.birth_prio, e.ref_ord)) FILTER (WHERE e.birth_prio IS NOT NULL) AS birth_place,
       arg_min(e.date_text, (e.death_prio, e.ref_ord)) FILTER (WHERE e.death_prio IS NOT NULL) AS death_text,
       arg_min(e.type, (e.death_prio, e.ref_ord)) FILTER (WHERE e.death_prio IS NOT NULL) AS death_type,
       arg_min(e.year, (e.death_prio, e.ref_ord)) FILTER (WHERE e.death_prio IS NOT NULL) AS death_year,
       arg_min(e.place_title, (e.death_prio, e.ref_ord)) FILTER (WHERE e.death_prio IS NOT NULL) AS death_place,
       count(*) FILTER (WHERE e.death_prio IS NOT NULL) > 0 AS has_death,
       arg_min(e.place, (e.birth_prio, e.ref_ord)) FILTER (WHERE e.birth_prio IS NOT NULL) AS birth_place_handle,
       arg_min(e.place, (e.death_prio, e.ref_ord)) FILTER (WHERE e.death_prio IS NOT NULL) AS death_place_handle
FROM person p LEFT JOIN e ON e.person = p.handle GROUP BY p.handle;

CREATE OR REPLACE VIEW ft.v_person_media AS
SELECT r.owner AS person, r.ord, m.handle AS media, m.gramps_id, m.artifact_id, m.description, m.mime, m.filename,
       m.gramps_id LIKE 'D%' AS is_document,
       CASE WHEN g.owner IS NOT NULL THEN [g.x1, g.y1, g.x2, g.y2]::DOUBLE[] END AS crop
FROM obj_ref r JOIN media m ON m.handle = r.media
LEFT JOIN obj_ref_region g ON g.owner = r.owner AND g.ord = r.ord
WHERE r.owner IN (SELECT handle FROM person);

-- Who counts as living. An explicit flag (person_privacy) wins. Otherwise a person is
-- living when no death, burial or cremation is recorded and they were born (or, without a
-- birth year, baptized) less than living_years ago (the meta setting, default 100). A person
-- with neither a birth year nor a death is living only when a parent, child or partner is
-- living by that date rule (a child of a living parent is surely too young to publish).
-- Reads base tables only, so every view can join it.
CREATE OR REPLACE VIEW ft.v_privacy AS
WITH since AS (
  SELECT year(current_date) - coalesce(
    (SELECT TRY_CAST(value AS INTEGER) FROM meta WHERE key = 'living_years'), 100) AS year),
vital AS (
  SELECT er.owner AS person, er.ord, e.type,
         TRY_CAST(split_part(CASE e.date_kind WHEN 'val' THEN e.date_val ELSE e.date_start END, '-', 1) AS INTEGER) AS y
  FROM event_ref er JOIN event e ON e.handle = er.event LEFT JOIN event_type_label l ON l.type = e.type
  WHERE coalesce(er.role, 'Primary') = 'Primary' AND l.technical IS NOT TRUE
    AND e.type IN ('Birth', 'Baptism', 'Christening', 'Death', 'Burial', 'Cremation')),
life AS (
  SELECT p.handle AS person, p.gramps_id,
         arg_min(v.y, (CASE v.type WHEN 'Birth' THEN 1 WHEN 'Baptism' THEN 2 ELSE 3 END, v.ord))
           FILTER (WHERE v.type IN ('Birth', 'Baptism', 'Christening') AND v.y IS NOT NULL) AS birth_year,
         coalesce(bool_or(v.type IN ('Death', 'Burial', 'Cremation')), false) AS has_death
  FROM person p LEFT JOIN vital v ON v.person = p.handle GROUP BY p.handle, p.gramps_id),
recent AS (
  SELECT l.person FROM life l JOIN since s ON l.birth_year > s.year WHERE NOT l.has_death),
links AS (
  SELECT f.father AS person, c.child AS other FROM family f JOIN child_ref c ON c.family = f.handle
  UNION ALL SELECT f.mother, c.child FROM family f JOIN child_ref c ON c.family = f.handle
  UNION ALL SELECT father, mother FROM family
  UNION ALL SELECT mother, father FROM family
  UNION ALL SELECT c.child, f.father FROM family f JOIN child_ref c ON c.family = f.handle
  UNION ALL SELECT c.child, f.mother FROM family f JOIN child_ref c ON c.family = f.handle),
kin AS (SELECT DISTINCT person FROM links WHERE person IS NOT NULL AND other IN (SELECT person FROM recent))
SELECT l.person, l.gramps_id,
       coalesce(pp.living, NOT l.has_death AND CASE WHEN l.birth_year IS NULL
         THEN l.person IN (SELECT person FROM kin) ELSE l.birth_year > s.year END) AS living,
       CASE WHEN pp.living IS NULL THEN 'derived' ELSE 'explicit' END AS living_source,
       l.birth_year, l.has_death
FROM life l JOIN since s ON true LEFT JOIN person_privacy pp ON pp.person = l.person;

-- One row per person with what lists, cards and the tree show.
CREATE OR REPLACE VIEW ft.v_person AS
WITH ph AS (
  SELECT person, arg_min(artifact_id, ord) AS photo, arg_min(crop, ord) AS photo_crop, count(*) AS photo_count
  FROM v_person_media WHERE NOT is_document AND artifact_id IS NOT NULL GROUP BY person)
SELECT p.handle, p.gramps_id, p.gender, p.change, n.first AS given, n.surname, n.title, n.suffix,
       coalesce(n.display_name, '${q:person_unknown}') AS display_name,
       v.birth_text, v.birth_year, v.birth_place, v.death_text, v.death_year, v.death_place, v.has_death,
       CASE WHEN v.birth_type IN ('Baptism', 'Christening') THEN 'baptized ' || v.birth_text ELSE v.birth_text END
         AS birth,
       CASE WHEN v.death_type IN ('Burial', 'Cremation') THEN 'buried ' || v.death_text ELSE v.death_text END AS death,
       pv.living, ph.photo, ph.photo_crop, coalesce(ph.photo_count, 0) AS photo_count, pv.living_source,
       v.birth_place_handle, v.death_place_handle
FROM person p
LEFT JOIN v_name n ON n.person = p.handle AND n.is_primary
LEFT JOIN v_vital v ON v.person = p.handle
LEFT JOIN v_privacy pv ON pv.person = p.handle
LEFT JOIN ph ON ph.person = p.handle;

CREATE OR REPLACE VIEW ft.v_person_note AS
SELECT nr.owner AS person, nr.ord, n.handle AS note, n.gramps_id, n.type, n.text,
       coalesce(nv.public, false) AS public
FROM note_ref nr JOIN note n ON n.handle = nr.note LEFT JOIN note_visibility nv ON nv.note = n.handle
WHERE nr.owner IN (SELECT handle FROM person);

-- Citations of a person and of the person's events, with the source.
CREATE OR REPLACE VIEW ft.v_person_citation AS
WITH refs AS (
  SELECT cr.owner AS person, cr.citation, 0 AS grp, cr.ord, NULL::VARCHAR AS event_label
  FROM citation_ref cr WHERE cr.owner IN (SELECT handle FROM person)
  UNION ALL
  SELECT ve.person, cr.citation, 1, cr.ord, ve.type_label
  FROM v_person_event ve JOIN citation_ref cr ON cr.owner = ve.event)
SELECT r.person, c.handle AS citation, c.gramps_id, min(r.grp) AS grp, min(r.ord) AS ord,
       coalesce(nullif(s.title, ''), '(untitled source)') AS source_title, s.gramps_id AS source_gramps_id,
       c.page, c.confidence, any_value(d.date_text) AS date_text,
       string_agg(DISTINCT lower(r.event_label), ', ') AS events
FROM refs r JOIN citation c ON c.handle = r.citation JOIN source s ON s.handle = c.source
LEFT JOIN v_date d ON d.handle = c.handle
GROUP BY r.person, c.handle, c.gramps_id, s.title, s.gramps_id, c.page, c.confidence;

-- Relatives of every person: parents, partners, siblings, children (gramps IDs).
CREATE OR REPLACE VIEW ft.v_relative AS
WITH parents AS (
  SELECT v.child, v.parent, v.rel, v.ord, cl.evidence, cl.note
  FROM v_parent v LEFT JOIN claim cl ON cl.kind = 'parent' AND cl.owner = v.family AND cl.target = v.child),
rel AS (
  SELECT child AS person, parent AS other, 'parent' AS relation, 0 AS grp, rel, ord, evidence, note AS evidence_note
  FROM parents
  UNION ALL
  SELECT v.person, v.partner, 'partner', 1, v.rel_type, v.ord, cl.evidence, cl.note
  FROM v_partner v LEFT JOIN claim cl ON cl.kind = 'partner' AND cl.owner = v.family
  WHERE v.partner IS NOT NULL
  UNION ALL
  SELECT DISTINCT a.child, b.child, 'sibling', 2, NULL, 0, NULL, NULL
  FROM v_parent a JOIN v_parent b ON b.parent = a.parent AND b.child <> a.child
  UNION ALL
  SELECT parent, child, 'child', 3, rel, ord, evidence, note FROM parents)
SELECT me.gramps_id AS person, r.relation, o.gramps_id AS id, o.display_name AS name, o.birth, o.death, o.gender,
       o.photo, o.photo_crop,
       CASE r.rel WHEN 'Adopted' THEN 'adopted' WHEN 'Stepchild' THEN 'step' WHEN 'Foster' THEN 'foster'
                  WHEN 'Married' THEN 'married' WHEN 'Civil Union' THEN 'civil union' END AS note,
       min(r.grp) AS grp, min(r.ord) AS ord, min(o.birth_year) AS birth_year,
       -- How sure the parent link or partnership is.
       max(r.evidence) AS evidence, max(r.evidence_note) AS evidence_note
FROM rel r JOIN v_person me ON me.handle = r.person JOIN v_person o ON o.handle = r.other
GROUP BY ALL;

-- Who the tree opens on when a reader has not said who they are.
CREATE OR REPLACE VIEW ft.v_home AS
SELECT coalesce(
  (SELECT p.gramps_id FROM meta m JOIN person p ON p.gramps_id = m.value WHERE m.key = 'home_person'),
  (SELECT min(gramps_id) FROM person)) AS id;

-- Rows of the tree block: people, parent links and partner pairs by readable ID.
CREATE OR REPLACE VIEW ft.v_tree_person AS
WITH own AS (
  -- The family whose child a person is: the birth family first.
  SELECT family, child, row_number() OVER (PARTITION BY child
           ORDER BY CASE WHEN coalesce(frel, 'Birth') = 'Birth' OR coalesce(mrel, 'Birth') = 'Birth' THEN 0 ELSE 1 END,
                    ord, family) AS n
  FROM child_ref)
SELECT p.gramps_id AS id, p.display_name AS name, p.birth, p.death, p.gender, p.photo, p.photo_crop, p.living,
       coalesce(p.birth_place, p.death_place) AS place, p.surname, p.given, p.birth_year, p.death_year,
       -- An unreadable or doubtful name (question marks in the source data); the People grid lists them last.
       p.display_name LIKE '%?%' AS name_uncertain,
       -- How sure the person's parentage is.
       cl.evidence,
       -- The country of the birth place, for the tree's country colouring.
       w.country AS origin
FROM v_person p LEFT JOIN own ON own.child = p.handle AND own.n = 1
LEFT JOIN claim cl ON cl.kind = 'parent' AND cl.owner = own.family AND cl.target = own.child
LEFT JOIN v_place_wording w ON w.handle = p.birth_place_handle;

CREATE OR REPLACE VIEW ft.v_tree_parent AS
SELECT DISTINCT c.gramps_id AS child, p.gramps_id AS parent,
       CASE v.rel WHEN 'Birth' THEN 'birth' WHEN 'Adopted' THEN 'adopted' WHEN 'Stepchild' THEN 'step'
                  WHEN 'Foster' THEN 'foster' ELSE 'unknown' END AS relation
FROM v_parent v JOIN person c ON c.handle = v.child JOIN person p ON p.handle = v.parent;

CREATE OR REPLACE VIEW ft.v_tree_partner AS
SELECT DISTINCT least(a.gramps_id, b.gramps_id) AS a, greatest(a.gramps_id, b.gramps_id) AS b
FROM v_partner v JOIN person a ON a.handle = v.person JOIN person b ON b.handle = v.partner;

CREATE OR REPLACE VIEW ft.v_family AS
SELECT f.handle, f.gramps_id, coalesce(f.rel_type, 'Unknown') AS rel_type,
       fa.gramps_id AS father_id, fa.display_name AS father, fa.surname AS father_surname, fa.given AS father_given,
       mo.gramps_id AS mother_id, mo.display_name AS mother, mo.surname AS mother_surname, mo.given AS mother_given,
       (SELECT count(*) FROM child_ref c WHERE c.family = f.handle) AS children,
       (SELECT min(ve.date_text) FROM v_person_event ve
        WHERE ve.via_family = f.handle AND ve.type = 'Marriage') AS married
FROM family f LEFT JOIN v_person fa ON fa.handle = f.father LEFT JOIN v_person mo ON mo.handle = f.mother;

-- Who was connected to a place and how: one row per person and event there. kind groups the
-- event types into born, married, died, buried, lived and other; a couple's marriage gives a
-- row for each partner. A baptism or christening counts as the birth only for a person with no
-- birth event, as in v_vital; otherwise it is an other event. DISTINCT: an event linked both to
-- a person and to their family would otherwise list the person twice. The map, the place card
-- and the places list read this view.
CREATE OR REPLACE VIEW ft.v_place_event AS
WITH e AS (
  SELECT ve.*, coalesce(bool_or(ve.type = 'Birth') OVER (PARTITION BY ve.person), false) AS has_birth
  FROM v_person_event ve)
SELECT DISTINCT pl.gramps_id AS place, p.gramps_id AS person, p.display_name AS name, p.birth_year, p.death_year,
       p.has_death, p.photo, e.gramps_id AS event, e.type, e.type_label, e.year, e.date_text, e.sort_key,
       CASE WHEN e.type = 'Birth' THEN 'born'
            WHEN e.type IN ('Baptism', 'Christening') THEN CASE WHEN e.has_birth THEN 'other' ELSE 'born' END
            WHEN e.type = 'Marriage' THEN 'married' WHEN e.type = 'Death' THEN 'died'
            WHEN e.type IN ('Burial', 'Cremation') THEN 'buried' WHEN e.type = 'Residence' THEN 'lived'
            ELSE 'other' END AS kind
FROM e JOIN v_place pl ON pl.handle = e.place JOIN v_person p ON p.handle = e.person;

-- Places with how many events happened there, for the map and the places table.
CREATE OR REPLACE VIEW ft.v_place_use AS
SELECT pl.handle, pl.gramps_id, pl.label, pl.type, pl.lat, pl.lon,
       count(DISTINCT e.handle) AS events,
       count(DISTINCT ve.person) AS people
FROM v_place pl LEFT JOIN event e ON e.place = pl.handle
LEFT JOIN v_person_event ve ON ve.event = e.handle
GROUP BY ALL;

-- Recurring days: births, marriages and deaths with an exact day and month. Rows fit the
-- calendar block: one row per event (id), the original date repeats yearly. An event of
-- several people (twins sharing one birth record) names them all and links the first. A
-- family event names the couple and links the father (or the mother). Reads base tables
-- and v_privacy only: the person views parse every date and cost too much memory here.
CREATE OR REPLACE VIEW ft.v_anniversary AS
WITH ev AS (
  SELECT e.handle, e.gramps_id, lower(e.type) AS category, e.place,
         TRY_CAST(lpad(split_part(e.date_val, '-', 1), 4, '0') || '-' || split_part(e.date_val, '-', 2) || '-'
                  || split_part(e.date_val, '-', 3) AS DATE) AS date
  FROM event e
  WHERE e.type IN ('Birth', 'Marriage', 'Death') AND e.date_kind = 'val'
    AND regexp_full_match(coalesce(e.date_val, ''), '0*[1-9][0-9]{0,3}-[0-9]{2}-[0-9]{2}')),
nm AS (
  SELECT n.person,
         arg_min(coalesce(nullif(concat_ws(' ', nullif(n.title, ''), nullif(n.first, ''), nullif(n.surname, ''),
                                           nullif(n.suffix, '')), ''), '${q:person_unknown}'), n.ord) AS name
  FROM person_name n GROUP BY n.person),
lv AS MATERIALIZED (SELECT person, living FROM v_privacy),
own AS (
  SELECT ev.gramps_id AS id, any_value(ev.date) AS date, any_value(ev.category) AS category,
         any_value(ev.place) AS place,
         string_agg(coalesce(nm.name, '${q:person_unknown}'), ' & ' ORDER BY p.gramps_id) AS title,
         min(p.gramps_id) AS person, bool_or(pv.living) AS living
  FROM ev JOIN event_ref er ON er.event = ev.handle AND coalesce(er.role, 'Primary') = 'Primary'
  JOIN person p ON p.handle = er.owner LEFT JOIN nm ON nm.person = p.handle
  LEFT JOIN lv pv ON pv.person = p.handle
  GROUP BY ev.gramps_id),
fam AS (
  SELECT ev.gramps_id AS id, any_value(ev.date) AS date, any_value(ev.category) AS category,
         any_value(ev.place) AS place,
         any_value(coalesce(fn.name, '?') || ' & ' || coalesce(mn.name, '?')) AS title,
         any_value(coalesce(fp.gramps_id, mp.gramps_id)) AS person,
         any_value(coalesce(fv.living, false) OR coalesce(mv.living, false)) AS living
  FROM ev JOIN event_ref er ON er.event = ev.handle JOIN family f ON f.handle = er.owner
  LEFT JOIN person fp ON fp.handle = f.father LEFT JOIN nm fn ON fn.person = f.father
  LEFT JOIN lv fv ON fv.person = f.father
  LEFT JOIN person mp ON mp.handle = f.mother LEFT JOIN nm mn ON mn.person = f.mother
  LEFT JOIN lv mv ON mv.person = f.mother
  WHERE coalesce(fp.gramps_id, mp.gramps_id) IS NOT NULL
  GROUP BY ev.gramps_id)
SELECT x.id, x.date, x.title, x.category, pl.label AS detail, x.person, x.living
FROM (SELECT * FROM own WHERE id NOT IN (SELECT id FROM fam) UNION ALL SELECT * FROM fam) x
LEFT JOIN v_place pl ON pl.handle = x.place
WHERE x.date IS NOT NULL;

-- Direct links between people by readable ID, from base tables only: relation is what other
-- is to person (parent, child, partner, sibling). The calendar's circle filter and the
-- profile's relationship path read it.
CREATE OR REPLACE VIEW ft.v_kin AS
WITH pc AS (
  SELECT c.child, f.father AS parent FROM child_ref c JOIN family f ON f.handle = c.family WHERE f.father IS NOT NULL
  UNION ALL
  SELECT c.child, f.mother FROM child_ref c JOIN family f ON f.handle = c.family WHERE f.mother IS NOT NULL),
pairs AS (
  SELECT child AS a, parent AS b, 'parent' AS relation FROM pc
  UNION ALL SELECT parent, child, 'child' FROM pc
  UNION ALL SELECT father, mother, 'partner' FROM family WHERE father IS NOT NULL AND mother IS NOT NULL
  UNION ALL SELECT mother, father, 'partner' FROM family WHERE father IS NOT NULL AND mother IS NOT NULL
  UNION ALL SELECT x.child, y.child, 'sibling' FROM pc x JOIN pc y ON y.parent = x.parent AND y.child <> x.child)
SELECT DISTINCT pa.gramps_id AS person, pb.gramps_id AS other, pairs.relation
FROM pairs JOIN person pa ON pa.handle = pairs.a JOIN person pb ON pb.handle = pairs.b;

-- What changed and to whom: one row per record and the person it belongs to, with the record's
-- change time (Unix seconds; every app action and import sets it). Events, notes and sources
-- of a family belong to both partners; notes and sources of an event to the event's people.
-- A record of nobody (an unlinked source, a place) has person NULL. Negative times are the
-- marks of a running action and are left out. Reads base tables only, so it stays cheap.
CREATE OR REPLACE VIEW ft.v_change AS
WITH owner AS (
  SELECT handle AS owner, handle AS person FROM person
  UNION ALL
  SELECT er.event, er.owner FROM event_ref er WHERE er.owner IN (SELECT handle FROM person)
  UNION ALL
  SELECT family, person FROM parent_in
  UNION ALL
  SELECT er.event, pi.person FROM event_ref er JOIN parent_in pi ON pi.family = er.owner),
shown_event AS (
  SELECT e.* FROM event e LEFT JOIN event_type_label l ON l.type = e.type WHERE l.technical IS NOT TRUE),
ch AS (
  SELECT p.change AS changed, 'person' AS kind, p.handle AS person, p.gramps_id AS record, NULL::VARCHAR AS title FROM person p
  UNION ALL
  SELECT e.change, 'event', o.person, e.gramps_id, coalesce(l.label, e.type)
  FROM shown_event e JOIN owner o ON o.owner = e.handle LEFT JOIN v_event_type_label l ON l.type = e.type
  UNION ALL
  SELECT m.change, CASE WHEN m.gramps_id LIKE 'D%' THEN 'document' ELSE 'photo' END, r.owner, m.gramps_id,
         nullif(trim(m.description), '')
  FROM media m JOIN obj_ref r ON r.media = m.handle
  UNION ALL
  SELECT n.change, 'note', o.person, n.gramps_id, left(trim(n.text), 120)
  FROM note n JOIN note_ref nr ON nr.note = n.handle LEFT JOIN owner o ON o.owner = nr.owner
  UNION ALL
  SELECT c.change, 'source', o.person, c.gramps_id, coalesce(nullif(s.title, ''), nullif(c.page, ''))
  FROM citation c JOIN source s ON s.handle = c.source JOIN citation_ref cr ON cr.citation = c.handle
  LEFT JOIN owner o ON o.owner = cr.owner
  UNION ALL
  SELECT s.change, 'source', NULL, s.gramps_id, nullif(s.title, '') FROM source s
  UNION ALL
  SELECT f.change, 'family', pi.person, f.gramps_id, NULL FROM family f JOIN parent_in pi ON pi.family = f.handle
  UNION ALL
  SELECT pl.change, 'place', NULL, pl.gramps_id, pl.name FROM place pl
  UNION ALL
  -- A transcribed register record is source material of the people its citation belongs to.
  SELECT t.change, 'source', o.person, t.gramps_id, coalesce(nullif(s.title, ''), nullif(c.page, ''))
  FROM transcription t JOIN citation c ON c.handle = t.citation JOIN source s ON s.handle = c.source
  LEFT JOIN citation_ref cr ON cr.citation = c.handle LEFT JOIN owner o ON o.owner = cr.owner
  UNION ALL
  SELECT y.change, 'story', sp.person, y.gramps_id, y.title
  FROM story y LEFT JOIN story_person sp ON sp.story = y.handle
  UNION ALL
  SELECT fl.change, 'story', fl.person, p.gramps_id, coalesce(nullif(fl.title, ''), left(trim(fl.summary), 120))
  FROM family_line fl JOIN person p ON p.handle = fl.person
  UNION ALL
  SELECT q.change, 'research', q.person, q.gramps_id, left(trim(q.question), 120) FROM research_question q
  UNION ALL
  SELECT g.change, 'research', coalesce(g.person, q.person), g.gramps_id, left(trim(coalesce(g.finding, g.query)), 120)
  FROM research_log g LEFT JOIN research_question q ON q.handle = g.question)
SELECT DISTINCT r.changed, r.kind, p.gramps_id AS person, r.record, r.title
FROM ch r LEFT JOIN person p ON p.handle = r.person
WHERE r.changed > 0;

-- Gaps worth a look, one row per finding; the data quality page lists them. v_person is
-- computed once: every check reads the same materialized person list, because a view body is
-- expanded at each use and v_person alone joins a dozen tables.
CREATE OR REPLACE VIEW ft.v_data_quality AS
WITH pp AS MATERIALIZED (
  SELECT handle, gramps_id, display_name, birth_year, death_year, gender, given FROM v_person),
-- Every event with its year and month, read from the base table (v_date builds texts too).
ev AS MATERIALIZED (
  SELECT e.handle, e.type, e.place,
         TRY_CAST(split_part(CASE e.date_kind WHEN 'val' THEN e.date_val ELSE e.date_start END, '-', 1) AS INTEGER) AS y,
         -- A month counts only from an exact date (not about, before, estimated ...).
         CASE WHEN e.date_kind = 'val' AND e.date_type IS NULL AND e.date_quality IS NULL
           THEN TRY_CAST(nullif(split_part(e.date_val, '-', 2), '') AS INTEGER) END AS m
  FROM event e LEFT JOIN event_type_label l ON l.type = e.type WHERE l.technical IS NOT TRUE),
-- The month of each person's birth and death, by the priority v_vital uses.
months AS MATERIALIZED (
  SELECT er.owner AS person,
         arg_min(struct_pack(y := ev.y, m := ev.m), (CASE ev.type WHEN 'Birth' THEN 1 WHEN 'Baptism' THEN 2 ELSE 3 END, er.ord))
           FILTER (WHERE ev.type IN ('Birth', 'Baptism', 'Christening') AND ev.y IS NOT NULL) AS birth,
         arg_min(struct_pack(y := ev.y, m := ev.m), (CASE ev.type WHEN 'Death' THEN 1 WHEN 'Burial' THEN 2 ELSE 3 END, er.ord))
           FILTER (WHERE ev.type IN ('Death', 'Burial', 'Cremation') AND ev.y IS NOT NULL) AS death
  FROM event_ref er JOIN ev ON ev.handle = er.event
  WHERE coalesce(er.role, 'Primary') = 'Primary' GROUP BY er.owner),
-- First given names by sex, learned from this tree.
names AS (
  SELECT handle, gramps_id, display_name, gender, regexp_extract(given, '^[^ ]+') AS first
  FROM pp WHERE gender IN ('M', 'F') AND given IS NOT NULL),
name_sex AS (
  SELECT first, count(*) AS total, count(*) FILTER (WHERE gender = 'F') AS female FROM names GROUP BY first),
cited AS (
  SELECT DISTINCT r.person
  FROM (SELECT cr.owner AS person, cr.citation FROM citation_ref cr WHERE cr.owner IN (SELECT handle FROM person)
        UNION ALL
        SELECT ve.person, cr.citation FROM v_person_event ve JOIN citation_ref cr ON cr.owner = ve.event) r
  JOIN citation c ON c.handle = r.citation JOIN source s ON s.handle = c.source),
pairs AS (
  SELECT c.gramps_id AS id, c.display_name AS name, pa.display_name AS parent_name,
         c.birth_year AS child_birth, pa.birth_year AS parent_birth, pa.death_year AS parent_death, vp.role,
         cm.birth AS born, pm.death AS died
  FROM v_parent vp JOIN pp c ON c.handle = vp.child JOIN pp pa ON pa.handle = vp.parent
  LEFT JOIN months cm ON cm.person = vp.child LEFT JOIN months pm ON pm.person = vp.parent
  WHERE vp.rel = 'Birth'),
place_years AS (
  SELECT DISTINCT ev.place, ev.type, ev.y FROM ev
  WHERE ev.y IS NOT NULL AND ev.place IN (SELECT place FROM place_period)),
covered AS (
  SELECT y.place, y.type, y.y, pr.name, pr.ord,
         lower(pr.name) IN (lower(coalesce(pl.name, '')), lower(coalesce(pl.title, ''))) AS same_name
  FROM place_years y JOIN place pl ON pl.handle = y.place
  JOIN place_period pr ON pr.place = y.place AND (pr.from_year IS NULL OR y.y >= pr.from_year)
    AND (pr.to_year IS NULL OR y.y <= pr.to_year))
SELECT '${q:quality_no_birth}' AS check_name, gramps_id AS id, display_name AS name, '${q:quality_no_birth_hint}' AS hint
FROM pp WHERE birth_year IS NULL
UNION ALL
SELECT '${q:quality_no_parents}', p.gramps_id, p.display_name, '${q:quality_no_parents_hint}'
FROM pp p WHERE p.handle NOT IN (SELECT person FROM child_of)
UNION ALL
SELECT '${q:quality_no_source}', p.gramps_id, p.display_name, '${q:quality_no_source_hint}'
FROM pp p WHERE p.handle NOT IN (SELECT person FROM cited)
UNION ALL
-- A child is born at most ten months after the father's death and not after the mother's;
-- by the month when both months are known, else by the year.
SELECT '${q:quality_after_parent}', id, name, '${q:quality_check_parent} ' || parent_name || '.'
FROM pairs WHERE CASE
  WHEN born.m IS NOT NULL AND died.m IS NOT NULL
    THEN born.y * 12 + born.m - (died.y * 12 + died.m) > CASE role WHEN 'father' THEN 10 ELSE 0 END
  ELSE child_birth > parent_death + CASE role WHEN 'father' THEN 1 ELSE 0 END END
UNION ALL
SELECT '${q:quality_parent_age}', id, name, '${q:quality_check_parent} ' || parent_name || '.'
FROM pairs WHERE child_birth - parent_birth < CASE role WHEN 'father' THEN 14 ELSE 12 END
  OR child_birth - parent_birth > CASE role WHEN 'father' THEN 80 ELSE 55 END
UNION ALL
SELECT '${q:quality_marriage_age}', p.gramps_id, p.display_name, '${q:quality_marriage_age_hint}'
FROM parent_in pi JOIN event_ref er ON er.owner = pi.family JOIN ev ON ev.handle = er.event
JOIN pp p ON p.handle = pi.person WHERE ev.type = 'Marriage' AND ev.y - p.birth_year < 14
UNION ALL
SELECT '${q:quality_long_life}', gramps_id, display_name, '${q:quality_long_life_hint}'
FROM pp WHERE death_year - birth_year > 110
UNION ALL
SELECT '${q:quality_name_gender}', n.gramps_id, n.display_name, '${q:quality_name_gender_hint}'
FROM names n JOIN name_sex s ON s.first = n.first
WHERE s.total > 3 AND CASE n.gender WHEN 'M' THEN s.female ELSE s.total - s.female END >= 0.8 * (s.total - 1)
UNION ALL
SELECT '${q:quality_place_period}', pl.gramps_id, coalesce(nullif(pl.title, ''), pl.name),
       '${q:quality_place_period_hint} ' || coalesce(l.label, y.type) || ' ' || y.y::VARCHAR
FROM place_years y JOIN place pl ON pl.handle = y.place LEFT JOIN v_event_type_label l ON l.type = y.type
WHERE NOT EXISTS (SELECT 1 FROM covered c WHERE c.place = y.place AND c.type = y.type AND c.y = y.y)
UNION ALL
SELECT '${q:quality_place_name}', pl.gramps_id, coalesce(nullif(pl.title, ''), pl.name),
       coalesce(l.label, y.type) || ' ' || y.y::VARCHAR || ': ${q:quality_place_name_hint} ' || y.name
FROM (SELECT place, type, y, arg_min(name, ord) AS name FROM covered GROUP BY place, type, y
      HAVING NOT bool_or(same_name)) y
JOIN place pl ON pl.handle = y.place LEFT JOIN v_event_type_label l ON l.type = y.type
UNION ALL
SELECT '${q:quality_first_reading}', t.gramps_id, coalesce(nullif(s.title, ''), nullif(c.page, ''), t.gramps_id),
       '${q:quality_first_reading_hint}'
FROM transcription t JOIN citation c ON c.handle = t.citation LEFT JOIN source s ON s.handle = c.source
WHERE t.status = 'first' AND t.change < epoch(current_timestamp) - 30 * 86400
UNION ALL
-- The app's actions delete a record with the last use of its citation; manual SQL may not.
SELECT '${q:quality_unused_record}', t.gramps_id, coalesce(nullif(s.title, ''), nullif(c.page, ''), t.gramps_id),
       '${q:quality_unused_record_hint}'
FROM transcription t JOIN citation c ON c.handle = t.citation LEFT JOIN source s ON s.handle = c.source
WHERE t.citation NOT IN (SELECT citation FROM citation_ref)
UNION ALL
SELECT '${q:quality_before_birth}', gramps_id, display_name, '${q:quality_before_birth_hint}'
FROM pp WHERE death_year < birth_year
UNION ALL
SELECT '${q:quality_no_coordinates}', pl.gramps_id, pl.label, '${q:quality_no_coordinates_hint}'
FROM (SELECT DISTINCT handle, gramps_id, label, lat, lon FROM v_place) pl
WHERE pl.lat IS NULL AND pl.handle IN (SELECT place FROM event WHERE place IS NOT NULL);
