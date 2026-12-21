-- Запуск из корня проекта в psql на чистой БД после schema.sql и seed.sql.
-- Ошибка ожидаема: в new_movies_bad.csv год 1800 нарушает CHECK.
\set ON_ERROR_STOP off
SELECT COUNT(*) AS movies_before FROM movies;
\copy movies (title, release_year, genre) FROM 'new_movies_bad.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
SELECT COUNT(*) AS movies_after FROM movies;
-- PostgreSQL 19: ERROR: новая строка в отношении "movies" нарушает ограничение-проверку "movies_release_year_check".
-- SQLSTATE 23514; контекст: COPY movies, строка 3: "Ошибка года,1800,Драма".
-- Контроль на чистом seed: до 22, после 22. COPY не добавил и корректную строку файла.
-- Значение последовательности SERIAL может увеличиться даже при ошибке; строки не изменились.