-- cognis_guard: data_sql evaluates this view after every batch that writes the book
-- and before it publishes; each row aborts the batch with its problem.
-- now() is the batch's transaction time, so rows stamped with it are the rows this
-- batch wrote (every writer sets updated_at / created_at = now()). Rows written earlier
-- are never re-judged, so one bad old row cannot block unrelated writes. The guard sees
-- no deletes and no column-level changes: it catches mistakes, not a hostile writer, and
-- the append-only odometer is kept by the statements the app and the skill issue.
ALTER TABLE book.issues ADD COLUMN IF NOT EXISTS severity VARCHAR DEFAULT 'info';
CREATE TABLE IF NOT EXISTS book.vehicle_details (
  car VARCHAR NOT NULL, field VARCHAR NOT NULL, value VARCHAR NOT NULL
);
CREATE TABLE IF NOT EXISTS book.tyres (
  car VARCHAR NOT NULL, season VARCHAR NOT NULL, spec VARCHAR NOT NULL,
  dot VARCHAR, mounted DATE, fit_km INTEGER, note VARCHAR
);

CREATE OR REPLACE VIEW book.cognis_guard AS
WITH
actor AS (SELECT current_actor() AS id),
new_cars AS (SELECT * FROM cars WHERE updated_at = now()),
new_events AS (SELECT * FROM events WHERE created_at = now()),
new_readings AS (SELECT * FROM odometer WHERE created_at = now() AND NOT approx),
new_issues AS (SELECT * FROM issues WHERE created_at = now() OR resolved_at = now()),
-- Every reading: the odometer plus the exact-day distance on a service record.
readings AS (
  SELECT car, date, km FROM odometer WHERE NOT approx
  UNION ALL
  SELECT car, date, km FROM events WHERE km IS NOT NULL AND date_precision = 'day'
)
SELECT 'car ' || id || ': id must be lowercase letters, digits and hyphens' AS problem
FROM new_cars WHERE NOT regexp_full_match(id, '[a-z0-9][a-z0-9-]{0,63}')
UNION ALL
SELECT 'car ' || id || ': unknown status ' || status FROM new_cars
WHERE status NOT IN ('active', 'archived')
UNION ALL
SELECT 'car ' || id || ': name must not be empty' FROM new_cars WHERE trim(name) = ''
UNION ALL
SELECT 'car ' || id || ': oil intervals must be positive numbers' FROM new_cars
WHERE oil_interval_km <= 0 OR oil_interval_months <= 0
UNION ALL
SELECT 'car ' || id || ': the picture must be a stored file ID' FROM new_cars
WHERE image IS NOT NULL AND NOT regexp_full_match(image, '(art|img|att)_[0-9a-f]{32}')
UNION ALL
SELECT 'car ' || c.id || ': updated_by must be ' || a.id || ', not ' || c.updated_by
FROM new_cars c, actor a WHERE c.updated_by <> a.id
UNION ALL
SELECT 'car ' || c.id || ': created_by must be ' || a.id || ', not ' || c.created_by
FROM new_cars c, actor a WHERE c.created_at = now() AND c.created_by <> a.id
UNION ALL
SELECT 'car ' || id || ': duplicate id' FROM cars
WHERE id IN (SELECT id FROM new_cars) GROUP BY id HAVING count(*) > 1
UNION ALL
SELECT 'event ' || id || ': unknown car ' || car FROM new_events
WHERE car NOT IN (SELECT id FROM cars)
UNION ALL
SELECT 'event ' || id || ': unknown category ' || category || ' (see the categories table)'
FROM new_events WHERE category NOT IN (SELECT name FROM categories)
UNION ALL
SELECT 'event ' || id || ': date_precision must be day or month, not ' || date_precision
FROM new_events WHERE date_precision NOT IN ('day', 'month')
UNION ALL
SELECT 'event ' || id || ': a month record is stored as the 1st of the month'
FROM new_events WHERE date_precision = 'month' AND day(date) <> 1
UNION ALL
SELECT 'event ' || id || ': cost must not be negative' FROM new_events WHERE cost < 0
UNION ALL
SELECT 'event ' || id || ': km must not be negative' FROM new_events WHERE km < 0
UNION ALL
SELECT 'event ' || id || ': title must not be empty' FROM new_events WHERE trim(title) = ''
UNION ALL
SELECT 'event ' || e.id || ': created_by must be ' || a.id || ', not ' || e.created_by
FROM new_events e, actor a WHERE e.created_by <> a.id
UNION ALL
SELECT 'event ' || id || ': duplicate id' FROM events
WHERE id IN (SELECT id FROM new_events) GROUP BY id HAVING count(*) > 1
UNION ALL
SELECT 'event ' || e.id || ': km ' || e.km || ' on ' || e.date || ' contradicts the reading of '
       || r.km || ' on ' || r.date
FROM new_events e JOIN readings r ON r.car = e.car
WHERE e.km IS NOT NULL AND e.date_precision = 'day'
  AND ((r.date < e.date AND r.km > e.km) OR (r.date > e.date AND r.km < e.km))
UNION ALL
SELECT 'odometer ' || car || ' ' || date || ': unknown car' FROM new_readings
WHERE car NOT IN (SELECT id FROM cars)
UNION ALL
SELECT 'odometer ' || car || ' ' || date || ': km must not be negative' FROM new_readings WHERE km < 0
UNION ALL
SELECT 'odometer ' || t.car || ' ' || t.date || ': ' || t.km || ' contradicts the reading of '
       || r.km || ' on ' || r.date || ' (readings only go up)'
FROM new_readings t JOIN readings r ON r.car = t.car
WHERE (r.date < t.date AND r.km > t.km) OR (r.date > t.date AND r.km < t.km)
UNION ALL
SELECT 'odometer ' || t.car || ' ' || t.date || ': ' || t.km || ' is lower than the reading of '
        || r.km || ' already recorded for the same day (readings only go up)'
FROM new_readings t JOIN odometer r ON r.car = t.car AND r.date = t.date
WHERE NOT r.approx AND r.km > t.km AND r.created_at < t.created_at
UNION ALL
SELECT 'odometer ' || t.car || ' ' || t.date || ': created_by must be ' || a.id
FROM new_readings t, actor a WHERE t.created_by <> a.id
UNION ALL
SELECT 'invalid technical detail' FROM vehicle_details
WHERE car NOT IN (SELECT id FROM cars) OR trim(field)='' OR trim(value)=''
UNION ALL
SELECT 'duplicate technical detail' FROM vehicle_details GROUP BY car,field HAVING count(*)>1
UNION ALL
SELECT 'invalid tyre set' FROM tyres
WHERE car NOT IN (SELECT id FROM cars) OR trim(season)='' OR trim(spec)='' OR fit_km<0
UNION ALL
SELECT 'duplicate tyre set' FROM tyres GROUP BY car,season HAVING count(*)>1
UNION ALL
SELECT 'issue ' || id || ': invalid severity' FROM new_issues
WHERE severity NOT IN ('warning', 'info')
UNION ALL
SELECT 'issue ' || id || ': unknown status ' || status FROM new_issues
WHERE status NOT IN ('open', 'resolved')
UNION ALL
SELECT 'issue ' || id || ': a resolved issue needs resolved_at and resolved_by' FROM new_issues
WHERE status = 'resolved' AND (resolved_at IS NULL OR resolved_by IS NULL)
UNION ALL
SELECT 'issue ' || id || ': unknown car ' || car FROM new_issues
WHERE car IS NOT NULL AND car NOT IN (SELECT id FROM cars)
UNION ALL
SELECT 'issue ' || id || ': duplicate id' FROM issues
WHERE id IN (SELECT id FROM new_issues) GROUP BY id HAVING count(*) > 1
UNION ALL
SELECT 'settings distance_unit: must be km or mi, not ' || value FROM settings
WHERE key = 'distance_unit' AND value NOT IN ('km', 'mi')
UNION ALL
SELECT 'settings currency: must be a three-letter code such as EUR, not ' || value FROM settings
WHERE key = 'currency' AND NOT regexp_full_match(coalesce(value, ''), '[A-Za-z]{3}')
UNION ALL
SELECT 'settings inspection_name: must not be empty' FROM settings
WHERE key = 'inspection_name' AND trim(coalesce(value, '')) = ''
UNION ALL
SELECT 'settings ' || key || ': duplicate key' FROM settings GROUP BY key HAVING count(*) > 1
UNION ALL
SELECT 'categories ' || name || ': duplicate name' FROM categories GROUP BY name HAVING count(*) > 1
UNION ALL
SELECT 'meta ' || key || ': duplicate key' FROM meta GROUP BY key HAVING count(*) > 1;
