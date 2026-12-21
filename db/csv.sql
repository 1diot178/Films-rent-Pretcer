\copy movies (title, release_year, genre) FROM 'data/new_movies.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

\copy (SELECT cu.full_name, m.title, c.inventory_code, b.due_date FROM booking_items bi JOIN bookings b ON b.booking_id = bi.booking_id JOIN customers cu ON cu.customer_id = b.customer_id JOIN copies c ON c.copy_id = bi.copy_id JOIN movies m ON m.movie_id = c.movie_id WHERE bi.returned_at IS NULL ORDER BY b.due_date) TO 'data/open_rentals.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
