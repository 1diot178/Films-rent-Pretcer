DROP TABLE IF EXISTS booking_items;
DROP TABLE IF EXISTS bookings;
DROP TABLE IF EXISTS copies;
DROP TABLE IF EXISTS movies;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS employees;

CREATE TABLE movies (
    movie_id SERIAL PRIMARY KEY,
    title VARCHAR(150) NOT NULL,
    release_year INT NOT NULL CHECK (release_year BETWEEN 1888 AND 2100),
    genre VARCHAR(50) NOT NULL
);

CREATE TABLE copies (
    copy_id SERIAL PRIMARY KEY,
    movie_id INT NOT NULL REFERENCES movies (movie_id),
    inventory_code VARCHAR(20) NOT NULL UNIQUE,
    condition VARCHAR(20) NOT NULL DEFAULT 'good'
        CHECK (condition IN ('new', 'good', 'worn', 'damaged'))
);

CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20) NOT NULL UNIQUE
);

CREATE TABLE employees (
    employee_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    position VARCHAR(50) NOT NULL
);

CREATE TABLE bookings (
    booking_id SERIAL PRIMARY KEY,
    customer_id INT NOT NULL REFERENCES customers (customer_id),
    employee_id INT NOT NULL REFERENCES employees (employee_id),
    booked_at DATE NOT NULL DEFAULT CURRENT_DATE,
    due_date DATE NOT NULL,
    CHECK (due_date >= booked_at)
);

CREATE TABLE booking_items (
    booking_id INT NOT NULL REFERENCES bookings (booking_id) ON DELETE CASCADE,
    copy_id INT NOT NULL REFERENCES copies (copy_id),
    returned_at DATE,
    PRIMARY KEY (booking_id, copy_id)
);
-- Один экземпляр не может одновременно находиться в двух открытых выдачах.
CREATE UNIQUE INDEX booking_items_one_open_copy
ON booking_items (copy_id)
WHERE returned_at IS NULL;
