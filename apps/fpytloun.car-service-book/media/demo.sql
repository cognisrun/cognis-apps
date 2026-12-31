INSERT INTO cars (id, name, details, color, plate, first_registration, status, inspection_due,
                  oil_interval_km, oil_interval_months, created_at, created_by, updated_at, updated_by)
VALUES
  ('family-wagon', 'Škoda Octavia Combi', '2019 estate · diesel', 'Grey', '0AA 0001', DATE '2019-06-07',
   'active', DATE '2027-01-31', 15000, 12, TIMESTAMPTZ '2026-01-01 12:00:00+00', 'demo',
   TIMESTAMPTZ '2026-01-01 12:00:00+00', 'demo'),
  ('city-hatch', 'Toyota RAV4', '2021 SUV · hybrid', 'Blue', '0AA 0002', DATE '2021-10-12',
   'active', DATE '2027-10-31', 12000, 12, TIMESTAMPTZ '2026-01-01 12:00:00+00', 'demo',
   TIMESTAMPTZ '2026-01-01 12:00:00+00', 'demo');
INSERT INTO events (id, car, date, date_precision, km, title, category, cost, tags, created_at, created_by)
VALUES
  ('wagon-oil', 'family-wagon', DATE '2026-06-12', 'day', 50000, 'Oil and filter', 'Regular service',
   189, ['oil'], TIMESTAMPTZ '2026-06-12 12:00:00+00', 'demo'),
  ('wagon-tires', 'family-wagon', DATE '2026-10-15', 'day', 52000, 'Winter tires', 'Tires and wheels',
   340, [], TIMESTAMPTZ '2026-10-15 12:00:00+00', 'demo'),
  ('hatch-oil', 'city-hatch', DATE '2026-05-12', 'day', 29000, 'Oil and filter', 'Regular service',
   165, ['oil'], TIMESTAMPTZ '2026-05-12 12:00:00+00', 'demo'),
  ('wagon-brakes', 'family-wagon', DATE '2025-06-03', 'day', 43000, 'Front brakes', 'Wear parts',
   270, [], TIMESTAMPTZ '2025-06-03 12:00:00+00', 'demo');
INSERT INTO odometer (car, date, km, approx, source, created_at, created_by)
VALUES
  ('family-wagon', DATE '2026-12-01', 52140, false, 'demo', TIMESTAMPTZ '2026-12-01 12:00:00+00', 'demo'),
  ('city-hatch', DATE '2026-12-01', 31000, false, 'demo', TIMESTAMPTZ '2026-12-01 12:00:00+00', 'demo');
