INSERT INTO fw.checks
WITH w AS (
  SELECT * FROM fw.watches WHERE id = $watch
),
priced AS (
  SELECT checked_at, cheapest_price FROM fw.checks
  WHERE watch = $watch AND cheapest_price IS NOT NULL
),
hist AS (
  SELECT min(cheapest_price) AS low, arg_max(cheapest_price, checked_at) AS prev,
    max(checked_at) AS prev_at
  FROM priced
),
streak AS (
  SELECT count(c.id) + 1 AS n
  FROM hist
  LEFT JOIN fw.checks c
    ON c.watch = $watch AND c.cheapest_price IS NULL
    AND (hist.prev_at IS NULL OR c.checked_at > hist.prev_at)
),
p AS (
  SELECT CAST($price AS DOUBLE) AS price
)
SELECT
  $watch || ':' || $searched_at,
  $watch,
  now(),
  $status,
  p.price,
  nullif($cheapest_id, ''),
  nullif($currency, ''),
  CAST($offers_total AS INTEGER),
  CAST($queries_run AS INTEGER),
  $providers,
  $warnings,
  $top_offers,
  CASE
    WHEN p.price IS NOT NULL AND w.threshold IS NOT NULL AND p.price <= w.threshold
      AND (hist.prev IS NULL OR hist.prev > w.threshold) THEN 'below_threshold'
    WHEN p.price IS NOT NULL AND hist.low IS NOT NULL AND p.price < hist.low
      AND (w.threshold IS NULL OR p.price <= w.threshold) THEN 'new_low'
    WHEN p.price IS NULL AND (streak.n = 3 OR (streak.n > 3 AND (streak.n - 3) % 12 = 0)) THEN 'no_data'
  END
FROM w
JOIN hist ON true
JOIN streak ON true
JOIN p ON true
WHERE NOT EXISTS (SELECT 1 FROM fw.checks c WHERE c.id = $watch || ':' || $searched_at)
