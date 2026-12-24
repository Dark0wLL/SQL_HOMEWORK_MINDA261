-- DZ 10 / Exercise 18: cursor with WHERE CURRENT OF.
-- Run in database demo. The temp table lasts only for this psql session.
SET search_path = bookings, public;

CREATE SCHEMA IF NOT EXISTS homework;
DROP FUNCTION IF EXISTS homework.hw_mark_long_range_aircrafts();

CREATE TEMP TABLE hw_aircrafts_cursor AS
SELECT * FROM bookings.aircrafts;

ALTER TABLE pg_temp.hw_aircrafts_cursor
ADD COLUMN bin_column text;

CREATE OR REPLACE FUNCTION homework.hw_mark_long_range_aircrafts()
RETURNS void
LANGUAGE plpgsql
AS $$
DECLARE
    cur CURSOR FOR
        SELECT *
        FROM pg_temp.hw_aircrafts_cursor
        WHERE range > 5000
        FOR UPDATE;
    rec record;
BEGIN
    OPEN cur;
    LOOP
        FETCH cur INTO rec;
        EXIT WHEN NOT FOUND;

        UPDATE pg_temp.hw_aircrafts_cursor
        SET bin_column = 'yes'
        WHERE CURRENT OF cur;
    END LOOP;
    CLOSE cur;
END;
$$;

SELECT homework.hw_mark_long_range_aircrafts();

SELECT aircraft_code, model, range, bin_column
FROM pg_temp.hw_aircrafts_cursor
ORDER BY range;

DROP FUNCTION homework.hw_mark_long_range_aircrafts();
