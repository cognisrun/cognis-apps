-- Family tree schema 3, created with schema 2 (v2.sql) in a new ledger: register
-- transcriptions, evidence, privacy, family lines, stories, research and place periods.
-- schema/upgrade.sql adds the same tables to a schema 2 ledger; the two must match. No
-- column is added to a schema 2 table: agents and other tools insert into those by
-- position, so what a person, note or link needs on top lives in a side table (claim,
-- person_privacy, note_visibility). Types and NOT NULL only; references and enums are
-- v_integrity's.
--
-- Readable IDs: T0001 transcription, Y0001 story or fact, Q0001 research question,
-- L0001 research log entry.

-- A register record read from a source image, attached to a citation. status is the
-- confidence of the reading: 'first', 'second' or 'agreed' (two different readers).
-- media is the crop image of the record. hidden keeps it from family readers: set when a change
-- removes the living person it concerned, cleared only on purpose.
CREATE TABLE transcription (handle VARCHAR NOT NULL, gramps_id VARCHAR NOT NULL,
  change BIGINT NOT NULL, citation VARCHAR NOT NULL, text VARCHAR NOT NULL, language VARCHAR,
  translation VARCHAR, translation_lang VARCHAR, volume VARCHAR, image_no VARCHAR, folio VARCHAR,
  url VARCHAR, status VARCHAR NOT NULL, reader1 VARCHAR, reader2 VARCHAR, media VARCHAR, remarks VARCHAR,
  hidden BOOLEAN NOT NULL DEFAULT false);
-- Highlight rectangles on the crop image, in fractions 0..1 of its width and height.
CREATE TABLE transcription_region (transcription VARCHAR NOT NULL, ord INTEGER NOT NULL,
  x DOUBLE NOT NULL, y DOUBLE NOT NULL, w DOUBLE NOT NULL, h DOUBLE NOT NULL);
-- How sure an identification is. kind 'event': owner is the person or family of an
-- event_ref, target its event. 'parent': owner is the family, target the child (a
-- child_ref). 'partner': owner is the family, target NULL. No row: not assessed.
-- evidence: documented, probable (note states why), family, other_tree, unknown.
CREATE TABLE claim (kind VARCHAR NOT NULL, owner VARCHAR NOT NULL, target VARCHAR,
  evidence VARCHAR NOT NULL, note VARCHAR);
-- An explicit living flag; without a row v_privacy derives it.
CREATE TABLE person_privacy (person VARCHAR NOT NULL, living BOOLEAN NOT NULL);
-- A note is internal unless a row here makes it public.
CREATE TABLE note_visibility (note VARCHAR NOT NULL, public BOOLEAN NOT NULL);
-- The text of a family line, keyed by its root: a great-grandparent of the home person.
CREATE TABLE family_line (person VARCHAR NOT NULL, title VARCHAR, summary VARCHAR,
  change BIGINT NOT NULL);
-- kind 'story' or 'fact'; text is Markdown.
CREATE TABLE story (handle VARCHAR NOT NULL, gramps_id VARCHAR NOT NULL,
  change BIGINT NOT NULL, kind VARCHAR NOT NULL, title VARCHAR NOT NULL, text VARCHAR NOT NULL,
  ord INTEGER, featured BOOLEAN NOT NULL DEFAULT false, public BOOLEAN NOT NULL DEFAULT true);
CREATE TABLE story_person (story VARCHAR NOT NULL, ord INTEGER NOT NULL,
  person VARCHAR NOT NULL);
-- Open questions and hypotheses. line is free text; '0' to '7' names a family line.
CREATE TABLE research_question (handle VARCHAR NOT NULL, gramps_id VARCHAR NOT NULL,
  change BIGINT NOT NULL, kind VARCHAR NOT NULL, line VARCHAR, priority INTEGER, person VARCHAR,
  question VARCHAR NOT NULL, known VARCHAR, plan VARCHAR, status VARCHAR NOT NULL, answer VARCHAR,
  public BOOLEAN NOT NULL DEFAULT true, updated_at TIMESTAMP);
-- The research diary. The coverage columns record what was searched, also without a find.
CREATE TABLE research_log (handle VARCHAR NOT NULL, gramps_id VARCHAR NOT NULL,
  change BIGINT NOT NULL, ts TIMESTAMP NOT NULL, question VARCHAR, person VARCHAR, repository VARCHAR,
  resource VARCHAR, query VARCHAR, result VARCHAR, finding VARCHAR, reliability VARCHAR,
  image_from VARCHAR, image_to VARCHAR, first_entry VARCHAR, last_entry VARCHAR, date_from VARCHAR,
  date_to VARCHAR, index_letters VARCHAR, public BOOLEAN NOT NULL DEFAULT true);
-- What a place was called and which parish it belonged to, by years. A place with rows
-- here exists only within them.
CREATE TABLE place_period (place VARCHAR NOT NULL, ord INTEGER NOT NULL,
  from_year INTEGER, to_year INTEGER, name VARCHAR NOT NULL, parish VARCHAR, parish_place VARCHAR,
  archive VARCHAR, note VARCHAR);
-- What the agent knows about a place's wording (added in app 1.0.23): name_in is the place
-- with its preposition in the tree's language ("ve Slaném", "in Slaný"), country the country
-- it lies in today. Profiles tell a life with name_in; the tree shows the country of birth.
CREATE TABLE place_detail (place VARCHAR NOT NULL, name_in VARCHAR, country VARCHAR);
