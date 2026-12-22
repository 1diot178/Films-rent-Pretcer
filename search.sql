-- Запрос 1. Список экземпляров для кассира: название фильма и инвентарный номер.
-- Входных значений нет, берём первые 10 строк.
-- Порядок: по названию фильма, при совпадении названия по copy_id.
-- Ожидаю 10 строк, первая: «Белая комната», DVD-011; у «Города на воде» два диска, DVD-003 идёт раньше DVD-004.
SELECT c.copy_id,
       m.title,
       c.inventory_code,
       c.condition
FROM copies c
JOIN movies m ON m.movie_id = c.movie_id
ORDER BY m.title, c.copy_id
LIMIT 10;


-- Запрос 2. Поиск свободных дисков по части названия.
-- Свободным считаем диск без открытой выдачи (returned_at IS NULL) и не в состоянии «damaged».
-- Набор А: фрагмент «город». Ожидаю две строки: «Город на воде», DVD-004 (DVD-003 сейчас на руках) и «Код города», DVD-020.
SELECT m.title,
       c.inventory_code,
       c.condition
FROM movies m
JOIN copies c ON c.movie_id = m.movie_id
WHERE m.title ILIKE '%город%'
  AND c.condition <> 'damaged'
  AND NOT EXISTS (
      SELECT 1
      FROM booking_items bi
      WHERE bi.copy_id = c.copy_id
        AND bi.returned_at IS NULL
  )
ORDER BY m.title, c.inventory_code;

-- Набор Б: фрагмент «ветер». Ожидаю 0 строк: оба диска «Северного ветра» и диск «Песка и ветра» сейчас на руках.
SELECT m.title,
       c.inventory_code,
       c.condition
FROM movies m
JOIN copies c ON c.movie_id = m.movie_id
WHERE m.title ILIKE '%ветер%'
  AND c.condition <> 'damaged'
  AND NOT EXISTS (
      SELECT 1
      FROM booking_items bi
      WHERE bi.copy_id = c.copy_id
        AND bi.returned_at IS NULL
  )
ORDER BY m.title, c.inventory_code;


-- Запрос 3. Операции за декабрь 2026 с длительностью и статусом.
-- Контрольная дата 2026-12-21. Для открытой выдачи (returned_at IS NULL) длительность считаю до неё,
-- для возвращённой до даты возврата. Текст даты возврата подставляю через COALESCE.
-- Ожидаю 11 строк: 4 со статусом «Возвращён» и 7 открытых, из них 4 «Просрочено».
-- Для страницы в ДЗ 7 беру строки со статусом «На руках» и «Просрочено» (7 строк).
SELECT b.booking_id,
       cu.full_name,
       m.title,
       c.inventory_code,
       b.booked_at,
       b.due_date,
       COALESCE(to_char(bi.returned_at, 'DD.MM.YYYY'), 'не возвращён') AS returned_text,
       COALESCE(bi.returned_at, DATE '2026-12-21') - b.booked_at AS days_out,
       CASE
           WHEN bi.returned_at IS NOT NULL THEN 'Возвращён'
           WHEN b.due_date < DATE '2026-12-21' THEN 'Просрочено'
           ELSE 'На руках'
       END AS status
FROM booking_items bi
JOIN bookings b ON b.booking_id = bi.booking_id
JOIN customers cu ON cu.customer_id = b.customer_id
JOIN copies c ON c.copy_id = bi.copy_id
JOIN movies m ON m.movie_id = c.movie_id
WHERE b.booked_at >= DATE '2026-12-01'
AND b.booked_at < DATE '2027-01-01'
ORDER BY b.due_date, b.booking_id, c.copy_id;
