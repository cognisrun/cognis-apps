-- One row: how many watches are due, the first of them (its columns, NULL when none is
-- due), how many checks it had (SerpApi date rotation) and when the schedule should
-- wake next: in two minutes while more watches wait, otherwise at the next check.
WITH due_list AS (
  SELECT id FROM fw.due
),
first_due AS (
  SELECT id FROM due_list LIMIT 1
),
next_checks AS (
  SELECT coalesce(s.next_check_at, now()) AS check_at
  FROM fw.watch_status s
  WHERE s.status = 'active' AND NOT s.past AND s.id NOT IN (SELECT id FROM first_due)
  UNION ALL
  SELECT now() + to_hours(w.interval_hours)
  FROM fw.watches w JOIN first_due f ON f.id = w.id
),
head AS (
  SELECT
    (SELECT count(*) FROM due_list) AS due_count,
    (SELECT count(*) FROM fw.checks c WHERE c.watch = (SELECT id FROM first_due)) AS rotation,
    CASE
      WHEN (SELECT count(*) FROM due_list) > 1 THEN now() + INTERVAL 2 MINUTE
      WHEN NOT EXISTS (SELECT 1 FROM next_checks) THEN NULL
      ELSE greatest((SELECT min(check_at) FROM next_checks), now() + INTERVAL 2 MINUTE)
    END AS wake_at
)
SELECT
  h.due_count,
  h.rotation,
  coalesce(strftime(h.wake_at AT TIME ZONE 'UTC', '%Y-%m-%dT%H:%M:%S'), '') AS next_wake_at,
  w.*
FROM head h
LEFT JOIN fw.watches w ON w.id = (SELECT id FROM first_due)
