-- The family tree as GEDCOM 5.5.1 lines, for backups and for other genealogy programs.
-- One row per line; ORDER BY k gives the file. Records use the readable IDs as xrefs
-- (@I0001@, @F0001@, @S0001@, @N0001@). Photos and documents are not part of the
-- file: they stay Cognis files; only the crop image of a transcribed record gets an
-- OBJE record with its file name.
--
-- What GEDCOM has no tag for uses underscore tags, which other programs skip:
--   transcription  citation DATA.TEXT (verbatim) with _TRID _TRSTAT _READER _LANG _VOL
--                  _FOLIO _IMAGE _URL _REMARKS _REGION x,y,w,h; the translation as a citation
--                  NOTE and the crop as a citation OBJE, both marked _TRID. _CIT keeps a
--                  transcribed citation one record when several people cite it. PAGE is
--                  filled from volume, folio and image when the citation has none (_GEN).
--   evidence       _EVID (+ NOTE reason) under the event or the CHIL link; a partnership's
--                  under a family NOTE. (Gramps reads an unknown tag under a tag without
--                  subordinates, such as SEX or HUSB, as an event of its own.)
--   living         RESN privacy when flagged living; _LIVING Y or N under the primary NAME
--                  for any explicit flag
--   notes          an internal note has RESN privacy, a public one _PUBLIC Y
--   stories, facts NOTE records with _STORY, linked from their people
--   research       NOTE records with _RESEARCH question, hypothesis or log
--   family lines   NOTE records with _FAMILYLINE, linked from the root ancestor
--   place periods  _PLACE records with _PERIOD

-- Stored dates in GEDCOM form: 3 MAY 1890, ABT 1890, BET 1890 AND 1895, (text).
CREATE OR REPLACE VIEW ft.v_gedcom_date AS
WITH d AS (
  SELECT handle, date_kind, date_val, date_start, date_stop, date_type, date_quality FROM event
  UNION ALL
  SELECT handle, date_kind, date_val, date_start, date_stop, date_type, date_quality FROM citation),
parts AS (
  SELECT handle, unnest([1, 2, 3]) AS k, unnest([date_val, date_start, date_stop]) AS v
  FROM d WHERE date_kind IN ('val', 'range', 'span')),
g AS (
  SELECT handle, k, concat_ws(' ',
    nullif(TRY_CAST(split_part(v, '-', 3) AS INTEGER), 0)::VARCHAR,
    ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'][
      TRY_CAST(nullif(split_part(v, '-', 2), '') AS INTEGER)],
    TRY_CAST(split_part(v, '-', 1) AS INTEGER)::VARCHAR) AS t
  FROM parts),
p AS (
  SELECT handle, any_value(t) FILTER (WHERE k = 1) AS t1, any_value(t) FILTER (WHERE k = 2) AS t2,
         any_value(t) FILTER (WHERE k = 3) AS t3
  FROM g GROUP BY handle)
SELECT d.handle,
       CASE d.date_kind
         WHEN 'str' THEN '(' || replace(replace(d.date_val, '(', ''), ')', '') || ')'
         WHEN 'range' THEN 'BET ' || p.t2 || ' AND ' || p.t3
         WHEN 'span' THEN 'FROM ' || p.t2 || ' TO ' || p.t3
         ELSE concat_ws(' ', CASE d.date_quality WHEN 'estimated' THEN 'EST' WHEN 'calculated' THEN 'CAL' END,
                        CASE d.date_type WHEN 'about' THEN 'ABT' WHEN 'before' THEN 'BEF' WHEN 'after' THEN 'AFT' END,
                        p.t1) END AS gedcom
FROM d LEFT JOIN p ON p.handle = d.handle WHERE d.date_kind IS NOT NULL;

CREATE OR REPLACE VIEW ft.v_gedcom AS
WITH
-- Event lines below an owner's level-1 event tag; n orders the owner's events.
ev AS MATERIALIZED (
  SELECT r.owner, r.ord AS n, e.handle, coalesce(l.gedcom, 'EVEN') AS tag,
         CASE WHEN l.gedcom IN ('OCCU', 'RELI', 'EDUC') THEN e.description END AS value,
         CASE WHEN l.gedcom IS NULL OR l.gedcom = 'EVEN' THEN coalesce(nullif(e.description, ''), e.type)
              WHEN l.gedcom NOT IN ('OCCU', 'RELI', 'EDUC') THEN nullif(e.description, '') END AS type_text,
         gd.gedcom AS date, pl.label AS place, pl.lat, pl.lon, cl.evidence, cl.note AS reason
  FROM event_ref r JOIN event e ON e.handle = r.event
  LEFT JOIN event_type_label l ON l.type = e.type
  LEFT JOIN v_gedcom_date gd ON gd.handle = e.handle
  LEFT JOIN v_place pl ON pl.handle = e.place
  LEFT JOIN claim cl ON cl.kind = 'event' AND cl.owner = r.owner AND cl.target = r.event),
-- Each event under each person or family that has it; joined once, read by several parts.
-- (Every hash join keeps memory until the query ends, so shared joins are materialized.)
owners AS (
  SELECT handle, '1' AS grp, gramps_id FROM person
  UNION ALL SELECT handle, '2', gramps_id FROM family),
oe AS MATERIALIZED (
  SELECT o.grp, o.gramps_id, e.* FROM ev e JOIN owners o ON o.handle = e.owner),
-- Where a transcribed citation was read, for a citation without a page.
read_at AS (
  SELECT citation,
         arg_min(concat_ws(', ', 'vol. ' || nullif(volume, ''), 'fol. ' || nullif(folio, ''),
           'img. ' || nullif(image_no, '')), gramps_id) AS page
  FROM transcription GROUP BY citation),
cites AS MATERIALIZED (
  SELECT cr.owner, cr.ord AS n, s.gramps_id AS source, c.handle AS citation, c.gramps_id AS citation_id,
         c.page, c.confidence, gd.gedcom AS date, r.citation IS NOT NULL AS transcribed, r.page AS read_page
  FROM citation_ref cr JOIN citation c ON c.handle = cr.citation JOIN source s ON s.handle = c.source
  LEFT JOIN v_gedcom_date gd ON gd.handle = c.handle LEFT JOIN read_at r ON r.citation = c.handle),
-- Each transcription under each reference to its citation.
ct AS MATERIALIZED (
  SELECT c.owner, c.n, t.handle, t.gramps_id, t.text, t.remarks, t.translation, t.translation_lang, t.status,
         t.reader1, t.reader2, t.language, t.volume, t.folio, t.image_no, t.url, t.hidden, md.gramps_id AS image
  FROM cites c JOIN transcription t ON t.citation = c.citation LEFT JOIN media md ON md.handle = t.media),
-- Long values under a citation: the verbatim text and remarks, and the translation.
cite_texts AS (
  SELECT owner, n, ['3', '1', gramps_id, '0'] AS m, 'TEXT' AS tag, text AS value, 2 AS dl FROM ct
  UNION ALL SELECT owner, n, ['3', '1', gramps_id, '2'], '_REMARKS', remarks, 3 FROM ct
  WHERE nullif(remarks, '') IS NOT NULL
  UNION ALL SELECT owner, n, ['3', '2', gramps_id, '0'], 'NOTE', translation, 1 FROM ct
  WHERE nullif(translation, '') IS NOT NULL),
-- Citation lines of any owner, at level dl below the SOUR line, with a sort key suffix.
cite_lines AS MATERIALIZED (
  SELECT owner, n, ['0'] AS m, 'SOUR @' || source || '@' AS line, 0 AS dl FROM cites
  UNION ALL SELECT owner, n, ['0', '1'], '_CIT ' || citation_id, 1 FROM cites WHERE transcribed
  UNION ALL SELECT owner, n, ['1'], 'PAGE ' || page, 1 FROM cites WHERE nullif(page, '') IS NOT NULL
  UNION ALL SELECT owner, n, ['1', unnest(['0', '1'])], unnest(['PAGE ' || read_page, '_GEN Y']), unnest([1, 2])
  FROM cites WHERE nullif(page, '') IS NULL AND read_page <> ''
  UNION ALL SELECT owner, n, ['2'], 'DATA', 1 FROM cites WHERE date IS NOT NULL OR transcribed
  UNION ALL SELECT owner, n, ['3'], 'DATE ' || date, 2 FROM cites WHERE date IS NOT NULL
  UNION ALL
  SELECT x.owner, x.n, list_concat(x.m, [lpad(l.i::VARCHAR, 6, '0'), lpad(j.j::VARCHAR, 6, '0')]),
         CASE WHEN l.i = 1 AND j.j = 0 THEN x.tag || coalesce(' ' || nullif(substr(l.t, 1, 200), ''), '')
              WHEN j.j = 0 THEN 'CONT' || coalesce(' ' || nullif(substr(l.t, 1, 200), ''), '')
              ELSE 'CONC ' || substr(l.t, j.j * 200 + 1, 200) END,
         x.dl + CASE WHEN l.i = 1 AND j.j = 0 THEN 0 ELSE 1 END
  FROM cite_texts x
  JOIN LATERAL (SELECT generate_subscripts(string_split(x.value, chr(10)), 1) AS i,
                       unnest(string_split(x.value, chr(10))) AS t) l ON true
  JOIN LATERAL (SELECT unnest(range(0, greatest(1, CAST(ceil(length(l.t) / 200) AS BIGINT)))) AS j) j ON true
  UNION ALL
  SELECT owner, n, ['3', '1', gramps_id, '1', unnest(['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'])],
         unnest(['_TRID ' || gramps_id, '_TRSTAT ' || status, '_READER ' || nullif(reader1, ''),
           '_READER ' || nullif(reader2, ''), '_LANG ' || nullif(language, ''), '_VOL ' || nullif(volume, ''),
           '_FOLIO ' || nullif(folio, ''), '_IMAGE ' || nullif(image_no, ''), '_URL ' || nullif(url, ''),
            CASE WHEN hidden THEN '_TRHIDE Y' END]), 3
  FROM ct
  UNION ALL
  SELECT c.owner, c.n, ['3', '1', c.gramps_id, '3', lpad(g.ord::VARCHAR, 6, '0')],
         '_REGION ' || concat_ws(',', g.x::VARCHAR, g.y::VARCHAR, g.w::VARCHAR, g.h::VARCHAR), 3
  FROM ct c JOIN transcription_region g ON g.transcription = c.handle
  UNION ALL
  SELECT owner, n, ['3', '2', gramps_id, unnest(['1', '2'])],
         unnest(['_TRID ' || gramps_id, '_LANG ' || nullif(translation_lang, '')]), 2
  FROM ct WHERE nullif(translation, '') IS NOT NULL
  UNION ALL
  SELECT owner, n, ['3', '3', gramps_id, unnest(['0', '1'])],
         unnest(['OBJE @' || image || '@', '_TRID ' || gramps_id]), unnest([1, 2])
  FROM ct WHERE image IS NOT NULL
  UNION ALL SELECT owner, n, ['4'], 'QUAY ' || CAST(greatest(TRY_CAST(confidence AS INTEGER) - 1, 0) AS VARCHAR), 1
  FROM cites WHERE confidence IS NOT NULL AND confidence <> '2'),
note_lines AS (
  SELECT nr.owner, nr.ord AS n, 'NOTE @' || n.gramps_id || '@' AS line FROM note_ref nr JOIN note n ON n.handle = nr.note),
-- Stories, facts, research and family lines: each becomes a NOTE record.
records AS MATERIALIZED (
  SELECT s.gramps_id AS xref, s.text AS body, ['_STORY ' || s.kind, '_TITL ' || regexp_replace(s.title, '[\r\n]+', ' ', 'g'),
           '_ORD ' || s.ord::VARCHAR, CASE WHEN s.featured THEN '_FEATURED Y' END,
           CASE WHEN NOT s.public THEN 'RESN privacy' END] AS tags
  FROM story s
  UNION ALL
  SELECT q.gramps_id, q.question, ['_RESEARCH ' || q.kind, '_LINE ' || nullif(q.line, ''),
           '_PRIORITY ' || q.priority::VARCHAR, '_STATUS ' || q.status, '_UPDATED ' || q.updated_at::VARCHAR,
           CASE WHEN NOT q.public THEN 'RESN privacy' END]
  FROM research_question q
  UNION ALL
  SELECT g.gramps_id, coalesce(g.finding, ''), ['_RESEARCH log', '_TS ' || g.ts::VARCHAR,
           '_QUESTION @' || q.gramps_id || '@', '_REPO ' || nullif(g.repository, ''),
           '_RESOURCE ' || nullif(g.resource, ''), '_QUERY ' || nullif(regexp_replace(g.query, '[\r\n]+', ' ', 'g'), ''),
           '_RESULT ' || g.result, '_RELIABILITY ' || nullif(g.reliability, ''),
           '_IMAGE_FROM ' || nullif(g.image_from, ''), '_IMAGE_TO ' || nullif(g.image_to, ''),
           '_FIRST_ENTRY ' || nullif(g.first_entry, ''), '_LAST_ENTRY ' || nullif(g.last_entry, ''),
           '_DATE_FROM ' || nullif(g.date_from, ''), '_DATE_TO ' || nullif(g.date_to, ''),
           '_INDEX ' || nullif(g.index_letters, ''), CASE WHEN NOT g.public THEN 'RESN privacy' END]
  FROM research_log g LEFT JOIN research_question q ON q.handle = g.question
  UNION ALL
  SELECT 'FL' || p.gramps_id, coalesce(f.summary, ''),
         ['_FAMILYLINE Y', '_TITL ' || nullif(regexp_replace(f.title, '[\r\n]+', ' ', 'g'), '')]
  FROM family_line f JOIN person p ON p.handle = f.person),
-- The people of each such record, in order.
record_people AS (
  SELECT s.gramps_id AS xref, sp.ord, p.gramps_id AS person
  FROM story_person sp JOIN story s ON s.handle = sp.story JOIN person p ON p.handle = sp.person
  UNION ALL SELECT q.gramps_id, 0, p.gramps_id FROM research_question q JOIN person p ON p.handle = q.person
  UNION ALL SELECT g.gramps_id, 0, p.gramps_id FROM research_log g JOIN person p ON p.handle = g.person
  UNION ALL SELECT 'FL' || p.gramps_id, 0, p.gramps_id FROM family_line f JOIN person p ON p.handle = f.person),
-- The assessed child links and partnerships: where their evidence goes, at level 2.
linked AS MATERIALIZED (
  SELECT ['2', f.gramps_id, '4', lpad(c.ord::VARCHAR, 6, '0'), '3'] AS k, cl.evidence, cl.note
  FROM child_ref c JOIN family f ON f.handle = c.family
  JOIN claim cl ON cl.kind = 'parent' AND cl.owner = c.family AND cl.target = c.child
  UNION ALL
  SELECT ['2', f.gramps_id, '6', '~'], cl.evidence, cl.note
  FROM family f JOIN claim cl ON cl.kind = 'partner' AND cl.owner = f.handle),
-- Long values of records and links: (sort key, level of the first line, tag, value).
long_values AS (
  SELECT ['4', xref, '0'] AS k, 0 AS lvl, '@' || xref || '@ NOTE' AS tag, body AS value FROM records
  UNION ALL SELECT ['4', q.gramps_id, unnest(['1a', '1b', '1c'])], 1,
         unnest(['_KNOWN', '_PLAN', '_ANSWER']), unnest([q.known, q.plan, q.answer]) FROM research_question q
  UNION ALL
  SELECT [grp, gramps_id, '3', lpad(n::VARCHAR, 6, '0'), '9', '1'], 3, 'NOTE', reason
  FROM oe WHERE evidence IS NOT NULL
  UNION ALL SELECT list_append(k, '2'), 3, 'NOTE', note FROM linked),
lines AS (
  SELECT ['0', '', '0'] AS k, '0 HEAD' AS line
  UNION ALL SELECT ['0', '', '1'], '1 SOUR COGNIS'
  UNION ALL SELECT ['0', '', '2'], '2 NAME Cognis Family tree'
  UNION ALL SELECT ['0', '', '3'], '1 GEDC'
  UNION ALL SELECT ['0', '', '4'], '2 VERS 5.5.1'
  UNION ALL SELECT ['0', '', '5'], '2 FORM LINEAGE-LINKED'
  UNION ALL SELECT ['0', '', '6'], '1 CHAR UTF-8'
  -- people
  UNION ALL SELECT ['1', p.gramps_id, '0'], '0 @' || p.gramps_id || '@ INDI' FROM person p
  UNION ALL
  SELECT ['1', p.gramps_id, '1', lpad(n.ord::VARCHAR, 6, '0'), unnest(['0', '1', '2', '3', '4', '5'])],
         unnest([
           '1 NAME ' || concat_ws(' ', nullif(n.first, ''), '/' || coalesce(n.surname, '') || '/', nullif(n.suffix, '')),
           CASE WHEN nullif(n.title, '') IS NOT NULL THEN '2 NPFX ' || n.title END,
           CASE WHEN nullif(n.first, '') IS NOT NULL THEN '2 GIVN ' || n.first END,
           CASE WHEN nullif(n.surname, '') IS NOT NULL THEN '2 SURN ' || n.surname END,
           CASE WHEN nullif(n.suffix, '') IS NOT NULL THEN '2 NSFX ' || n.suffix END,
           CASE n.type WHEN 'Married Name' THEN '2 TYPE married' WHEN 'Also Known As' THEN '2 TYPE aka'
             WHEN 'Birth Name' THEN CASE WHEN n.ord > (SELECT min(o.ord) FROM person_name o WHERE o.person = n.person)
               THEN '2 TYPE birth' END END])
  FROM person p JOIN person_name n ON n.person = p.handle
  UNION ALL SELECT ['1', p.gramps_id, '2'], '1 SEX ' || p.gender FROM person p
  UNION ALL SELECT ['1', p.gramps_id, '2', '1'], '1 RESN privacy'
  FROM person_privacy v JOIN person p ON p.handle = v.person WHERE v.living
  UNION ALL SELECT ['1', p.gramps_id, '1', lpad(n.ord::VARCHAR, 6, '0'), '9'],
         '2 _LIVING ' || CASE WHEN v.living THEN 'Y' ELSE 'N' END
  FROM person_privacy v JOIN person p ON p.handle = v.person
  JOIN (SELECT person, min(ord) AS ord FROM person_name GROUP BY person) n ON n.person = p.handle
  -- evidence of events, child links and partnerships
  UNION ALL
  SELECT [grp, gramps_id, '3', lpad(n::VARCHAR, 6, '0'), '9', '0'], '2 _EVID ' || evidence
  FROM oe WHERE evidence IS NOT NULL
  UNION ALL SELECT list_append(k, '1'), '2 _EVID ' || evidence FROM linked
  UNION ALL SELECT list_append(k, '0'), '1 NOTE Partnership evidence' FROM linked WHERE k[3] = '6'
  -- links from people to their stories, research and family lines
  UNION ALL
  SELECT ['1', person, '8', xref], '1 NOTE @' || xref || '@' FROM record_people
  -- the other lines of those records
  UNION ALL
  SELECT ['4', r.xref, '2', lpad(t.i::VARCHAR, 2, '0')], '1 ' || t.tag
  FROM records r JOIN LATERAL (SELECT generate_subscripts(r.tags, 1) AS i, unnest(r.tags) AS tag) t ON true
  WHERE t.tag IS NOT NULL
  UNION ALL
  SELECT ['4', xref, '3', lpad(ord::VARCHAR, 6, '0'), person], '1 _PERSON @' || person || '@' FROM record_people
  -- long values: one CONT line per text line, long lines continued with CONC
  UNION ALL
  SELECT list_concat(x.k, [lpad(l.i::VARCHAR, 6, '0'), lpad(c.j::VARCHAR, 6, '0')]),
         CASE WHEN l.i = 1 AND c.j = 0 THEN x.lvl::VARCHAR || ' ' || x.tag || coalesce(' ' || nullif(substr(l.t, 1, 200), ''), '')
              WHEN c.j = 0 THEN (x.lvl + 1)::VARCHAR || ' CONT' || coalesce(' ' || nullif(substr(l.t, 1, 200), ''), '')
              ELSE (x.lvl + 1)::VARCHAR || ' CONC ' || substr(l.t, c.j * 200 + 1, 200) END
  FROM long_values x
  JOIN LATERAL (SELECT generate_subscripts(string_split(x.value, chr(10)), 1) AS i,
                       unnest(string_split(x.value, chr(10))) AS t) l ON true
  JOIN LATERAL (SELECT unnest(range(0, greatest(1, CAST(ceil(length(l.t) / 200) AS BIGINT)))) AS j) c ON true
  -- the crop images of transcriptions
  UNION ALL
  SELECT ['5', md.gramps_id, unnest(['0', '1', '2', '3'])],
         unnest(['0 @' || md.gramps_id || '@ OBJE', '1 FILE ' || md.filename,
           '2 FORM ' || coalesce(nullif(lower(regexp_extract(md.filename, '\.([A-Za-z0-9]+)$', 1)), ''), 'jpg'),
           '2 TITL ' || nullif(regexp_replace(md.description, '[\r\n]+', ' ', 'g'), '')])
  FROM media md WHERE md.handle IN (SELECT media FROM transcription)
  -- places with names by period
  UNION ALL
  SELECT ['6', pl.gramps_id, unnest(['0', '1'])], unnest(['0 @' || pl.gramps_id || '@ _PLACE', '1 NAME ' || pl.label])
  FROM v_place pl WHERE pl.handle IN (SELECT place FROM place_period)
  UNION ALL
  SELECT ['6', pl.gramps_id, '2', lpad(pp.ord::VARCHAR, 6, '0'), unnest(['0', '1', '2', '3', '4', '5', '6', '7'])],
         unnest(['1 _PERIOD', '2 _FROM ' || pp.from_year::VARCHAR, '2 _TO ' || pp.to_year::VARCHAR, '2 _NAME ' || pp.name,
           '2 _PARISH ' || nullif(pp.parish, ''), '2 _PARISH_PLACE ' || ch.label,
           '2 _ARCHIVE ' || nullif(pp.archive, ''), '2 NOTE ' || nullif(regexp_replace(pp.note, '[\r\n]+', ' ', 'g'), '')])
  FROM place_period pp JOIN v_place pl ON pl.handle = pp.place LEFT JOIN v_place ch ON ch.handle = pp.parish_place
  -- events of people and families
  UNION ALL
  SELECT [e.grp, e.gramps_id, '3', lpad(e.n::VARCHAR, 6, '0'), unnest(['0', '1', '2', '3', '4', '5', '6'])],
         unnest([
           '1 ' || e.tag || coalesce(' ' || nullif(e.value, ''), CASE WHEN e.date IS NULL AND e.place IS NULL
             AND e.type_text IS NULL THEN ' Y' ELSE '' END),
           CASE WHEN e.type_text IS NOT NULL THEN '2 TYPE ' || e.type_text END,
           CASE WHEN e.date IS NOT NULL THEN '2 DATE ' || e.date END,
           CASE WHEN e.place IS NOT NULL THEN '2 PLAC ' || e.place END,
           CASE WHEN e.lat IS NOT NULL THEN '3 MAP' END,
           CASE WHEN e.lat IS NOT NULL THEN '4 LATI ' || CASE WHEN e.lat < 0 THEN 'S' ELSE 'N' END
             || CAST(round(abs(e.lat), 6) AS VARCHAR) END,
           CASE WHEN e.lat IS NOT NULL THEN '4 LONG ' || CASE WHEN e.lon < 0 THEN 'W' ELSE 'E' END
             || CAST(round(abs(e.lon), 6) AS VARCHAR) END])
  FROM oe e
  UNION ALL
  SELECT list_concat([e.grp, e.gramps_id, '3', lpad(e.n::VARCHAR, 6, '0'), '7', lpad(c.n::VARCHAR, 6, '0')], c.m),
         CAST(2 + c.dl AS VARCHAR) || ' ' || c.line
  FROM oe e JOIN cite_lines c ON c.owner = e.handle
  UNION ALL
  SELECT [e.grp, e.gramps_id, '3', lpad(e.n::VARCHAR, 6, '0'), '8', lpad(nl.n::VARCHAR, 6, '0')], '2 ' || nl.line
  FROM oe e JOIN note_lines nl ON nl.owner = e.handle
  -- family links of people
  UNION ALL
  SELECT ['1', p.gramps_id, '4', lpad(c.ord::VARCHAR, 6, '0'), '0'], '1 FAMC @' || f.gramps_id || '@'
  FROM child_of c JOIN person p ON p.handle = c.person JOIN family f ON f.handle = c.family
  UNION ALL
  SELECT ['1', p.gramps_id, '4', lpad(c.ord::VARCHAR, 6, '0'), '1'],
         '2 PEDI ' || CASE coalesce(CASE WHEN f.father IS NOT NULL THEN r.frel ELSE r.mrel END, 'Birth')
           WHEN 'Birth' THEN 'birth' WHEN 'Adopted' THEN 'adopted' WHEN 'Foster' THEN 'foster' ELSE 'unknown' END
  FROM child_of c JOIN person p ON p.handle = c.person JOIN family f ON f.handle = c.family
  JOIN child_ref r ON r.family = c.family AND r.child = c.person
  WHERE coalesce(CASE WHEN f.father IS NOT NULL THEN r.frel ELSE r.mrel END, 'Birth') <> 'Birth'
  UNION ALL
  SELECT ['1', p.gramps_id, '5', lpad(pi.ord::VARCHAR, 6, '0')], '1 FAMS @' || f.gramps_id || '@'
  FROM parent_in pi JOIN person p ON p.handle = pi.person JOIN family f ON f.handle = pi.family
  -- notes and citations of people and families
  UNION ALL
  SELECT [o.grp, o.gramps_id, '6', lpad(nl.n::VARCHAR, 6, '0')], '1 ' || nl.line
  FROM owners o JOIN note_lines nl ON nl.owner = o.handle
  UNION ALL
  SELECT list_concat([o.grp, o.gramps_id, '7', lpad(c.n::VARCHAR, 6, '0')], c.m), CAST(1 + c.dl AS VARCHAR) || ' ' || c.line
  FROM owners o JOIN cite_lines c ON c.owner = o.handle
  -- families
  UNION ALL SELECT ['2', f.gramps_id, '0'], '0 @' || f.gramps_id || '@ FAM' FROM family f
  UNION ALL SELECT ['2', f.gramps_id, '1'], '1 HUSB @' || p.gramps_id || '@' FROM family f JOIN person p ON p.handle = f.father
  UNION ALL SELECT ['2', f.gramps_id, '2'], '1 WIFE @' || p.gramps_id || '@' FROM family f JOIN person p ON p.handle = f.mother
  UNION ALL
  SELECT ['2', f.gramps_id, '4', lpad(c.ord::VARCHAR, 6, '0'), '0'], '1 CHIL @' || p.gramps_id || '@'
  FROM child_ref c JOIN family f ON f.handle = c.family JOIN person p ON p.handle = c.child
  UNION ALL
  SELECT ['2', f.gramps_id, '4', lpad(c.ord::VARCHAR, 6, '0'), '1'], '2 _FREL ' || c.frel
  FROM child_ref c JOIN family f ON f.handle = c.family WHERE c.frel IS NOT NULL
  UNION ALL
  SELECT ['2', f.gramps_id, '4', lpad(c.ord::VARCHAR, 6, '0'), '2'], '2 _MREL ' || c.mrel
  FROM child_ref c JOIN family f ON f.handle = c.family WHERE c.mrel IS NOT NULL
  UNION ALL
  SELECT ['2', f.gramps_id, '5'], '1 _REL ' || f.rel_type FROM family f WHERE coalesce(f.rel_type, 'Unknown') <> 'Unknown'
  -- sources
  UNION ALL SELECT ['3', s.gramps_id, '0'], '0 @' || s.gramps_id || '@ SOUR' FROM source s
  UNION ALL
  SELECT ['3', s.gramps_id, unnest(['1', '2', '3', '4'])],
         unnest([CASE WHEN nullif(s.title, '') IS NOT NULL THEN '1 TITL ' || s.title END,
                 CASE WHEN nullif(s.author, '') IS NOT NULL THEN '1 AUTH ' || s.author END,
                 CASE WHEN nullif(s.pubinfo, '') IS NOT NULL THEN '1 PUBL ' || s.pubinfo END,
                 CASE WHEN nullif(s.abbrev, '') IS NOT NULL THEN '1 ABBR ' || s.abbrev END])
  FROM source s
  UNION ALL
  SELECT ['3', s.gramps_id, '5', lpad(nl.n::VARCHAR, 6, '0')], '1 ' || nl.line
  FROM source s JOIN note_lines nl ON nl.owner = s.handle
  -- notes: one CONT line per text line, long lines continued with CONC
  UNION ALL
  SELECT ['4', n.gramps_id, '~'], CASE WHEN v.public THEN '1 _PUBLIC Y' ELSE '1 RESN privacy' END
  FROM note n LEFT JOIN note_visibility v ON v.note = n.handle
  UNION ALL
  SELECT ['4', n.gramps_id, lpad(l.i::VARCHAR, 6, '0'), lpad(c.j::VARCHAR, 6, '0')],
         CASE WHEN l.i = 1 AND c.j = 0 THEN '0 @' || n.gramps_id || '@ NOTE' || coalesce(' ' || nullif(substr(l.t, 1, 200), ''), '')
              WHEN c.j = 0 THEN '1 CONT' || coalesce(' ' || nullif(substr(l.t, 1, 200), ''), '')
              ELSE '1 CONC ' || substr(l.t, c.j * 200 + 1, 200) END
  FROM note n
  JOIN LATERAL (SELECT generate_subscripts(string_split(n.text, chr(10)), 1) AS i,
                       unnest(string_split(n.text, chr(10))) AS t) l ON true
  JOIN LATERAL (SELECT unnest(range(0, greatest(1, CAST(ceil(length(l.t) / 200) AS BIGINT)))) AS j) c ON true
  UNION ALL SELECT ['9', '', '0'], '0 TRLR')
SELECT k, line FROM lines WHERE line IS NOT NULL;

-- The whole file, in pieces a query result can carry (the export tool reads them in order).
CREATE OR REPLACE VIEW ft.v_gedcom_text AS
SELECT string_agg(line, chr(10) ORDER BY k) || chr(10) AS gedcom FROM v_gedcom;
