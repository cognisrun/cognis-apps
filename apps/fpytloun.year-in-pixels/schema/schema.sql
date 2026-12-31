CREATE TABLE meta (key VARCHAR PRIMARY KEY, value VARCHAR NOT NULL);
INSERT INTO meta VALUES ('schema_version', '1');

CREATE TABLE settings (key VARCHAR PRIMARY KEY, value VARCHAR NOT NULL);

CREATE TABLE days (
    date DATE PRIMARY KEY CHECK (date >= DATE '1900-01-01' AND date < DATE '2200-01-01'),
    value INTEGER NOT NULL CHECK (value BETWEEN 1 AND 5),
    note VARCHAR CHECK (length(note) <= 500),
    source VARCHAR NOT NULL CHECK (source IN ('chat', 'dashboard'))
);
