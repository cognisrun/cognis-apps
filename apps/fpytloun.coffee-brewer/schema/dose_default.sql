-- The dose to offer: the latest logged brew of the method, else the recipe's dose, else the
-- method's typical dose. Recipe '' is the method without a chosen recipe.
CREATE OR REPLACE VIEW brewer.dose_default AS
WITH last AS (
    SELECT method, dose FROM brews
    QUALIFY row_number() OVER (PARTITION BY method ORDER BY brewed_at DESC, id DESC) = 1
)
SELECT r.method, r.id AS recipe, coalesce(l.dose, r.dose, t.typical_g) AS dose,
       CASE WHEN l.dose IS NOT NULL THEN 'last' WHEN r.dose IS NOT NULL THEN 'recipe' ELSE 'typical' END AS source
FROM recipes r
JOIN dose_limits t ON t.method = r.method
LEFT JOIN last l ON l.method = r.method
UNION ALL
SELECT t.method, '' AS recipe, coalesce(l.dose, t.typical_g) AS dose,
       CASE WHEN l.dose IS NOT NULL THEN 'last' ELSE 'typical' END AS source
FROM dose_limits t
LEFT JOIN last l ON l.method = t.method;
