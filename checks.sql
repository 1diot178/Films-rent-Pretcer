INSERT INTO booking_items (booking_id, copy_id) VALUES (1, 999);

INSERT INTO customers (customer_id, full_name, phone) VALUES (100, 'Тест Дубль', '+79001000001');


-- На seed.sql: SQLSTATE 23505, booking_items_one_open_copy; copy_id=1 уже выдан.
INSERT INTO booking_items (booking_id, copy_id) VALUES (2, 1);