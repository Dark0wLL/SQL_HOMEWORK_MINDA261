-- DZ 6 / Chapter 7: exercises 1, 2 and 4.
-- All work is performed on homework copies; bookings tables remain unchanged.
CREATE SCHEMA IF NOT EXISTS homework;

-- Exercise 1: the journal timestamp is assigned automatically at INSERT time.
DROP TABLE IF EXISTS homework.hw_aircrafts_tmp;
DROP TABLE IF EXISTS homework.hw_aircrafts_log;
CREATE TABLE homework.hw_aircrafts_tmp AS
SELECT aircraft_code, model, range
FROM bookings.aircrafts
WITH NO DATA;

ALTER TABLE homework.hw_aircrafts_tmp
    ADD PRIMARY KEY (aircraft_code);
ALTER TABLE homework.hw_aircrafts_tmp
    ADD UNIQUE (model);

CREATE TABLE homework.hw_aircrafts_log (
    aircraft_code char(3) NOT NULL,
    model text NOT NULL,
    range integer NOT NULL,
    when_add timestamp NOT NULL DEFAULT current_timestamp,
    operation text NOT NULL
);

-- The when_add column is intentionally omitted: DEFAULT current_timestamp is used.
INSERT INTO homework.hw_aircrafts_log
    (aircraft_code, model, range, operation)
VALUES ('SU9', 'Sukhoi SuperJet-100', 3000, 'INSERT');

SELECT aircraft_code, model, range, when_add, operation
FROM homework.hw_aircrafts_log
ORDER BY when_add;

-- Exercise 2: RETURNING * exposes the inserted aircraft row to the outer query.
-- The outer SELECT adds the timestamp and operation name for the journal.
WITH add_row AS (
    INSERT INTO homework.hw_aircrafts_tmp
    SELECT aircraft_code, model, range
    FROM bookings.aircrafts
    RETURNING *
)
INSERT INTO homework.hw_aircrafts_log
SELECT add_row.aircraft_code,
       add_row.model,
       add_row.range,
       current_timestamp,
       'INSERT'
FROM add_row;

SELECT count(*) AS logged_rows
FROM homework.hw_aircrafts_log;

-- Exercise 4: copy seats, then attempt the same composite key twice.
DROP TABLE IF EXISTS homework.hw_seats_conflict;
CREATE TABLE homework.hw_seats_conflict (
    aircraft_code char(3) NOT NULL,
    seat_no varchar(4) NOT NULL,
    fare_conditions varchar(10) NOT NULL,
    CONSTRAINT hw_seats_conflict_pkey
        PRIMARY KEY (aircraft_code, seat_no)
);

INSERT INTO homework.hw_seats_conflict
SELECT aircraft_code, seat_no, fare_conditions
FROM bookings.seats;

-- Variant 1: name the key columns.
INSERT INTO homework.hw_seats_conflict
    (aircraft_code, seat_no, fare_conditions)
SELECT aircraft_code, seat_no, fare_conditions
FROM bookings.seats
ORDER BY aircraft_code, seat_no
LIMIT 1
ON CONFLICT (aircraft_code, seat_no) DO NOTHING;

-- Variant 2: name the primary-key constraint.
INSERT INTO homework.hw_seats_conflict
    (aircraft_code, seat_no, fare_conditions)
SELECT aircraft_code, seat_no, fare_conditions
FROM bookings.seats
ORDER BY aircraft_code, seat_no
LIMIT 1
ON CONFLICT ON CONSTRAINT hw_seats_conflict_pkey DO NOTHING;

SELECT count(*) AS seat_rows_after_conflicts
FROM homework.hw_seats_conflict;
