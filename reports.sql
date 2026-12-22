-- ДЗ 4. Контрольные результаты получены на seed.sql в PostgreSQL 19.
-- 1. Итоги за ноябрь: первая Ольга Миронова, 5 броней и 6 дисков.
-- 2. По месяцам (HAVING >= 2): ноябрь 12, декабрь 9; октябрь исключён.
-- 3. Клиенты выше среднего: 5 клиентов, первый Иван Петров (4 диска).
-- 4. Лента выдач и возвратов за ноябрь: 25 событий.
-- 5. Сроки на 22.12.2026: 8 строк, 6 просрочено и 2 на руках.
-- Кто оформил больше всего броней в ноябре? Ольга Миронова, 5 броней и 6 дисков.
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

-- В каких месяцах IV квартала оформлено хотя бы две брони? Ноябрь 12, декабрь 9.
SELECT date_trunc('month', booked_at)::date AS month,
       COUNT(*) AS bookings_count
FROM bookings
WHERE booked_at >= DATE '2026-10-01' AND booked_at < DATE '2027-01-01'
GROUP BY date_trunc('month', booked_at)
HAVING COUNT(*) >= 2
ORDER BY month;

-- Кто взял больше дисков, чем в среднем по клиентам? Пять клиентов, лидер Иван Петров (4).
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

-- Какие события произошли в ноябре? 13 выдач и 12 возвратов.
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

-- Отчёт по срокам на контрольную дату 22.12.2026; источник таблицы ДЗ7.
-- Какие диски ещё не вернули? 8 дисков, включая DVD-009 (22 − 15 = 7 дней просрочки).
SELECT b.booking_id, cu.full_name, m.title, c.inventory_code,
b.booked_at, b.due_date, t.control_date, bi.returned_at,
GREATEST(t.control_date - b.due_date, 0) AS days_overdue,
CASE WHEN b.due_date < t.control_date THEN 'Просрочено'
ELSE 'На руках' END AS status
FROM bookings b
JOIN booking_items bi ON bi.booking_id = b.booking_id
JOIN customers cu ON cu.customer_id = b.customer_id
JOIN copies c ON c.copy_id = bi.copy_id
JOIN movies m ON m.movie_id = c.movie_id
CROSS JOIN (SELECT DATE '2026-12-22' AS control_date) t
WHERE b.booked_at <= t.control_date
AND (bi.returned_at IS NULL OR bi.returned_at > t.control_date)
ORDER BY b.due_date, b.booking_id, c.inventory_code DESC;
-- Контроль после schema.sql и seed.sql: 8 строк, 6 просрочены, 2 на руках.
-- DVD-018: 12 дней; DVD-019: 11; DVD-009: 7 (возврат 24.12); DVD-001 и DVD-021: по 5; DVD-002: 1.
-- DVD-003 и DVD-005: 0 дней. Страница использует те же строки как фиксированный снимок.
