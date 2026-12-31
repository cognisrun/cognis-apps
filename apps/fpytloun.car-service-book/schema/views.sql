-- Derived facts: one definition for the dashboard, the monthly check and the agent.
-- CREATE OR REPLACE only: the package runs this whenever its digest changes.
-- Distances are plain numbers in the configured unit (settings.distance_unit); the
-- column is called km in every table and view whatever the unit.

CREATE OR REPLACE VIEW book.cfg AS
SELECT
  coalesce(max(value) FILTER (WHERE key = 'timezone'), 'UTC') AS timezone,
  coalesce(max(value) FILTER (WHERE key = 'currency'), 'EUR') AS currency,
  coalesce(max(value) FILTER (WHERE key = 'distance_unit'), 'km') AS distance_unit,
  coalesce(max(value) FILTER (WHERE key = 'inspection_name'), 'Inspection') AS inspection_name,
  coalesce(try_cast(max(value) FILTER (WHERE key = 'oil_warn_days') AS INTEGER), 30) AS oil_warn_days,
  coalesce(try_cast(max(value) FILTER (WHERE key = 'oil_warn_distance') AS INTEGER), 1500) AS oil_warn_distance,
  coalesce(try_cast(max(value) FILTER (WHERE key = 'inspection_warn_days') AS INTEGER), 60) AS inspection_warn_days
FROM settings;

-- Today in the configured time zone.
CREATE OR REPLACE VIEW book.today_date AS
SELECT CAST(timezone((SELECT timezone FROM cfg), now()) AS DATE) AS d;

-- Every exact reading of the odometer: the append-only readings and the distance noted on a
-- service record. Rough estimates (approx) and records known only by their month are no
-- readings: they are shown in the history but never drive a derived figure.
CREATE OR REPLACE VIEW book.readings AS
SELECT car, date, km FROM odometer WHERE NOT approx
UNION ALL
SELECT car, date, km FROM events WHERE km IS NOT NULL AND date_precision = 'day';

-- Last km: the newest reading (the higher one when two share a day).
CREATE OR REPLACE VIEW book.last_reading AS
SELECT car, date, km FROM (
  SELECT car, date, km, row_number() OVER (PARTITION BY car ORDER BY date DESC, km DESC) AS rn
  FROM readings
) WHERE rn = 1;

CREATE OR REPLACE VIEW book.first_reading AS
SELECT car, date, km FROM (
  SELECT car, date, km, row_number() OVER (PARTITION BY car ORDER BY date, km) AS rn
  FROM readings
) WHERE rn = 1;

-- Yearly mileage: only from readings at least 90 days apart, within the last 2 years.
CREATE OR REPLACE VIEW book.yearly_mileage AS
WITH recent AS (
  SELECT car, date, km FROM readings
  WHERE date >= CAST((SELECT d FROM today_date) - INTERVAL 2 YEAR AS DATE)
),
oldest AS (
  SELECT car, date, km FROM (
    SELECT car, date, km, row_number() OVER (PARTITION BY car ORDER BY date, km) AS rn FROM recent
  ) WHERE rn = 1
),
newest AS (
  SELECT car, date, km FROM (
    SELECT car, date, km, row_number() OVER (PARTITION BY car ORDER BY date DESC, km DESC) AS rn FROM recent
  ) WHERE rn = 1
)
SELECT o.car, o.date AS from_date, o.km AS from_km, n.date AS to_date, n.km AS to_km,
       n.date - o.date AS span_days,
       CASE WHEN n.date - o.date >= 90
            THEN CAST(round((n.km - o.km) * 365.0 / (n.date - o.date)) AS INTEGER) END AS km_per_year
FROM oldest o JOIN newest n USING (car);

-- Engine oil: the next change falls due by distance or by months, whichever comes first.
-- 'none' means the car has no interval, 'unknown' that no oil change is recorded.
CREATE OR REPLACE VIEW book.oil_due AS
WITH last_oil AS (
  SELECT car, date, km FROM (
    SELECT car, date, km,
           row_number() OVER (PARTITION BY car ORDER BY date DESC, km DESC NULLS LAST) AS rn
    FROM events WHERE list_contains(tags, 'oil')
  ) WHERE rn = 1
),
base AS (
  SELECT c.id AS car, o.date AS last_date, o.km AS last_km, l.km AS current_km, y.km_per_year,
         c.oil_interval_km, c.oil_interval_months,
         CASE WHEN o.date IS NOT NULL AND c.oil_interval_months IS NOT NULL
              THEN CAST(o.date + to_months(c.oil_interval_months) AS DATE) END AS due_date,
         CASE WHEN o.km IS NOT NULL AND c.oil_interval_km IS NOT NULL
              THEN o.km + c.oil_interval_km END AS due_km
  FROM cars c
  LEFT JOIN last_oil o ON o.car = c.id
  LEFT JOIN last_reading l ON l.car = c.id
  LEFT JOIN yearly_mileage y ON y.car = c.id
  WHERE c.status = 'active'
),
gaps AS (
  SELECT *, due_date - (SELECT d FROM today_date) AS days_left, due_km - current_km AS km_left FROM base
)
SELECT *,
       CASE WHEN km_left IS NOT NULL AND km_per_year > 0
            THEN CAST(floor(km_left * 365.0 / km_per_year) AS INTEGER) END AS days_by_distance,
       CASE
         WHEN oil_interval_km IS NULL AND oil_interval_months IS NULL THEN 'none'
         WHEN last_date IS NULL THEN 'unknown'
         WHEN days_left < 0 OR km_left < 0 THEN 'critical'
         WHEN days_left <= (SELECT oil_warn_days FROM cfg)
              OR km_left <= (SELECT oil_warn_distance FROM cfg) THEN 'warning'
         WHEN days_left IS NULL AND km_left IS NULL THEN 'unknown'
         ELSE 'ok'
       END AS status
FROM gaps;

-- Inspection due: critical when past, warning inside the warning window.
CREATE OR REPLACE VIEW book.inspection_status AS
SELECT c.id AS car, c.inspection_due AS due_date,
       c.inspection_due - (SELECT d FROM today_date) AS days_left,
       CASE
         WHEN c.inspection_due IS NULL THEN 'unknown'
         WHEN c.inspection_due < (SELECT d FROM today_date) THEN 'critical'
         WHEN c.inspection_due - (SELECT d FROM today_date) <= (SELECT inspection_warn_days FROM cfg)
           THEN 'warning'
         ELSE 'ok'
       END AS status
FROM cars c WHERE c.status = 'active';

-- Distance-based figures are uncertain without a reading from the last 180 days.
CREATE OR REPLACE VIEW book.odometer_status AS
SELECT c.id AS car, l.date AS last_date, l.km AS last_km,
       (SELECT d FROM today_date) - l.date AS age_days,
       CASE WHEN l.date IS NULL OR (SELECT d FROM today_date) - l.date > 180
            THEN 'unknown' ELSE 'ok' END AS status
FROM cars c LEFT JOIN last_reading l ON l.car = c.id
WHERE c.status = 'active';

CREATE OR REPLACE VIEW book.cost_summary AS
WITH t AS (SELECT d FROM today_date)
SELECT c.id AS car,
       CAST(coalesce(sum(e.cost), 0) AS DECIMAL(14, 2)) AS total,
       CAST(coalesce(sum(e.cost) FILTER (WHERE e.date > CAST(t.d - INTERVAL 12 MONTH AS DATE)), 0)
            AS DECIMAL(14, 2)) AS last_12m,
       CAST(coalesce(sum(e.cost) FILTER (
              WHERE e.date <= CAST(t.d - INTERVAL 12 MONTH AS DATE)
                AND e.date > CAST(t.d - INTERVAL 24 MONTH AS DATE)), 0) AS DECIMAL(14, 2)) AS prev_12m
FROM cars c JOIN t ON true LEFT JOIN events e ON e.car = c.id
WHERE c.status = 'active'
GROUP BY c.id;

-- Cost per distance: the cost of the records dated between the first and the last reading,
-- over the distance between them; only when the readings are at least 90 days apart.
CREATE OR REPLACE VIEW book.cost_per_distance AS
WITH span AS (
  SELECT f.car, f.date AS from_date, f.km AS from_km, l.date AS to_date, l.km AS to_km
  FROM first_reading f JOIN last_reading l USING (car)
)
SELECT s.car, s.to_km - s.from_km AS distance, s.to_date - s.from_date AS span_days,
       CAST(coalesce(sum(e.cost), 0) AS DECIMAL(14, 2)) AS cost,
       CASE WHEN s.to_date - s.from_date >= 90 AND s.to_km > s.from_km
            THEN round(coalesce(sum(e.cost), 0) / (s.to_km - s.from_km), 4) END AS cost_per_km
FROM span s
LEFT JOIN events e ON e.car = s.car AND e.date >= s.from_date AND e.date <= s.to_date
GROUP BY s.car, s.from_date, s.from_km, s.to_date, s.to_km;

-- One row per active car: the worst of oil, inspection and odometer, and what is next.
-- level 0 ok, 1 something is unknown, 2 warning, 3 critical.
CREATE OR REPLACE VIEW book.car_status AS
WITH parts AS (
  SELECT c.id AS car, c.name, c.image,
         o.status AS oil_status, i.status AS inspection_status, d.status AS odometer_status,
         o.last_date AS oil_last_date, o.due_date AS oil_due_date, o.due_km AS oil_due_km,
         least(o.days_left, o.days_by_distance) AS oil_in_days,
         i.due_date AS inspection_due_date, i.days_left AS inspection_in_days,
         d.last_km AS km, d.last_date AS km_date,
         y.km_per_year,
         (SELECT count(*) FROM issues x WHERE x.car = c.id AND x.status = 'open') AS open_issues
  FROM cars c
  JOIN oil_due o ON o.car = c.id
  JOIN inspection_status i ON i.car = c.id
  JOIN odometer_status d ON d.car = c.id
  LEFT JOIN yearly_mileage y ON y.car = c.id
),
ranked AS (
  SELECT *,
         greatest(
           CASE oil_status WHEN 'critical' THEN 3 WHEN 'warning' THEN 2 WHEN 'unknown' THEN 1 ELSE 0 END,
           CASE inspection_status WHEN 'critical' THEN 3 WHEN 'warning' THEN 2 WHEN 'unknown' THEN 1 ELSE 0 END,
           CASE odometer_status WHEN 'critical' THEN 3 WHEN 'warning' THEN 2 WHEN 'unknown' THEN 1 ELSE 0 END
         ) AS level
  FROM parts
)
SELECT *,
       CASE level WHEN 3 THEN 'Overdue' WHEN 2 THEN 'Due soon' WHEN 1 THEN 'Check data' ELSE 'OK' END AS status,
       CASE level WHEN 3 THEN 'critical' WHEN 2 THEN 'warning' WHEN 1 THEN 'info' ELSE 'positive' END AS tone
FROM ranked;

-- The one active car, so an action without a chosen car knows which it means; null with 0 or 2+.
CREATE OR REPLACE VIEW book.default_car AS
SELECT CASE WHEN count(*) = 1 THEN min(id) END AS id FROM cars WHERE status = 'active';

-- What the monthly check looks at: everything due, overdue or uncertain, per active car.
-- ref is the row's key for actions: the car, or the issue id.
CREATE OR REPLACE VIEW book.check_findings AS
WITH u AS (SELECT distance_unit AS unit, inspection_name AS inspection FROM cfg)
SELECT s.car, s.name, 'oil' AS item, s.oil_status AS status, s.car AS ref,
       CASE s.oil_status
         WHEN 'unknown' THEN 'No engine oil change is recorded, or it lacks a date or a distance.'
         ELSE 'Engine oil: last changed ' || strftime(s.oil_last_date, '%Y-%m-%d')
              || coalesce(', due ' || strftime(s.oil_due_date, '%Y-%m-%d'), '')
              || coalesce(CASE WHEN s.oil_due_date IS NULL THEN ', due at ' ELSE ' or at ' END
                          || s.oil_due_km || ' ' || (SELECT unit FROM u), '')
              || coalesce(', now at ' || s.km || ' ' || (SELECT unit FROM u), '') || '.'
       END AS detail
FROM car_status s WHERE s.oil_status IN ('critical', 'warning', 'unknown')
UNION ALL
SELECT s.car, s.name, 'inspection', s.inspection_status, s.car,
       CASE WHEN s.inspection_due_date IS NULL
            THEN 'No ' || lower((SELECT inspection FROM u)) || ' date is set.'
            ELSE (SELECT inspection FROM u)
                 || CASE WHEN s.inspection_in_days < 0 THEN ' expired on ' ELSE ' is due on ' END
                 || strftime(s.inspection_due_date, '%Y-%m-%d') || '.'
       END
FROM car_status s WHERE s.inspection_status IN ('critical', 'warning', 'unknown')
UNION ALL
SELECT s.car, s.name, 'odometer', s.odometer_status, s.car,
       CASE WHEN s.km_date IS NULL THEN 'No odometer reading is recorded.'
            ELSE 'The last odometer reading is from ' || strftime(s.km_date, '%Y-%m-%d') || '.' END
FROM car_status s WHERE s.odometer_status = 'unknown'
UNION ALL
SELECT coalesce(i.car, ''), coalesce(c.name, 'Garage'), 'issue',
       CASE WHEN i.severity = 'warning' THEN 'warning' ELSE 'unknown' END, i.id,
       regexp_replace(concat_ws(': ', trim(i.title), nullif(trim(i.detail), '')),
                      '(?i)(\s*:?\s*(závažnost|severity)\s*:\s*[a-z]+\s*)+$', '')
FROM issues i LEFT JOIN cars c ON c.id = i.car
WHERE i.status = 'open' AND (c.id IS NULL OR c.status = 'active');
