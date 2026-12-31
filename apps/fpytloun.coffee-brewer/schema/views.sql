-- Use target_per_gram for any dose; the projection scales each recipe to the dose the app offers.
CREATE OR REPLACE VIEW brewer.recipe_steps_scaled AS
SELECT s.recipe, r.method, r.name, s."at", s.label, s.sub, s."end",
       s.target / r.dose AS target_per_gram,
       d.dose AS dose,
       round(s.target * d.dose / r.dose, 1) AS target,
       round(r.water * d.dose / r.dose, 1) AS water
FROM recipe_steps s
JOIN recipes r ON r.id = s.recipe
JOIN dose_default d ON d.recipe = s.recipe;
