-- DZ 7 / Chapter 8: exercises 1 and 3.
-- Repeated counts before and after the index make the timing comparison less
-- sensitive to one cold-cache run. Timings are psql client-side observations.
SET search_path = bookings, public;

-- Exercise 1: a UNIQUE index treats NULL values as distinct by default.
CREATE TEMP TABLE unique_null_hw (
    key_part_a text NOT NULL,
    key_part_b text
);
CREATE UNIQUE INDEX unique_null_hw_idx
    ON unique_null_hw (key_part_a, key_part_b);

INSERT INTO unique_null_hw VALUES ('A', NULL), ('A', NULL);
SELECT * FROM unique_null_hw ORDER BY key_part_a, key_part_b NULLS FIRST;

-- On PostgreSQL 15+, NULLS NOT DISTINCT changes this behavior.
CREATE TEMP TABLE unique_null_not_distinct_hw (
    key_part_a text NOT NULL,
    key_part_b text
);
CREATE UNIQUE INDEX unique_null_not_distinct_hw_idx
    ON unique_null_not_distinct_hw (key_part_a, key_part_b) NULLS NOT DISTINCT;
INSERT INTO unique_null_not_distinct_hw VALUES ('A', NULL);
DO $$
BEGIN
    INSERT INTO unique_null_not_distinct_hw VALUES ('A', NULL);
EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'Expected: NULLS NOT DISTINCT treats repeated NULL keys as duplicates.';
END;
$$;

-- Exercise 3: copy the large relation to a temp table and collect statistics.
CREATE TEMP TABLE ticket_flights_hw AS
SELECT ticket_no, flight_id, fare_conditions, amount
FROM bookings.ticket_flights;

ANALYZE ticket_flights_hw;

SELECT fare_conditions, count(*) AS rows_count
FROM ticket_flights_hw
GROUP BY fare_conditions
ORDER BY fare_conditions;

-- Query plans before creating the index.
\echo 'EXERCISE 3: EXPLAIN BEFORE INDEX'
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Comfort';

EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Business';

EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Economy';

-- Three timing observations for each selective count, before the index.
\echo 'EXERCISE 3: THREE COUNT TIMINGS BEFORE INDEX'
\timing on
\echo 'Comfort before index - run 1'
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Comfort';
\echo 'Comfort before index - run 2'
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Comfort';
\echo 'Comfort before index - run 3'
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Comfort';

\echo 'Business before index - run 1'
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Business';
\echo 'Business before index - run 2'
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Business';
\echo 'Business before index - run 3'
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Business';

\echo 'Economy before index - run 1'
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Economy';
\echo 'Economy before index - run 2'
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Economy';
\echo 'Economy before index - run 3'
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Economy';

-- Create and analyze the index.
CREATE INDEX ticket_flights_hw_fare_conditions_idx
    ON ticket_flights_hw (fare_conditions);
ANALYZE ticket_flights_hw;

-- Query plans after creating the index.
\echo 'EXERCISE 3: EXPLAIN AFTER INDEX'
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Comfort';

EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Business';

EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Economy';

-- Three timing observations for each selective count, after the index.
\echo 'EXERCISE 3: THREE COUNT TIMINGS AFTER INDEX'
\echo 'Comfort after index - run 1'
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Comfort';
\echo 'Comfort after index - run 2'
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Comfort';
\echo 'Comfort after index - run 3'
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Comfort';

\echo 'Business after index - run 1'
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Business';
\echo 'Business after index - run 2'
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Business';
\echo 'Business after index - run 3'
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Business';

\echo 'Economy after index - run 1'
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Economy';
\echo 'Economy after index - run 2'
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Economy';
\echo 'Economy after index - run 3'
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Economy';
\timing off
