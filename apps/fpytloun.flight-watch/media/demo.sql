-- Synthetic listing fixture: three watches and three weeks of daily checks up to the
-- capture date (2026-12-13). Used only by the store's capture tooling.
INSERT INTO watches (id, label, origins, destinations, depart_date, depart_to, return_date,
  return_to, nights_from, nights_to, adults, cabin_bags, currency, threshold, interval_hours,
  status, created_at, updated_at)
VALUES
  ('london-weekend', 'London long weekend', ['VIE'], ['LHR', 'LGW', 'STN'],
    DATE '2027-03-11', NULL, DATE '2027-03-14', NULL, NULL, NULL, 1, 1, 'EUR', 120, 6,
    'active', TIMESTAMPTZ '2026-11-21 18:00:00+00', TIMESTAMPTZ '2026-11-21 18:00:00+00'),
  ('lisbon-spring', 'Lisbon in spring', ['PRG'], ['LIS'],
    DATE '2027-04-20', DATE '2027-04-24', NULL, NULL, 5, 7, 2, 2, 'EUR', 350, 12,
    'active', TIMESTAMPTZ '2026-11-21 18:00:00+00', TIMESTAMPTZ '2026-11-21 18:00:00+00'),
  ('barcelona-may', 'Barcelona in May', ['VIE'], ['BCN'],
    DATE '2027-05-07', NULL, NULL, NULL, NULL, NULL, 1, 1, 'EUR', 80, 12,
    'active', TIMESTAMPTZ '2026-11-21 18:00:00+00', TIMESTAMPTZ '2026-11-21 18:00:00+00');

INSERT INTO checks
SELECT
  w.id || ':' || strftime(g.t AT TIME ZONE 'UTC', '%Y-%m-%dT%H:%M:%SZ'),
  w.id,
  g.t,
  'ok',
  round(w.base - w.fall * g.n / 21 + w.swing * sin(g.n * 1.3), 2),
  w.flights,
  'EUR',
  w.offers,
  w.queries,
  '{"serpapi": "ok"}',
  '[]',
  '[]',
  NULL
FROM (VALUES
  ('london-weekend', 160.0, 38.0, 6.0, 'OS451 · OS456', 42, 2),
  ('lisbon-spring', 410.0, 30.0, 14.0, 'TP1211 · TP1214', 27, 2),
  ('barcelona-may', 92.0, -8.0, 5.0, 'VY8731', 18, 1)
) w(id, base, fall, swing, flights, offers, queries)
JOIN (
  SELECT n, TIMESTAMPTZ '2026-11-22 06:00:00+00' + to_days(CAST(n AS INTEGER)) AS t
  FROM range(22) r(n)
) g ON true;

-- The newest London check falls under the threshold and alerts.
UPDATE checks SET cheapest_price = 116.4, alert = 'below_threshold'
WHERE watch = 'london-weekend' AND checked_at = TIMESTAMPTZ '2026-12-13 06:00:00+00';

-- One Barcelona check found nothing: stored as no data, never as a price.
UPDATE checks SET status = 'no_offers', cheapest_price = NULL, cheapest_id = NULL,
  offers_total = 0, warnings = '["No flights found for these dates."]'
WHERE watch = 'barcelona-may' AND checked_at = TIMESTAMPTZ '2026-12-02 06:00:00+00';
