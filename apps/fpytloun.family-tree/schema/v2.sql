-- Family tree schema 2: the Gramps data model in DuckDB. Types and NOT NULL only;
-- identity, references and symmetry live in v_integrity (schema/guard.sql), which
-- the cognis_guard view enforces on every data_sql write. No PRIMARY KEY or UNIQUE
-- constraints: DuckDB cannot update indexed key columns in place, and actions
-- renumber reference positions (ord).
--
-- Handles are internal keys ('_' + letters/digits); gramps_id is the readable ID
-- people see and type: I0001 person, F0001 family, E0001 event, P0001 place,
-- S0001 source, C0001 citation, N0001 note, O0001 photo, D0001 document.
-- Dates use six columns, as Gramps does:
--   date_kind  NULL (no date) | 'val' | 'range' (between) | 'span' (from..to) | 'str' (free text)
--   date_val   'YYYY', 'YYYY-MM' or 'YYYY-MM-DD' for val; the text itself for str
--   date_start, date_stop  date values of a range or span
--   date_type  NULL | 'about' | 'before' | 'after' (val only)
--   date_quality  NULL | 'estimated' | 'calculated' (val only)
CREATE TABLE meta (key VARCHAR NOT NULL, value VARCHAR NOT NULL);
CREATE TABLE person (handle VARCHAR NOT NULL, gramps_id VARCHAR NOT NULL, change BIGINT NOT NULL,
  gender VARCHAR NOT NULL);                        -- M, F, U (unknown), X (other)
-- The name with the lowest ord is the primary (birth) name; later names are aliases.
CREATE TABLE person_name (person VARCHAR NOT NULL, ord INTEGER NOT NULL, type VARCHAR, alt VARCHAR,
  first VARCHAR, surname VARCHAR, suffix VARCHAR, title VARCHAR);
CREATE TABLE event (handle VARCHAR NOT NULL, gramps_id VARCHAR NOT NULL, change BIGINT NOT NULL,
  type VARCHAR, description VARCHAR, place VARCHAR,
  date_kind VARCHAR, date_val VARCHAR, date_start VARCHAR, date_stop VARCHAR,
  date_type VARCHAR, date_quality VARCHAR);
-- owner is a person or family handle; role Primary (person) or Family.
CREATE TABLE event_ref (owner VARCHAR NOT NULL, ord INTEGER NOT NULL, event VARCHAR NOT NULL, role VARCHAR);
CREATE TABLE event_ref_attribute (owner VARCHAR NOT NULL, ref_ord INTEGER NOT NULL, ord INTEGER NOT NULL,
  type VARCHAR, value VARCHAR);
CREATE TABLE attribute (owner VARCHAR NOT NULL, ord INTEGER NOT NULL, type VARCHAR, value VARCHAR);
CREATE TABLE note (handle VARCHAR NOT NULL, gramps_id VARCHAR NOT NULL, change BIGINT NOT NULL,
  type VARCHAR, text VARCHAR NOT NULL);
CREATE TABLE note_ref (owner VARCHAR NOT NULL, ord INTEGER NOT NULL, note VARCHAR NOT NULL);
CREATE TABLE source (handle VARCHAR NOT NULL, gramps_id VARCHAR NOT NULL, change BIGINT NOT NULL,
  title VARCHAR, author VARCHAR, pubinfo VARCHAR, abbrev VARCHAR);
-- confidence: '0' very low .. '4' very high (Gramps); GEDCOM QUAY 0..3 maps to 1..4.
CREATE TABLE citation (handle VARCHAR NOT NULL, gramps_id VARCHAR NOT NULL, change BIGINT NOT NULL,
  page VARCHAR, confidence VARCHAR, source VARCHAR NOT NULL,
  date_kind VARCHAR, date_val VARCHAR, date_start VARCHAR, date_stop VARCHAR,
  date_type VARCHAR, date_quality VARCHAR);
CREATE TABLE citation_ref (owner VARCHAR NOT NULL, ord INTEGER NOT NULL, citation VARCHAR NOT NULL);
CREATE TABLE place (handle VARCHAR NOT NULL, gramps_id VARCHAR NOT NULL, change BIGINT NOT NULL,
  type VARCHAR, title VARCHAR, name VARCHAR NOT NULL);
-- Decimal degrees as text, as Gramps stores them.
CREATE TABLE place_coord (place VARCHAR NOT NULL, lat VARCHAR NOT NULL, long VARCHAR NOT NULL);
-- Photos (gramps_id O...) and documents (gramps_id D...); artifact_id is the Cognis file.
CREATE TABLE media (handle VARCHAR NOT NULL, gramps_id VARCHAR NOT NULL, change BIGINT NOT NULL,
  src VARCHAR NOT NULL, mime VARCHAR, checksum VARCHAR, description VARCHAR,
  artifact_id VARCHAR, filename VARCHAR NOT NULL);
-- A person's photos and documents; the lowest ord photo is the profile photo.
CREATE TABLE obj_ref (owner VARCHAR NOT NULL, ord INTEGER NOT NULL, media VARCHAR NOT NULL);
-- The shown square of a person's photo, in whole percent.
CREATE TABLE obj_ref_region (owner VARCHAR NOT NULL, ord INTEGER NOT NULL, x1 INTEGER NOT NULL,
  y1 INTEGER NOT NULL, x2 INTEGER NOT NULL, y2 INTEGER NOT NULL);
-- rel_type: Married, Unmarried, Civil Union, Unknown.
CREATE TABLE family (handle VARCHAR NOT NULL, gramps_id VARCHAR NOT NULL, change BIGINT NOT NULL,
  rel_type VARCHAR, father VARCHAR, mother VARCHAR);
-- frel/mrel: NULL (birth), Adopted, Stepchild, Foster, Unknown.
CREATE TABLE child_ref (family VARCHAR NOT NULL, ord INTEGER NOT NULL, child VARCHAR NOT NULL,
  mrel VARCHAR, frel VARCHAR);
-- Back references Gramps keeps beside family and child_ref; v_integrity checks the symmetry.
CREATE TABLE child_of (person VARCHAR NOT NULL, ord INTEGER NOT NULL, family VARCHAR NOT NULL);
CREATE TABLE parent_in (person VARCHAR NOT NULL, ord INTEGER NOT NULL, family VARCHAR NOT NULL);
-- Who a signed-in reader is in the tree ("This is me"); emails lower case.
CREATE TABLE reader (email VARCHAR NOT NULL, person VARCHAR NOT NULL);
-- Text inputs of the running edit, parsed by views such as v_date_input. Every batch
-- that fills it empties it again; v_integrity refuses a commit that leaves rows.
CREATE TABLE action_input (name VARCHAR NOT NULL, value VARCHAR);
CREATE TABLE event_type_label (type VARCHAR NOT NULL, label VARCHAR NOT NULL, family BOOLEAN NOT NULL,
  gedcom VARCHAR, technical BOOLEAN DEFAULT false);
INSERT INTO event_type_label (type, label, family, gedcom) VALUES
  ('Birth', 'Birth', false, 'BIRT'), ('Baptism', 'Baptism', false, 'BAPM'),
  ('Christening', 'Christening', false, 'CHR'), ('Death', 'Death', false, 'DEAT'),
  ('Burial', 'Burial', false, 'BURI'), ('Cremation', 'Cremation', false, 'CREM'),
  ('Residence', 'Residence', false, 'RESI'), ('Occupation', 'Occupation', false, 'OCCU'),
  ('Education', 'Education', false, 'EDUC'), ('Graduation', 'Graduation', false, 'GRAD'),
  ('Religion', 'Religion', false, 'RELI'), ('Military Service', 'Military service', false, NULL),
  ('Emigration', 'Emigration', false, 'EMIG'), ('Immigration', 'Immigration', false, 'IMMI'),
  ('Naturalization', 'Naturalization', false, 'NATU'), ('Census', 'Census', false, 'CENS'),
  ('Adopted', 'Adoption', false, 'ADOP'), ('Confirmation', 'Confirmation', false, 'CONF'),
  ('First Communion', 'First communion', false, 'FCOM'), ('Retirement', 'Retirement', false, 'RETI'),
  ('Will', 'Will', false, 'WILL'), ('Probate', 'Probate', false, 'PROB'),
  ('Property', 'Property', false, 'PROP'), ('Unknown', 'Other event', false, 'EVEN'),
  ('Marriage', 'Marriage', true, 'MARR'), ('Divorce', 'Divorce', true, 'DIV'),
  ('Engagement', 'Engagement', true, 'ENGA'), ('Marriage Banns', 'Marriage banns', true, 'MARB');
