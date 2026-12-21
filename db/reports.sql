SELECT e.full_name,
       COUNT(DISTINCT b.booking_id) AS bookings_count,
       COUNT(bi.copy_id) AS discs_count
FROM employees e
LEFT JOIN bookings b ON b.employee_id = e.employee_id
    AND b.booked_at >= DATE '2026-11-01'
    AND b.booked_at < DATE '2026-12-01'
LEFT JOIN booking_items bi ON bi.booking_id = b.booking_id
GROUP BY e.employee_id, e.full_name
ORDER BY bookings_count DESC, e.full_name;

SELECT date_trunc('month', booked_at)::date AS month,
       COUNT(*) AS bookings_count
FROM bookings
GROUP BY date_trunc('month', booked_at)
ORDER BY month;

SELECT cu.full_name,
       COUNT(bi.copy_id) AS discs_taken
FROM customers cu
JOIN bookings b ON b.customer_id = cu.customer_id
JOIN booking_items bi ON bi.booking_id = b.booking_id
GROUP BY cu.customer_id, cu.full_name
HAVING COUNT(bi.copy_id) > (
    SELECT (SELECT COUNT(*) FROM booking_items)::numeric
           / (SELECT COUNT(*) FROM customers)
)
ORDER BY discs_taken DESC, cu.full_name;

SELECT b.booked_at AS event_date,
       'Выдача' AS event_type,
       cu.full_name,
       m.title
FROM booking_items bi
JOIN bookings b ON b.booking_id = bi.booking_id
JOIN customers cu ON cu.customer_id = b.customer_id
JOIN copies c ON c.copy_id = bi.copy_id
JOIN movies m ON m.movie_id = c.movie_id
WHERE b.booked_at >= DATE '2026-11-01' AND b.booked_at < DATE '2026-12-01'
UNION ALL
SELECT bi.returned_at,
       'Возврат',
       cu.full_name,
       m.title
FROM booking_items bi
JOIN bookings b ON b.booking_id = bi.booking_id
JOIN customers cu ON cu.customer_id = b.customer_id
JOIN copies c ON c.copy_id = bi.copy_id
JOIN movies m ON m.movie_id = c.movie_id
WHERE bi.returned_at >= DATE '2026-11-01' AND bi.returned_at < DATE '2026-12-01'
ORDER BY event_date, event_type;
