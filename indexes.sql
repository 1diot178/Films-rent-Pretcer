-- ДЗ6: нагрузочная копия отчёта 1 из reports.sql. Запускать на тестовой БД.
DROP TABLE IF EXISTS booking_items_load;
DROP TABLE IF EXISTS bookings_load;
CREATE TABLE bookings_load AS
SELECT g AS booking_id, (g % 20 + 1) AS employee_id,
DATE '2025-01-01' + (g % 730) AS booked_at
FROM generate_series(1, 200000) AS g;
CREATE TABLE booking_items_load AS
SELECT g AS booking_id, (g % 24 + 1) AS copy_id
FROM generate_series(1, 200000) AS g;
ANALYZE bookings_load;
ANALYZE booking_items_load;
-- До индекса: отчёт 1, таблицы заменены на нагрузочные.
EXPLAIN (ANALYZE, BUFFERS)
SELECT e.full_name, COUNT(DISTINCT b.booking_id) AS bookings_count, COUNT(bi.copy_id) AS discs_count
FROM employees e
LEFT JOIN bookings_load b ON b.employee_id = e.employee_id
AND b.booked_at >= DATE '2026-11-01' AND b.booked_at < DATE '2026-12-01'
LEFT JOIN booking_items_load bi ON bi.booking_id = b.booking_id
GROUP BY e.employee_id, e.full_name
ORDER BY bookings_count DESC, e.full_name;
CREATE INDEX idx_bookings_load_booked_at ON bookings_load (booked_at);
ANALYZE bookings_load;
-- После индекса: тот же запрос.
EXPLAIN (ANALYZE, BUFFERS)
SELECT e.full_name, COUNT(DISTINCT b.booking_id) AS bookings_count, COUNT(bi.copy_id) AS discs_count
FROM employees e
LEFT JOIN bookings_load b ON b.employee_id = e.employee_id
AND b.booked_at >= DATE '2026-11-01' AND b.booked_at < DATE '2026-12-01'
LEFT JOIN booking_items_load bi ON bi.booking_id = b.booking_id
GROUP BY e.employee_id, e.full_name
ORDER BY bookings_count DESC, e.full_name;
CREATE INDEX IF NOT EXISTS idx_bookings_booked_at ON bookings (booked_at);