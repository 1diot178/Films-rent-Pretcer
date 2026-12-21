-- Проверочный запрос: брони клиентов 19 (Роман Тихонов) и 20 (Дарья Киселёва) с дисками.
-- Его выполняю до и после каждого сценария.
SELECT b.booking_id, cu.full_name, c.inventory_code
FROM bookings b
JOIN customers cu ON cu.customer_id = b.customer_id
LEFT JOIN booking_items bi ON bi.booking_id = b.booking_id
LEFT JOIN copies c ON c.copy_id = bi.copy_id
WHERE b.customer_id IN (19, 20)
ORDER BY b.booking_id, c.inventory_code;


-- Сценарий А. Все шаги успешны: бронь Романа Тихонова и два диска (DVD-022, DVD-023).
BEGIN;

INSERT INTO bookings (customer_id, employee_id, booked_at, due_date)
VALUES (19, 2, CURRENT_DATE, CURRENT_DATE + 7);

INSERT INTO booking_items (booking_id, copy_id)
VALUES (currval(pg_get_serial_sequence('bookings', 'booking_id')), 22),
       (currval(pg_get_serial_sequence('bookings', 'booking_id')), 23);

COMMIT;

-- Проверка после COMMIT: должна быть бронь клиента 19 и две позиции.
SELECT b.booking_id, cu.full_name, c.inventory_code
FROM bookings b
JOIN customers cu ON cu.customer_id = b.customer_id
LEFT JOIN booking_items bi ON bi.booking_id = b.booking_id
LEFT JOIN copies c ON c.copy_id = bi.copy_id
WHERE b.customer_id IN (19, 20)
ORDER BY b.booking_id, c.inventory_code;


-- Сценарий Б. Ошибка после первого шага: бронь Дарьи Киселёвой, второй диск не существует.
-- Выполняю по шагам в одной вкладке Query Tool.

-- Шаг 1. Начало транзакции и первое изменение с корректными данными.
BEGIN;

INSERT INTO bookings (customer_id, employee_id, booked_at, due_date)
VALUES (20, 2, CURRENT_DATE, CURRENT_DATE + 7);

-- Шаг 2. Первая позиция брони (DVD-024) и проверка: бронь клиента 20 видна внутри транзакции.
INSERT INTO booking_items (booking_id, copy_id)
VALUES (currval(pg_get_serial_sequence('bookings', 'booking_id')), 24);

SELECT b.booking_id, cu.full_name, c.inventory_code
FROM bookings b
JOIN customers cu ON cu.customer_id = b.customer_id
LEFT JOIN booking_items bi ON bi.booking_id = b.booking_id
LEFT JOIN copies c ON c.copy_id = bi.copy_id
WHERE b.customer_id IN (19, 20)
ORDER BY b.booking_id, c.inventory_code;

-- Шаг 3. Вторая позиция с несуществующим экземпляром 999. Ожидаю ошибку внешнего ключа.
INSERT INTO booking_items (booking_id, copy_id)
VALUES (currval(pg_get_serial_sequence('bookings', 'booking_id')), 999);

-- Шаг 4. Отдельной командой откатываю транзакцию.
ROLLBACK;

-- Шаг 5. Проверка после отката: брони клиента 20 нет, остались только записи сценария А.
SELECT b.booking_id, cu.full_name, c.inventory_code
FROM bookings b
JOIN customers cu ON cu.customer_id = b.customer_id
LEFT JOIN booking_items bi ON bi.booking_id = b.booking_id
LEFT JOIN copies c ON c.copy_id = bi.copy_id
WHERE b.customer_id IN (19, 20)
ORDER BY b.booking_id, c.inventory_code;
