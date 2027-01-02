-- cognis_guard: data_sql evaluates this view after every batch that writes the document
-- and before it publishes; each row aborts the batch with its problem.
-- now() is the batch's transaction time, so rows stamped with it are the rows this batch
-- wrote (every writer sets updated_at / checked_at = now()). Older rows are not judged
-- again, and the guard does not see deletes: it catches mistakes, not a hostile writer.
CREATE OR REPLACE VIEW fw.cognis_guard AS
WITH
new_watches AS (SELECT * FROM watches WHERE updated_at = now()),
new_checks AS (SELECT * FROM checks WHERE checked_at = now()),
codes AS (
  SELECT id, unnest(origins || destinations) AS code FROM new_watches
)
SELECT 'watch ' || id || ': id must be lowercase letters, digits and hyphens' AS problem
FROM new_watches WHERE NOT regexp_full_match(id, '[a-z0-9][a-z0-9-]{0,39}')
UNION ALL
SELECT 'watch ' || id || ': duplicate id' FROM watches GROUP BY id HAVING count(*) > 1
UNION ALL
SELECT 'watch ' || id || ': airport code ' || coalesce(code, 'NULL') || ' is not three letters A-Z'
FROM codes WHERE code IS NULL OR NOT regexp_full_match(code, '[A-Z]{3}')
UNION ALL
SELECT 'watch ' || id || ': needs 1-10 origins and 1-10 destinations'
FROM new_watches WHERE len(origins) NOT BETWEEN 1 AND 10 OR len(destinations) NOT BETWEEN 1 AND 10
UNION ALL
SELECT 'watch ' || id || ': status must be active, paused or ended'
FROM new_watches WHERE status NOT IN ('active', 'paused', 'ended')
UNION ALL
SELECT 'watch ' || id || ': interval_hours must be 1-168'
FROM new_watches WHERE interval_hours NOT BETWEEN 1 AND 168
UNION ALL
SELECT 'watch ' || id || ': max_searches must be 1-30'
FROM new_watches WHERE max_searches NOT BETWEEN 1 AND 30
UNION ALL
SELECT 'watch ' || id || ': depart_to is before depart_date'
FROM new_watches WHERE depart_to < depart_date
UNION ALL
SELECT 'watch ' || id || ': use either return dates or nights, not both'
FROM new_watches WHERE return_date IS NOT NULL AND (nights_from IS NOT NULL OR nights_to IS NOT NULL)
UNION ALL
SELECT 'watch ' || id || ': return_to needs return_date and must not be before it'
FROM new_watches WHERE return_to IS NOT NULL AND (return_date IS NULL OR return_to < return_date)
UNION ALL
SELECT 'watch ' || id || ': return_date is before depart_date'
FROM new_watches WHERE return_date < depart_date
UNION ALL
SELECT 'watch ' || id || ': nights must be 0-60 and nights_from <= nights_to'
FROM new_watches
WHERE nights_from NOT BETWEEN 0 AND 60 OR nights_to NOT BETWEEN 0 AND 60 OR nights_from > nights_to
UNION ALL
SELECT 'watch ' || id || ': passengers must be 1-9 adults, 0-8 children, infants <= adults'
FROM new_watches
WHERE adults NOT BETWEEN 1 AND 9 OR children NOT BETWEEN 0 AND 8 OR infants NOT BETWEEN 0 AND adults
UNION ALL
SELECT 'watch ' || id || ': at most one cabin bag and two checked bags per adult or child'
FROM new_watches
WHERE cabin_bags NOT BETWEEN 0 AND adults + children
   OR checked_bags NOT BETWEEN 0 AND 2 * (adults + children)
UNION ALL
SELECT 'watch ' || id || ': cabin_class must be economy, premium_economy, business or first'
FROM new_watches WHERE cabin_class NOT IN ('economy', 'premium_economy', 'business', 'first')
UNION ALL
SELECT 'watch ' || id || ': currency must be three letters A-Z'
FROM new_watches WHERE NOT regexp_full_match(currency, '[A-Z]{3}')
UNION ALL
SELECT 'watch ' || id || ': max_stops must be 0-3' FROM new_watches WHERE max_stops NOT BETWEEN 0 AND 3
UNION ALL
SELECT 'watch ' || id || ': threshold must be positive' FROM new_watches WHERE threshold <= 0
UNION ALL
SELECT 'watch ' || id || ': unknown provider ' || p
FROM (SELECT id, unnest(providers) AS p FROM new_watches) WHERE p NOT IN ('serpapi', 'kiwi')
UNION ALL
SELECT 'watch ' || id || ': providers must not be empty; use NULL for the app default'
FROM new_watches WHERE providers IS NOT NULL AND len(providers) = 0
UNION ALL
SELECT 'check ' || id || ': unknown watch' FROM new_checks WHERE watch NOT IN (SELECT id FROM watches)
UNION ALL
SELECT 'check ' || id || ': status must be ok, no_offers, failed or no_provider'
FROM new_checks WHERE status NOT IN ('ok', 'no_offers', 'failed', 'no_provider')
UNION ALL
SELECT 'check ' || id || ': a price needs status ok'
FROM new_checks WHERE cheapest_price IS NOT NULL AND status <> 'ok'
UNION ALL
SELECT 'check ' || id || ': status ok needs a positive price'
FROM new_checks WHERE status = 'ok' AND (cheapest_price IS NULL OR cheapest_price <= 0)
UNION ALL
SELECT 'check ' || id || ': duplicate id' FROM checks GROUP BY id HAVING count(*) > 1
UNION ALL
SELECT 'meta ' || key || ': duplicate key' FROM meta GROUP BY key HAVING count(*) > 1
UNION ALL
SELECT 'settings ' || key || ': duplicate key' FROM settings GROUP BY key HAVING count(*) > 1;
