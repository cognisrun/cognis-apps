-- Car service book schema v1. Types and NOT NULL only: identity, enums, ownership and
-- the odometer rule live in the cognis_guard view (schema/guard.sql). Table names are
-- unqualified: the package creates a new book with data_sql save_as.
CREATE TABLE meta (
  key VARCHAR NOT NULL,           -- schema_version, guard_digest, views_digest
  value VARCHAR
);

CREATE TABLE settings (
  key VARCHAR NOT NULL,           -- currency, distance_unit, inspection_name, check_agent, thresholds
  value VARCHAR
);

CREATE TABLE categories (
  name VARCHAR NOT NULL,          -- the label people see; their own data, not code
  sort INTEGER NOT NULL
);

CREATE TABLE cars (
  id VARCHAR NOT NULL,            -- short key made from the name, such as 'family-wagon'
  name VARCHAR NOT NULL,
  details VARCHAR,                -- engine, trim, drive
  color VARCHAR,
  plate VARCHAR,
  vin VARCHAR,
  first_registration DATE,
  owner VARCHAR,
  driver VARCHAR,
  status VARCHAR NOT NULL,        -- active | archived
  inspection_due DATE,            -- last day of the month on the sticker, or the exact day
  oil_interval_km INTEGER,        -- engine oil change every N distance units ...
  oil_interval_months INTEGER,    -- ... or every N months, whichever comes first
  notes VARCHAR,                  -- servicing principles for this car
  image VARCHAR,                  -- art_ ID of the picture uploaded through an action
  created_at TIMESTAMPTZ NOT NULL,
  created_by VARCHAR NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL,
  updated_by VARCHAR NOT NULL
);

CREATE TABLE events (             -- service records
  id VARCHAR NOT NULL,
  car VARCHAR NOT NULL,
  date DATE NOT NULL,
  date_precision VARCHAR NOT NULL,-- day | month (a month is stored as its 1st)
  km INTEGER,                     -- odometer at the service, when known
  title VARCHAR NOT NULL,
  category VARCHAR NOT NULL,
  place VARCHAR,
  cost DECIMAL(12, 2) NOT NULL,   -- 0 is allowed
  cost_note VARCHAR,              -- for example 'estimate'
  tags VARCHAR[] NOT NULL,        -- 'oil' marks an engine oil change and drives the oil due date
  note VARCHAR,
  source VARCHAR,
  created_at TIMESTAMPTZ NOT NULL,
  created_by VARCHAR NOT NULL
);

CREATE TABLE odometer (           -- append-only readings
  car VARCHAR NOT NULL,
  date DATE NOT NULL,
  km INTEGER NOT NULL,
  approx BOOLEAN NOT NULL,        -- a rough estimate
  source VARCHAR,                 -- who or what read it: a protocol number, 'dashboard', ...
  created_at TIMESTAMPTZ NOT NULL,
  created_by VARCHAR NOT NULL
);

CREATE TABLE issues (             -- open questions for the owner
  id VARCHAR NOT NULL,
  car VARCHAR,
  title VARCHAR NOT NULL,
  detail VARCHAR,
  status VARCHAR NOT NULL,        -- open | resolved
  created_at TIMESTAMPTZ NOT NULL,
  created_by VARCHAR NOT NULL,
  resolved_at TIMESTAMPTZ,
  resolved_by VARCHAR,
  resolution VARCHAR,
  severity VARCHAR DEFAULT 'info'
);

CREATE TABLE vehicle_details (
  car VARCHAR NOT NULL, field VARCHAR NOT NULL, value VARCHAR NOT NULL
);

CREATE TABLE tyres (
  car VARCHAR NOT NULL, season VARCHAR NOT NULL, spec VARCHAR NOT NULL,
  dot VARCHAR, mounted DATE, fit_km INTEGER, note VARCHAR
);

INSERT INTO meta VALUES ('schema_version', '1');

INSERT INTO settings VALUES
  ('oil_warn_days', '30'),
  ('oil_warn_distance', '1500'),
  ('inspection_warn_days', '60');

INSERT INTO categories VALUES
  ('Regular service', 1),
  ('Wear parts', 2),
  ('Tires and wheels', 3),
  ('Repairs', 4),
  ('Body and paint', 5),
  ('Upgrades and accessories', 6),
  ('Inspection and emissions', 7),
  ('Insurance and fees', 8),
  ('Other', 9);
