-- DZ 4 / Chapter 5: exercises 2, 9, 17, 18.
SET search_path = bookings, public;
CREATE SCHEMA IF NOT EXISTS homework;

-- Exercise 2: table-level CHECK depending on the assessment form.
DROP TABLE IF EXISTS homework.hw_progress CASCADE;
DROP TABLE IF EXISTS homework.hw_students CASCADE;

CREATE TABLE homework.hw_students (
    record_book numeric(5) PRIMARY KEY,
    name text NOT NULL,
    doc_ser numeric(4),
    doc_num numeric(6)
);

INSERT INTO homework.hw_students (record_book, name)
VALUES (12300, 'Иванов Иван'),
       (12301, 'Петров Петр'),
       (12302, 'Сидоров Сидор');

CREATE TABLE homework.hw_progress (
    record_book numeric(5) NOT NULL
        REFERENCES homework.hw_students(record_book),
    subject text NOT NULL,
    acad_year text NOT NULL,
    term numeric(1) NOT NULL CHECK (term IN (1, 2)),
    mark numeric(1) NOT NULL DEFAULT 5,
    CONSTRAINT hw_progress_mark_old_check
        CHECK (mark >= 3 AND mark <= 5),
    PRIMARY KEY (record_book, subject, acad_year, term)
);

-- Add test_form. Mark is still restricted by the old mark-only constraint.
ALTER TABLE homework.hw_progress
    ADD COLUMN test_form text NOT NULL DEFAULT 'экзамен'
    CHECK (test_form IN ('экзамен', 'зачет'));

-- Add the requested table-level constraint: allowed mark depends on test_form.
ALTER TABLE homework.hw_progress
    ADD CONSTRAINT hw_progress_mark_by_form CHECK (
        (test_form = 'экзамен' AND mark IN (3, 4, 5))
        OR
        (test_form = 'зачет' AND mark IN (0, 1))
    );

-- Valid exam row.
INSERT INTO homework.hw_progress
    (record_book, subject, acad_year, term, mark, test_form)
VALUES (12300, 'Физика', '2024/2025', 1, 5, 'экзамен');

-- A valid зачёт mark is rejected by the old mark-only CHECK.
DO $$
BEGIN
    INSERT INTO homework.hw_progress
        (record_book, subject, acad_year, term, mark, test_form)
    VALUES (12301, 'Физика', '2024/2025', 1, 1, 'зачет');
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'Expected: old CHECK (3..5) rejects a valid зачёт mark.';
END;
$$;

-- Remove the conflicting old constraint; the new table-level rule remains.
ALTER TABLE homework.hw_progress
    DROP CONSTRAINT hw_progress_mark_old_check;

-- The same valid зачёт row now succeeds.
INSERT INTO homework.hw_progress
    (record_book, subject, acad_year, term, mark, test_form)
VALUES (12301, 'Физика', '2024/2025', 1, 1, 'зачет');

-- The new rule rejects an invalid grade for a зачёт.
DO $$
BEGIN
    INSERT INTO homework.hw_progress
        (record_book, subject, acad_year, term, mark, test_form)
    VALUES (12302, 'Физика', '2024/2025', 1, 5, 'зачет');
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'Expected: new CHECK rejects mark=5 for a зачёт.';
END;
$$;

SELECT * FROM homework.hw_progress ORDER BY record_book, subject, acad_year, term;

-- Exercise 9: NOT NULL and CHECK for an empty student name.
-- Drop the progress table first because it references the student table.
DROP TABLE IF EXISTS homework.hw_progress CASCADE;
DROP TABLE IF EXISTS homework.hw_students;
CREATE TABLE homework.hw_students (
    record_book numeric(5) PRIMARY KEY,
    name text NOT NULL,
    doc_ser numeric(4),
    doc_num numeric(6)
);

-- An empty string is not SQL NULL: NOT NULL alone allows this INSERT.
INSERT INTO homework.hw_students (record_book, name, doc_ser, doc_num)
VALUES (12300, '', 0402, 543281);

SELECT record_book, quote_nullable(name) AS name, length(name) AS name_length
FROM homework.hw_students;

-- Add the exact CHECK suggested by the textbook.
DELETE FROM homework.hw_students;
ALTER TABLE homework.hw_students
    ADD CONSTRAINT hw_students_name_nonempty CHECK (name <> '');

DO $$
BEGIN
    INSERT INTO homework.hw_students (record_book, name, doc_ser, doc_num)
    VALUES (12300, '', 0402, 543281);
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'Expected: CHECK (name <> '''') rejects an empty string.';
END;
$$;

-- The book asks to try one and two spaces. These are not empty strings.
INSERT INTO homework.hw_students (record_book, name, doc_ser, doc_num)
VALUES (12346, ' ', 0406, 112233),
       (12347, '  ', 0407, 112234);

SELECT record_book, quote_nullable(name) AS name, length(name) AS name_length
FROM homework.hw_students
ORDER BY record_book;

-- Optional stricter design: reject whitespace-only values as well.
DELETE FROM homework.hw_students;
ALTER TABLE homework.hw_students
    ADD CONSTRAINT hw_students_name_nonblank CHECK (btrim(name) <> '');

INSERT INTO homework.hw_students (record_book, name, doc_ser, doc_num)
VALUES (12348, 'Анна', 0408, 112235);

DO $$
BEGIN
    INSERT INTO homework.hw_students (record_book, name, doc_ser, doc_num)
    VALUES (12349, '   ', 0409, 112236);
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'Expected: btrim CHECK rejects whitespace-only text.';
END;
$$;

SELECT record_book, quote_nullable(name) AS name, length(name) AS name_length
FROM homework.hw_students
ORDER BY record_book;

-- Exercise 17: views expose appropriate logical subsets of information.
CREATE OR REPLACE VIEW homework.hw_pilot_flight_schedule AS
SELECT flight_id, flight_no, scheduled_departure, scheduled_arrival,
       departure_airport, arrival_airport, aircraft_code
FROM bookings.flights_v;

CREATE OR REPLACE VIEW homework.hw_dispatcher_flight_status AS
SELECT flight_id, flight_no, status, scheduled_departure, scheduled_arrival,
       actual_departure, actual_arrival, departure_airport, arrival_airport,
       aircraft_code
FROM bookings.flights_v;

CREATE OR REPLACE VIEW homework.hw_passenger_ticket_info AS
SELECT t.ticket_no, t.passenger_name, tf.flight_id,
       tf.fare_conditions, tf.amount
FROM bookings.tickets AS t
JOIN bookings.ticket_flights AS tf ON tf.ticket_no = t.ticket_no;

CREATE OR REPLACE VIEW homework.hw_cashier_booking_summary AS
SELECT b.book_ref, b.book_date, b.total_amount,
       count(t.ticket_no) AS tickets_count
FROM bookings.bookings AS b
LEFT JOIN bookings.tickets AS t ON t.book_ref = tf.book_ref
GROUP BY b.book_ref, b.book_date, b.total_amount;

-- Explicit vertical and horizontal view examples.
CREATE OR REPLACE VIEW homework.hw_airport_names AS
SELECT airport_code, airport_name, city
FROM bookings.airports;

CREATE OR REPLACE VIEW homework.hw_siberian_airports AS
SELECT *
FROM bookings.airports
WHERE city IN ('Новосибирск', 'Кемерово');

-- Check the views with sample rows.
SELECT * FROM homework.hw_pilot_flight_schedule ORDER BY flight_id LIMIT 1;
SELECT * FROM homework.hw_dispatcher_flight_status ORDER BY flight_id LIMIT 1;
SELECT * FROM homework.hw_passenger_ticket_info ORDER BY ticket_no, flight_id LIMIT 1;
SELECT * FROM homework.hw_cashier_booking_summary ORDER BY book_ref LIMIT 1;
SELECT * FROM homework.hw_airport_names ORDER BY airport_code LIMIT 1;
SELECT * FROM homework.hw_siberian_airports ORDER BY airport_code LIMIT 1;

-- Views restrict columns/shape, not the identity of the current user.
-- Production passenger-specific access must also use roles/privileges and RLS.

-- Exercise 18: alter aircrafts in a transaction, update JSONB, inspect, then roll back.
BEGIN;
ALTER TABLE bookings.aircrafts
    ADD COLUMN IF NOT EXISTS specifications jsonb;

UPDATE bookings.aircrafts
SET specifications = '{
    "crew": 2,
    "engines": {"type": "IAE V2500", "num": 2}
}'::jsonb
WHERE aircraft_code = '320';

SELECT model, specifications
FROM bookings.aircrafts
WHERE aircraft_code = '320';

SELECT model, specifications -> 'engines' AS engines
FROM bookings.aircrafts
WHERE aircraft_code = '320';

SELECT model, specifications #> '{engines, type}' AS engine_type
FROM bookings.aircrafts
WHERE aircraft_code = '320';
ROLLBACK;
