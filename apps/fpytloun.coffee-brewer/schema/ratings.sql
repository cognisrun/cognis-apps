CREATE OR REPLACE VIEW brewer.ratings_by_recipe AS
SELECT r.id AS recipe, r.name, count(*) AS brews, round(avg(b.rating), 2) AS rating
FROM brews b JOIN recipes r ON r.id = b.recipe
GROUP BY r.id, r.name;
