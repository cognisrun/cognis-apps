-- Synthetic check-ins for the Store images: one fictional year up to the capture date (2026-12-12).
INSERT INTO days (date, value, note, source)
SELECT d, v, NULL, 'dashboard'
FROM (
    SELECT CAST(d AS DATE) AS d,
           CASE WHEN s < 8 THEN 1 WHEN s < 28 THEN 2 WHEN s < 55 THEN 3 WHEN s < 85 THEN 4 ELSE 5 END AS v,
           hash(CAST(d AS VARCHAR) || 'skip') % 100 AS skip
    FROM (
        SELECT d, hash(CAST(d AS VARCHAR)) % 100 + CASE WHEN month(CAST(d AS DATE)) IN (6, 7, 8) THEN 25 ELSE 0 END AS s
        FROM generate_series(DATE '2026-01-01', DATE '2026-12-12', INTERVAL 1 DAY) AS t(d)
    )
)
WHERE skip >= 9;

INSERT INTO days (date, value, note, source) VALUES
    (DATE '2026-07-04', 5, 'Swam at the lake with friends', 'dashboard'),
    (DATE '2026-07-05', 5, 'Slow breakfast and a long walk', 'dashboard'),
    (DATE '2026-07-06', 4, 'Back to work, still glowing', 'dashboard'),
    (DATE '2026-07-07', 4, NULL, 'dashboard'),
    (DATE '2026-07-08', 5, NULL, 'dashboard'),
    (DATE '2026-03-02', 1, 'Rainy and tired', 'dashboard'),
    (DATE '2026-09-19', 5, 'Finished the big project', 'dashboard'),
    (DATE '2026-11-21', 4, 'Cooked dinner for the neighbours', 'dashboard'),
    (DATE '2026-12-10', 4, 'First snow', 'dashboard'),
    (DATE '2026-12-11', 3, NULL, 'dashboard'),
    (DATE '2026-12-12', 4, 'Quiet Saturday', 'dashboard')
ON CONFLICT (date) DO UPDATE SET value = excluded.value, note = excluded.note;
