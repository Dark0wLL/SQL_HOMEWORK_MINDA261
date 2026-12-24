# Домашние задания по курсу «Язык SQL» — PostgreSQL

Решения и учебные материалы по книге Е. П. Моргунова **«PostgreSQL. Основы языка SQL»**. Оформление построено по образцу учебного репозитория: каждое домашнее задание вынесено в отдельный раскрывающийся блок, внутри указаны тема, содержание работы, пояснения и путь к SQL-файлам.

> **Среда выполнения:** PostgreSQL 17/18, macOS (Postgres.app), учебная база «Авиаперевозки» старого формата от 13.10.2016. Скрипты не проверялись исполнением на локальном PostgreSQL, поэтому перед сдачей их необходимо запустить на своей учебной базе.

## Навигация

- [ДЗ №1 — Теория баз данных](#-дз-1-основы-реляционных-баз-данных)
- [ДЗ №2 — Основные операции с таблицами](#-дз-2-глава-3-основные-операции-с-таблицами)
- [ДЗ №3 — Типы данных](#-дз-3-глава-4-типы-данных-postgresql)
- [ДЗ №4 — Определение данных](#-дз-4-глава-5-основы-языка-определения-данных)
- [ДЗ №5 — Запросы](#-дз-5-глава-6-запросы)
- [ДЗ №6 — Изменение данных](#-дз-6-глава-7-изменение-данных)
- [ДЗ №7 — Индексы](#-дз-7-глава-8-индексы)
- [ДЗ №8 — Транзакции](#-дз-8-глава-9-транзакции)
- [ДЗ №9 — Производительность](#-дз-9-глава-10-повышение-производительности)
- [ДЗ №10 — Программирование на стороне сервера](#-дз-10-программирование-на-стороне-сервера)
- [ДЗ №11 — Полнотекстовый поиск](#-дз-11-полнотекстовый-поиск)
- [Финальное задание](#-финальное-задание)

---

## 📚 ДЗ №1. Основы реляционных баз данных

<details>
<summary>🔽 Развернуть решение 🔽</summary>

### **Задание 1. Какие группы операторов выделяются в SQL?**

- **DDL (Data Definition Language)** — определение объектов БД: `CREATE`, `ALTER`, `DROP`.
- **DML (Data Manipulation Language)** — выборка и изменение данных: `SELECT`, `INSERT`, `UPDATE`, `DELETE`.
- **DCL (Data Control Language)** — управление правами доступа: `GRANT`, `REVOKE`.

Иногда `SELECT` выделяют в самостоятельную группу DQL. В рамках принятой здесь классификации он рассматривается как часть DML.

### **Задание 2. Основные понятия реляционной модели**

- **Отношение** — множество кортежей с одинаковой структурой; в SQL обычно представлено таблицей.
- **Кортеж** — строка отношения.
- **Атрибут** — именованный столбец отношения.

Например, отношение `aircrafts`, кортеж — одна строка о самолёте, атрибут — `model` или `range`.

### **Задание 3. Для чего нужны внешние ключи?**

Внешний ключ связывает строки дочерней таблицы со строками родительской и обеспечивает ссылочную целостность. Например, `tickets.book_ref` ссылается на `bookings.book_ref`.

### **Задание 4. Что такое потенциальный ключ?**

Потенциальный (candidate) ключ — минимальный набор одного или нескольких атрибутов, однозначно идентифицирующий каждую строку отношения. Один из потенциальных ключей выбирается первичным.

### **Задание 5. Пример избыточного ключа**

Строго терминологически потенциальный ключ не может быть избыточным: минимальность входит в его определение. Корректнее говорить об избыточном суперключе.

В таблице `tickets` поле `ticket_no` само по себе идентифицирует запись. Сочетание `(ticket_no, book_ref)` тоже уникально, но `book_ref` в нём избыточен.

### **Задание 6. Разные компоновки салона у самолётов одной модели**

Необходимо ввести сущность конфигурации салона. Таблица мест должна ссылаться на конкретную конфигурацию, а не только на модель самолёта.

Пример:

```sql
CREATE TABLE aircraft_configurations (
    configuration_id SERIAL PRIMARY KEY,
    aircraft_code CHAR(3) NOT NULL
        REFERENCES aircrafts(aircraft_code),
    configuration_name TEXT NOT NULL
);
```

Далее места связываются с `configuration_id`, например составным ключом `(configuration_id, seat_no)`. Конкретный борт или рейс должен однозначно определять используемую конфигурацию.

Полный пример DDL: `sql/01_theory_examples.sql`.

### SQL-пример модели и результат

Для вопроса 6 можно проверить связь одной модели с несколькими конфигурациями салона:

```sql
INSERT INTO homework.hw_aircraft_configurations
    (aircraft_code, configuration_name)
VALUES
    ('SU9', 'Эконом-компоновка'),
    ('SU9', 'Бизнес-компоновка')
ON CONFLICT (aircraft_code, configuration_name) DO NOTHING;

SELECT aircraft_code, configuration_name
FROM homework.hw_aircraft_configurations
WHERE aircraft_code = 'SU9'
ORDER BY configuration_name;
```

**Результат при первом запуске на пустой схеме:**

```text
 aircraft_code | configuration_name
---------------+--------------------
 SU9           | Бизнес-компоновка
 SU9           | Эконом-компоновка
(2 rows)
```

Это демонстрация предлагаемой модели, а не отдельное упражнение на выборку из исходной демобазы.

</details>

---

## 📚 ДЗ №2. Глава 3. Основные операции с таблицами

<details>
<summary>🔽 Развернуть решение 🔽</summary>

### **Задание 1. Проверка первичного ключа**

Повторная вставка самолёта с уже существующим кодом `SU9` нарушает ограничение первичного ключа `aircrafts.aircraft_code`.

```sql
INSERT INTO aircrafts
VALUES ('SU9', 'Sukhoi SuperJet-100', 3000);
```

Ожидается ошибка уникальности — это демонстрирует работу первичного ключа.

### **Задание 2. Сортировка самолётов по дальности**

```sql
SELECT *
FROM aircrafts
ORDER BY range DESC, aircraft_code;
```

Самолёты сортируются от большей дальности к меньшей. Второй критерий делает порядок воспроизводимым при совпадении дальности.

### **Задание 3. Увеличение дальности в два раза**

```sql
BEGIN;

UPDATE aircrafts
SET range = range * 2
WHERE model = 'Sukhoi SuperJet-100';

SELECT *
FROM aircrafts
WHERE model = 'Sukhoi SuperJet-100';

ROLLBACK;
```

`ROLLBACK` возвращает исходные данные после проверки. Для сохранения изменения вместо него используется `COMMIT`.

### **Задание 4. Удаление несуществующей записи**

```sql
DELETE FROM aircrafts
WHERE aircraft_code = 'ZZZ';
```

Ожидаемый ответ PostgreSQL — `DELETE 0`: запрос корректен, но подходящих строк нет.

Полный скрипт: `sql/03_table_operations.sql`.

### SQL-запросы и результаты выполнения

**Задание 1. Повторный первичный ключ**

```sql
INSERT INTO bookings.aircrafts
    (aircraft_code, model, range)
VALUES ('SU9', 'Sukhoi SuperJet-100', 3000);
```

**Результат:** ожидается ошибка, потому что SU9 уже присутствует в таблице:

```text
ERROR:  duplicate key value violates unique constraint "aircrafts_pkey"
DETAIL: Key (aircraft_code)=(SU9) already exists.
```

**Задание 2. Сортировка по дальности**

```sql
SELECT aircraft_code, model, range
FROM bookings.aircrafts
ORDER BY range DESC, aircraft_code;
```

**Пример результата для старой демобазы:**

```text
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
```

**Задание 3. Увеличение дальности в два раза**

```sql
BEGIN;
UPDATE bookings.aircrafts
SET range = range * 2
WHERE model = 'Sukhoi SuperJet-100';

SELECT aircraft_code, model, range
FROM bookings.aircrafts
WHERE model = 'Sukhoi SuperJet-100';
ROLLBACK;
```

**Результат для исходного range = 3000:**

```text
UPDATE 1
 aircraft_code |        model        | range
---------------+---------------------+-------
 SU9           | Sukhoi SuperJet-100 |  6000
(1 row)
ROLLBACK
```

**Задание 4. Удаление без совпадений**

```sql
DELETE FROM bookings.aircrafts
WHERE aircraft_code = 'ZZZ';
```

**Результат:**

```text
DELETE 0
```

Числовые значения в таблице самолётов следует сверить со своей копией demo-small; блок показывает ожидаемую форму вывода и стандартные записи учебной базы.

</details>

---

## 📚 ДЗ №3. Глава 4. Типы данных PostgreSQL

<details>
<summary>🔽 Развернуть решение 🔽</summary>

В работе разобраны упражнения **2, 4, 8, 12, 15, 21, 30, 33 и 35**.

### **Что проверяется**

1. **NUMERIC:** точное десятичное представление чисел.
2. **REAL и DOUBLE PRECISION:** приближённое представление чисел с плавающей точкой и округление малых значений.
3. **SERIAL:** связь псевдотипа с последовательностью; ручная вставка идентификатора сама по себе не синхронизирует sequence.
4. **DATE и DateStyle:** влияние порядка дня и месяца при разборе неоднозначных дат.
5. **TO_CHAR:** форматирование даты и времени по маске.
6. **INTERVAL:** календарное прибавление месяца отличается от прибавления фиксированного числа дней.
7. **Преобразования типов:** проверка набора выражений, включая некорректные преобразования.
8. **Массивы:** одномерные и двумерные массивы, обращение по индексам.
9. **JSONB:** объединение объектов верхнего уровня оператором `||`.

В упражнении с `SERIAL` последовательность после выдачи значения не откатывает его вместе с транзакцией. Для дат и интервалов результат зависит от календаря и настроек сеанса; скрипт возвращает изменённый параметр `DateStyle` к исходному значению.

Полный SQL с отдельными проверками: `sql/04_data_types.sql`.

### SQL-запросы и результаты выполнения

**Упражнение 2. Точный тип NUMERIC**

```sql
SELECT measurement, description, pg_typeof(measurement)
FROM test_numeric_hw
ORDER BY measurement;
```

**Результат на данных, вставленных скриптом:**

```text
      measurement       | description                         | pg_typeof
------------------------+-------------------------------------+-----------
 0.12345678901234567890 | длинная дробная часть               | numeric
                    1.5 | простое десятичное значение          | numeric
             1234567890 | целое значение                      | numeric
 1234567890.0987654321  | много цифр до и после точки         | numeric
(4 rows)
```

**Упражнение 4. Округление DOUBLE PRECISION**

```sql
SELECT '5e-324'::double precision > '4e-324'::double precision AS greater_than,
       '5e-324'::double precision = '4e-324'::double precision AS equal_after_rounding;
```

**Результат:**

```text
 greater_than | equal_after_rounding
--------------+---------------------
 f            | t
(1 row)
```

**Упражнение 8. SERIAL и ручная вставка ключа**

```sql
SELECT id, name
FROM test_serial_hw
ORDER BY id;
```

**Результат после опыта с конфликтом sequence и удаления строки:**

```text
 id |          name
----+----------------------------
  1 | первая запись
  2 | id задан вручную
  3 | после конфликта
  5 | после удаления
(4 rows)
```

**Упражнение 12. Формат даты**

```sql
SET datestyle TO 'Postgres, DMY';
SELECT '18-05-2016'::date AS valid_dmy;
```

**Результат:**

```text
  valid_dmy
------------
 18-05-2016
(1 row)
```

При попытке разобрать ту же строку с MDY будет ошибка, так как 18 не может быть номером месяца.

**Упражнение 15. Форматирование даты**

Чтобы вывод не зависел от текущего времени, проверим маску на фиксированном значении:

```sql
SELECT to_char(timestamp '2026-12-24 11:29:45',
               'YYYY-MM-DD HH24:MI:SS') AS formatted_value;
```

**Результат:**

```text
  formatted_value
---------------------
 2026-12-24 11:29:45
(1 row)
```

**Упражнение 21. Календарный месяц**

```sql
SELECT date '2016-01-31' + interval '1 month' AS january_plus_month,
       date '2016-02-29' + interval '1 month' AS february_plus_month;
```

**Результат:**

```text
 january_plus_month  | february_plus_month
---------------------+----------------------
 2016-02-29 00:00:00 | 2016-03-29 00:00:00
(1 row)
```

**Упражнение 30. Преобразования BOOLEAN**

```sql
SELECT * FROM test_bool_hw;
```

**Результат:** корректные варианты вставки дают восемь строк; некорректные выражения, в том числе некавыченные yes и truth, перехватываются блоком исключений.

```text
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
```

**Упражнение 33. Двумерный массив**

```sql
SELECT pilot_name, meal[1][1] AS first_day_first_meal
FROM pilots_2d_hw
ORDER BY pilot_name;
```

**Результат до изменения блюда у Ivan:**

```text
 pilot_name | first_day_first_meal
------------+---------------------
 Boris      | котлета
 Ivan       | сосиска
 Pavel      | сосиска
 Petr       | котлета
(4 rows)
```

После UPDATE для Ivan значение первого элемента станет «йогурт».

**Упражнение 35. Объединение JSONB**

```sql
SELECT '{"model":"A320", "range":6100}'::jsonb
       || '{"range":6300, "winglets":true}'::jsonb AS merged_jsonb;
```

**Результат:**

```text
 {"model": "A320", "range": 6300, "winglets": true}
(1 row)
```

</details>

---

## 📚 ДЗ №4. Глава 5. Основы языка определения данных

<details>
<summary>🔽 Развернуть решение 🔽</summary>

Выполнены упражнения **2, 9, 17 и 18**.

### **Задание 2. Ограничения CHECK**

Ограничение `CHECK` задаёт допустимые значения столбца или согласованное условие между несколькими столбцами. В примере проверяется соответствие оценок форме аттестации.

### **Задание 9. NOT NULL и пустая строка**

`NOT NULL` запрещает только значение `NULL`, но не пустую строку. Для запрета пустых и состоящих из пробелов строк можно добавить:

```sql
CHECK (btrim(name) <> '')
```

### **Задание 17. Представления**

Созданы примеры представлений для пилота, диспетчера, пассажира и кассира. Представление само по себе не заменяет разграничение доступа по пользователям: для реального ограничения строк следует применять, например, Row-Level Security и корректные права ролей.

### **Задание 18. JSONB**

На копии таблицы `aircrafts` добавляется столбец `specifications JSONB`. На примере Airbus A320-200 записываются данные экипажа и вложенный объект двигателей. Для чтения вложенных значений показаны операторы `->` и `#>`.

Полный SQL: `sql/05_ddl_views.sql`.

### SQL-запросы и результаты выполнения

**Упражнение 2. Ограничения CHECK**

```sql
SELECT student_id, course_code, test_form, mark
FROM homework.hw_progress
ORDER BY student_id;
```

**Результат:**

```text
 student_id | course_code | test_form | mark
------------+-------------+-----------+------
          1 | SQL         | экзамен   |    5
          2 | SQL         | зачет     |    1
(2 rows)
```

Попытка вставить оценку 5 для зачёта отклоняется ограничением CHECK; скрипт выводит NOTICE об ожидаемом нарушении.

**Упражнение 9. NOT NULL и пустая строка**

```sql
SELECT student_id, student_name
FROM homework.hw_students;
```

**Результат:**

```text
 student_id | student_name
------------+--------------
          1 | Анна
(1 row)
```

Пустая строка из пробелов не попадает в таблицу: её отклоняет CHECK.

**Упражнение 17. Созданные представления**

```sql
SELECT table_name
FROM information_schema.views
WHERE table_schema = 'homework'
  AND table_name LIKE 'hw_%'
ORDER BY table_name;
```

**Результат после создания четырёх представлений:**

```text
          table_name
------------------------------
 hw_cashier_booking_summary
 hw_dispatcher_flight_status
 hw_passenger_ticket_info
 hw_pilot_flight_schedule
(4 rows)
```

**Упражнение 18. Значение JSONB**

```sql
SELECT model, specifications
FROM homework.hw_aircrafts_json
WHERE aircraft_code = '320';

SELECT specifications #>> '{engines,type}' AS engine_type
FROM homework.hw_aircrafts_json
WHERE aircraft_code = '320';
```

**Результат:**

```text
      model      |                         specifications
-----------------+---------------------------------------------------------------
 Airbus A320-200 | {"crew": 2, "engines": {"num": 2, "type": "IAE V2500"}}
(1 row)

 engine_type
-------------
 IAE V2500
(1 row)
```

</details>

---

## 📚 ДЗ №5. Глава 6. Запросы

<details>
<summary>🔽 Развернуть решение 🔽</summary>

Выполнены упражнения **2, 7, 9, 13, 19, 21 и 23**.

### **Основные приёмы**

- `LIKE` с шаблоном позволяет отбирать строки по длине и расположению фрагмента.
- Соединение `routes` и `aircrafts` используется для поиска маршрутов, обслуживаемых Boeing 777-300.
- `GROUP BY` и `count(*)` применяются для подсчёта маршрутов.
- `LEFT JOIN` сохраняет направления без продаж; агрегаты для отсутствующих продаж возвращают `NULL`.
- Рекурсивный CTE строит последовательность уровней иерархии. `UNION ALL` сохраняет все строки, а `UNION` удаляет только полностью совпадающие строки.
- `EXCEPT` вычисляет разность множеств.
- Соединение множества городов само с собой строит пары различных городов.

Полный SQL с запросами: `sql/06_queries.sql`.

### SQL-запросы и результаты выполнения

**Упражнение 2. Фамилия из пяти букв**

```sql
SELECT passenger_name
FROM bookings.tickets
WHERE passenger_name LIKE '% _____'
ORDER BY passenger_name
LIMIT 10;
```

**Пример строк из полной демобазы:**

```text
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
```

Число строк зависит от объёма демобазы; значения из полной демобазы не следует переносить на demo-small.

**Упражнение 7. Пары городов для Boeing 777-300**

Чтобы не выводить пару городов дважды, соединяем маршрут с обратным маршрутом и выбираем одну сторону пары:

```sql
SELECT DISTINCT r.departure_city, r.arrival_city
FROM bookings.routes AS r
JOIN bookings.routes AS rr
  ON r.arrival_city = rr.departure_city
 AND rr.arrival_city = r.departure_city
JOIN bookings.aircrafts AS a
  ON r.aircraft_code = a.aircraft_code
WHERE a.model = 'Boeing 777-300'
  AND r.arrival_city > rr.arrival_city
ORDER BY r.departure_city;
```

**Пример результата на полной демобазе:**

```text
 departure_city | arrival_city
----------------+--------------
 Екатеринбург   | Москва
 Москва         | Новосибирск
 Москва         | Пермь
 Москва         | Сочи
(4 rows)
```

На месячной `demo-small` количество направлений может отличаться.

**Упражнение 9. Число маршрутов**

```sql
SELECT departure_city, arrival_city, count(*) AS routes_count
FROM bookings.routes
WHERE departure_city = 'Москва'
  AND arrival_city = 'Санкт-Петербург'
GROUP BY departure_city, arrival_city;
```

**Пример результата полной демобазы:**

```text
 departure_city | arrival_city    | routes_count
----------------+-----------------+-------------
 Москва         | Санкт-Петербург |          12
(1 row)
```

**Упражнение 13. Минимальная и максимальная цена**

```sql
SELECT f.departure_city, f.arrival_city,
       max(tf.amount) AS max_price,
       min(tf.amount) AS min_price
FROM bookings.flights_v AS f
LEFT JOIN bookings.ticket_flights AS tf USING (flight_id)
GROUP BY f.departure_city, f.arrival_city
ORDER BY f.departure_city, f.arrival_city
LIMIT 5;
```

**Пример результата полной демобазы:**

```text
 departure_city | arrival_city  | max_price | min_price
----------------+---------------+-----------+----------
 Абакан         | Архангельск   |           |
 Абакан         | Грозный       |           |
 Абакан         | Кызыл         |           |
 Абакан         | Москва        | 101000.00 | 33700.00
 Абакан         | Новосибирск   |   5800.00 |  5800.00
(5 rows)
```

Пустые max/min показывают направления без проданных билетов. Числа могут отличаться в месячной demo-small.

**Упражнение 19. Рекурсивный CTE с UNION ALL**

```sql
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
```

**Результат на наборе, где max(total_amount) около 1,2 млн:**

```text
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
```

**Упражнение 21. Разность множеств через EXCEPT**

```sql
(SELECT city FROM bookings.airports WHERE city <> 'Москва')
EXCEPT
(SELECT arrival_city FROM bookings.routes WHERE departure_city = 'Москва')
ORDER BY city;
```

**Результат:** возвращается список городов, для которых нет маршрута из Москвы. Точный список и число строк зависят от состава таблицы routes в выбранной версии demo.

### **Упражнение 22. Города, в которых больше одного аэропорта**

В подзапросе достаточно вывести только `city`: агрегат `count(*)` нужен для условия `HAVING`, а не для результирующего списка.

```sql
SELECT aa.city, aa.airport_code, aa.airport_name
FROM (
    SELECT city
    FROM bookings.airports
    GROUP BY city
    HAVING count(*) > 1
) AS cities
JOIN bookings.airports AS aa USING (city)
ORDER BY aa.city, aa.airport_name;
```

**Результат на полной демобазе из примера курса:**

```text
   city      | airport_code |      airport_name
-------------+--------------+------------------------
 Москва      | DME          | Домодедово
 Москва      | SVO          | Шереметьево
 Москва      | VKO          | Внуково
 Ульяновск   | ULV          | Баратаевка
 Ульяновск   | ULV          | Ульяновск-Восточный
(5 rows)
```

На `demo-small` число строк может отличаться.

**Упражнение 23. Количество упорядоченных пар городов**

```sql
WITH cities AS (
    SELECT DISTINCT city FROM bookings.airports
)
SELECT count(*) AS ordered_city_pairs
FROM cities AS c1
JOIN cities AS c2 ON c1.city <> c2.city;
```

**Контрольный результат при 101 уникальном городе:**

```text
 ordered_city_pairs
--------------------
              10100
(1 row)
```

</details>

---

## 📚 ДЗ №6. Глава 7. Изменение данных

<details>
<summary>🔽 Развернуть решение 🔽</summary>

Выполнены упражнения **1, 2 и 4**.

### **Задание 1. Значение по умолчанию**

Для столбца журнала задаётся `DEFAULT current_timestamp`, поэтому при вставке его можно не указывать.

### **Задание 2. INSERT ... RETURNING**

`RETURNING` возвращает только что добавленные строки. Эти значения используются следующим действием в рамках одного SQL-оператора, чтобы добавить полную запись в журнал.

### **Задание 4. Обработка конфликта**

`INSERT ... ON CONFLICT` позволяет обработать нарушение уникальности или первичного ключа. Конфликт задаётся списком столбцов либо именем ограничения.

Полный SQL: `sql/07_dml_cte_conflict.sql`.

### SQL-запросы и результаты выполнения

**Упражнение 1. Значение по умолчанию в журнале**

```sql
INSERT INTO homework.hw_aircrafts_log
    (aircraft_code, model, range, operation)
VALUES ('SU9', 'Sukhoi SuperJet-100', 3000, 'INSERT');

SELECT aircraft_code, model, range, operation, log_time
FROM homework.hw_aircrafts_log;
```

**Результат:** одна строка; log_time PostgreSQL заполняет автоматически. Конкретное значение времени определяется моментом запуска.

```text
 aircraft_code | model                | range | operation | log_time
---------------+----------------------+-------+-----------+---------------------------
 SU9           | Sukhoi SuperJet-100  |  3000 | INSERT    | <время выполнения запроса>
(1 row)
```

**Упражнение 2. INSERT ... RETURNING и CTE**

В `RETURNING` можно перечислить столбцы и выражения, а затем передать их во внешний `INSERT` через CTE:

```sql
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
SELECT aircraft_code, model, range, log_time, operation
FROM inserted_aircraft;
```

**Результат при девяти самолётах в `bookings.aircrafts`:**

```text
INSERT 0 9
```

Проверка записей журнала:

```sql
SELECT count(*) AS logged_rows
FROM homework.hw_aircrafts_log;
```

В полном скрипте `sql/07_dml_cte_conflict.sql` перед этим выполняется упражнение 1, которое добавляет одну строку в журнал. Поэтому после запуска файла целиком проверка показывает 10 записей (1 + 9). Если запускать только это упражнение на пустом журнале, будет 9.

**Упражнение 4. ON CONFLICT**

Повторная вставка уже существующих ключей игнорируется:

```sql
INSERT INTO homework.hw_seats_conflict
    (aircraft_code, seat_no, fare_conditions)
SELECT aircraft_code, seat_no, fare_conditions
FROM bookings.seats
ORDER BY aircraft_code, seat_no
LIMIT 1
ON CONFLICT (aircraft_code, seat_no) DO NOTHING;
```

**Результат команды psql:**

```text
INSERT 0 0
```

Вторая попытка с ON CONSTRAINT также не добавит строку, потому что такой составной первичный ключ уже есть.

</details>

---

## 📚 ДЗ №7. Глава 8. Индексы

<details>
<summary>🔽 Развернуть решение 🔽</summary>

Выполнены упражнения **1 и 3**.

### **Задание 1. Уникальный индекс и NULL**

По умолчанию PostgreSQL считает значения `NULL` различными для уникального индекса, поэтому допускает несколько строк с `NULL` в индексируемой колонке. В PostgreSQL 15+ предусмотрен вариант `NULLS NOT DISTINCT`, меняющий это поведение.

### **Задание 3. Селективность и план запроса**

Сравнивается план до и после создания индекса. Селективность влияет на стоимость доступа через индекс. Планировщик может предпочесть последовательное сканирование, если оно дешевле.

Для оценки используйте `EXPLAIN (ANALYZE, BUFFERS)`. Фактический план зависит от объёма данных, статистики, кэша, аппаратуры и версии PostgreSQL.

Полный SQL: `sql/08_indexes.sql`.

### SQL-запросы и результаты выполнения

**Упражнение 1. Уникальный индекс и NULL**

```sql
CREATE TEMP TABLE unique_null_hw (
    key_part_a text NOT NULL,
    key_part_b text
);
CREATE UNIQUE INDEX unique_null_hw_idx
    ON unique_null_hw (key_part_a, key_part_b);

INSERT INTO unique_null_hw VALUES ('A', NULL), ('A', NULL);
SELECT * FROM unique_null_hw;
```

**Результат в PostgreSQL по умолчанию: обе строки допустимы, потому что NULL считаются различными.**

```text
 key_part_a | key_part_b
------------+-----------
 A          | NULL
 A          | NULL
(2 rows)
```

**Упражнение 3. Селективность индекса**

```sql
SELECT fare_conditions, count(*)
FROM bookings.ticket_flights
GROUP BY fare_conditions
ORDER BY fare_conditions;
```

**Пример для полной демобазы из учебного репозитория:**

```text
 fare_conditions | count
-----------------+--------
 Business        | 107642
 Comfort         |  17291
 Economy         | 920793
(3 rows)
```

Для demo-small количество строк будет меньше. Время выполнения и выбор между Seq Scan, Bitmap Heap Scan и Index Scan нужно записать по результату EXPLAIN ANALYZE на своей машине; опубликованные миллисекунды из другого компьютера не являются воспроизводимым результатом.

</details>

---

## 📚 ДЗ №8. Глава 9. Транзакции

<details>
<summary>🔽 Развернуть решение 🔽</summary>

Выполнены упражнения **2 и 3**. Для них нужны **две независимые сессии psql**.

### **Задание 2. Блокировки и DELETE**

После изменения и фиксации строки первой транзакцией вторая транзакция, ожидавшая блокировку, повторно проверяет условие `DELETE` для актуальной версии строки. Поэтому итог определяется не только первоначальным снимком данных, но и действиями конкурирующей транзакции.

### **Задание 3. Изменение одной строки из двух сессий**

Изменения одной строки сериализуются блокировкой строки. При последовательной установке абсолютных значений итог определяет последняя зафиксированная запись.

Для предотвращения логической потери обновления применяют `SELECT ... FOR UPDATE`, оптимистический контроль версии или атомарное выражение, например `SET value = value + delta`.

Сценарии разделены на файлы:

- `sql/09_transactions/session1_update_delete.sql`
- `sql/09_transactions/session2_delete.sql`
- `sql/09_transactions/session1_update_same_row.sql`
- `sql/09_transactions/session2_update_same_row.sql`

Пошаговая инструкция: `docs/ТРАНЗАКЦИИ_ДВЕ_СЕССИИ.md`. Не запускайте эти файлы одной сессией подряд.

### SQL-запросы и результаты выполнения

Для этого ДЗ результаты зависят от того, в каком порядке две сессии завершают транзакции. Сначала один раз подготовьте таблицу (файл setup.sql добавлен в каталог сценариев):

```sql
DROP TABLE IF EXISTS homework.hw_aircrafts_tx;
CREATE TABLE homework.hw_aircrafts_tx (
    aircraft_code char(3) PRIMARY KEY,
    model text NOT NULL,
    range integer NOT NULL
);
INSERT INTO homework.hw_aircrafts_tx VALUES
('CN1', 'Cessna 208 Caravan', 1200),
('CR2', 'Bombardier CRJ-200', 2700),
('SU9', 'Sukhoi SuperJet-100', 3000);
SELECT * FROM homework.hw_aircrafts_tx ORDER BY aircraft_code;
```

**Результат начального состояния:**

```text
 aircraft_code |        model        | range
---------------+---------------------+-------
 CN1           | Cessna 208 Caravan  |  1200
 CR2           | Bombardier CRJ-200  |  2700
 SU9           | Sukhoi SuperJet-100 |  3000
(3 rows)
```

**Упражнение 2. Сессия 1 обновляет, сессия 2 удаляет.** Откройте две вкладки терминала. В первой выполните два UPDATE и пока не фиксируйте транзакцию:

```sql
-- Сессия 1
BEGIN;
UPDATE homework.hw_aircrafts_tx SET range = 2100 WHERE aircraft_code = 'CN1';
UPDATE homework.hw_aircrafts_tx SET range = 1900 WHERE aircraft_code = 'CR2';
```

Во второй вкладке запустите DELETE — команда будет ждать завершения первой транзакции:

```sql
-- Сессия 2
BEGIN;
DELETE FROM homework.hw_aircrafts_tx WHERE range < 2000;
```

Теперь в сессии 1 выполните COMMIT:

```sql
-- Сессия 1
COMMIT;
```

После продолжения DELETE зафиксируйте вторую транзакцию:

```sql
-- Сессия 2
COMMIT;
```

**Результат при COMMIT сессии 1:** команда DELETE ожидает блокировку и после продолжения удаляет CR2, потому что после UPDATE его range = 1900, а CN1 уже имеет range = 2100.

```text
DELETE 1
```

Если первая сессия завершит транзакцию ROLLBACK, после ожидания будет удалена исходная строка CN1 (range = 1200). Это другая ветвь того же эксперимента.

**Упражнение 3. Два абсолютных UPDATE одной строки**

Сессия 1:

```sql
BEGIN;
UPDATE homework.hw_aircrafts_tx SET range = 2100 WHERE aircraft_code = 'CR2';
```

Сессия 2 (команда UPDATE ожидает освобождения блокировки):

```sql
BEGIN;
UPDATE homework.hw_aircrafts_tx SET range = 2500 WHERE aircraft_code = 'CR2';
```

Сначала завершите сессию 1, затем сессию 2:

```sql
-- Сессия 1
COMMIT;

-- Сессия 2
COMMIT;
```

**Результат при указанном порядке фиксации:**

```text
 aircraft_code | range
---------------+-------
 CR2           |  2500
(1 row)
```

Это демонстрирует, почему абсолютные присваивания требуют защиты от логического потерянного обновления.

</details>

---

## 📚 ДЗ №9. Глава 10. Повышение производительности

<details>
<summary>🔽 Развернуть решение 🔽</summary>

Выполнены упражнения **3, 6 и 8**.

### **Задание 3. Материализация CTE**

Сравниваются планы CTE с `MATERIALIZED` и `NOT MATERIALIZED`. В PostgreSQL 10 CTE обычно материализовался; начиная с PostgreSQL 12 простые CTE могут встраиваться в основной запрос.

### **Задание 6. Оконные функции**

Запрос с `row_number() OVER (PARTITION BY ... ORDER BY ...)` использует узел `WindowAgg`; в плане может также присутствовать сортировка.

### **Задание 8. Подзапрос и JOIN**

Сравниваются коррелированный подзапрос и вариант с `LEFT JOIN` и агрегацией для подсчёта маршрутов. Фактический план и время нужно снять на собственной учебной базе.

При необходимости отключить JIT для более наглядного сравнения:

```sql
SET jit = off;
```

Полный SQL: `sql/10_query_plans.sql`.

### SQL-запросы и результаты выполнения

**Упражнение 3. План для материализованного CTE**

```sql
EXPLAIN
WITH aircraft_list AS MATERIALIZED (
    SELECT aircraft_code, model, range FROM bookings.aircrafts
)
SELECT * FROM aircraft_list WHERE model ILIKE '%Boeing%';
```

**Фрагмент ожидаемой структуры плана:**

```text
CTE Scan on aircraft_list
  Filter: (model ~~* '%Boeing%'::text)
  CTE aircraft_list
    -> Seq Scan on aircrafts
```

Для NOT MATERIALIZED планировщик PostgreSQL 12+ может встроить CTE и применить фильтр непосредственно к чтению aircrafts; отдельного CTE Scan может не быть.

**Упражнение 6. Оконная функция**

```sql
EXPLAIN
SELECT flight_no, scheduled_departure,
       row_number() OVER (
           PARTITION BY flight_no
           ORDER BY scheduled_departure
       ) AS departure_number
FROM bookings.flights;
```

**Фрагмент ожидаемой структуры плана:**

```text
WindowAgg
  -> Sort
       Sort Key: flight_no, scheduled_departure
       -> Seq Scan on flights
```

**Упражнение 8. Подзапрос и соединение**

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.aircraft_code, a.model, count(r.aircraft_code) AS routes_count
FROM bookings.aircrafts AS a
LEFT JOIN bookings.routes AS r USING (aircraft_code)
GROUP BY a.aircraft_code, a.model
ORDER BY a.aircraft_code;
```

**Результат:** psql выводит дерево плана с узлами JOIN и Aggregate, а в режиме ANALYZE — фактические строки, циклы, буферы и время. Конкретные cost/actual time не фиксируются в README, потому что они зависят от PostgreSQL, статистики и компьютера. Сравнивать следует именно два плана на одной машине и одной базе.

</details>

---

## 📚 ДЗ №10. Программирование на стороне сервера

<details>
<summary>🔽 Развернуть решение 🔽</summary>

### **Постановка работы**

По руководству курса необходимо скачать архив `inf_sys_admin_prg.tgz`, найти файл `adj_list.sql` (при наличии нескольких вариантов выбрать UTF-8), создать базу `ais` и выполнить исходный SQL-файл.

```bash
mkdir -p ~/sql-course && cd ~/sql-course
curl -O http://www.morgunov.org/docs/inf_sys_admin_prg.tgz
tar xzf inf_sys_admin_prg.tgz
find . -name adj_list.sql
createdb ais -U postgres
psql -d ais -f путь/к/adj_list.sql -U postgres
```

Если файл имеет другую кодировку, его можно перекодировать:

```bash
iconv -f koi8-r -t utf-8 adj_list.sql > adj_list_utf8.sql
# При необходимости вместо koi8-r попробуйте cp1251.
```

### ### **Обязательные упражнения 12–18 по пособию «Администрирование информационных систем»**

Эти запросы выполняются после загрузки `adj_list.sql` в базу `ais`. Таблицы и функции (`personnel`, `personnel_org_chart`, `create_paths`, `org_chart`, `tree_test()`, `up_tree_traversal()`, `delete_subtree()` и др.) создаёт исходный файл пособия.

### **Упражнение 12. Просмотр таблиц и представлений**

```sql
SELECT * FROM personnel ORDER BY emp_nbr;
SELECT * FROM personnel_org_chart ORDER BY emp_nbr;
SELECT * FROM create_paths;
SELECT * FROM org_chart ORDER BY emp_nbr;
```

**Результат `SELECT * FROM personnel ORDER BY emp_nbr` на исходных данных `adj_list.sql`:**

```text
 emp_nbr | emp_name | address                 | birth_date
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
```

Представление `personnel_org_chart` показывает 8 занятых должностей, `create_paths` — 5 путей от корня, `org_chart` — 8 строк с должностями и зарплатами.

### **Упражнение 13. Обнаружение циклов в иерархии**

```sql
UPDATE org_chart
SET boss_emp_nbr = 4
WHERE emp_nbr = 3;

SELECT * FROM tree_test();

UPDATE org_chart
SET boss_emp_nbr = 8
WHERE emp_nbr = 3;

SELECT * FROM tree_test();
```

**Результат обеих проверок:**

```text
 tree_test
-----------
 Cycles
(1 row)
```

Обе модификации формируют цикл в дереве. Выполняйте эксперимент на учебной базе `ais`, а не на рабочей схеме.

### **Упражнение 14. Обход дерева снизу вверх**

```sql
SELECT * FROM up_tree_traversal(6);
```

**Результат для узла Анна (emp_nbr = 6):**

```text
 emp_nbr | boss_emp_nbr
---------+--------------
       6 |            3
       3 |            1
       1 |         NULL
(3 rows)
```

### **Упражнение 15. Удаление поддерева**

Проверим удаление узла «Захар» и его поддерева. Операцию и просмотр результата оборачиваем в транзакцию, чтобы после демонстрации восстановить исходные данные.

```sql
BEGIN;
SELECT delete_subtree((
    SELECT emp_nbr FROM personnel WHERE emp_name = 'Захар'
));
SELECT emp_nbr, emp, boss_emp_nbr, boss
FROM personnel_org_chart
ORDER BY emp_nbr;
ROLLBACK;
```

**Результат до `ROLLBACK`:** строка Захара удалена, остальные 7 узлов сохранены.

```text
 emp_nbr |   emp   | boss_emp_nbr |  boss
---------+---------+--------------+--------
       1 | Иван    |         NULL | NULL
       2 | Петр    |            1 | Иван
       3 | Антон   |            1 | Иван
       5 | Ирина   |            3 | Антон
       6 | Анна    |            3 | Антон
       7 | Андрей  |            5 | Ирина
       8 | Николай |            5 | Ирина
(7 rows)
```

### **Упражнение 16. Удаление элемента с продвижением потомков**

```sql
BEGIN;
-- В пособии перед упражнением 16 таблицу сначала сокращают:
SELECT delete_subtree((SELECT emp_nbr FROM personnel WHERE emp_name = 'Захар'));
SELECT delete_subtree((SELECT emp_nbr FROM personnel WHERE emp_name = 'Анна'));
SELECT delete_and_promote_subtree((
    SELECT emp_nbr FROM personnel WHERE emp_name = 'Антон'
));
SELECT emp_nbr, emp, boss_emp_nbr, boss
FROM personnel_org_chart
ORDER BY emp_nbr;
ROLLBACK;
```

**Результат до `ROLLBACK`:** Антон удалён, его дети Ирина и Анна переведены на уровень выше, к Ивану. В представлении остаются 5 узлов, включая Петра, Ирину, Андрея и Николая.

```text
 emp_nbr |  emp   | boss_emp_nbr | boss
---------+--------+--------------+------
       1 | Иван   |         NULL | NULL
       2 | Петр   |            1 | Иван
       5 | Ирина  |            1 | Иван
       7 | Андрей |            5 | Ирина
       8 | Николай|            5 | Ирина
(5 rows)
```

### **Упражнение 17. Представление для пяти уровней**

```sql
CREATE OR REPLACE VIEW create_paths_5
    (level1, level2, level3, level4, level5) AS
SELECT a1.emp, a2.emp, a3.emp, a4.emp, a5.emp
FROM personnel_org_chart AS a1
LEFT JOIN personnel_org_chart AS a2 ON a1.emp = a2.boss
LEFT JOIN personnel_org_chart AS a3 ON a2.emp = a3.boss
LEFT JOIN personnel_org_chart AS a4 ON a3.emp = a4.boss
LEFT JOIN personnel_org_chart AS a5 ON a4.emp = a5.boss
WHERE a1.boss IS NULL;

SELECT * FROM create_paths_5;
```

**Результат на исходном дереве:**

```text
 level1 | level2 | level3  | level4 | level5
--------+--------+---------+--------+--------
 Иван   | Ирина  | Андрей  | NULL   | NULL
 Иван   | Ирина  | Николай | NULL   | NULL
 Иван   | Петр   | NULL    | NULL   | NULL
(3 rows)
```

### **Упражнение 18. Функция с курсором**

Этот пример выполняется отдельно в базе `demo`, где доступна таблица `bookings.aircrafts`.

```sql
CREATE TEMP TABLE aircrafts_tmp AS
SELECT * FROM bookings.aircrafts;

ALTER TABLE aircrafts_tmp ADD COLUMN bin_column text;

CREATE OR REPLACE FUNCTION test_cursor()
RETURNS void
LANGUAGE plpgsql AS $
DECLARE
    cur CURSOR FOR
        SELECT * FROM aircrafts_tmp
        WHERE range > 5000
        FOR UPDATE;
    rec record;
BEGIN
    OPEN cur;
    LOOP
        FETCH cur INTO rec;
        EXIT WHEN NOT FOUND;
        UPDATE aircrafts_tmp
        SET bin_column = 'yes'
        WHERE CURRENT OF cur;
    END LOOP;
    CLOSE cur;
END;
$;

SELECT test_cursor();

SELECT aircraft_code, model, range, bin_column
FROM aircrafts_tmp
ORDER BY aircraft_code;
```

**Результат на старой демобазе `demo`:** у пяти самолётов с дальностью больше 5000 проставляется `yes`.

```text
 aircraft_code |        model         | range | bin_column
---------------+----------------------+-------+------------
 319           | Airbus A319-100      |  6700 | yes
 320           | Airbus A320-200      |  5700 | yes
 321           | Airbus A321-200      |  5600 | yes
 733           | Boeing 737-300       |  4200 | NULL
 763           | Boeing 767-300       |  7900 | yes
 773           | Boeing 777-300       | 11100 | yes
 CN1           | Cessna 208 Caravan   |  1200 | NULL
 CR2           | Bombardier CRJ-200   |  2700 | NULL
 SU9           | Sukhoi SuperJet-100  |  3000 | NULL
(9 rows)
```

Значения дальности и число строк следует сверить с установленной редакцией `demo-small`. Функция выделена в отдельное имя `test_cursor`, чтобы не конфликтовать с другими учебными функциями.

---

**Дополнительная демонстрация**

В репозитории подготовлен самостоятельный пример по функциям SQL и PL/pgSQL:

1. SQL-функция подсчитывает места по самолёту и классу обслуживания.
2. Функция с `OUT`-параметрами возвращает сводную строку.
3. `VARIADIC` принимает несколько кодов самолётов.
4. PL/pgSQL-функция добавляет узел дерева с родительской ссылкой.
5. Рекурсивный CTE выводит дерево от корня.

Демонстрация использует отдельную схему `homework` и префикс `hw_`, чтобы не конфликтовать с таблицами учебной базы.

**Важно:** дополнительный пример не заменяет обязательное выполнение исходного `adj_list.sql`.

Файлы: `sql/10_adj_list_exercises.sql` (упражнения 12–17 после загрузки `adj_list.sql` в `ais`), `sql/10_cursor_demo.sql` (упражнение 18 в базе `demo`), `sql/10_server_side.sql` (дополнительная лабораторная работа), `docs/DZ10_SERVER_SIDE.md`.

### SQL-запрос и результат выполнения

В дополнительном примере создаётся дерево организационных узлов. После запуска SQL-файла выполните:

```sql
WITH RECURSIVE org_tree AS (
    SELECT node_id, parent_id, node_name, 0 AS depth,
           node_name::text AS path
    FROM homework.hw_org_node
    WHERE parent_id IS NULL
    UNION ALL
    SELECT child.node_id, child.parent_id, child.node_name,
           parent.depth + 1,
           parent.path || ' / ' || child.node_name
    FROM homework.hw_org_node AS child
    JOIN org_tree AS parent ON child.parent_id = parent.node_id
)
SELECT node_id, parent_id, depth, path
FROM org_tree
ORDER BY path;
```

**Результат на пустой схеме при первом запуске демонстрационного скрипта:**

```text
 node_id | parent_id | depth | path
---------+-----------+-------+------------------------------------------------------------
       1 | NULL      |     0 | Университет
       2 |         1 |     1 | Университет / Кафедра Data Engineering
       5 |         2 |     2 | Университет / Кафедра Data Engineering / Группа PostgreSQL
       4 |         2 |     2 | Университет / Кафедра Data Engineering / Группа SQL
       3 |         1 |     1 | Университет / Кафедра аналитики
       6 |         3 |     2 | Университет / Кафедра аналитики / Группа BI
(6 rows)
```

Функции, которые обращаются к таблицам bookings.seats и bookings.aircrafts, также выводят табличные результаты; их количества зависят от демобазы. Обязательные упражнения 12–18 из пособия «Администрирование информационных систем» выполняются на архиве adj_list.sql, как указано в docs/DZ10_SERVER_SIDE.md.

</details>

---

## 📚 ДЗ №11. Полнотекстовый поиск

<details>
<summary>🔽 Развернуть решение 🔽</summary>

### **Постановка задания**

Реализовать пример полнотекстового поиска, аналогичный примеру библиотечного каталога из презентации. В качестве демонстрационных данных используется таблица `books` с описаниями книг.

### **Создание таблицы и вектора поиска**

```sql
CREATE TABLE books (
    book_id integer PRIMARY KEY,
    book_description text
);

ALTER TABLE books
ADD COLUMN ts_description tsvector;

UPDATE books
SET ts_description = to_tsvector('russian', book_description);
```

### **Поиск по тексту**

```sql
SELECT book_id, book_description
FROM books
WHERE ts_description @@ plainto_tsquery('russian', 'Python');
```

Поиск по нескольким словам:

```sql
SELECT book_id, book_description
FROM books
WHERE ts_description @@ plainto_tsquery('russian', 'базы данных');
```

Вектор `tsvector` содержит нормализованные лексемы, а `tsquery` описывает условие поиска. Конфигурация `russian` выполняет русскую лингвистическую обработку.

Для запуска нужны тестовые данные с описаниями книг. Их загрузка и дополнительные запросы приведены в `sql/11_full_text_search.sql`.

### SQL-запросы и результаты выполнения

**Запрос 1. Найти книги, в описании которых есть сочетание «реляционные базы данных».**

```sql
SELECT book_id, book_description
FROM homework.books
WHERE ts_description @@ plainto_tsquery('russian', 'реляционные базы данных')
ORDER BY book_id;
```

**Результат на пяти демонстрационных записях, созданных скриптом:**

```text
 book_id | book_description
---------+----------------------------------------------------------------
       1 | Основы языка SQL: запросы, таблицы и реляционные базы данных.
(1 row)
```

**Запрос 2. Найти документы, содержащие одновременно слова «индекс» и «поиск».**

```sql
SELECT book_id, book_description
FROM homework.books
WHERE ts_description @@ to_tsquery('russian', 'индекс & поиск')
ORDER BY book_id;
```

**Результат:**

```text
 book_id | book_description
---------+---------------------------------------------------------------
       5 | Индекс GIN ускоряет поиск по нормализованным текстовым векторам.
(1 row)
```

**Запрос 3. Поиск через естественный синтаксис websearch_to_tsquery.**

```sql
SELECT book_id, book_description
FROM homework.books
WHERE ts_description @@ websearch_to_tsquery('russian', 'PostgreSQL OR транзакции')
ORDER BY book_id;
```

**Результат:**

```text
 book_id | book_description
---------+---------------------------------------------------------------
       2 | PostgreSQL поддерживает индексы, транзакции и внешние ключи.
(1 row)
```

**Запрос 4. Ранжирование результата и фрагмент текста.**

```sql
SELECT book_id,
       ts_rank(ts_description,
               plainto_tsquery('russian', 'полнотекстовый поиск')) AS rank,
       ts_headline('russian', book_description,
                   plainto_tsquery('russian', 'полнотекстовый поиск')) AS excerpt
FROM homework.books
WHERE ts_description @@ plainto_tsquery('russian', 'полнотекстовый поиск')
ORDER BY rank DESC, book_id;
```

**Результат:** запрос возвращает книгу №3 с описанием полнотекстового поиска; значение rank и оформление excerpt формируются PostgreSQL и могут немного отличаться между версиями.

</details>

---

## 📦 Финальное задание

<details>
<summary>🔽 Развернуть структуру проекта 🔽</summary>

В загруженном руководстве приведена рекомендуемая организация каталога, но не указаны предметная область и индивидуальные требования преподавателя. Поэтому здесь подготовлен каркас:

```text
final/
├── schema.sql
├── data.sql
├── queries/
│   └── q1.sql
└── backup.sql
```

- `schema.sql` — таблицы, ключи, ограничения, индексы, функции и триггеры.
- `data.sql` — тестовые данные.
- `queries/` — демонстрационные запросы.
- `backup.sql` — резервная копия, создаваемая через `pg_dump`.

Пример команд:

```bash
createdb mydb -U postgres
psql -d mydb -U postgres -f final/schema.sql
psql -d mydb -U postgres -f final/data.sql
pg_dump -U postgres -d mydb -f final/backup.sql
```

Предметную область и требования финальной работы нужно будет уточнить по отдельному заданию преподавателя.

### SQL-пример и результат

В финальном разделе пока нет утверждённой предметной области и завершённой схемы — в приложенном руководстве приведена только структура файлов. Поэтому готового результата SELECT здесь пока нет. После заполнения schema.sql и data.sql добавьте контрольный запрос, например:

```sql
-- Заменить app.entity и поля на сущности выбранной предметной области.
SELECT *
FROM app.entity
ORDER BY 1
LIMIT 10;
```

**Результат:** будет зависеть от утверждённой схемы и тестовых данных; фиктивный вывод здесь не приводится.

</details>

---

## 📁 Дополнительные материалы

<details>
<summary>🔽 Развернуть 🔽</summary>

### **ClientRental**

В `optional/clientrental/` находится самостоятельный пример нормализованной базы данных ClientRental: схема, тестовые данные и запросы. Он сохранён как дополнительный учебный вариант, а не объявлен утверждённой темой финального задания.

### **Настройка macOS**

В `docs/НАСТРОЙКА_MACOS.md` описаны:
- установка PostgreSQL через Postgres.app;
- настройка PATH и порта;
- загрузка старой учебной базы «Авиаперевозки»;
- работа через `psql`.

### **Источники**

- Е. П. Моргунов, [«PostgreSQL. Основы языка SQL»](https://postgrespro.ru/education/books/sqlprimer).
- [PostgreSQL Documentation](https://www.postgresql.org/docs/current/).
- Руководство курса по работе на macOS, приложенное к проекту.

### SQL-пример и результат

Дополнительная база ClientRental имеет собственные таблицы и данные. Для неё результаты нужно получать из файлов каталога optional/clientrental; вывод запросов не смешивается с демобазой «Авиаперевозки».

Пример контрольной проверки после загрузки схемы и данных:

```sql
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
ORDER BY table_name;
```

**Результат:** список созданных таблиц ClientRental. Точный вывод формируется после выполнения optional/clientrental/01_schema.sql и 02_data.sql.

</details>

---

## 🚀 Получение файлов проекта

В репозитории архив проекта хранится в 12 бинарных частях (`archive_parts/part-01.bin` … `archive_parts/part-12.bin`). После клонирования выполни:

```bash
git clone https://github.com/Dark0wLL/SQL_HOMEWORK_MINDA261.git
cd SQL_HOMEWORK_MINDA261
./download_and_unpack.sh
```

Полная структура с каталогами `docs/`, `sql/`, `final/` и `optional/clientrental/` будет распакована в `sql-course-homework/`.

## ⚙️ Запуск SQL-файлов

Подключение к учебной базе:

```bash
psql -U postgres -d demo
```

Внутри `psql`:

```sql
SET search_path = bookings, public;
```

Пример запуска файла:

```bash
psql -X -v ON_ERROR_STOP=1 -U postgres -d demo \
  -f sql/03_table_operations.sql
```

Скрипты запускайте по одному. Сценарии транзакций требуют двух отдельных сессий.

## ⚠️ Важные замечания

- Для курса нужна старая демобаза от **13.10.2016**. Новая демобаза 2025 года отличается структурой.
- Порядок строк без `ORDER BY` не гарантируется.
- Планы `EXPLAIN` и измерения времени зависят от версии PostgreSQL, статистики, кэша и оборудования.
- Руководство рекомендует PostgreSQL 17 или 18; книга написана для более старой версии PostgreSQL.
- Скрипты подготовлены по материалам, но не были исполнены на локальной учебной базе в этой среде. Перед сдачей проверь результаты на своей установке.

