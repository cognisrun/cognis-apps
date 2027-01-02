-- Flight watch data, schema v1. Types and NOT NULL only: allowed values and limits live in
-- the cognis_guard view (schema/guard.sql). Table names are unqualified: the package creates
-- the document with data_sql save_as.
CREATE TABLE meta (
  key VARCHAR NOT NULL,            -- schema_version, guard_digest, views_digest
  value VARCHAR
);

CREATE TABLE settings (
  key VARCHAR NOT NULL,            -- provider_<id> ('true'/'false'), currency, timezone
  value VARCHAR
);

-- One price watch: a search that runs on its own every interval_hours.
CREATE TABLE watches (
  id VARCHAR NOT NULL,             -- short key, lowercase letters, digits and hyphens
  label VARCHAR NOT NULL,          -- what the person calls the trip
  origins VARCHAR[] NOT NULL,      -- IATA codes
  destinations VARCHAR[] NOT NULL,
  depart_date DATE NOT NULL,       -- departure day, or the first day of a window
  depart_to DATE,                  -- last departure day of a window
  return_date DATE,                -- return day or first day of a return window
  return_to DATE,
  nights_from INTEGER,             -- instead of return dates: nights at the destination
  nights_to INTEGER,
  adults INTEGER NOT NULL DEFAULT 1,
  children INTEGER NOT NULL DEFAULT 0,
  infants INTEGER NOT NULL DEFAULT 0,
  cabin_class VARCHAR NOT NULL DEFAULT 'economy',
  cabin_bags INTEGER,              -- totals for the whole party
  checked_bags INTEGER,
  currency VARCHAR NOT NULL,
  max_stops INTEGER,
  exclude_self_transfer BOOLEAN NOT NULL DEFAULT true,
  providers VARCHAR[],             -- NULL: the providers enabled in the app
  max_searches INTEGER NOT NULL DEFAULT 2, -- SerpApi searches one check may spend
  threshold DOUBLE,                -- alert when the cheapest total is at or below this
  interval_hours INTEGER NOT NULL DEFAULT 6,
  status VARCHAR NOT NULL DEFAULT 'active', -- active | paused | ended
  note VARCHAR,
  created_at TIMESTAMPTZ NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL
);

-- One scheduled check of one watch. Append-only.
CREATE TABLE checks (
  id VARCHAR NOT NULL,             -- <watch id>:<searched_at>, so a replayed write adds nothing
  watch VARCHAR NOT NULL,
  checked_at TIMESTAMPTZ NOT NULL,
  status VARCHAR NOT NULL,         -- ok | no_offers | failed | no_provider
  cheapest_price DOUBLE,           -- NULL means no data, never a low price
  cheapest_id VARCHAR,             -- flight numbers and days of the cheapest offer
  currency VARCHAR,
  offers_total INTEGER,
  queries_run INTEGER,
  providers VARCHAR,               -- JSON: status per provider
  warnings VARCHAR,                -- JSON array
  top_offers VARCHAR,              -- JSON: the three cheapest offers, short form
  alert VARCHAR                    -- below_threshold | new_low | no_data | NULL
);

INSERT INTO meta VALUES ('schema_version', '1');
