CREATE OR REPLACE VIEW pixels.weekday_averages AS
SELECT year(date) AS year, month(date) AS month, isodow(date) AS weekday,
       round(avg(value), 1) AS average, count(*) AS entries
FROM days
GROUP BY year(date), month(date), isodow(date);
