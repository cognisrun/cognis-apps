CREATE TABLE meta (key VARCHAR PRIMARY KEY, value VARCHAR NOT NULL);
INSERT INTO meta VALUES ('schema_version', '1');

CREATE TABLE methods (
    id VARCHAR PRIMARY KEY,
    name VARCHAR NOT NULL,
    ratio DOUBLE NOT NULL CHECK (ratio > 0),
    grind VARCHAR NOT NULL,
    temp_c INTEGER NOT NULL CHECK (temp_c BETWEEN 0 AND 100),
    total_s INTEGER NOT NULL CHECK (total_s > 0)
);

CREATE TABLE recipes (
    id VARCHAR PRIMARY KEY,
    method VARCHAR NOT NULL REFERENCES methods(id),
    name VARCHAR NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 100),
    credit VARCHAR NOT NULL CHECK (length(trim(credit)) BETWEEN 1 AND 160),
    dose DOUBLE NOT NULL CHECK (isfinite(dose) AND dose BETWEEN 5 AND 500),
    water DOUBLE NOT NULL CHECK (isfinite(water) AND water BETWEEN 5 AND 10000),
    grind VARCHAR NOT NULL CHECK (length(trim(grind)) BETWEEN 1 AND 80),
    temp_c DOUBLE NOT NULL CHECK (isfinite(temp_c) AND temp_c BETWEEN 0 AND 100),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE recipe_steps (
    recipe VARCHAR NOT NULL REFERENCES recipes(id),
    "at" INTEGER NOT NULL CHECK ("at" BETWEEN 0 AND 86400),
    label VARCHAR NOT NULL CHECK (length(trim(label)) BETWEEN 1 AND 120),
    sub VARCHAR CHECK (length(sub) <= 500),
    target DOUBLE CHECK (isfinite(target) AND target BETWEEN 0 AND 10000),
    "end" BOOLEAN NOT NULL DEFAULT false,
    PRIMARY KEY (recipe, "at")
);

CREATE TABLE brews (
    id VARCHAR PRIMARY KEY,
    recipe VARCHAR NOT NULL REFERENCES recipes(id),
    method VARCHAR NOT NULL REFERENCES methods(id),
    coffee VARCHAR NOT NULL CHECK (length(trim(coffee)) BETWEEN 1 AND 120),
    coffee_ref VARCHAR,
    dose DOUBLE NOT NULL CHECK (isfinite(dose) AND dose BETWEEN 5 AND 500),
    water DOUBLE NOT NULL CHECK (isfinite(water) AND water BETWEEN 5 AND 10000),
    grind VARCHAR NOT NULL CHECK (length(trim(grind)) BETWEEN 1 AND 80),
    rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
    note VARCHAR NOT NULL DEFAULT '' CHECK (length(note) <= 1000),
    brewed_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Each row is a leaf. Family and group are the two ancestor levels.
CREATE TABLE flavour_notes (
    note VARCHAR PRIMARY KEY,
    family VARCHAR NOT NULL,
    category VARCHAR NOT NULL
);
CREATE TABLE brew_notes (
    brew VARCHAR NOT NULL REFERENCES brews(id),
    note VARCHAR NOT NULL REFERENCES flavour_notes(note),
    PRIMARY KEY (brew, note)
);
