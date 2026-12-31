CREATE OR REPLACE VIEW pixels.good_streaks AS
SELECT year, count(*) AS length, min(date) AS start_date, max(date) AS end_date
FROM (
    SELECT date, year(date) AS year,
           date - CAST(row_number() OVER (PARTITION BY year(date) ORDER BY date) AS INTEGER) AS island
    FROM days
    WHERE value >= 4
)
GROUP BY year, island;
