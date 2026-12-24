-- DZ 5 / Chapter 6: exercises 2, 7, 9, 13, 19, 21, 22, 23.
SET search_path = bookings, public;

-- Exercise 2: passenger names whose surname contains exactly five characters.
SELECT passenger_name
FROM bookings.tickets
WHERE passenger_name LIKE '% _____'
ORDER BY passenger_name
LIMIT 10;

-- Exercise 7: pair cities connected in both directions for Boeing 777-300.
-- The self-join pairs opposite routes; the comparison suppresses the reverse duplicate.
SELECT DISTINCT r.departure_city, r.arrival_city
FROM bookings.routes AS r
JOIN bookings.aircrafts AS a
  ON r.aircraft_code = a.aircraft_code
WHERE a.model = 'Boeing 777-300'
  AND r.departure_city > r.arrival_city
ORDER BY r.departure_city, r.arrival_city;

-- Exercise 9: number of routes from Moscow to Saint Petersburg.
SELECT departure_city, arrival_city, count(*) AS routes_count
FROM bookings.routes
WHERE departure_city = 'Москва'
  AND arrival_city = 'Санкт-Петербург'
GROUP BY departure_city, arrival_city;

-- Exercise 13: list only directions for which no ticket was sold.
-- LEFT JOIN retains flights without ticket_flights; count(tf.flight_id)=0
-- filters those directions. Their MAX/MIN ticket prices are necessarily NULL.
SELECT f.departure_city,
       f.arrival_city,
       max(tf.amount) AS max_ticket_price,
       min(tf.amount) AS min_ticket_price
FROM bookings.flights_v AS f
LEFT JOIN bookings.ticket_flights AS tf USING (flight_id)
GROUP BY f.departure_city, f.arrival_city
HAVING count(tf.flight_id) = 0
ORDER BY f.departure_city, f.arrival_city;

-- Additional control: all directions. NULL prices identify the unsold ones.
SELECT f.departure_city,
       f.arrival_city,
       max(tf.amount) AS max_ticket_price,
       min(tf.amount) AS min_ticket_price
FROM bookings.flights_v AS f
LEFT JOIN bookings.ticket_flights AS tf USING (flight_id)
GROUP BY f.departure_city, f.arrival_city
ORDER BY f.departure_city, f.arrival_city;

-- Exercise 19.1: recursive ranges with iteration number.
WITH RECURSIVE ranges(min_sum, max_sum, level_no) AS (
    VALUES (0::numeric, 100000::numeric, 1),
           (100000::numeric, 200000::numeric, 1),
           (200000::numeric, 300000::numeric, 1)
    UNION ALL
    SELECT min_sum + 100000, max_sum + 100000, level_no + 1
    FROM ranges
    WHERE max_sum < (SELECT max(total_amount) FROM bookings.bookings)
)
SELECT min_sum, max_sum, level_no
FROM ranges
ORDER BY level_no, min_sum;

-- Exercise 19.2: make only the requested change (UNION ALL -> UNION).
-- level_no is retained, so only completely identical rows can be removed.
WITH RECURSIVE ranges(min_sum, max_sum, level_no) AS (
    VALUES (0::numeric, 100000::numeric, 1),
           (100000::numeric, 200000::numeric, 1),
           (200000::numeric, 300000::numeric, 1)
    UNION
    SELECT min_sum + 100000, max_sum + 100000, level_no + 1
    FROM ranges
    WHERE max_sum < (SELECT max(total_amount) FROM bookings.bookings)
)
SELECT min_sum, max_sum, level_no
FROM ranges
ORDER BY level_no, min_sum;

-- Additional comparison: when level_no is deliberately omitted,
-- UNION eliminates repeated range pairs and returns the distinct intervals.
WITH RECURSIVE ranges(min_sum, max_sum) AS (
    VALUES (0::numeric, 100000::numeric),
           (100000::numeric, 200000::numeric),
           (200000::numeric, 300000::numeric)
    UNION
    SELECT min_sum + 100000, max_sum + 100000
    FROM ranges
    WHERE max_sum < (SELECT max(total_amount) FROM bookings.bookings)
)
SELECT min_sum, max_sum
FROM ranges
ORDER BY min_sum;

-- Exercise 21: set difference: cities that do not receive routes from Moscow.
(SELECT city
 FROM bookings.airports
 WHERE city <> 'Москва')
EXCEPT
(SELECT arrival_city
 FROM bookings.routes
 WHERE departure_city = 'Москва')
ORDER BY city;

-- Exercise 22: airports located in cities with more than one airport.
SELECT aa.city, aa.airport_code, aa.airport_name
FROM (
    SELECT city
    FROM bookings.airports
    GROUP BY city
    HAVING count(*) > 1
) AS cities
JOIN bookings.airports AS aa USING (city)
ORDER BY aa.city, aa.airport_name;

-- Exercise 23: ordered pairs of distinct cities.
WITH cities AS (
    SELECT DISTINCT city FROM bookings.airports
)
SELECT count(*) AS ordered_city_pairs
FROM cities AS c1
JOIN cities AS c2 ON c1.city <> c2.city;
