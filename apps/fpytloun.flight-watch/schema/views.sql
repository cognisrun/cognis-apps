-- Derived facts: one definition for the dashboard, the scheduled check and the agent.
-- CREATE OR REPLACE only: the package runs this whenever its digest changes.

CREATE OR REPLACE VIEW fw.cfg AS
SELECT
  coalesce(max(value) FILTER (WHERE key = 'timezone'), 'UTC') AS timezone,
  coalesce(max(value) FILTER (WHERE key = 'currency'), 'EUR') AS currency,
  list(substr(key, 10) ORDER BY key) FILTER (WHERE starts_with(key, 'provider_') AND value = 'true')
    AS providers
FROM settings;

CREATE OR REPLACE VIEW fw.today_date AS
SELECT CAST(timezone((SELECT timezone FROM cfg), now()) AS DATE) AS d;

-- Checks without a price since the last priced one, per watch. Failures, missing
-- providers and empty answers all count: none of them says what the flight costs.
CREATE OR REPLACE VIEW fw.no_data_streak AS
SELECT w.id AS watch, count(c.id) AS checks
FROM watches w
LEFT JOIN (
  SELECT watch, max(checked_at) AS at FROM checks WHERE cheapest_price IS NOT NULL GROUP BY watch
) p ON p.watch = w.id
LEFT JOIN checks c
  ON c.watch = w.id AND c.cheapest_price IS NULL
  AND (p.at IS NULL OR c.checked_at > p.at)
GROUP BY w.id;

-- One row per watch: what the dashboard and the agent show.
CREATE OR REPLACE VIEW fw.watch_status AS
WITH last_check AS (
  SELECT * FROM (
    SELECT *, row_number() OVER (PARTITION BY watch ORDER BY checked_at DESC, id DESC) AS rn FROM checks
  ) WHERE rn = 1
),
priced AS (
  SELECT watch, checked_at, cheapest_price, cheapest_id,
    row_number() OVER (PARTITION BY watch ORDER BY checked_at DESC, id DESC) AS rn
  FROM checks WHERE status = 'ok' AND cheapest_price IS NOT NULL
),
stats AS (
  SELECT watch, min(cheapest_price) AS lowest_price, count(*) AS priced_checks,
    arg_min(cheapest_price, checked_at) AS first_price
  FROM priced GROUP BY watch
)
SELECT
  w.id, w.label, w.status,
  array_to_string(w.origins, '/') || ' → ' || array_to_string(w.destinations, '/') AS route,
  w.depart_date, w.depart_to, w.return_date, w.return_to, w.nights_from, w.nights_to,
  w.adults, w.children, w.infants, w.currency, w.threshold, w.interval_hours, w.providers,
  coalesce(w.depart_to, w.depart_date) < (SELECT d FROM today_date) AS past,
  l.checked_at AS last_checked_at,
  l.status AS last_status,
  p.cheapest_price AS current_price,
  p.checked_at AS current_price_at,
  p.cheapest_id AS current_offer,
  prev.cheapest_price AS previous_price,
  s.lowest_price, s.first_price, coalesce(s.priced_checks, 0) AS priced_checks,
  f.checks AS no_data_checks,
  CASE
    WHEN p.cheapest_price IS NULL OR prev.cheapest_price IS NULL THEN NULL
    WHEN p.cheapest_price < prev.cheapest_price THEN 'down'
    WHEN p.cheapest_price > prev.cheapest_price THEN 'up'
    ELSE 'same'
  END AS trend,
  w.threshold IS NOT NULL AND p.cheapest_price IS NOT NULL AND p.cheapest_price <= w.threshold
    AS below_threshold,
  CASE
    WHEN l.checked_at IS NULL THEN NULL
    ELSE l.checked_at + to_hours(w.interval_hours)
  END AS next_check_at
FROM watches w
LEFT JOIN last_check l ON l.watch = w.id
LEFT JOIN priced p ON p.watch = w.id AND p.rn = 1
LEFT JOIN priced prev ON prev.watch = w.id AND prev.rn = 2
LEFT JOIN stats s ON s.watch = w.id
LEFT JOIN no_data_streak f ON f.watch = w.id;

-- Active watches whose check is due now, the most overdue first. A watch whose
-- departure window is over is never due. Five minutes of slack absorbs schedule jitter.
CREATE OR REPLACE VIEW fw.due AS
SELECT s.id, s.last_checked_at
FROM watch_status s
WHERE s.status = 'active' AND NOT s.past
  AND (s.last_checked_at IS NULL
       OR s.last_checked_at + to_hours(s.interval_hours) - INTERVAL 5 MINUTE <= now())
ORDER BY s.last_checked_at NULLS FIRST, s.id;
