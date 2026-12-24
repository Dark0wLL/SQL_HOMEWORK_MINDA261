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

-- Exercise 8: number of routes served by each aircraft type.
-- Correlated-subquery version.
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT a.aircraft_code AS a_code,
       a.model,
       (SELECT count(r.aircraft_code)
        FROM bookings.routes AS r
        WHERE r.aircraft_code = a.aircraft_code) AS num_routes
FROM bookings.aircrafts AS a
GROUP BY 1, 2
ORDER BY 3 DESC;

-- Equivalent LEFT OUTER JOIN version. COUNT(r.aircraft_code), not COUNT(*),
-- returns zero for an aircraft type with no matching routes.
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT a.aircraft_code AS a_code,
       a.model,
       count(r.aircraft_code) AS num_routes
FROM bookings.aircrafts AS a
LEFT OUTER JOIN bookings.routes AS r
    ON r.aircraft_code = a.aircraft_code
GROUP BY 1, 2
ORDER BY 3 DESC;

RESET jit;
