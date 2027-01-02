SELECT
  coalesce(c.alert, '') AS alert,
  w.label,
  array_to_string(w.origins, '/') || ' → ' || array_to_string(w.destinations, '/') AS route,
  coalesce(CAST(c.cheapest_price AS VARCHAR), '') AS price,
  coalesce(c.currency, w.currency) AS currency,
  coalesce(CAST(w.threshold AS VARCHAR), '') AS threshold,
  coalesce(c.cheapest_id, '') AS offer,
  coalesce(CAST(s.previous_price AS VARCHAR), '') AS previous_price,
  coalesce(CAST(s.lowest_price AS VARCHAR), '') AS lowest_price,
  s.no_data_checks
FROM fw.checks c
JOIN fw.watches w ON w.id = c.watch
JOIN fw.watch_status s ON s.id = c.watch
WHERE c.id = $watch || ':' || $searched_at
