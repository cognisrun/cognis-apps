CREATE OR REPLACE VIEW pixels.local_clock AS
SELECT CAST(timezone(value, current_timestamp) AS DATE) AS today
FROM settings
WHERE key = 'timezone';
