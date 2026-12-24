-- DZ 3 / Chapter 4: exercises 2, 4, 8, 12, 15, 21, 30, 33, 35.
-- Temporary tables disappear when this session ends.
SET search_path = bookings, public;

-- Exercise 2: NUMERIC without an explicit precision or scale.
CREATE TEMP TABLE test_numeric_hw (
    measurement numeric,
    description text
);
INSERT INTO test_numeric_hw VALUES
    (1234567890.0987654321, 'many digits before and after the decimal point'),
    (1.5, 'simple decimal'),
    (0.12345678901234567890, 'long fractional part'),
    (1234567890, 'integer value');
SELECT measurement, description, pg_typeof(measurement)
FROM test_numeric_hw
ORDER BY measurement;

-- Exercise 4: floating-point range and rounding.
SELECT '5e-324'::double precision > '4e-324'::double precision AS greater_than;
SELECT '5e-324'::double precision AS very_small_a,
       '4e-324'::double precision AS very_small_b,
       '5e-324'::double precision = '4e-324'::double precision
           AS equal_after_rounding;
SELECT '3.4028235e38'::real AS near_max_real,
       '1.7976931348623157e308'::double precision AS near_max_double;

-- Exercise 8: manually supplied SERIAL value does not advance its sequence.
CREATE TEMP TABLE test_serial_hw (
    id serial PRIMARY KEY,
    name text NOT NULL
);
INSERT INTO test_serial_hw(name) VALUES ('first row'); -- id = 1
INSERT INTO test_serial_hw(id, name) VALUES (2, 'manually supplied id');
DO $$
BEGIN
    INSERT INTO test_serial_hw(name) VALUES ('expected sequence conflict');
    RAISE NOTICE 'No conflict: sequence state was already advanced.';
EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'Expected conflict: nextval returned the already used id=2.';
END;
$$;
INSERT INTO test_serial_hw(name) VALUES ('after conflict');
INSERT INTO test_serial_hw(name) VALUES ('will be deleted');
DELETE FROM test_serial_hw WHERE name = 'will be deleted';
INSERT INTO test_serial_hw(name) VALUES ('after deletion');
SELECT * FROM test_serial_hw ORDER BY id;

-- Exercise 12: input/output order for date and timestamp via DateStyle.
-- Start explicitly from ISO, DMY so the demo is independent of server defaults.
SET datestyle TO 'ISO, DMY';
SHOW datestyle;

SELECT '18-05-2016'::date AS dmy_date;
SELECT '18-05-2016 12:34:56'::timestamp AS dmy_timestamp;

DO $$
BEGIN
    PERFORM '05-18-2016'::date;
    RAISE NOTICE 'Unexpected success with DMY input.';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Expected parse error for date under DMY: %', SQLERRM;
END;
$$;

DO $$
BEGIN
    PERFORM '05-18-2016'::timestamp;
    RAISE NOTICE 'Unexpected success with DMY timestamp input.';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Expected parse error for timestamp under DMY: %', SQLERRM;
END;
$$;

-- ISO input is accepted independently of DateStyle.
SELECT '2016-05-18'::date AS iso_date,
       '2016-05-18 12:34:56'::timestamp AS iso_timestamp;

SET datestyle TO 'MDY';
SHOW datestyle;

DO $$
BEGIN
    PERFORM '18-05-2016'::date;
    RAISE NOTICE 'Unexpected success with MDY input.';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Expected parse error for date under MDY: %', SQLERRM;
END;
$$;

DO $$
BEGIN
    PERFORM '18-05-2016'::timestamp;
    RAISE NOTICE 'Unexpected success with MDY timestamp input.';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Expected parse error for timestamp under MDY: %', SQLERRM;
END;
$$;

SELECT '05-18-2016'::date AS mdy_date,
       '05-18-2016 12:34:56'::timestamp AS mdy_timestamp;

-- Postgres output style uses the DMY order for both input and output.
SET datestyle TO 'Postgres, DMY';
SHOW datestyle;
SELECT '18-05-2016'::date AS postgres_dmy_date,
       '18-05-2016 12:34:56'::timestamp AS postgres_dmy_timestamp;

-- Restore the original server/session default.
SET datestyle TO DEFAULT;
SHOW datestyle;

-- Exercise 15: exact format masks shown in the textbook.
SELECT to_char(current_timestamp, 'mi:ss') AS minute_and_second;
SELECT to_char(current_timestamp, 'dd') AS day_of_month;
SELECT to_char(current_timestamp, 'yyyy-mm-dd') AS date_iso;

-- Additional combined format example.
SELECT current_timestamp AS original_value,
       to_char(current_timestamp, 'HH24:MI:SS') AS time_24h,
       to_char(current_timestamp, 'DD.MM.YYYY') AS date_ru,
       to_char(current_timestamp, 'YYYY-MM-DD HH24:MI:SS') AS iso_like;

-- Exercise 21: adding a calendar month is not the same as adding 30 days.
SELECT date '2016-01-31' + interval '1 month' AS january_plus_month,
       date '2016-02-29' + interval '1 month' AS february_plus_month;

-- Exercise 30: test all spellings and casts independently, so one error
-- cannot abort the remaining cases.
CREATE TEMP TABLE test_bool_hw (a boolean, b text);
DO $$
DECLARE
    v_sql text;
BEGIN
    FOREACH v_sql IN ARRAY ARRAY[
        $q$INSERT INTO test_bool_hw VALUES ( TRUE, 'yes' )$q$,
        $q$INSERT INTO test_bool_hw VALUES ( yes, 'yes' )$q$,
        $q$INSERT INTO test_bool_hw VALUES ( 'yes', true )$q$,
        $q$INSERT INTO test_bool_hw VALUES ( 'yes', TRUE )$q$,
        $q$INSERT INTO test_bool_hw VALUES ( '1', 'true' )$q$,
        $q$INSERT INTO test_bool_hw VALUES ( 1, 'true' )$q$,
        $q$INSERT INTO test_bool_hw VALUES ( 't', 'true' )$q$,
        $q$INSERT INTO test_bool_hw VALUES ( 't', truth )$q$,
        $q$INSERT INTO test_bool_hw VALUES ( true, true )$q$,
        $q$INSERT INTO test_bool_hw VALUES ( 1::boolean, 'true' )$q$,
        $q$INSERT INTO test_bool_hw VALUES ( 111::boolean, 'true' )$q$
    ]
    LOOP
        BEGIN
            EXECUTE v_sql;
            RAISE NOTICE 'OK: %', v_sql;
        EXCEPTION WHEN OTHERS THEN
            RAISE NOTICE 'ERROR [%]: %; query: %', SQLSTATE, SQLERRM, v_sql;
        END;
    END LOOP;
END;
$$;
SELECT * FROM test_bool_hw;

-- Exercise 33: a complete setup of a two-dimensional array.
CREATE TEMP TABLE pilots_2d_hw (
    pilot_name text PRIMARY KEY,
    schedule integer[],
    meal text[][]
);
INSERT INTO pilots_2d_hw VALUES
('Ivan',  '{1,3,5,6,7}'::integer[],
 '{ {"сосиска","макароны","кофе"}, {"котлета","каша","кофе"}, {"сосиска","каша","кофе"}, {"котлета","каша","чай"} }'::text[][]),
('Petr',  '{1,2,5,7}'::integer[],
 '{ {"котлета","каша","кофе"}, {"сосиска","макароны","чай"}, {"котлета","каша","чай"}, {"сосиска","каша","кофе"} }'::text[][]),
('Pavel', '{2,5}'::integer[],
 '{ {"сосиска","каша","кофе"}, {"котлета","макароны","чай"}, {"сосиска","макароны","кофе"}, {"котлета","каша","чай"} }'::text[][]),
('Boris', '{3,5,6}'::integer[],
 '{ {"котлета","каша","чай"}, {"сосиска","макароны","кофе"}, {"котлета","каша","кофе"}, {"сосиска","каша","чай"} }'::text[][]);

SELECT pilot_name, schedule,
       meal[1][1] AS meal_day1,
       meal[2][1] AS meal_day2,
       meal[3][1] AS meal_day3,
       meal[4][1] AS meal_day4
FROM pilots_2d_hw
ORDER BY pilot_name;

UPDATE pilots_2d_hw
SET meal[1][1] = 'йогурт'
WHERE pilot_name = 'Ivan';

SELECT pilot_name, meal
FROM pilots_2d_hw
ORDER BY pilot_name;

-- Exercise 35: add a new key and value to an existing JSONB object.
SELECT '{ "sports": "хоккей" }'::jsonb
       || '{ "trips": 5 }'::jsonb AS added_key;

-- Additional behavior: a same-named top-level key from the right-hand object
-- replaces the value from the left-hand object.
SELECT '{"model":"A320", "range":6100}'::jsonb
       || '{"range":6300, "winglets":true}'::jsonb AS merged_jsonb;
SELECT '{"features":["wifi"]}'::jsonb
       || '{"features":["usb"]}'::jsonb AS arrays_are_replaced_at_top_level;
