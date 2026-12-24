-- DZ 4 / Chapter 5: exercises 2, 9, 17, 18.
SET search_path = bookings, public;
CREATE SCHEMA IF NOT EXISTS homework;

-- Exercise 2: add a table-level rule for marks depending on the test form.
DROP TABLE IF EXISTS homework.hw_progress;
CREATE TABLE homework.hw_progress (
    student_id integer NOT NULL,
    course_code text NOT NULL,
    mark integer NOT NULL,
    CONSTRAINT hw_progress_mark_old_check
        CHECK (mark IN (3, 4, 5)),
    PRIMARY KEY (student_id, course_code)
);

-- Add the assessment form and the new table-level constraint.
ALTER TABLE homework.hw_progress
    ADD COLUMN test_form text NOT NULL DEFAULT 'экзамен';

ALTER TABLE homework.hw_progress
    ADD CONSTRAINT hw_progress_mark_by_form CHECK (
        (test_form = 'экзамен' AND mark IN (3, 4, 5))
        OR
        (test_form = 'зачет' AND mark IN (0, 1))
    );

-- A valid exam row is accepted.
INSERT INTO homework.hw_progress
    (student_id, course_code, test_form, mark)
VALUES (1, 'SQL', 'экзамен', 5);

-- This valid credit row is rejected by the old mark-only constraint.
DO $$
BEGIN
    INSERT INTO homework.hw_progress
        (student_id, course_code, test_form, mark)
    VALUES (2, 'SQL', 'зачет', 1);
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'Expected: the old mark-only CHECK rejects a credit mark.';
END;
$$;

-- Remove the old constraint; the new table-level constraint is sufficient.
ALTER TABLE homework.hw_progress
    DROP CONSTRAINT hw_progress_mark_old_check;

INSERT INTO homework.hw_progress
    (student_id, course_code, test_form, mark)
VALUES (2, 'SQL', 'зачет', 1);

DO $$
BEGIN
    INSERT INTO homework.hw_progress
        (student_id, course_code, test_form, mark)
    VALUES (3, 'SQL', 'зачет', 5);
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'Expected: the new table-level CHECK rejects mark=5 for a credit.';
END;
$$;

SELECT * FROM homework.hw_progress ORDER BY student_id;

-- Exercise 9: NOT NULL permits empty strings; CHECK rejects them.
CREATE TEMP TABLE hw_students_nn (
    student_id integer PRIMARY KEY,
    student_name text NOT NULL
);
INSERT INTO hw_students_nn VALUES (1, '');
SELECT student_id, quote_nullable(student_name) AS student_name,
       length(student_name) AS name_length
FROM hw_students_nn;

-- First refinement from the textbook: reject only the empty string.
CREATE TEMP TABLE hw_students_nonempty (
    student_id integer PRIMARY KEY,
    student_name text NOT NULL CHECK (student_name <> '')
);
INSERT INTO hw_students_nonempty VALUES (1, 'Анна');
DO $$
BEGIN
    INSERT INTO hw_students_nonempty VALUES (2, '');
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'Expected: CHECK (name <> '''') rejected an empty string.';
END;
$$;
-- A string containing spaces is not empty and therefore still passes.
INSERT INTO hw_students_nonempty VALUES (3, ' ');
SELECT student_id, quote_nullable(student_name) AS student_name,
       length(student_name) AS name_length
FROM hw_students_nonempty
ORDER BY student_id;

-- Second refinement: trim whitespace before checking for emptiness.
CREATE TEMP TABLE hw_students_nonblank (
    student_id integer PRIMARY KEY,
    student_name text NOT NULL CHECK (btrim(student_name) <> '')
);
INSERT INTO hw_students_nonblank VALUES (1, 'Анна');
DO $$
BEGIN
    INSERT INTO hw_students_nonblank VALUES (2, '   ');
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'Expected: CHECK with btrim rejected whitespace-only text.';
END;
$$;
SELECT * FROM hw_students_nonblank ORDER BY student_id;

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
JOIN bookings.ticket_flights AS tf USING (ticket_no);

CREATE OR REPLACE VIEW homework.hw_cashier_booking_summary AS
SELECT b.book_ref, b.book_date, b.total_amount,
       count(t.ticket_no) AS tickets_count
FROM bookings.bookings AS b
LEFT JOIN bookings.tickets AS t USING (book_ref)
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
