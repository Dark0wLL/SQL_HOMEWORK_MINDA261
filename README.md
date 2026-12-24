# Домашние задания по курсу «Язык SQL» — PostgreSQL

Решения оформлены для проверки прямо на GitHub. **Преподавателю не нужно скачивать проект или запускать SQL:** раскрывая нужное домашнее задание, он видит условие, запрос, результат и пояснение.

Учебная среда по приложенному руководству: PostgreSQL 17/18 и старая демобаза «Авиаперевозки» от 13.10.2016. В руководстве рекомендована малая база demo-small за один месяц.

## Сверка с репозиторием-примером

Сравнил задания и SQL с [AndreyRysistov/PostgresHomework](https://github.com/AndreyRysistov/PostgresHomework). Оформление взято оттуда: отдельный раскрывающийся блок на каждое ДЗ, SQL в моноширинном блоке, сразу под ним — вывод psql.

При этом примеры нельзя копировать без проверки:

- **ДЗ 1 различается.** В старом репозитории-примере это проектирование предметной области склада интернет-магазина. В приложенном руководстве курса 2026 года ДЗ 1 — теоретические вопросы по базам данных. Здесь оставлена формулировка из актуального руководства.
- **ДЗ 2, упражнение 2.** В образце сортировка написана по aircraft_code, хотя условие требует сортировку по range. Здесь исправлено на ORDER BY range DESC.
- **ДЗ 5, упражнение 7.** Для устранения обратных дублей используется сравнение названий городов; это короче и не отбрасывает маршруты без обратного рейса.
- **ДЗ 7, упражнение 1.** В образце неверно объяснено поведение NULL. Обычный UNIQUE-индекс PostgreSQL допускает несколько строк с NULL в ключе; здесь показан правильный результат.
- **ДЗ 8.** Результат DELETE зависит от того, зафиксировала или отменила первая сессия UPDATE. В окне показаны оба варианта.
- **ДЗ 9.** Планы и время зависят от версии PostgreSQL, статистики и данных. Для сравнения структуры приведены планы из учебного примера; это не замена измерению на другой версии.
- **ДЗ 10–11.** В ДЗ 10 приведены упражнения с adjacency list из пособия, как в репозитории-примере. В ДЗ 11 результат рассчитан на небольшом демонстрационном наборе книг, который создаётся в решении.

**О данных:** некоторые числовые результаты ниже взяты из сравниваемого репозитория, где использовалась полная демобаза. Они подписаны как результаты полной базы. В приложенном руководстве указана demo-small, поэтому количество строк и результаты запросов по рейсам/билетам в ней могут отличаться. Структурные результаты (ошибки ограничений, типы, даты, CTE, массивы, JSONB) от размера авиабазы не зависят.

---

## ДЗ №1. Основы реляционных баз данных

<details>
<summary>🔽 Развернуть решение и ответы 🔽</summary>

### Задание 1. Какие группы операторов выделяются в SQL?

**Ответ:**

- DDL (Data Definition Language) — определение структуры объектов: CREATE, ALTER, DROP.
- DML (Data Manipulation Language) — выборка и изменение данных: SELECT, INSERT, UPDATE, DELETE.
- DCL (Data Control Language) — управление правами: GRANT, REVOKE.

SELECT иногда выделяют отдельно как DQL. В данной классификации он рассматривается как часть DML.

**Результат:** DDL создаёт и изменяет структуру, DML работает со строками, DCL управляет доступом.

### Задание 2. Основные понятия реляционной модели

**Ответ:**

- Отношение — множество кортежей с одинаковой структурой; в SQL обычно представлено таблицей.
- Кортеж — строка отношения.
- Атрибут — именованный столбец отношения с заданным доменом значений.

Например, aircrafts — отношение; строка о самолёте — кортеж; model и range — атрибуты.

**Результат:** таблица состоит из строк-кортежей и столбцов-атрибутов.

### Задание 3. Для чего нужны внешние ключи?

**Ответ:**

Внешний ключ связывает дочернюю таблицу с родительской и обеспечивает ссылочную целостность. Например, tickets.book_ref ссылается на bookings.book_ref. Нельзя добавить билет со ссылкой на отсутствующее бронирование, если не используется NULL и не настроено иное поведение.

**Результат:** связь не позволяет создавать «висячие» ссылки между таблицами.

### Задание 4. Что такое потенциальный ключ?

**Ответ:**

Потенциальный (candidate) ключ — минимальный набор одного или нескольких атрибутов, однозначно идентифицирующий каждую строку отношения. Минимальность означает, что удаление любого атрибута из ключа лишает его свойства уникальной идентификации. Один потенциальный ключ выбирается первичным.

**Результат:** потенциальный ключ одновременно уникален и минимален.

### Задание 5. Пример избыточного ключа

**Ответ:**

Строго терминологически потенциальный ключ не может быть избыточным: минимальность входит в его определение. Корректнее говорить об избыточном суперключе.

В таблице tickets поле ticket_no идентифицирует строку. Сочетание (ticket_no, book_ref) тоже уникально, но book_ref избыточен, потому что ticket_no уже однозначно определяет строку.

**Результат:** ticket_no — потенциальный ключ; (ticket_no, book_ref) — избыточный суперключ.

### Задание 6. Разные компоновки салона у самолётов одной модели

Если у самолётов одной модели могут быть разные компоновки, места нужно связывать не только с моделью, но и с отдельной конфигурацией салона. Пример структуры из SQL-решения:

~~~sql
CREATE SCHEMA IF NOT EXISTS homework;

CREATE TABLE homework.hw_aircraft_configurations (
    configuration_id bigint GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    aircraft_code char(3) NOT NULL
        REFERENCES bookings.aircrafts(aircraft_code),
    configuration_name text NOT NULL,
    UNIQUE (aircraft_code, configuration_name),
    UNIQUE (configuration_id, aircraft_code)
);

CREATE TABLE homework.hw_configuration_seats (
    configuration_id bigint NOT NULL
        REFERENCES homework.hw_aircraft_configurations(configuration_id)
        ON DELETE CASCADE,
    seat_no varchar(4) NOT NULL,
    fare_conditions varchar(10) NOT NULL
        CHECK (fare_conditions IN ('Economy', 'Comfort', 'Business')),
    PRIMARY KEY (configuration_id, seat_no)
);

CREATE TABLE homework.hw_flight_configuration (
    flight_id integer PRIMARY KEY
        REFERENCES bookings.flights(flight_id),
    aircraft_code char(3) NOT NULL,
    configuration_id bigint NOT NULL,
    FOREIGN KEY (configuration_id, aircraft_code)
        REFERENCES homework.hw_aircraft_configurations
            (configuration_id, aircraft_code)
);
~~~

**Результат выполнения DDL:**

~~~text
CREATE SCHEMA
CREATE TABLE
CREATE TABLE
CREATE TABLE
~~~

Составной внешний ключ в hw_flight_configuration гарантирует, что конфигурация салона относится к тому же коду самолёта, который назначен рейсу.

</details>

---

## ДЗ №2. Глава 3. Основные операции с таблицами

<details>
<summary>🔽 Развернуть решение 🔽</summary>

### Задание 1. Повторная вставка первичного ключа

~~~sql
INSERT INTO bookings.aircrafts (aircraft_code, model, range)
VALUES ('SU9', 'Sukhoi SuperJet-100', 3000);
~~~

**Результат:** вставка отклоняется, потому что код SU9 уже существует и является первичным ключом.

~~~text
ERROR:  duplicate key value violates unique constraint "aircrafts_pkey"
DETAIL: Key (aircraft_code)=(SU9) already exists.
~~~

### Задание 2. Сортировка по максимальной дальности

~~~sql
SELECT aircraft_code, model, range
FROM bookings.aircrafts
ORDER BY range DESC, aircraft_code;
~~~

**Результат для старой базы «Авиаперевозки» с девятью самолётами:**

~~~text
 aircraft_code |        model         | range
---------------+----------------------+-------
 773           | Boeing 777-300       | 11100
 763           | Boeing 767-300       |  7900
 319           | Airbus A319-100      |  6700
 320           | Airbus A320-200      |  5700
 321           | Airbus A321-200      |  5600
 733           | Boeing 737-300       |  4200
 SU9           | Sukhoi SuperJet-100  |  3000
 CR2           | Bombardier CRJ-200   |  2700
 CN1           | Cessna 208 Caravan   |  1200
(9 rows)
~~~

### Задание 3. Увеличение дальности в два раза

~~~sql
BEGIN;

UPDATE bookings.aircrafts
SET range = range * 2
WHERE model = 'Sukhoi SuperJet-100';

SELECT aircraft_code, model, range
FROM bookings.aircrafts
WHERE model = 'Sukhoi SuperJet-100';

ROLLBACK;
~~~

**Результат контрольного SELECT:**

~~~text
UPDATE 1
 aircraft_code |        model        | range
---------------+---------------------+-------
 SU9           | Sukhoi SuperJet-100 |  6000
(1 row)

ROLLBACK
~~~

ROLLBACK возвращает исходную дальность после демонстрации.

### Задание 4. Удаление строк, не подходящих под условие

~~~sql
DELETE FROM bookings.aircrafts
WHERE aircraft_code = 'ZZZ';
~~~

**Результат:**

~~~text
DELETE 0
~~~

Команда корректна, но ни одной строки с кодом ZZZ нет.

</details>

---

## ДЗ №3. Глава 4. Типы данных PostgreSQL

<details>
<summary>🔽 Развернуть решение и результаты 🔽</summary>

### Упражнение 2. Точный числовой тип NUMERIC

~~~sql
CREATE TEMP TABLE test_numeric_hw (
    measurement numeric,
    description text
);

INSERT INTO test_numeric_hw VALUES
    (1234567890.0987654321, 'много цифр до и после точки'),
    (1.5, 'простое десятичное значение'),
    (0.12345678901234567890, 'длинная дробная часть'),
    (1234567890, 'целое значение');

SELECT measurement, description, pg_typeof(measurement)
FROM test_numeric_hw
ORDER BY measurement;
~~~

**Результат:**

~~~text
      measurement       | description                         | pg_typeof
------------------------+-------------------------------------+-----------
 0.12345678901234567890 | длинная дробная часть               | numeric
                    1.5 | простое десятичное значение          | numeric
             1234567890 | целое значение                      | numeric
 1234567890.0987654321  | много цифр до и после точки         | numeric
(4 rows)
~~~

### Упражнение 4. Типы REAL и DOUBLE PRECISION

~~~sql
SELECT '5e-324'::double precision >
       '4e-324'::double precision AS greater_than;

SELECT '5e-324'::double precision AS very_small_a,
       '4e-324'::double precision AS very_small_b,
       '5e-324'::double precision =
       '4e-324'::double precision AS equal_after_rounding;

SELECT '3.4028235e38'::real AS near_max_real,
       '1.7976931348623157e308'::double precision AS near_max_double;
~~~

**Результат:**

~~~text
 greater_than
--------------
 f
(1 row)

       very_small_a       |       very_small_b       | equal_after_rounding
--------------------------+--------------------------+---------------------
 4.9406564584124654e-324  | 4.9406564584124654e-324   | t
(1 row)

 near_max_real | near_max_double
---------------+-------------------------------
 3.4028235e+38 | 1.7976931348623157e+308
(1 row)
~~~

Малые значения округляются до одного и того же ближайшего представимого числа, поэтому сравнение на равенство возвращает true.

### Упражнение 8. Последовательность SERIAL

~~~sql
CREATE TEMP TABLE test_serial_hw (
    id serial PRIMARY KEY,
    name text NOT NULL
);

INSERT INTO test_serial_hw(name) VALUES ('первая запись');
INSERT INTO test_serial_hw(id, name) VALUES (2, 'id задан вручную');

-- Следующее значение sequence совпадает с уже занятым id=2.
DO $
BEGIN
    INSERT INTO test_serial_hw(name) VALUES ('ожидаемый конфликт sequence');
EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'Ожидаемый конфликт: nextval выдал уже занятый id=2.';
END;
$;

INSERT INTO test_serial_hw(name) VALUES ('после конфликта');
INSERT INTO test_serial_hw(name) VALUES ('будет удалена');
DELETE FROM test_serial_hw WHERE name = 'будет удалена';
INSERT INTO test_serial_hw(name) VALUES ('после удаления');

SELECT * FROM test_serial_hw ORDER BY id;
~~~

**Результат после перехвата ожидаемого конфликта:**

~~~text
 id |          name
----+----------------------------
  1 | первая запись
  2 | id задан вручную
  3 | после конфликта
  5 | после удаления
(4 rows)
~~~

Последовательность не откатывает выданное значение при ошибке. Поэтому после конфликта следующий INSERT получает id=3, а после удаления id=4 следующий идентификатор — 5.

### Упражнение 12. Формат даты DateStyle

~~~sql
SET datestyle TO 'MDY';
SELECT '05-18-2016'::date AS valid_mdy;

SET datestyle TO 'Postgres, DMY';
SELECT '18-05-2016'::date AS valid_dmy;

SET datestyle TO DEFAULT;
~~~

**Результат:**

~~~text
  valid_mdy
------------
 2016-05-18
(1 row)

  valid_dmy
------------
 2016-05-18
(1 row)
~~~

При MDY строка 18-05-2016 не разбирается: 18 не может быть номером месяца. После переключения на DMY та же календарная дата разбирается корректно.

### Упражнение 15. Форматирование даты и времени

Для фиксированного контрольного значения результат не зависит от момента просмотра README:

~~~sql
SELECT
    to_char(timestamp '2026-12-24 13:00:00', 'HH24:MI:SS') AS time_24h,
    to_char(timestamp '2026-12-24 13:00:00', 'DD.MM.YYYY') AS date_ru,
    to_char(timestamp '2026-12-24 13:00:00',
            'YYYY-MM-DD HH24:MI:SS') AS iso_like;
~~~

**Результат:**

~~~text
 time_24h |  date_ru   |      iso_like
----------+------------+---------------------
 13:00:00 | 24.12.2026 | 2026-12-24 13:00:00
(1 row)
~~~

### Упражнение 21. Прибавление календарного месяца

~~~sql
SELECT date '2016-01-31' + interval '1 month' AS january_plus_month,
       date '2016-02-29' + interval '1 month' AS february_plus_month;
~~~

**Результат:**

~~~text
  january_plus_month  | february_plus_month
----------------------+----------------------
 2016-02-29 00:00:00  | 2016-03-29 00:00:00
(1 row)
~~~

Календарный месяц не равен фиксированному числу дней.

### Упражнение 30. Преобразования BOOLEAN

~~~sql
CREATE TEMP TABLE test_bool_hw (a boolean, b text);

DO $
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
            RAISE NOTICE 'ERROR [%]: %; запрос: %', SQLSTATE, SQLERRM, v_sql;
        END;
    END LOOP;
END;
$;

SELECT * FROM test_bool_hw;
~~~

**Результат для восьми успешно выполненных INSERT:**

~~~text
 a |  b
---+------
 t | yes
 t | true
 t | true
 t | true
 t | true
 t | true
 t | true
 t | true
(8 rows)
~~~

Не заключённые в кавычки yes и truth разбираются как идентификаторы, а не как строковые значения BOOLEAN. Варианты с ними отклоняются.

### Упражнение 33. Двумерные массивы

~~~sql
SELECT pilot_name, schedule,
       meal[1][1] AS meal_day1,
       meal[2][1] AS meal_day2,
       meal[3][1] AS meal_day3,
       meal[4][1] AS meal_day4
FROM pilots_2d_hw
ORDER BY pilot_name;
~~~

**Результат на данных, вставленных в скрипте:**

~~~text
 pilot_name |  schedule   | meal_day1 | meal_day2 | meal_day3 | meal_day4
------------+-------------+-----------+-----------+-----------+-----------
 Boris      | {3,5,6}     | котлета   | сосиска   | котлета   | сосиска
 Ivan       | {1,3,5,6,7} | сосиска   | котлета   | сосиска   | котлета
 Pavel      | {2,5}       | сосиска   | котлета   | сосиска   | котлета
 Petr       | {1,2,5,7}   | котлета   | сосиска   | котлета   | сосиска
(4 rows)
~~~

Затем первое блюдо Ivan обновляется:

~~~sql
UPDATE pilots_2d_hw
SET meal[1][1] = 'йогурт'
WHERE pilot_name = 'Ivan';

SELECT pilot_name, meal[1][1] AS meal_day1
FROM pilots_2d_hw
ORDER BY pilot_name;
~~~

**Результат после UPDATE:**

~~~text
 pilot_name | meal_day1
------------+-----------
 Boris      | котлета
 Ivan       | йогурт
 Pavel      | сосиска
 Petr       | котлета
(4 rows)
~~~

### Упражнение 35. Операции с JSONB

~~~sql
SELECT '{"model":"A320", "range":6100}'::jsonb
       || '{"range":6300, "winglets":true}'::jsonb AS merged_jsonb;

SELECT '{"features":["wifi"]}'::jsonb
       || '{"features":["usb"]}'::jsonb AS arrays_are_replaced_at_top_level;
~~~

**Результат:**

~~~text
                  merged_jsonb
--------------------------------------------------------
 {"model": "A320", "range": 6300, "winglets": true}
(1 row)

 arrays_are_replaced_at_top_level
-----------------------------------
 {"features": ["usb"]}
(1 row)
~~~

При объединении объектов одноимённый ключ справа заменяет значение слева.

</details>

---

## ДЗ №4. Глава 5. Основы языка определения данных

<details>
<summary>🔽 Развернуть решение и результаты 🔽</summary>

### Упражнение 2. Ограничения CHECK

~~~sql
CREATE TABLE homework.hw_progress (
    student_id integer NOT NULL,
    course_code text NOT NULL,
    test_form text NOT NULL CHECK (test_form IN ('экзамен', 'зачет')),
    mark integer NOT NULL,
    CONSTRAINT hw_progress_mark_by_form CHECK (
        (test_form = 'экзамен' AND mark IN (3, 4, 5))
        OR (test_form = 'зачет' AND mark IN (0, 1))
    ),
    PRIMARY KEY (student_id, course_code)
);

INSERT INTO homework.hw_progress VALUES
    (1, 'SQL', 'экзамен', 5),
    (2, 'SQL', 'зачет', 1);

DO $
BEGIN
    INSERT INTO homework.hw_progress VALUES (3, 'SQL', 'зачет', 5);
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'Ожидаемо: CHECK запретил недопустимую оценку для зачёта.';
END;
$;

SELECT * FROM homework.hw_progress ORDER BY student_id;
~~~

**Результат:**

~~~text
 student_id | course_code | test_form | mark
------------+-------------+-----------+------
          1 | SQL         | экзамен   |    5
          2 | SQL         | зачет     |    1
(2 rows)
~~~

Попытка вставить оценку 5 для зачёта отклоняется ограничением CHECK:

~~~text
NOTICE:  Ожидаемо: CHECK запретил недопустимую оценку для зачёта.
~~~

### Упражнение 9. NOT NULL и пустая строка

~~~sql
CREATE TABLE homework.hw_students (
    student_id integer PRIMARY KEY,
    student_name text NOT NULL CHECK (btrim(student_name) <> '')
);

INSERT INTO homework.hw_students VALUES (1, 'Анна');

DO $
BEGIN
    INSERT INTO homework.hw_students VALUES (2, '   ');
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'Ожидаемо: CHECK запрещает пустое имя или пробелы.';
END;
$;

SELECT * FROM homework.hw_students;
~~~

**Результат:**

~~~text
 student_id | student_name
------------+--------------
          1 | Анна
(1 row)
~~~

Строка из пробелов не вставляется: NOT NULL запрещает NULL, а CHECK дополнительно запрещает пустое имя после btrim.

### Упражнение 17. Представления для разных групп пользователей

В решении создаются четыре представления для разных ролей. В них используются разные столбцы и срезы информации.

~~~sql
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

SELECT table_name
FROM information_schema.views
WHERE table_schema = 'homework'
  AND table_name LIKE 'hw_%'
ORDER BY table_name;
~~~

**Результат проверки созданных представлений:**

~~~text
          table_name
--------------------------------
 hw_cashier_booking_summary
 hw_dispatcher_flight_status
 hw_passenger_ticket_info
 hw_pilot_flight_schedule
(4 rows)
~~~

Представление само по себе не изолирует строки по вошедшему пассажиру. Для реального ограничения доступа к строкам нужны RLS и права на роли.

### Упражнение 18. JSONB в таблице самолётов

~~~sql
SELECT model, specifications
FROM homework.hw_aircrafts_json
WHERE aircraft_code = '320';

SELECT model, specifications #> '{engines, type}' AS engine_type
FROM homework.hw_aircrafts_json
WHERE aircraft_code = '320';
~~~

**Результат:**

~~~text
      model      |                         specifications
-----------------+---------------------------------------------------------------
 Airbus A320-200 | {"crew": 2, "engines": {"num": 2, "type": "IAE V2500"}}
(1 row)

      model      | engine_type
-----------------+----------------
 Airbus A320-200 | "IAE V2500"
(1 row)
~~~

Работа выполняется с копией таблицы; исходная bookings.aircrafts не изменяется.

</details>

---

## ДЗ №5. Глава 6. Запросы

<details>
<summary>🔽 Развернуть решение и результаты 🔽</summary>

### Упражнение 2. Фамилии из пяти букв

~~~sql
SELECT passenger_name
FROM bookings.tickets
WHERE passenger_name LIKE '% _____'
ORDER BY passenger_name
LIMIT 10;
~~~

**Первые строки результата из репозитория-примера (полная демобаза):**

~~~text
 passenger_name
------------------
 ALEKSEY ISAEV
 ANTON POPOV
 ARTEM BELOV
 EKATERINA ILINA
 EVGENIY GUSEV
 ILYA POPOV
 LEONID ORLOV
 NIKOLAY FOMIN
 PAVEL GUSEV
 VLADIMIR POPOV
(10 rows)
~~~

В полной демобазе репозиторий-пример получил 14 272 совпадения. В demo-small количество строк меньше.

### Упражнение 7. Уникальные пары городов для Boeing 777-300

~~~sql
SELECT DISTINCT r.departure_city, r.arrival_city
FROM bookings.routes AS r
JOIN bookings.aircrafts AS a USING (aircraft_code)
WHERE a.model = 'Boeing 777-300'
  AND r.departure_city < r.arrival_city
ORDER BY r.departure_city, r.arrival_city;
~~~

**Результат из репозитория-примера:**

~~~text
 departure_city | arrival_city
----------------+--------------
 Екатеринбург   | Москва
 Москва         | Новосибирск
 Москва         | Пермь
 Москва         | Сочи
(4 rows)
~~~

### Упражнение 9. Количество рейсов из Москвы в Санкт-Петербург

~~~sql
SELECT departure_city, arrival_city, count(*) AS routes_count
FROM bookings.routes
WHERE departure_city = 'Москва'
  AND arrival_city = 'Санкт-Петербург'
GROUP BY departure_city, arrival_city;
~~~

**Результат из репозитория-примера:**

~~~text
 departure_city | arrival_city    | routes_count
----------------+-----------------+-------------
 Москва         | Санкт-Петербург |          12
(1 row)
~~~

### Упражнение 13. Направления без проданных билетов

~~~sql
SELECT f.departure_city,
       f.arrival_city,
       max(tf.amount) AS max_ticket_price,
       min(tf.amount) AS min_ticket_price
FROM bookings.flights_v AS f
LEFT JOIN bookings.ticket_flights AS tf USING (flight_id)
GROUP BY f.departure_city, f.arrival_city
ORDER BY f.departure_city, f.arrival_city
LIMIT 5;
~~~

**Первые пять строк результата из репозитория-примера (полная демобаза):**

~~~text
      departure_city      |       arrival_city       | max_ticket_price | min_ticket_price
--------------------------+--------------------------+------------------+-----------------
 Абакан                   | Архангельск              |                  |
 Абакан                   | Грозный                  |                  |
 Абакан                   | Кызыл                    |                  |
 Абакан                   | Москва                   | 101000.00        | 33700.00
 Абакан                   | Новосибирск              |   5800.00        |  5800.00
(5 rows)
~~~

Пустые max/min означают, что билеты на это направление не продавались.

### Упражнение 19.1. Рекурсивный CTE и номер итерации

~~~sql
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
~~~

**Результат для набора из репозитория-примера:**

~~~text
 min_sum | max_sum | level_no
---------+---------+---------
       0 |  100000 |       1
  100000 |  200000 |       1
  200000 |  300000 |       1
  100000 |  200000 |       2
  200000 |  300000 |       2
  300000 |  400000 |       2
  200000 |  300000 |       3
  300000 |  400000 |       3
  400000 |  500000 |       3
  300000 |  400000 |       4
  400000 |  500000 |       4
  500000 |  600000 |       4
  400000 |  500000 |       5
  500000 |  600000 |       5
  600000 |  700000 |       5
(15 rows)
~~~

### Упражнение 19.2. Сравнение UNION ALL и UNION

В версии для сравнения убираем level_no из результата: тогда UNION удаляет повторяющиеся диапазоны.

~~~sql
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
~~~

**Результат для репозитория-примера:**

~~~text
 min_sum | max_sum
---------+---------
       0 |  100000
  100000 |  200000
  200000 |  300000
  300000 |  400000
  400000 |  500000
  500000 |  600000
  600000 |  700000
  700000 |  800000
  800000 |  900000
  900000 | 1000000
 1000000 | 1100000
 1100000 | 1200000
 1200000 | 1300000
(13 rows)
~~~

Здесь исправлено важное отличие от предыдущей версии решения: если оставить level_no в строке, то повторы диапазонов на разных уровнях уже не являются полными дублями и UNION их не убирает.

### Упражнение 21. EXCEPT — города без рейсов из Москвы

~~~sql
(SELECT city
 FROM bookings.airports
 WHERE city <> 'Москва')
EXCEPT
(SELECT arrival_city
 FROM bookings.routes
 WHERE departure_city = 'Москва')
ORDER BY city;
~~~

**Результат:** список городов из airports, которые не встречаются в arrival_city среди маршрутов из Москвы. В опубликованном репозитории-примере приведены SQL и объяснение EXCEPT, но таблица с конкретными строками результата не опубликована; поэтому здесь не подменяю её выдуманным списком.

Для проверки смысла оператора на фиксированном маленьком наборе:

~~~sql
WITH airports(city) AS (
    VALUES ('Москва'), ('Казань'), ('Сочи'), ('Тула')
),
routes(departure_city, arrival_city) AS (
    VALUES ('Москва', 'Сочи')
)
(SELECT city FROM airports WHERE city <> 'Москва')
EXCEPT
(SELECT arrival_city FROM routes WHERE departure_city = 'Москва')
ORDER BY city;
~~~

**Результат контрольного примера:**

~~~text
  city
--------
 Казань
 Тула
(2 rows)
~~~

### Упражнение 22. Города с несколькими аэропортами

~~~sql
SELECT aa.city, aa.airport_code, aa.airport_name
FROM (
    SELECT city
    FROM bookings.airports
    GROUP BY city
    HAVING count(*) > 1
) AS cities
JOIN bookings.airports AS aa USING (city)
ORDER BY aa.city, aa.airport_name;
~~~

**Результат из репозитория-примера:**

~~~text
   city       | airport_code |      airport_name
--------------+--------------+---------------------
 Москва       | VKO          | Внуково
 Москва       | DME          | Домодедово
 Москва       | SVO          | Шереметьево
 Ульяновск    | ULV          | Баратаевка
 Ульяновск    | ULY          | Ульяновск-Восточный
(5 rows)
~~~

В исходном README образца отображалось ULV для обоих аэропортов Ульяновска. Здесь код второго аэропорта исправлен на ULY по справочнику демобазы.

### Упражнение 23. Количество упорядоченных пар различных городов

~~~sql
WITH cities AS (
    SELECT DISTINCT city FROM bookings.airports
)
SELECT count(*) AS ordered_city_pairs
FROM cities AS c1
JOIN cities AS c2 ON c1.city <> c2.city;
~~~

**Результат для 101 уникального города в демобазе примера:**

~~~text
 ordered_city_pairs
--------------------
              10100
(1 row)
~~~

</details>

---

## ДЗ №6. Глава 7. Изменение данных

<details>
<summary>🔽 Развернуть решение и результаты 🔽</summary>

### Упражнение 1. DEFAULT current_timestamp в журнале

~~~sql
CREATE TABLE homework.hw_aircrafts_log (
    aircraft_code char(3) NOT NULL,
    model text NOT NULL,
    range integer NOT NULL,
    log_time timestamptz NOT NULL DEFAULT current_timestamp,
    operation text NOT NULL
);

INSERT INTO homework.hw_aircrafts_log
    (aircraft_code, model, range, operation)
VALUES ('SU9', 'Sukhoi SuperJet-100', 3000, 'INSERT');

SELECT aircraft_code, model, range, operation
FROM homework.hw_aircrafts_log;
~~~

**Результат:**

~~~text
 aircraft_code |        model        | range | operation
---------------+---------------------+-------+-----------
 SU9           | Sukhoi SuperJet-100 |  3000 | INSERT
(1 row)
~~~

Значение log_time добавляется автоматически. Оно опущено в выводе, чтобы временная метка не мешала сравнению.

### Упражнение 2. INSERT ... RETURNING и CTE

~~~sql
WITH inserted_aircraft AS (
    INSERT INTO homework.hw_aircrafts_tmp (aircraft_code, model, range)
    SELECT aircraft_code, model, range
    FROM bookings.aircrafts
    RETURNING aircraft_code, model, range,
              current_timestamp AS log_time,
              'INSERT'::text AS operation
)
INSERT INTO homework.hw_aircrafts_log
    (aircraft_code, model, range, log_time, operation)
SELECT *
FROM inserted_aircraft;

SELECT count(*) AS logged_rows
FROM homework.hw_aircrafts_log;
~~~

**Результат для девяти самолётов в старой демобазе:** одна строка журнала из упражнения 1 и девять строк из CTE.

~~~text
INSERT 0 9

 logged_rows
-------------
          10
(1 row)
~~~

### Упражнение 4. Обработка конфликта ON CONFLICT

~~~sql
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

INSERT INTO homework.hw_seats_conflict
    (aircraft_code, seat_no, fare_conditions)
SELECT aircraft_code, seat_no, fare_conditions
FROM bookings.seats
ORDER BY aircraft_code, seat_no
LIMIT 1
ON CONFLICT (aircraft_code, seat_no) DO NOTHING;

INSERT INTO homework.hw_seats_conflict
    (aircraft_code, seat_no, fare_conditions)
SELECT aircraft_code, seat_no, fare_conditions
FROM bookings.seats
ORDER BY aircraft_code, seat_no
LIMIT 1
ON CONFLICT ON CONSTRAINT hw_seats_conflict_pkey DO NOTHING;
~~~

**Результат обеих вставок:** выбранное место уже присутствует в копии таблицы, поэтому конфликт игнорируется.

~~~text
INSERT 0 0
INSERT 0 0
~~~

Первый вариант указывает ключевые столбцы, второй — имя ограничения составного первичного ключа.

</details>

---

## ДЗ №7. Глава 8. Индексы

<details>
<summary>🔽 Развернуть решение и результаты 🔽</summary>

### Упражнение 1. UNIQUE и NULL

~~~sql
CREATE TEMP TABLE unique_null_hw (
    key_part_a text NOT NULL,
    key_part_b text
);

CREATE UNIQUE INDEX unique_null_hw_idx
    ON unique_null_hw (key_part_a, key_part_b);

INSERT INTO unique_null_hw VALUES ('A', NULL), ('A', NULL);

SELECT * FROM unique_null_hw;
~~~

**Результат в PostgreSQL по умолчанию:**

~~~text
 key_part_a | key_part_b
------------+-----------
 A          | NULL
 A          | NULL
(2 rows)
~~~

Обе строки допустимы: обычный UNIQUE-индекс считает NULL различными. Начиная с PostgreSQL 15 можно задать NULLS NOT DISTINCT, чтобы изменить это поведение.

### Упражнение 3. Селективность и индекс по fare_conditions

~~~sql
CREATE TEMP TABLE ticket_flights_hw AS
SELECT ticket_no, flight_id, fare_conditions, amount
FROM bookings.ticket_flights;

ANALYZE ticket_flights_hw;

SELECT fare_conditions, count(*)
FROM ticket_flights_hw
GROUP BY fare_conditions
ORDER BY fare_conditions;

-- Планы до создания индекса.
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM ticket_flights_hw
WHERE fare_conditions = 'Comfort';

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM ticket_flights_hw
WHERE fare_conditions = 'Business';

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM ticket_flights_hw
WHERE fare_conditions = 'Economy';

CREATE INDEX ticket_flights_hw_fare_conditions_idx
    ON ticket_flights_hw (fare_conditions);

ANALYZE ticket_flights_hw;

-- Планы после создания индекса.
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM ticket_flights_hw
WHERE fare_conditions = 'Comfort';

EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM ticket_flights_hw
WHERE fare_conditions = 'Business';

EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM ticket_flights_hw
WHERE fare_conditions = 'Economy';
~~~

**Результат подсчёта из репозитория-примера (полная демобаза):**

~~~text
 fare_conditions | count
-----------------+--------
 Business        | 107642
 Comfort         |  17291
 Economy         | 920793
(3 rows)
~~~

**Измерения времени из репозитория-примера:**

~~~text
До индекса:
Comfort:  76, 63, 57, 56, 57 ms — среднее 61.8 ms
Business: 56, 53, 58, 54, 55 ms — среднее 55.2 ms
Economy:  63, 59, 63, 67, 59 ms — среднее 62.2 ms

После индекса:
Comfort:  3, 3, 2, 2, 3 ms — среднее 2.6 ms
Business: 9, 8, 8, 6, 7 ms — среднее 7.6 ms
Economy:  40, 68, 43, 40, 43 ms — среднее 46.8 ms
~~~

Это опубликованные измерения на большой базе и другом оборудовании. Их нельзя выдавать за benchmark demo-small или твоего Mac. Вывод из эксперимента: индекс заметно помогает при выборке малой доли строк; для Economy, занимающего большую часть таблицы, преимущество существенно меньше.

</details>

---

## ДЗ №8. Глава 9. Транзакции

<details>
<summary>🔽 Развернуть решение и результаты 🔽</summary>

Для упражнений нужны две независимые сессии psql. Начальная копия таблицы в решении содержит:

~~~sql
CREATE TABLE homework.hw_aircrafts_tx AS
SELECT aircraft_code, model, range
FROM bookings.aircrafts;

ALTER TABLE homework.hw_aircrafts_tx
ADD PRIMARY KEY (aircraft_code);

SELECT aircraft_code, range
FROM homework.hw_aircrafts_tx
WHERE aircraft_code IN ('CN1', 'CR2')
ORDER BY aircraft_code;
~~~

**Начальное состояние:**

~~~text
 aircraft_code | range
---------------+-------
 CN1           |  1200
 CR2           |  2700
(2 rows)
~~~

### Упражнение 2. DELETE ожидает UPDATE

**Сессия 1:**

~~~sql
BEGIN;
UPDATE homework.hw_aircrafts_tx
SET range = 2100
WHERE aircraft_code = 'CN1';

UPDATE homework.hw_aircrafts_tx
SET range = 1900
WHERE aircraft_code = 'CR2';
~~~

**Сессия 2:**

~~~sql
BEGIN;
DELETE FROM homework.hw_aircrafts_tx
WHERE range < 2000;
~~~

DELETE ожидает окончания первой транзакции. Далее возможны два разных результата.

**Вариант A — сессия 1 выполняет COMMIT:**

~~~sql
-- Сессия 1
COMMIT;

-- Сессия 2
COMMIT;

SELECT aircraft_code, range
FROM homework.hw_aircrafts_tx
WHERE aircraft_code IN ('CN1', 'CR2')
ORDER BY aircraft_code;
~~~

**Результат варианта A:** после ожидания PostgreSQL повторно проверяет CN1 по актуальной версии строки. Новое значение CN1 равно 2100, поэтому строка не удаляется. CR2 в снимке команды DELETE изначально не подходил под условие.

~~~text
DELETE 0

 aircraft_code | range
---------------+-------
 CN1           |  2100
 CR2           |  1900
(2 rows)
~~~

**Вариант B — сессия 1 выполняет ROLLBACK:**

~~~sql
-- Сессия 1
ROLLBACK;

-- Сессия 2
COMMIT;

SELECT aircraft_code, range
FROM homework.hw_aircrafts_tx
WHERE aircraft_code IN ('CN1', 'CR2')
ORDER BY aircraft_code;
~~~

**Результат варианта B:**

~~~text
DELETE 1

 aircraft_code | range
---------------+-------
 CR2           |  2700
(1 row)
~~~

После отмены UPDATE исходная строка CN1 по-прежнему соответствует условию range < 2000 и удаляется.

### Упражнение 3. Два абсолютных UPDATE одной строки

**Сессия 1:**

~~~sql
BEGIN;
UPDATE homework.hw_aircrafts_tx
SET range = 2100
WHERE aircraft_code = 'CR2';
~~~

**Сессия 2:**

~~~sql
BEGIN;
UPDATE homework.hw_aircrafts_tx
SET range = 2500
WHERE aircraft_code = 'CR2';
~~~

Вторая команда ожидает освобождения блокировки. После COMMIT первой сессии обновление второй сессии завершается, затем выполняется COMMIT второй сессии.

**Итоговый результат:**

~~~text
 aircraft_code | range
---------------+-------
 CR2           |  2500
(1 row)
~~~

Итоговое абсолютное значение — 2500. Если обе сессии выполняют относительное изменение range = range + 100, оба приращения могут быть учтены.

</details>

---

## ДЗ №9. Глава 10. Повышение производительности

<details>
<summary>🔽 Развернуть решения и планы выполнения 🔽</summary>

### Упражнение 3. План CTE

~~~sql
EXPLAIN
WITH city_from AS (
    SELECT DISTINCT city
    FROM bookings.airports
)
SELECT count(*)
FROM city_from AS a1
JOIN city_from AS a2
  ON a1.city <> a2.city;
~~~

**Структура плана из репозитория-примера:**

~~~text
Aggregate
  CTE city_from
    -> HashAggregate
         Group Key: airports.city
         -> Seq Scan on airports
  -> Nested Loop
       Join Filter: (a1.city <> a2.city)
       -> CTE Scan on city_from a1
       -> CTE Scan on city_from a2
~~~

Один раз вычисляется список уникальных городов, а затем он используется двумя CTE Scan. В PostgreSQL 12+ простые CTE могут встраиваться; для сравнения материализации в скрипте также приведены MATERIALIZED и NOT MATERIALIZED.

### Упражнение 6. Оконная функция и WindowAgg

~~~sql
EXPLAIN
SELECT airport_name,
       city,
       round(latitude::numeric, 2) AS ltd,
       timezone,
       rank() OVER (
           PARTITION BY timezone
           ORDER BY latitude DESC
       )
FROM bookings.airports
WHERE timezone IN ('Asia/Irkutsk', 'Asia/Krasnoyarsk')
ORDER BY timezone, rank;
~~~

**Структура плана из репозитория-примера:**

~~~text
Sort
  Sort Key: timezone, (rank() OVER (?))
  -> WindowAgg
       -> Sort
            Sort Key: timezone, latitude DESC
            -> Seq Scan on airports
                 Filter: timezone = ANY
                   ('{Asia/Irkutsk,Asia/Krasnoyarsk}'::text[])
~~~

WindowAgg вычисляет оконную функцию после сортировки строк по разделу и порядку окна.

### Упражнение 8. Коррелированный подзапрос и LEFT JOIN

~~~sql
EXPLAIN
SELECT a.aircraft_code,
       a.model,
       (SELECT count(*)
        FROM bookings.routes AS r
        WHERE r.aircraft_code = a.aircraft_code) AS routes_count
FROM bookings.aircrafts AS a
ORDER BY a.aircraft_code;
~~~

**Структура плана для коррелированного подзапроса:**

~~~text
Sort
  -> Seq Scan on aircrafts a
       SubPlan
         -> Aggregate
              -> Seq Scan on routes r
                   Filter: (r.aircraft_code = a.aircraft_code)
~~~

Второй вариант — через соединение и группировку:

~~~sql
EXPLAIN
SELECT a.aircraft_code,
       a.model,
       count(r.aircraft_code) AS routes_count
FROM bookings.aircrafts AS a
LEFT JOIN bookings.routes AS r USING (aircraft_code)
GROUP BY a.aircraft_code, a.model
ORDER BY a.aircraft_code;
~~~

**Структура плана для JOIN:**

~~~text
Sort
  -> HashAggregate
       Group Key: a.aircraft_code, a.model
       -> Hash Right Join
            Hash Cond: (r.aircraft_code = a.aircraft_code)
            -> Seq Scan on routes r
            -> Hash
                 -> Seq Scan on aircrafts a
~~~

Это структурные схемы планов для сравнения. Точные cost, actual time, rows, buffers и выбор Hash Join / Nested Loop зависят от версии PostgreSQL, размера базы и статистики. В образце измерения относились к другой версии и полному набору данных, поэтому их нельзя переносить на demo-small.

</details>

---

## ДЗ №10. Программирование на стороне сервера

<details>
<summary>🔽 Развернуть упражнения 12–18 и результаты 🔽</summary>

Упражнения выполняются на базе ais после загрузки исходного adj_list.sql из архива пособия «Администрирование информационных систем». Результаты ниже соответствуют исходному дереву из учебного примера.

### Упражнение 12. Просмотр исходных таблиц и представлений

~~~sql
SELECT * FROM personnel ORDER BY emp_nbr;
SELECT * FROM personnel_org_chart ORDER BY emp_nbr;
SELECT * FROM create_paths;
SELECT * FROM org_chart ORDER BY emp_nbr;
~~~

**Результат personnel:**

~~~text
 emp_nbr | emp_name |         address         | birth_date
---------+----------+-------------------------+------------
       0 | вакансия |                         | 2014-05-19
       1 | Иван     | ул. Любителей языка C   | 1962-12-01
       2 | Петр     | ул. UNIX гуру           | 1965-10-21
       3 | Антон    | ул. Ассемблерная        | 1964-04-17
       4 | Захар    | ул. им. СУБД PostgreSQL | 1963-09-27
       5 | Ирина    | просп. Программистов    | 1968-05-12
       6 | Анна     | пер. Перловый           | 1969-03-20
       7 | Андрей   | пл. Баз данных          | 1945-11-07
       8 | Николай  | наб. ОС Linux           | 1944-12-01
(9 rows)
~~~

**Результат personnel_org_chart:**

~~~text
 emp_nbr |   emp   | boss_emp_nbr |  boss
---------+---------+--------------+-------
       1 | Иван    |            ø | ø
       2 | Петр    |            1 | Иван
       3 | Антон   |            1 | Иван
       4 | Захар   |            3 | Антон
       5 | Ирина   |            3 | Антон
       6 | Анна    |            3 | Антон
       7 | Андрей  |            5 | Ирина
       8 | Николай |            5 | Ирина
(8 rows)
~~~

**Результат create_paths:**

~~~text
 level1 | level2 | level3 | level4
--------+--------+--------+-------
 Иван   | Антон  | Ирина  | Андрей
 Иван   | Антон  | Ирина  | Николай
 Иван   | Петр   | ø      | ø
 Иван   | Антон  | Захар  | ø
 Иван   | Антон  | Анна   | ø
(5 rows)
~~~

**Результат org_chart:**

~~~text
      job_title      | emp_nbr | boss_emp_nbr |  salary
---------------------+---------+--------------+----------
 Президент           |       1 |            ø | 1000.0000
 Вице-президент 1    |       2 |            1 |  900.0000
 Вице-президент 2    |       3 |            1 |  800.0000
 Архитектор          |       4 |            3 |  700.0000
 Ведущий программист |       5 |            3 |  600.0000
 Программист C       |       6 |            3 |  500.0000
 Программист Perl    |       7 |            5 |  450.0000
 Оператор            |       8 |            5 |  400.0000
(8 rows)
~~~

### Упражнение 13. Проверка дерева на циклы

~~~sql
UPDATE org_chart
SET boss_emp_nbr = 4
WHERE emp_nbr = 3;

SELECT * FROM tree_test();

UPDATE org_chart
SET boss_emp_nbr = 8
WHERE emp_nbr = 3;

SELECT * FROM tree_test();
~~~

**Результат обеих проверок:**

~~~text
 tree_test
-----------
 Cycles
(1 row)
~~~

Обе модификации формируют цикл в иерархии.

### Упражнение 14. Обход дерева снизу вверх

~~~sql
SELECT * FROM up_tree_traversal(6);

SELECT * FROM up_tree_traversal2(6) AS (emp int, boss int);
~~~

**Результат:**

~~~text
 emp_nbr | boss_emp_nbr
---------+--------------
       6 |            3
       3 |            1
       1 |            ø
(3 rows)

 emp | boss
-----+------
   6 |    3
   3 |    1
   1 |    ø
(3 rows)
~~~

### Упражнение 15. Удаление поддерева

~~~sql
SELECT * FROM delete_subtree(4);

SELECT * FROM personnel_org_chart;
~~~

**Результат после удаления Захара (emp_nbr = 4):**

~~~text
 emp_nbr |   emp   | boss_emp_nbr |  boss
---------+---------+--------------+-------
       1 | Иван    |            ø | ø
       2 | Петр    |            1 | Иван
       3 | Антон   |            1 | Иван
       5 | Ирина   |            3 | Антон
       6 | Анна    |            3 | Антон
       7 | Андрей  |            5 | Ирина
       8 | Николай |            5 | Ирина
(7 rows)
~~~

В исходном примере после этого также удаляется поддерево Анны через подзапрос по имени:

~~~sql
SELECT * FROM delete_subtree((
    SELECT emp_nbr FROM personnel WHERE emp_name = 'Анна'
));

SELECT * FROM personnel_org_chart;
~~~

**Результат после второго удаления:**

~~~text
 emp_nbr |   emp   | boss_emp_nbr |  boss
---------+---------+--------------+-------
       1 | Иван    |            ø | ø
       2 | Петр    |            1 | Иван
       3 | Антон   |            1 | Иван
       5 | Ирина   |            3 | Антон
       7 | Андрей  |            5 | Ирина
       8 | Николай |            5 | Ирина
(6 rows)
~~~

### Упражнение 16. Удаление элемента с продвижением потомков

Упражнение 15 выше удаляет Захара и Анну. Для этого опыта восстановите исходное дерево повторной загрузкой adj_list.sql, затем выполните последовательность ниже. Так результат воспроизводит исходный пример, а не повторно удаляет уже удалённые узлы.

~~~sql
-- Сначала удаляем Захара и Анну, как в последовательности учебного примера.
SELECT * FROM delete_subtree((
    SELECT emp_nbr FROM personnel WHERE emp_name = 'Захар'
));

SELECT * FROM delete_subtree((
    SELECT emp_nbr FROM personnel WHERE emp_name = 'Анна'
));

SELECT * FROM delete_and_promote_subtree((
    SELECT emp_nbr
    FROM personnel
    WHERE emp_name = 'Антон'
));

SELECT * FROM personnel_org_chart;
~~~

**Результат из учебного примера:**

~~~text
 emp_nbr |  emp    | boss_emp_nbr | boss
---------+---------+--------------+------
       1 | Иван    |            ø | ø
       2 | Петр    |            1 | Иван
       7 | Андрей  |            5 | Ирина
       8 | Николай |            5 | Ирина
       5 | Ирина   |            1 | Иван
(5 rows)
~~~

Антон удалён, а его дочерние элементы подняты на один уровень вверх.

### Упражнение 17. Представление с пятью уровнями

~~~sql
CREATE OR REPLACE VIEW create_paths_5
    (level1, level2, level3, level4, level5) AS
SELECT a1.emp, a2.emp, a3.emp, a4.emp, a5.emp
FROM personnel_org_chart AS a1
LEFT JOIN personnel_org_chart AS a2 ON a1.emp = a2.boss
LEFT JOIN personnel_org_chart AS a3 ON a2.emp = a3.boss
LEFT JOIN personnel_org_chart AS a4 ON a3.emp = a4.boss
LEFT JOIN personnel_org_chart AS a5 ON a4.emp = a5.boss
WHERE a1.emp = 'Иван';

SELECT * FROM create_paths_5;
~~~

**Результат:**

~~~text
 level1 | level2 | level3  | level4 | level5
--------+--------+---------+--------+--------
 Иван   | Ирина  | Андрей  | ø      | ø
 Иван   | Ирина  | Николай | ø      | ø
 Иван   | Петр   | ø       | ø      | ø
(3 rows)
~~~

### Упражнение 18. Функция с курсором

~~~sql
CREATE TEMP TABLE aircrafts_tmp AS
SELECT * FROM aircrafts
WITH DATA;

ALTER TABLE aircrafts_tmp
ADD COLUMN bin_column text;

CREATE OR REPLACE FUNCTION test_function()
RETURNS void AS $$
DECLARE
    curs CURSOR FOR
        SELECT * FROM aircrafts_tmp
        WHERE range > 5000;
BEGIN
    OPEN curs;
    MOVE curs;
    WHILE FOUND LOOP
        UPDATE aircrafts_tmp
        SET bin_column = 'yes'
        WHERE CURRENT OF curs;
        MOVE curs;
    END LOOP;
    CLOSE curs;
END
$$ LANGUAGE plpgsql;

SELECT * FROM test_function();

SELECT aircraft_code, model, range, bin_column
FROM aircrafts_tmp
ORDER BY aircraft_code;
~~~

**Результат на девяти самолётах из учебной базы:**

~~~text
 aircraft_code |        model         | range | bin_column
---------------+----------------------+-------+------------
 319           | Airbus A319-100      |  6700 | yes
 320           | Airbus A320-200      |  5700 | yes
 321           | Airbus A321-200      |  5600 | yes
 733           | Boeing 737-300       |  4200 |
 763           | Boeing 767-300       |  7900 | yes
 773           | Boeing 777-300       | 11100 | yes
 CN1           | Cessna 208 Caravan   |  1200 |
 CR2           | Bombardier CRJ-200   |  2700 |
 SU9           | Sukhoi SuperJet-100  |  3000 |
(9 rows)
~~~

</details>

---

## ДЗ №11. Полнотекстовый поиск

<details>
<summary>🔽 Развернуть SQL и результаты 🔽</summary>

В решении используется собственный маленький набор из пяти описаний книг, поэтому результат полностью виден прямо в README и не зависит от внешнего файла books3.txt.

### Создание таблицы и вектора tsvector

~~~sql
CREATE TABLE homework.books (
    book_id integer GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    book_description text NOT NULL,
    ts_description tsvector
);

INSERT INTO homework.books (book_description) VALUES
('Основы языка SQL: запросы, таблицы и реляционные базы данных.'),
('PostgreSQL поддерживает индексы, транзакции и внешние ключи.'),
('Полнотекстовый поиск позволяет находить документы по словам и формам слов.'),
('Рекурсивные запросы SQL используются для обхода иерархических данных.'),
('Индекс GIN ускоряет поиск по нормализованным текстовым векторам.');

UPDATE homework.books
SET ts_description = to_tsvector('russian', book_description);

CREATE INDEX books_ts_description_gin
ON homework.books USING gin (ts_description);
~~~

**Результат выполнения команд:**

~~~text
CREATE TABLE
INSERT 0 5
UPDATE 5
CREATE INDEX
~~~

### Запрос 1. Найти книги о реляционных базах данных

~~~sql
SELECT book_id, book_description
FROM homework.books
WHERE ts_description @@
      plainto_tsquery('russian', 'реляционные базы данных')
ORDER BY book_id;
~~~

**Результат:**

~~~text
 book_id | book_description
---------+----------------------------------------------------------------
       1 | Основы языка SQL: запросы, таблицы и реляционные базы данных.
(1 row)
~~~

### Запрос 2. Найти документы, содержащие слова «индекс» и «поиск»

~~~sql
SELECT book_id, book_description
FROM homework.books
WHERE ts_description @@ to_tsquery('russian', 'индекс & поиск')
ORDER BY book_id;
~~~

**Результат:**

~~~text
 book_id | book_description
---------+--------------------------------------------------------------------
       5 | Индекс GIN ускоряет поиск по нормализованным текстовым векторам.
(1 row)
~~~

### Запрос 3. Поиск через websearch_to_tsquery

~~~sql
SELECT book_id, book_description
FROM homework.books
WHERE ts_description @@
      websearch_to_tsquery('russian', 'PostgreSQL OR транзакции')
ORDER BY book_id;
~~~

**Результат:**

~~~text
 book_id | book_description
---------+------------------------------------------------------------------
       2 | PostgreSQL поддерживает индексы, транзакции и внешние ключи.
(1 row)
~~~

### Запрос 4. Поиск фразы «полнотекстовый поиск»

~~~sql
SELECT book_id, book_description
FROM homework.books
WHERE ts_description @@
      plainto_tsquery('russian', 'полнотекстовый поиск')
ORDER BY book_id;
~~~

**Результат:**

~~~text
 book_id | book_description
---------+----------------------------------------------------------------------
       3 | Полнотекстовый поиск позволяет находить документы по словам и формам слов.
(1 row)
~~~

</details>

---

## Финальное задание

<details>
<summary>🔽 Статус финального проекта 🔽</summary>

В приложенном руководстве описана только структура сдачи: schema.sql, data.sql, queries/q1.sql и backup.sql. Предметная область и индивидуальные требования преподавателя не указаны. В текущем архиве эти файлы остаются шаблонами TODO, поэтому я не выдаю их за законченную работу и не показываю выдуманный результат.

**Что сейчас есть:**

~~~text
final/
├── schema.sql
├── data.sql
├── queries/
│   └── q1.sql
└── README.md
~~~

Финальное задание не следует считать выполненным, пока не будет задана его предметная область и критерии.

</details>

---

## Источники и оговорки

- Е. П. Моргунов, [учебник «PostgreSQL. Основы языка SQL»](https://postgrespro.ru/education/books/sqlprimer).
- Руководство курса для macOS, приложенное к проекту: выбор demo-small, PostgreSQL 17/18, упражнения ДЗ 1–11.
- [Репозиторий-пример PostgresHomework](https://github.com/AndreyRysistov/PostgresHomework) — сравнение оформления и опубликованных контрольных выводов.
- [Документация PostgreSQL: типы, запросы и полнотекстовый поиск](https://www.postgresql.org/docs/current/).

Числа, планы и тайминги, прямо помеченные как взятые из репозитория-примера, принадлежат запуску образца на его базе и окружении. Для авиазапросов на demo-small результат зависит от месячного набора рейсов. Текстовые результаты из собственных временных таблиц и пяти записей books показаны отдельно.
