-- Reference data, in grams: the range the dose entry accepts and the typical dose of each method.
CREATE OR REPLACE VIEW brewer.dose_limits AS
SELECT * FROM (VALUES
    ('v60', 5.0, 80.0, 20.0),
    ('kalita', 5.0, 80.0, 20.0),
    ('clever', 5.0, 80.0, 20.0),
    ('chemex', 10.0, 150.0, 30.0),
    ('aeropress', 5.0, 40.0, 15.0),
    ('french-press', 8.0, 200.0, 30.0),
    ('moka', 3.0, 60.0, 15.0),
    ('espresso', 4.0, 30.0, 18.0),
    ('cold-brew', 20.0, 500.0, 80.0)
) t(method, min_g, max_g, typical_g);
