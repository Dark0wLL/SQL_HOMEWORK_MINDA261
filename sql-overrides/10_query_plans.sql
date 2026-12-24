-- DZ 9 / Chapter 10: exercises 3, 6, 8.
-- Plans and timing depend on PostgreSQL version, statistics, and cache state.
SET search_path = bookings, public;
SET jit = off;

-- Exercise 3: explicit MATERIALIZED and NOT MATERIALIZED CTE comparison.
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
WITH aircraft_list AS MATERIALIZED (
    SELECT aircraft_code, model, range
    FROM bookings.aircrafts
)
SELECT * FROM aircraft_list
WHERE model ILIKE '%Boeing%';

EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
WITH aircraft_list AS NOT MATERIALIZED (
    SELECT aircraft_code, model, range
    FROM bookings.aircrafts
)
SELECT * FROM aircraft_list
WHERE model ILIKE '%Boeing%';

-- Exercise 6: row_number window function over departures for each flight_no.
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT flight_no,
       scheduled_departure,
       row_number() OVER (
           PARTITION BY flight_no
           ORDER BY scheduled_departure
       ) AS departure_number
FROM bookings.flights;

-- Exercise 8: correlated scalar subquery.
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT a.aircraft_code,
       a.model,
       (SELECT count(*)
        FROM bookings.routes AS r
        WHERE r.aircraft_code = a.aircraft_code) AS routes_count
FROM bookings.aircrafts AS a
ORDER BY a.aircraft_code;

-- Equivalent LEFT JOIN + GROUP BY version.
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT a.aircraft_code,
       a.model,
       count(r.aircraft_code) AS routes_count
FROM bookings.aircrafts AS a
LEFT JOIN bookings.routes AS r USING (aircraft_code)
GROUP BY a.aircraft_code, a.model
ORDER BY a.aircraft_code;

RESET jit;
