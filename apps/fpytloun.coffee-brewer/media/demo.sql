INSERT INTO brews (id, recipe, method, coffee, dose, water, grind, rating, note, brewed_at)
SELECT 'demo-' || v.n, r.id, r.method, v.coffee, r.dose, r.water, r.grind, v.rating, v.note, v.brewed_at
FROM (SELECT method, min(id) AS id FROM recipes GROUP BY method) f
JOIN recipes r ON r.id = f.id
JOIN (VALUES
  (1, 'v60', 'Orchard Filter', 5, 'Orange and honey, clean finish', TIMESTAMPTZ '2026-12-12 09:00:00+00'),
  (2, 'chemex', 'Garden Blend', 4, 'Soft pear, a little tea', TIMESTAMPTZ '2026-12-11 08:30:00+00'),
  (3, 'v60', 'Morning Trail', 3, 'Cocoa and walnut', TIMESTAMPTZ '2026-12-10 09:00:00+00'),
  (4, 'aeropress', 'Orchard Filter', 4, 'Peach, sweeter than the V60', TIMESTAMPTZ '2026-12-08 18:00:00+00'),
  (5, 'espresso', 'House Espresso', 4, 'Dark chocolate, thick body', TIMESTAMPTZ '2026-12-07 07:30:00+00'),
  (6, 'cold-brew', 'Garden Blend', 5, 'Brown sugar, very smooth', TIMESTAMPTZ '2026-12-05 12:00:00+00'),
  (7, 'french-press', 'Morning Trail', 3, 'Heavy but a bit muddy', TIMESTAMPTZ '2026-12-03 09:15:00+00')
) v(n, method, coffee, rating, note, brewed_at) ON v.method = r.method;
INSERT INTO brew_notes
SELECT 'demo-' || v.n, f.note
FROM (VALUES
  (1, 'Orange'), (1, 'Honey'), (1, 'Jasmine'),
  (2, 'Pear'), (2, 'Black tea'),
  (3, 'Chocolate'), (3, 'Walnut'),
  (4, 'Peach'), (4, 'Honey'),
  (5, 'Dark chocolate'), (5, 'Caramel'),
  (6, 'Molasses'), (6, 'Vanilla'), (6, 'Chocolate'),
  (7, 'Hazelnut')
) v(n, note)
JOIN flavour_notes f ON f.note = v.note;
