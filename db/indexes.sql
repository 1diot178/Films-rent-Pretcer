DROP TABLE IF EXISTS bookings_load;

CREATE TABLE bookings_load AS
SELECT g AS booking_id,
       (g % 22 + 1) AS customer_id,
       DATE '2025-01-01' + (g % 700) AS booked_at
FROM generate_series(1, 200000) AS g;

ANALYZE bookings_load;


EXPLAIN ANALYZE
SELECT COUNT(*) FROM bookings_load
WHERE booked_at >= DATE '2026-11-01' AND booked_at < DATE '2026-12-01';


CREATE INDEX idx_bookings_load_booked_at ON bookings_load (booked_at);

ANALYZE bookings_load;


EXPLAIN ANALYZE
SELECT COUNT(*) FROM bookings_load
WHERE booked_at >= DATE '2026-11-01' AND booked_at < DATE '2026-12-01';


CREATE INDEX idx_bookings_booked_at ON bookings (booked_at);
