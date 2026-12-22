SELECT COUNT(*) AS movies_before FROM movies;
\copy movies (title, release_year, genre) FROM 'new_movies.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
SELECT COUNT(*) AS movies_after FROM movies;

\copy (SELECT cu.full_name, m.title, c.inventory_code, b.due_date FROM booking_items bi JOIN bookings b ON b.booking_id = bi.booking_id JOIN customers cu ON cu.customer_id = b.customer_id JOIN copies c ON c.copy_id = bi.copy_id JOIN movies m ON m.movie_id = c.movie_id WHERE bi.returned_at IS NULL ORDER BY b.due_date) TO 'open_rentals.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')


-- Экспорт отчёта по срокам из reports.sql (снимок на 22.12.2026).
\copy (SELECT b.booking_id, cu.full_name, m.title, c.inventory_code, b.booked_at, b.due_date, t.control_date, bi.returned_at, GREATEST(t.control_date - b.due_date, 0) AS days_overdue, CASE WHEN b.due_date < t.control_date THEN 'Просрочено' ELSE 'На руках' END AS status FROM bookings b JOIN booking_items bi ON bi.booking_id = b.booking_id JOIN customers cu ON cu.customer_id = b.customer_id JOIN copies c ON c.copy_id = bi.copy_id JOIN movies m ON m.movie_id = c.movie_id CROSS JOIN (SELECT DATE '2026-12-22' AS control_date) t WHERE b.booked_at <= t.control_date AND (bi.returned_at IS NULL OR bi.returned_at > t.control_date) ORDER BY b.due_date, b.booking_id, c.inventory_code DESC) TO 'report_deadlines.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')