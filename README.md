# Домашние задания по курсу «Язык SQL» — PostgreSQL

Решения оформлены для проверки прямо на GitHub. **Преподавателю не нужно скачивать проект или запускать SQL:** раскрывая нужное домашнее задание, он видит условие, запрос, результат и пояснение.

Учебная база курса — «Авиаперевозки», демобаза от 13.10.2016; для практических запросов используется вариант demo-small за один месяц.

## Проверка выполнения

Исполняемые сценарии проекта проверены в GitHub Actions на **PostgreSQL 17.12** с учебной базой **demo-small от 13.10.2016**. Скрипты запускаются через psql с параметром ON_ERROR_STOP=1. Отдельно проверены сценарии ДЗ №8 с двумя одновременными сессиями; все включённые в CI SQL-файлы завершились без ошибок. Упражнения 12–17 ДЗ №10 дополнительно выполнены локально в базе ais; автоматическая проверка этих упражнений зависит от доступности отдельного исходного файла.

[Открыть успешный журнал проверки SQL в GitHub Actions](https://github.com/Dark0wLL/SQL_HOMEWORK_MINDA261/actions/runs/51583023374). Последний запуск выполнил все включённые в CI SQL-файлы и оба двухсессионных сценария транзакций без ошибок.

**Дополнение по ДЗ №10:** упражнения 12–17 выполнены локально в базе ais, упражнение 18 — в учебной базе demo. Подробные SQL-команды и фактические результаты опубликованы в [отдельном отчёте ДЗ №10](DZ10.md). Для упражнений 12–17 использован файл adj_list.sql. Эти результаты получены локально на PostgreSQL 19.0 и не являются частью прежнего запуска GitHub Actions. Предметная область финального проекта определена в ДЗ №1: управление авиапарком и техническим обслуживанием воздушных судов одной авиакомпании.

## Проверка и структура решений

Каждое домашнее задание оформлено отдельным раскрывающимся блоком. Внутри находятся формулировка задания, SQL-запрос, вывод и пояснение результата. Для заданий с изменением данных используются транзакции и контрольные SELECT, чтобы показать итоговое состояние таблиц.

Для запросов к рейсам и билетам используется рекомендованная в руководстве база demo-small за один месяц. Поэтому количество строк и результаты агрегирования зависят от состава этого набора данных.
---

## ДЗ №1. Основы реляционных баз данных

<details>
<summary>🔽 Развернуть задание и решение 🔽</summary>

### Задание. Выбор предметной области и формирование требований к базе данных

#### 1. Предметная область — управление авиапарком и техническим обслуживанием («АвиаТех»)

Рассматривается деятельность технической службы одной авиакомпании, которая отвечает за эксплуатацию собственного парка воздушных судов и поддержание их технической исправности. Для безопасной и надёжной эксплуатации самолётов необходимо учитывать сведения о воздушных судах и их моделях, проводить плановые осмотры, регистрировать обнаруженные неисправности, организовывать ремонтные работы и контролировать использование запасных частей.

В рамках выбранной предметной области разрабатывается база данных «АвиаТех». Она предназначена для хранения и обработки информации, необходимой техническим специалистам, инженерам и руководителям подразделения. Для каждого типа воздушного судна хранится информация о модели и её основных характеристиках. Для каждого конкретного самолёта учитываются регистрационные сведения, принадлежность к модели, дата ввода в эксплуатацию и текущее техническое состояние.

Отдельная часть системы посвящена техническому обслуживанию. В базе фиксируются виды регламентных работ, даты и результаты осмотров, выявленные дефекты и неисправности. Если для устранения неисправности требуется ремонт, создаётся заказ-наряд. В нём указываются самолёт, основание для проведения работ, плановые и фактические даты, статус выполнения и результат. К заказ-наряду можно привязать одного или нескольких сотрудников, участвовавших в работе, а также использованные запасные части и их количество.

Система должна позволять проследить историю технического обслуживания каждого самолёта: какие осмотры проводились, какие неисправности обнаруживались, какие работы выполнялись и какие детали расходовались. Также важно контролировать складские остатки запасных частей, чтобы при оформлении ремонта нельзя было списать больше деталей, чем имеется в наличии.

Границы проекта намеренно ограничены технической эксплуатацией собственного авиапарка одной авиакомпании. В базу не входят сведения о пассажирах, билетах, бронированиях, рейсах и расписании полётов. Эти процессы относятся к другим информационным системам и не требуются для решения задач технической службы.

Основные пользователи базы данных — сотрудники технической службы, инженеры, специалисты по учёту запасных частей и руководители подразделения. Сотрудники технической службы регистрируют осмотры и неисправности, инженеры оформляют и закрывают заказ-наряды, ответственные за склад контролируют поступление и расход деталей, а руководители анализируют состояние авиапарка и своевременность обслуживания.

#### 2. Преимущества внедрения базы данных

Единая база данных позволит хранить сведения о самолётах, осмотрах, неисправностях, ремонтах, сотрудниках и запасных частях в согласованном виде. Это уменьшит дублирование информации и риск ошибок при ведении разрозненных таблиц и документов, ускорит поиск истории обслуживания конкретного самолёта, поможет контролировать сроки плановых работ и наличие деталей. Ограничения целостности и транзакции обеспечат согласованность связанных операций: например, завершение ремонта, фиксация результата и списание использованных запчастей должны выполняться как единая операция. Руководители смогут получать актуальную информацию о техническом состоянии авиапарка и загруженности ремонтного персонала.

#### 3. Требования к данным

База данных должна хранить следующие группы сведений:

- **Модели воздушных судов:** наименование модели, производитель и основные технические характеристики.
- **Воздушные суда:** регистрационный номер, модель, дата ввода в эксплуатацию и текущее техническое состояние.
- **Сотрудники:** ФИО, должность, контактные сведения и признак активности сотрудника.
- **Виды технического обслуживания:** название и описание регламентной процедуры, периодичность или нормативный интервал её выполнения.
- **Осмотры:** самолёт, дата осмотра, вид проверки, ответственный сотрудник и результат.
- **Неисправности:** самолёт, дата обнаружения, описание, степень критичности и статус устранения.
- **Заказ-наряды:** самолёт, связанная неисправность или основание для работ, даты планирования и выполнения, статус и результат ремонта.
- **Участие сотрудников в работах:** связь заказ-нарядов с сотрудниками и сведения об их участии.
- **Запасные части:** наименование, артикул, единица измерения и доступный складской остаток.
- **Использование запасных частей:** связь деталей с заказ-нарядами и количество, израсходованное при выполнении работ.

Для данных должны быть определены первичные и внешние ключи, обязательность заполнения полей и ограничения допустимых значений. Регистрационные номера самолётов и артикулы запасных частей должны быть уникальными. Количество деталей не может быть отрицательным, а дата завершения работы не может предшествовать дате её начала. Связанные записи не должны ссылаться на отсутствующие самолёты, сотрудников, неисправности или заказ-наряды.

#### 4. Требования к транзакциям и типичные запросы пользователей

База данных должна поддерживать согласованное выполнение операций регистрации осмотров, неисправностей, оформления и завершения ремонтных работ, назначения сотрудников и списания запасных частей. При завершении заказ-наряда результат работ, изменение статуса, расход деталей и обновление сведений о следующем техническом обслуживании должны фиксироваться согласованно. Если одна из обязательных операций завершается ошибкой, изменения не должны сохраняться частично.

Пользователи должны иметь возможность выполнять следующие типичные запросы:

1. **Получить текущий состав авиапарка:** вывести все воздушные суда с указанием модели, регистрационного номера и текущего технического состояния.
2. **Посмотреть историю обслуживания самолёта:** получить хронологический список осмотров, выявленных неисправностей и выполненных ремонтных работ для выбранного воздушного судна.
3. **Найти открытые неисправности:** вывести неисправности, которые ещё не устранены, с указанием самолёта, даты обнаружения, описания и степени критичности.
4. **Определить самолёты, которым требуется техническое обслуживание:** найти воздушные суда, у которых срок планового обслуживания уже наступил или наступит в ближайшее время.
5. **Проанализировать выполненные ремонтные работы:** получить сведения о количестве и видах завершённых работ, участвовавших сотрудниках и использованных запасных частях за выбранный период.

На этапе ДЗ №1 эти запросы сформулированы на русском языке как требования пользователей. Их реализация в виде SQL-запросов выполняется на последующих этапах проектирования и разработки базы данных.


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
DO $$
BEGIN
    INSERT INTO test_serial_hw(name) VALUES ('ожидаемый конфликт sequence');
EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'Ожидаемый конфликт: nextval выдал уже занятый id=2.';
END;
$$;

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

Порядок ввода даты задаётся параметром DateStyle. Эксперимент охватывает оба типа — date и timestamp — и показывает, что порядок DMY/MDY влияет на неоднозначный ввод, тогда как ISO-формат YYYY-MM-DD универсален. В конце проверяется формат вывода Postgres, DMY.

~~~sql
-- Для воспроизводимости явно начинаем с ISO, DMY.
SET datestyle TO 'ISO, DMY';
SHOW datestyle;

SELECT '18-05-2016'::date AS dmy_date;
SELECT '18-05-2016 12:34:56'::timestamp AS dmy_timestamp;

DO $$
BEGIN
    PERFORM '05-18-2016'::date;
    RAISE NOTICE 'Неожиданно принято при DMY.';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Ожидаемая ошибка разбора date при DMY: %', SQLERRM;
END;
$$;

DO $$
BEGIN
    PERFORM '05-18-2016'::timestamp;
    RAISE NOTICE 'Неожиданно принято для timestamp при DMY.';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Ожидаемая ошибка разбора timestamp при DMY: %', SQLERRM;
END;
$$;

-- Универсальный ISO-ввод.
SELECT '2016-05-18'::date AS iso_date,
       '2016-05-18 12:34:56'::timestamp AS iso_timestamp;

SET datestyle TO 'MDY';
SHOW datestyle;

DO $$
BEGIN
    PERFORM '18-05-2016'::date;
    RAISE NOTICE 'Неожиданно принято при MDY.';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Ожидаемая ошибка разбора date при MDY: %', SQLERRM;
END;
$$;

DO $$
BEGIN
    PERFORM '18-05-2016'::timestamp;
    RAISE NOTICE 'Неожиданно принято для timestamp при MDY.';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Ожидаемая ошибка разбора timestamp при MDY: %', SQLERRM;
END;
$$;

SELECT '05-18-2016'::date AS mdy_date,
       '05-18-2016 12:34:56'::timestamp AS mdy_timestamp;

SET datestyle TO 'Postgres, DMY';
SHOW datestyle;
SELECT '18-05-2016'::date AS postgres_dmy_date,
       '18-05-2016 12:34:56'::timestamp AS postgres_dmy_timestamp;

-- Восстанавливаем исходное значение параметра.
SET datestyle TO DEFAULT;
SHOW datestyle;
~~~

**Пояснение результата:** при ISO, DMY успешно разбирается дата 18-05-2016, а 05-18-2016 вызывает ошибку. При MDY ситуация меняется на противоположную. Запись 2016-05-18 принимается при обоих порядках. В режиме вывода Postgres, DMY дата отображается в порядке день-месяц-год. Аналогичные правила применяются к timestamp.

### Упражнение 15. Форматирование даты и времени

В упражнении проверяются маски форматирования текущей временной отметки функцией to_char. Сначала приведены три шаблона из учебника, затем дополнительный пример с несколькими частями даты и времени.

~~~sql
SELECT to_char(current_timestamp, 'mi:ss') AS minute_and_second;
SELECT to_char(current_timestamp, 'dd') AS day_of_month;
SELECT to_char(current_timestamp, 'yyyy-mm-dd') AS date_iso;

SELECT current_timestamp AS original_value,
       to_char(current_timestamp, 'HH24:MI:SS') AS time_24h,
       to_char(current_timestamp, 'DD.MM.YYYY') AS date_ru,
       to_char(current_timestamp, 'YYYY-MM-DD HH24:MI:SS') AS iso_like;
~~~

**Пример результата выполнения:**

~~~text
 minute_and_second
-------------------
 33:53
(1 row)

 day_of_month
--------------
 24
(1 row)

  date_iso
------------
 2026-12-24
(1 row)

        original_value         | time_24h |  date_ru   |      iso_like
-------------------------------+----------+------------+---------------------
 2026-12-24 11:33:53.577262+00 | 11:33:53 | 24.12.2026 | 2026-12-24 11:33:53
(1 row)
~~~

Значения времени меняются при каждом запуске; маски формата остаются теми же.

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
            RAISE NOTICE 'ERROR [%]: %; запрос: %', SQLSTATE, SQLERRM, v_sql;
        END;
    END LOOP;
END;
$$;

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

В этом упражнении важна не только выборка элементов массива, но и создание таблицы с атрибутом meal text[][], заполнение четырьмя днями меню и обновление одного элемента массива.

~~~sql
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

SELECT pilot_name, meal[1][1] AS meal_day1
FROM pilots_2d_hw
ORDER BY pilot_name;
~~~

**Результат до обновления:**

~~~text
 pilot_name |  schedule   | meal_day1 | meal_day2 | meal_day3 | meal_day4
------------+-------------+-----------+-----------+-----------+-----------
 Boris      | {3,5,6}     | котлета   | сосиска   | котлета   | сосиска
 Ivan       | {1,3,5,6,7} | сосиска   | котлета   | сосиска   | котлета
 Pavel      | {2,5}       |### Упражнение 35. Операции с JSONB

В соответствии с заданием оператором || добавляем новый ключ и соответствующее ему значение в уже существующий JSONB-объект. Дополнительно показаны замена существующего ключа и поведение оператора для массивов.

~~~sql
SELECT '{ "sports": "хоккей" }'::jsonb
       || '{ "trips": 5 }'::jsonb AS added_key;

SELECT '{"model":"A320", "range":6100}'::jsonb
       || '{"range":6300, "winglets":true}'::jsonb AS merged_jsonb;

SELECT '{"features":["wifi"]}'::jsonb
       || '{"features":["usb"]}'::jsonb AS arrays_are_replaced_at_top_level;
~~~

**Результат:**

~~~text
             added_key
---------------------------------
 {"trips": 5, "sports": "хоккей"}
(1 row)

                  merged_jsonb
--------------------------------------------------------
 {"model": "A320", "range": 6300, "winglets": true}
(1 row)

 arrays_are_replaced_at_top_level
----------------------------------
 {"features": ["usb"]}
(1 row)
~~~

Новый ключ добавляется к объекту. Если ключ уже существует, значение справа заменяет значение слева; при объединении массивов на верхнем уровне массив справа заменяет массив слева.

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

В примере используется та же предметная модель, что и в учебнике: таблицы students и progress. В progress сначала есть ограничение, разрешающее только оценки 3–5. После добавления test_form новое табличное ограничение связывает допустимую оценку с формой контроля: экзамен — 3, 4 или 5; зачет — 0 или 1.

~~~sql
CREATE TABLE homework.hw_students (
    record_book numeric(5) PRIMARY KEY,
    name text NOT NULL,
    doc_ser numeric(4),
    doc_num numeric(6)
);

INSERT INTO homework.hw_students (record_book, name)
VALUES (12300, 'Иванов Иван'),
       (12301, 'Петров Петр'),
       (12302, 'Сидоров Сидор');

CREATE TABLE homework.hw_progress (
    record_book numeric(5) NOT NULL
        REFERENCES homework.hw_students(record_book),
    subject text NOT NULL,
    acad_year text NOT NULL,
    term numeric(1) NOT NULL CHECK (term IN (1, 2)),
    mark numeric(1) NOT NULL DEFAULT 5,
    CONSTRAINT hw_progress_mark_old_check
        CHECK (mark >= 3 AND mark <= 5),
    PRIMARY KEY (record_book, subject, acad_year, term)
);

ALTER TABLE homework.hw_progress
    ADD COLUMN test_form text NOT NULL DEFAULT 'экзамен'
    CHECK (test_form IN ('экзамен', 'зачет'));

ALTER TABLE homework.hw_progress
    ADD CONSTRAINT hw_progress_mark_by_form CHECK (
        (test_form = 'экзамен' AND mark IN (3, 4, 5))
        OR
        (test_form = 'зачет' AND mark IN (0, 1))
    );

-- Валидная оценка за экзамен принимается.
INSERT INTO homework.hw_progress
    (record_book, subject, acad_year, term, mark, test_form)
VALUES (12300, 'Физика', '2024/2025', 1, 5, 'экзамен');

-- Корректная оценка за зачет блокируется старым CHECK (3..5).
DO $$
BEGIN
    INSERT INTO homework.hw_progress
        (record_book, subject, acad_year, term, mark, test_form)
    VALUES (12301, 'Физика', '2024/2025', 1, 1, 'зачет');
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'Ожидаемо: старое ограничение mark (3..5) конфликтует с зачетом.';
END;
$$;

-- Удаляем старое ограничение, оставляя новую табличную проверку.
ALTER TABLE homework.hw_progress
    DROP CONSTRAINT hw_progress_mark_old_check;

-- Теперь допустимая оценка за зачет проходит.
INSERT INTO homework.hw_progress
    (record_book, subject, acad_year, term, mark, test_form)
VALUES (12301, 'Физика', '2024/2025', 1, 1, 'зачет');

-- Недопустимая оценка 5 за зачет отклоняется новым ограничением.
DO $$
BEGIN
    INSERT INTO homework.hw_progress
        (record_book, subject, acad_year, term, mark, test_form)
    VALUES (12302, 'Физика', '2024/2025', 1, 5, 'зачет');
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'Ожидаемо: новое ограничение запрещает 5 для зачета.';
END;
$$;

SELECT * FROM homework.hw_progress
ORDER BY record_book, subject, acad_year, term;
~~~

**Результат:**

~~~text
 record_book | subject | acad_year | term | mark | test_form
-------------+---------+-----------+------+------+-----------
       12300 | Физика  | 2024/2025 |    1 |    5 | экзамен
       12301 | Физика  | 2024/2025 |    1 |    1 | зачет
(2 rows)
~~~

Две проверки показывают, что старое ограничение на mark конфликтует с зачетными оценками. После его удаления новое табличное ограничение принимает только допустимую комбинацию test_form и mark.

### Упражнение 9. NOT NULL и пустая строка

NOT NULL запрещает только SQL-значение NULL. Пустая строка '' — текстовое значение нулевой длины, поэтому она допустима. Проверим это на таблице students с атрибутами, использованными в учебнике.

~~~sql
-- Таблица progress из предыдущего упражнения ссылается на students,
-- поэтому сначала удаляем зависимую таблицу.
DROP TABLE IF EXISTS homework.hw_progress CASCADE;
DROP TABLE IF EXISTS homework.hw_students;

CREATE TABLE homework.hw_students (
    record_book numeric(5) PRIMARY KEY,
    name text NOT NULL,
    doc_ser numeric(4),
    doc_num numeric(6)
);

-- Пустая строка проходит ограничение NOT NULL.
INSERT INTO homework.hw_students (record_book, name, doc_ser, doc_num)
VALUES (12300, '', 0402, 543281);

SELECT record_book, quote_nullable(name) AS name, length(name) AS name_length
FROM homework.hw_students;

-- Добавляем предложенное в учебнике ограничение.
DELETE FROM homework.hw_students;
ALTER TABLE homework.hw_students
    ADD CONSTRAINT hw_students_name_nonempty CHECK (name <> '');

DO $$
BEGIN
    INSERT INTO homework.hw_students (record_book, name, doc_ser, doc_num)
    VALUES (12300, '', 0402, 543281);
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'Ожидаемо: CHECK отклонил пустую строку.';
END;
$$;

-- Один и два пробела — не пустые строки, поэтому проходят этот CHECK.
INSERT INTO homework.hw_students (record_book, name, doc_ser, doc_num)
VALUES (12346, ' ', 0406, 112233),
       (12347, '  ', 0407, 112234);

SELECT record_book, quote_nullable(name) AS name, length(name) AS name_length
FROM homework.hw_students
ORDER BY record_book;

-- Более строгий вариант: также запретить значения, состоящие только из пробелов.
DELETE FROM homework.hw_students;
ALTER TABLE homework.hw_students
    ADD CONSTRAINT hw_students_name_nonblank CHECK (btrim(name) <> '');

INSERT INTO homework.hw_students (record_book, name, doc_ser, doc_num)
VALUES (12348, 'Анна', 0408, 112235);

DO $$
BEGIN
    INSERT INTO homework.hw_students (record_book, name, doc_ser, doc_num)
    VALUES (12349, '   ', 0409, 112236);
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'Ожидаемо: CHECK с btrim отклонил строку из пробелов.';
END;
$$;

SELECT record_book, quote_nullable(name) AS name, length(name) AS name_length
FROM homework.hw_students
ORDER BY record_book;
~~~

**Результат проверки NOT NULL:**

~~~text
 record_book | name | name_length
-------------+------+------------
       12300 | ''   |           0
(1 row)
~~~

После CHECK (name <> '') пустая строка отклоняется, но строки из одного и двух пробелов проходят и имеют ненулевую длину. Дополнительный вариант с btrim запрещает и такие «невидимые» значения.

### Упражнение 17. Представления для разных групп пользователей

Созданы представления для разных групп: пилотов, диспетчеров, пассажиров и кассиров. Дополнительно приведены явные примеры вертикального представления (выбирается часть столбцов) и горизонтального представления (выбирается часть строк).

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
JOIN bookings.ticket_flights AS tf ON tf.ticket_no = t.ticket_no;

CREATE OR REPLACE VIEW homework.hw_cashier_booking_summary AS
SELECT b.book_ref, b.book_date, b.total_amount,
       count(t.ticket_no) AS tickets_count
FROM bookings.bookings AS b
LEFT JOIN bookings.tickets AS t ON t.book_ref = b.book_ref
GROUP BY b.book_ref, b.book_date, b.total_amount;

-- Вертикальное представление: только нужные столбцы аэропорта.
CREATE OR REPLACE VIEW homework.hw_airport_names AS
SELECT airport_code, airport_name, city
FROM bookings.airports;

-- Горизонтальное представление: только аэропорты двух городов.
CREATE OR REPLACE VIEW homework.hw_siberian_airports AS
SELECT *
FROM bookings.airports
WHERE city IN ('Новосибирск', 'Кемерово');

SELECT table_name
FROM information_schema.views
WHERE table_schema = 'homework'
  AND table_name LIKE 'hw_%'
ORDER BY table_name;

-- Проверяем представления выборочными запросами.
SELECT * FROM homework.hw_pilot_flight_schedule ORDER BY flight_id LIMIT 1;
SELECT * FROM homework.hw_dispatcher_flight_status ORDER BY flight_id LIMIT 1;
SELECT * FROM homework.hw_passenger_ticket_info ORDER BY ticket_no, flight_id LIMIT 1;
SELECT * FROM homework.hw_cashier_booking_summary ORDER BY book_ref LIMIT 1;
SELECT * FROM homework.hw_airport_names ORDER BY airport_code LIMIT 1;
SELECT * FROM homework.hw_siberian_airports ORDER BY airport_code LIMIT 1;
~~~

**Результат проверки структуры:** созданы шесть представлений — четыре для логических групп и два, наглядно демонстрирующих вертикальную и горизонтальную проекции.

Один VIEW сам по себе не ограничивает доступ конкретного пассажира к его строкам. Для реальной изоляции данных дополнительно требуются роли и права, а для фильтрации строк по пользователю — например, Row-Level Security.

### Упражнение 18. JSONB в таблице самолётов

В учебнике новый столбец добавляется непосредственно в bookings.aircrafts. Чтобы исходная учебная база осталась неизменной после демонстрации, изменение выполняется внутри транзакции и затем отменяется.

~~~sql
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
~~~

**Результат:**

~~~text
UPDATE 1

      model      |                     specifications
-----------------+---------------------------------------------------------
 Airbus A320-200 | {"crew": 2, "engines": {"num": 2, "type": "IAE V2500"}}
(1 row)

      model      |             engines
-----------------+---------------------------------
 Airbus A320-200 | {"num": 2, "type": "IAE V2500"}
(1 row)

      model      | engine_type
-----------------+-------------
 Airbus A320-200 | "IAE V2500"
(1 row)

ROLLBACK
~~~

В JSONB объекте можно обратиться к вложенному объекту оператором ->, а к элементу по пути — оператором #>.</details>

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

**Результат выполнения на demo-small (PostgreSQL 17.12):**

~~~text
 passenger_name
----------------
 ALBERT BELOV
 ALBERT BELOV
 ALBERT BELOV
 ALBERT BELOV
 ALBERT FOMIN
 ALBERT GUSEV
 ALBERT ISAEV
 ALBERT ISAEV
 ALBERT POPOV
 ALBERT POPOV
(10 rows)
~~~

Количество совпадений зависит от месячного набора данных demo-small; контрольный запрос выводит фактические строки текущей учебной базы.

### Упражнение 7. Уникальные пары городов для Boeing 777-300

~~~sql
SELECT DISTINCT r.departure_city, r.arrival_city
FROM bookings.routes AS r
JOIN bookings.aircrafts AS a
  ON r.aircraft_code = a.aircraft_code
WHERE a.model = 'Boeing 777-300'
  AND r.departure_city > r.arrival_city
ORDER BY r.departure_city, r.arrival_city;
~~~

**Результат выполнения на demo-small:**

~~~text
 departure_city | arrival_city
----------------+--------------
 Москва         | Екатеринбург
 Новосибирск    | Москва
 Пермь          | Москва
 Сочи           | Москва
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

**Результат выполнения на demo-small:**

~~~text
 departure_city | arrival_city    | routes_count
----------------+-----------------+-------------
 Москва         | Санкт-Петербург |          12
(1 row)
~~~

### Упражнение 13. Все направления и выявление направлений без продаж

По условию сначала требуется получить список всех направлений и максимальные/минимальные цены билетов. Для направлений, на которые не было продано ни одного билета, оба агрегата возвращают NULL. Поэтому используется LEFT JOIN, а не INNER JOIN.

~~~sql
SELECT f.departure_city,
       f.arrival_city,
       max(tf.amount) AS max_ticket_price,
       min(tf.amount) AS min_ticket_price
FROM bookings.flights_v AS f
LEFT JOIN bookings.ticket_flights AS tf ON tf.flight_id = f.flight_id
GROUP BY f.departure_city, f.arrival_city
ORDER BY f.departure_city, f.arrival_city;
~~~

**Результат на demo-small (PostgreSQL 17.12):** 516 направлений. Первые пять строк:

~~~text
 departure_city      |       arrival_city       | max_ticket_price | min_ticket_price
---------------------+--------------------------+------------------+-----------------
 Абакан              | Архангельск              |                  |
 Абакан              | Грозный                  |                  |
 Абакан              | Кызыл                    |                  |
 Абакан              | Москва                   | 101000.00        | 33700.00
 Абакан              | Новосибирск              |   5800.00        |  5800.00
(516 rows)
~~~

В полном результате 149 направлений имеют NULL в обоих ценовых столбцах: это направления, на которые не было продано ни одного билета.

**Дополнительная выборка только непроданных направлений:**

~~~sql
SELECT f.departure_city,
       f.arrival_city,
       max(tf.amount) AS max_ticket_price,
       min(tf.amount) AS min_ticket_price
FROM bookings.flights_v AS f
LEFT JOIN bookings.ticket_flights AS tf ON tf.flight_id = f.flight_id
GROUP BY f.departure_city, f.arrival_city
HAVING count(tf.flight_id) = 0
ORDER BY f.departure_city, f.arrival_city;
~~~

Она возвращает 149 строк — только те направления, для которых в билетных перелётах не найдено ни одной продажи.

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

**Результат выполнения на demo-small:**

~~~text
 min_sum | max_sum | level_no
---------+---------+----------
       0 |  100000 |        1
  100000 |  200000 |        1
  200000 |  300000 |        1
  100000 |  200000 |        2
  200000 |  300000 |        2
  300000 |  400000 |        2
  200000 |  300000 |        3
  300000 |  400000 |        3
  400000 |  500000 |        3
  300000 |  400000 |        4
  400000 |  500000 |        4
  500000 |  600000 |        4
  400000 |  500000 |        5
  500000 |  600000 |        5
  600000 |  700000 |        5
  500000 |  600000 |        6
  600000 |  700000 |        6
  700000 |  800000 |        6
  600000 |  700000 |        7
  700000 |  800000 |        7
  800000 |  900000 |        7
  700000 |  800000 |        8
  800000 |  900000 |        8
  900000 | 1000000 |        8
  800000 |  900000 |        9
  900000 | 1000000 |        9
 1000000 | 1100000 |        9
  900000 | 1000000 |       10
 1000000 | 1100000 |       10
 1100000 | 1200000 |       10
 1000000 | 1100000 |       11
 1100000 | 1200000 |       11
 1200000 | 1300000 |       11
 1100000 | 1200000 |       12
 1200000 | 1300000 |       12
 1200000 | 1300000 |       13
(36 rows)
~~~

### Упражнение 19.2. Сравнение UNION ALL и UNION

Сначала в точности повторяется запрос из упражнения 19.1: те же начальные строки, те же столбцы, то же рекурсивное выражение. Меняется только UNION ALL на UNION.

~~~sql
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
~~~

**Результат:** те же 36 строк, что и при UNION ALL. В данной рекурсии строки с одинаковыми границами диапазона, но разными level_no не являются полными дублями. Поэтому UNION не удаляет их.

**Дополнительный эксперимент:** если убрать level_no из набора столбцов, UNION начинает устранять повторные пары диапазонов. В этом отдельном запросе остаётся 13 уникальных диапазонов:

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

**Фактический результат выполнения на demo-small:**

~~~text
         city
----------------------
 Благовещенск
 Иваново
 Иркутск
 Калуга
 Когалым
 Комсомольск-на-Амуре
 Кызыл
 Магадан
 Нижнекамск
 Новокузнецк
 Стрежевой
 Сургут
 Удачный
 Усть-Илимск
 Усть-Кут
 Ухта
 Череповец
 Чита
 Якутск
 Ярославль
(20 rows)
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
JOIN bookings.airports AS aa ON aa.city = cities.city
ORDER BY aa.city, aa.airport_name;
~~~

**Результат выполнения на demo-small:**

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

В демобазе у двух аэропортов Ульяновска разные коды: ULV и ULY. В подзапросе достаточно вывести city: агрегат count(*) используется в HAVING для фильтрации групп, но не обязан присутствовать в SELECT.

### Упражнение 23. Количество упорядоченных пар различных городов

~~~sql
WITH cities AS (
    SELECT DISTINCT city FROM bookings.airports
)
SELECT count(*) AS ordered_city_pairs
FROM cities AS c1
JOIN cities AS c2 ON c1.city <> c2.city;
~~~

**Результат выполнения на demo-small (101 уникальный город):**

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

Все действия выполняются над копиями в схеме homework, поэтому исходные таблицы bookings не изменяются.

### Упражнение 1. DEFAULT current_timestamp в журнале

В журнале aircrafts_log столбец when_add должен заполняться автоматически в момент вставки. Поэтому DEFAULT current_timestamp задаётся в определении столбца, а в команде INSERT этот столбец опускается.

~~~sql
CREATE SCHEMA IF NOT EXISTS homework;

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

INSERT INTO homework.hw_aircrafts_log
    (aircraft_code, model, range, operation)
VALUES ('SU9', 'Sukhoi SuperJet-100', 3000, 'INSERT');

SELECT aircraft_code, model, range, when_add, operation
FROM homework.hw_aircrafts_log
ORDER BY when_add;
~~~

**Пример результата одного запуска:**

~~~text
 aircraft_code |        model        | range |           when_add            | operation
---------------+---------------------+-------+-------------------------------+-----------
 SU9           | Sukhoi SuperJet-100 |  3000 | 2026-12-24 11:33:54.263358    | INSERT
(1 row)
~~~

Значение when_add создаётся сервером автоматически. Метка времени будет отличаться при каждом запуске.

### Упражнение 2. INSERT ... RETURNING и CTE

В CTE сначала копируются девять строк самолётов в пустую таблицу homework.hw_aircrafts_tmp. RETURNING * возвращает все вставленные атрибуты самолёта во внешний запрос. Внешний SELECT добавляет время операции и её название, после чего записывает пять полей в журнал.

~~~sql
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
~~~

**Результат для девяти самолётов:**

~~~text
INSERT 0 9

 logged_rows
-------------
          10
(1 row)
~~~

В журнале десять строк: одна от упражнения 1 и девять строк, добавленных через CTE. Внешний SELECT выбирает поля из CTE и дополняет их временем и типом операции.

### Упражнение 4. Обработка конфликта ON CONFLICT

Для эксперимента используется копия таблицы seats. Повторно вставляется уже существующая комбинация aircraft_code и seat_no — составной первичный ключ должен обнаружить конфликт.

~~~sql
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

-- Вариант 1: перечислить конфликтующие столбцы.
INSERT INTO homework.hw_seats_conflict
    (aircraft_code, seat_no, fare_conditions)
SELECT aircraft_code, seat_no, fare_conditions
FROM bookings.seats
ORDER BY aircraft_code, seat_no
LIMIT 1
ON CONFLICT (aircraft_code, seat_no) DO NOTHING;

-- Вариант 2: указать имя ограничения.
INSERT INTO homework.hw_seats_conflict
    (aircraft_code, seat_no, fare_conditions)
SELECT aircraft_code, seat_no, fare_conditions
FROM bookings.seats
ORDER BY aircraft_code, seat_no
LIMIT 1
ON CONFLICT ON CONSTRAINT hw_seats_conflict_pkey DO NOTHING;

SELECT count(*) AS seat_rows_after_ignored_conflicts
FROM homework.hw_seats_conflict;
~~~

**Результат:**

~~~text
INSERT 0 1339
INSERT 0 0
INSERT 0 0

 seat_rows_after_ignored_conflicts
-----------------------------------
                              1339
(1 row)
~~~

Обе повторные вставки игнорируются: строки с таким составным ключом уже существуют, и количество строк в копии не увеличивается.

</details>

---

## ДЗ №7. Глава 8. Индексы

<details>
<summary>🔽 Развернуть решение и результаты 🔽</summary>

### Упражнение 1. UNIQUE и NULL

По умолчанию значения NULL не считаются равными друг другу для обычного UNIQUE-индекса. Поэтому две строки с одним и тем же ненулевым компонентом и NULL во втором компоненте допустимы.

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

**Результат:**

~~~text
 key_part_a | key_part_b
------------+-----------
 A          | NULL
 A          | NULL
(2 rows)
~~~

В PostgreSQL 15+ можно изменить поведение с помощью NULLS NOT DISTINCT:

~~~sql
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
    RAISE NOTICE 'Ожидаемо: NULLS NOT DISTINCT запрещает повторный NULL-ключ.';
END;
$$;
~~~

### Упражнение 3. Селективность и индекс по fare_conditions

Создаётся временная копия таблицы ticket_flights, обновляется статистика, затем для каждого класса обслуживания измеряются три запуска COUNT(*) до и после создания индекса.

~~~sql
CREATE TEMP TABLE ticket_flights_hw AS
SELECT ticket_no, flight_id, fare_conditions, amount
FROM bookings.ticket_flights;

ANALYZE ticket_flights_hw;

SELECT fare_conditions, count(*) AS rows_count
FROM ticket_flights_hw
GROUP BY fare_conditions
ORDER BY fare_conditions;

-- Планы до индекса.
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Comfort';
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Business';
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Economy';

-- Три замера до индекса для каждого класса (команды повторяются в сценарии).
\timing on
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Comfort';
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Comfort';
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Comfort';

SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Business';
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Business';
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Business';

SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Economy';
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Economy';
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Economy';

CREATE INDEX ticket_flights_hw_fare_conditions_idx
    ON ticket_flights_hw (fare_conditions);
ANALYZE ticket_flights_hw;

-- Планы после индекса.
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Comfort';
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Business';
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Economy';

-- Три замера после индекса для каждого класса.
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Comfort';
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Comfort';
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Comfort';

SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Business';
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Business';
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Business';

SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Economy';
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Economy';
SELECT count(*) FROM ticket_flights_hw WHERE fare_conditions = 'Economy';
\timing off
~~~

**Количество строк на demo-small:**

~~~text
 fare_conditions | rows_count
-----------------+-----------
 Business        |    107642
 Comfort         |     17291
 Economy         |    920793
(3 rows)
~~~

**Среднее время трёх запусков COUNT(*) в GitHub Actions (PostgreSQL 17.12):**

| Класс | До индекса, мс | После индекса, мс |
|---|---:|---:|
| Comfort | 55.319 | 2.038 |
| Business | 52.361 | 21.362 |
| Economy | 66.516 | 69.048 |

Для Comfort и Business индекс сократил среднее время, поскольку выбирается меньшая доля таблицы. Для Economy планировщик оставил Seq Scan: выбирается большая часть строк, и последовательное чтение оказалось выгоднее. Сравнение повторяется три раза; это средние одного CI-запуска, а не универсальная характеристика PostgreSQL. Время зависит от кеша, нагрузки и оборудования.

Полный исполняемый сценарий с маркерами запусков и всеми повторениями: [sql-overrides/08_indexes.sql](sql-overrides/08_indexes.sql).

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

Итоговое абсолютное значение — 2500: второе абсолютное присваивание выполняется после ожидания блокировки и перезаписывает значение 2100, установленное первой транзакцией. Это пример потерянного обновления (lost update), если бизнес-операция подразумевала накопление изменений.

Если требуется именно прибавить 100 к актуальному значению, обе сессии должны выполнять относительный UPDATE:

~~~sql
UPDATE homework.hw_aircrafts_tx
SET range = range + 100
WHERE aircraft_code = 'CR2';
~~~

При последовательном выполнении двух таких транзакций PostgreSQL применяет оба приращения. Для более сложных операций можно также явно блокировать строку через SELECT ... FOR UPDATE либо использовать проверку версии (optimistic locking).

</details>

---

## ДЗ №9. Глава 10. Повышение производительности

<details>
<summary>🔽 Развернуть решения и планы выполнения 🔽</summary>

Планы сняты на demo-small, PostgreSQL 17.12. Параметры cost, actual time, rows и buffers зависят от версии PostgreSQL, статистики и кеша; ниже приведены фактические показатели одного CI-запуска. Для упражнения 8 каждый вариант был запущен три раза.

### Упражнение 3. План CTE

Для наблюдения узлов CTE используется выражение, к которому основной запрос обращается дважды:

~~~sql
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
WITH city_from AS (
    SELECT DISTINCT city
    FROM bookings.airports
)
SELECT count(*)
FROM city_from AS a1
JOIN city_from AS a2
  ON a1.city <> a2.city;
~~~

**Ключевые узлы фактического плана:**

~~~text
Aggregate (actual rows=1 loops=1)
  CTE city_from
    -> HashAggregate (actual rows=101 loops=1)
         Group Key: airports.city
         -> Seq Scan on airports (actual rows=104 loops=1)
  -> Nested Loop (actual rows=10100 loops=1)
       -> CTE Scan on city_from a1 (actual rows=101 loops=1)
       -> CTE Scan on city_from a2 (actual rows=101 loops=101)
Execution Time: 1.943 ms
~~~

План показывает однократное построение CTE через HashAggregate, затем два чтения материализованного результата через CTE Scan. Из 101 уникального города формируется 10 100 упорядоченных пар различных городов.

**Замечание о версиях:** утверждение учебника о том, что CTE всегда материализуется, соответствует старому поведению PostgreSQL. В PostgreSQL 12+ простой нерекурсивный CTE, используемый один раз, может быть встроен в основной запрос. Чтобы продемонстрировать это различие, в исполняемом сценарии дополнительно сравниваются MATERIALIZED и NOT MATERIALIZED.

~~~sql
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
~~~

**Результат на CI:** при MATERIALIZED план содержит CTE Scan (3 подходящие строки после фильтрации 9 строк); при NOT MATERIALIZED план содержит прямой Seq Scan по bookings.aircrafts с тем же результатом. В этом запуске Execution Time составило 0.080 ms и 0.017 ms соответственно.

### Упражнение 6. Оконная функция и WindowAgg

~~~sql
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT flight_no,
       scheduled_departure,
       row_number() OVER (
           PARTITION BY flight_no
           ORDER BY scheduled_departure
       ) AS departure_number
FROM bookings.flights;
~~~

**Ключевые узлы фактического плана:**

~~~text
WindowAgg (actual rows=33121 loops=1)
  -> Index Only Scan using flights_flight_no_scheduled_departure_key
       on bookings.flights (actual rows=33121 loops=1)
         Heap Fetches: 33121
Planning Time: 0.195 ms
Execution Time: 14.993 ms
~~~

WindowAgg вычисляет row_number внутри каждой группы flight_no в порядке scheduled_departure. Индекс уже содержит поля в требуемом порядке, поэтому отдельный узел Sort в этом запуске не потребовался.

### Упражнение 8. Коррелированный подзапрос и LEFT JOIN

Сначала число маршрутов для каждого типа самолёта считается коррелированным подзапросом:

~~~sql
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT a.aircraft_code AS a_code,
       a.model,
       (SELECT count(r.aircraft_code)
        FROM bookings.routes AS r
        WHERE r.aircraft_code = a.aircraft_code) AS num_routes
FROM bookings.aircrafts AS a
GROUP BY 1, 2
ORDER BY 3 DESC;
~~~

Затем коррелированный подзапрос заменяется внешним соединением:

~~~sql
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT a.aircraft_code AS a_code,
       a.model,
       count(r.aircraft_code) AS num_routes
FROM bookings.aircrafts AS a
LEFT OUTER JOIN bookings.routes AS r
    ON r.aircraft_code = a.aircraft_code
GROUP BY 1, 2
ORDER BY 3 DESC;
~~~

Оба запроса запускались три раза каждый. Среднее фактическое время одного CI-запуска:

| Вариант | Среднее время, мс |
|---|---:|
| Коррелированный подзапрос | 0.576 |
| LEFT OUTER JOIN | 0.279 |

**Структура плана коррелированного подзапроса:** Seq Scan по aircrafts, а подзапрос с Aggregate и Seq Scan по routes выполняется 9 раз — один раз для каждого типа самолёта.

**Структура плана LEFT JOIN:** Hash Right Join обрабатывает набор маршрутов одним соединением, затем HashAggregate группирует строки по типу самолёта. В обоих вариантах результат содержит 9 типов самолётов.

LEFT JOIN необходим, чтобы в выборке остались и типы самолётов, которые не обслуживают ни одного маршрута: для них count(r.aircraft_code) вернёт 0. COUNT(*) здесь был бы неверен, так как для строки без совпадений он вернул бы 1.

Результаты и планы зависят от размера данных, кеша и конфигурации сервера. Для воспроизведения все запросы находятся в [sql-overrides/10_query_plans.sql](sql-overrides/10_query_plans.sql).

</details>

---

## ДЗ №10. Программирование на стороне сервера

<details>
<summary>🔽 Развернуть упражнения 12–18, SQL-код и фактические результаты 🔽</summary>

**Среда выполнения:** macOS, Postgres.app, PostgreSQL 19.0. Упражнения 12–17 выполнены в базе ais; упражнение 18 — в базе demo.

**Исходные данные:** для упражнений 12–17 использован файл adj_list.sql. Для упражнения 18 загружен официальный [архив demo-small от 13.10.2016](https://edu.postgrespro.ru/demo-small-20161013.zip). Таблица aircrafts находится в схеме bookings.

### Упражнение 12. Просмотр исходной иерархии

Проверены исходные таблицы и представления:

~~~sql
SELECT * FROM personnel_org_chart;
SELECT * FROM create_paths;
SELECT * FROM personnel;
SELECT * FROM org_chart;
~~~

**Количество строк:**

| Объект | Строк |
|---|---:|
| personnel | 9 |
| org_chart | 8 |
| personnel_org_chart | 8 |
| create_paths | 5 |

**Иерархия сотрудников:**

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

**Пять путей, возвращённых create_paths:**

~~~text
 level1 | level2 | level3 | level4
--------+--------+--------+-------
 Иван   | Антон  | Ирина  | Андрей
 Иван   | Антон  | Ирина  | Николай
 Иван   | Антон  | Захар  | ø
 Иван   | Антон  | Анна   | ø
 Иван   | Петр   | ø      | ø
(5 rows)
~~~

**Вывод:** исходная структура дерева просмотрена. Корневой сотрудник — Иван (emp_nbr = 1).

### Упражнение 13. Проверка ограничения на структуру дерева

Последовательно проверены два изменения связи начальника. После каждого изменения определение триггерной функции показывает, что проверяется только наличие ровно одного корневого узла, но не отсутствие циклов.

~~~sql
SELECT pg_get_functiondef('check_org_chart()'::regprocedure);

-- Experiment 1: Антон (3) подчиняется Захару (4), который уже подчинён Антону.
UPDATE org_chart
SET boss_emp_nbr = 4
WHERE emp_nbr = 3;

WITH RECURSIVE walk(start_emp_nbr, emp_nbr, boss_emp_nbr, path, cycle) AS (
    SELECT emp_nbr, emp_nbr, boss_emp_nbr, ARRAY[emp_nbr], false
    FROM org_chart
    UNION ALL
    SELECT w.start_emp_nbr, parent.emp_nbr, parent.boss_emp_nbr,
           w.path || parent.emp_nbr,
           parent.emp_nbr = ANY(w.path)
    FROM walk AS w
    JOIN org_chart AS parent ON parent.emp_nbr = w.boss_emp_nbr
    WHERE w.boss_emp_nbr IS NOT NULL
      AND NOT w.cycle
)
SELECT start_emp_nbr, path
FROM walk
WHERE cycle AND start_emp_nbr = 3;

-- Experiment 2: Антон (3) is moved under Николай (8).
UPDATE org_chart
SET boss_emp_nbr = 8
WHERE emp_nbr = 3;

WITH RECURSIVE walk(start_emp_nbr, emp_nbr, boss_emp_nbr, path, cycle) AS (
    SELECT emp_nbr, emp_nbr, boss_emp_nbr, ARRAY[emp_nbr], false
    FROM org_chart
    UNION ALL
    SELECT w.start_emp_nbr, parent.emp_nbr, parent.boss_emp_nbr,
           w.path || parent.emp_nbr,
           parent.emp_nbr = ANY(w.path)
    FROM walk AS w
    JOIN org_chart AS parent ON parent.emp_nbr = w.boss_emp_nbr
    WHERE w.boss_emp_nbr IS NOT NULL
      AND NOT w.cycle
)
SELECT start_emp_nbr, path
FROM walk
WHERE cycle AND start_emp_nbr = 3;
~~~

**Результат обеих команд UPDATE:** UPDATE 1. Триггер не отклонил изменения.

**Обнаруженные циклы диагностическим рекурсивным запросом:**

~~~text
-- После первого UPDATE
 start_emp_nbr |  path
---------------+---------
             3 | {3,4,3}

-- После второго UPDATE
 start_emp_nbr |   path
---------------+-----------
             3 | {3,8,5,3}
~~~

В загруженном adj_list.sql триггерная функция проверяет, что в структуре остаётся ровно один корневой узел (boss_emp_nbr IS NULL), но не делает рекурсивной проверки на циклы. Эксперименты показали, что одного условия «ровно один корень» недостаточно для проверки корректности иерархии.

После эксперимента исходные данные восстановлены повторной загрузкой adj_list.sql:

~~~bash
/Applications/Postgres.app/Contents/Versions/19/bin/psql -X -v ON_ERROR_STOP=1 -d ais -f ~/Downloads/adj_list.sql
~~~

### Упражнение 14. Подъём по дереву к начальникам

Первый вариант функции:

~~~sql
SELECT * FROM up_tree_traversal(6);
~~~

**Результат:**

~~~text
 emp_nbr | boss_emp_nbr
---------+--------------
       6 |            3
       3 |            1
       1 |         NULL
(3 rows)
~~~

Второй вариант возвращает SETOF record, поэтому PostgreSQL требует указать типы возвращаемых столбцов:

~~~sql
SELECT *
FROM up_tree_traversal2(6)
AS t(emp_nbr integer, boss_emp_nbr integer);
~~~

**Результат:**

~~~text
 emp_nbr | boss_emp_nbr
---------+--------------
       6 |            3
       3 |            1
       1 |         NULL
(3 rows)
~~~

**Вывод:** оба варианта обходят цепочку от сотрудника 6 через начальника 3 к корню 1.

### Упражнение 15. Удаление поддерева

Сначала удалён узел Захар:

~~~sql
SELECT delete_subtree(4);
~~~

**Результат проверки:** в org_chart осталось 7 строк, представление create_paths возвращает 4 пути.

Затем удалён узел Анна:

~~~sql
SELECT delete_subtree(6);
~~~

**Результат проверки после второго удаления:**

~~~text
 org_chart: 6 rows
 create_paths: 3 rows
~~~

Оставшиеся пути:

~~~text
 Иван → Антон → Ирина → Андрей
 Иван → Антон → Ирина → Николай
 Иван → Петр
~~~

У Анны не было подчинённых, поэтому удаление этого узла не затронуло ветку Ирины с Андреем и Николаем.

**Вывод:** delete_subtree успешно удаляет выбранный узел и его поддерево.

### Упражнение 16. Удаление узла с повышением непосредственных подчинённых

Выполнено:

~~~sql
SELECT delete_and_promote_subtree(3);
~~~

Вызов успешен. Функция сначала переназначает непосредственных подчинённых удаляемого сотрудника его начальнику, затем удаляет сам узел.

**Состояние org_chart после выполнения:**

~~~text
 emp_nbr | boss_emp_nbr
---------+--------------
       1 |         NULL
       2 |            1
       5 |            1
       7 |            5
       8 |            5
(5 rows)
~~~

**Пути после изменения:**

~~~text
 Иван → Ирина → Андрей
 Иван → Ирина → Николай
 Иван → Петр
~~~

**Вывод:** Антон (emp_nbr = 3) удалён. Ирина стала непосредственным подчинённым Ивана; Андрей и Николай остались подчинёнными Ирины.

### Упражнение 17. Представление с пятью уровнями

Создано представление create_paths_5:

~~~sql
CREATE OR REPLACE VIEW create_paths_5
(level1, level2, level3, level4, level5) AS
SELECT a1.emp, a2.emp, a3.emp, a4.emp, a5.emp
FROM personnel_org_chart AS a1
LEFT JOIN personnel_org_chart AS a2 ON a1.emp = a2.boss
LEFT JOIN personnel_org_chart AS a3 ON a2.emp = a3.boss
LEFT JOIN personnel_org_chart AS a4 ON a3.emp = a4.boss
LEFT JOIN personnel_org_chart AS a5 ON a4.emp = a5.boss
WHERE a1.boss IS NULL;
~~~

**Результат создания:** CREATE VIEW.

Проверка:

~~~sql
SELECT * FROM create_paths_5
ORDER BY level1, level2, level3, level4, level5;
~~~

**Результат:**

~~~text
 level1 | level2 | level3  | level4 | level5
--------+--------+---------+--------+--------
 Иван   | Ирина  | Андрей  | NULL   | NULL
 Иван   | Ирина  | Николай | NULL   | NULL
 Иван   | Петр   | NULL    | NULL   | NULL
(3 rows)
~~~

**Вывод:** представление возвращает пути от Ивана с пятью уровнями столбцов; отсутствующие уровни содержат NULL.

### Упражнение 18. Курсор и обновление временной таблицы

Проверена исходная таблица:

~~~sql
SELECT COUNT(*) FROM bookings.aircrafts;
~~~

**Результат:**

~~~text
 count
-------
     9
(1 row)
~~~

Таблица aircrafts находится в схеме bookings, поэтому далее используется полное имя bookings.aircrafts.

Внутри одного интерактивного сеанса psql создана временная копия:

~~~sql
CREATE TEMP TABLE aircrafts_tmp AS
SELECT * FROM bookings.aircrafts;

ALTER TABLE aircrafts_tmp
ADD COLUMN bin_column text;
~~~

**Результат выполнения:** SELECT 9 и ALTER TABLE. Временная таблица содержит 9 строк и столбец bin_column типа text.

Функция с курсором:

~~~sql
CREATE OR REPLACE FUNCTION test_function()
RETURNS void AS $$
DECLARE
    curs CURSOR FOR
        SELECT *
        FROM aircrafts_tmp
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
END;
$$ LANGUAGE plpgsql;
~~~

**Результат создания:** CREATE FUNCTION.

Вызов функции:

~~~sql
SELECT * FROM test_function();
~~~

**Результат:** одна строка с возвращаемым типом void; ошибок выполнения нет.

Проверка:

~~~sql
SELECT aircraft_code, model, range, bin_column
FROM aircrafts_tmp
ORDER BY range;
~~~

**Фактический результат:**

~~~text
 aircraft_code |        model         | range | bin_column
---------------+----------------------+-------+------------
 CN1           | Cessna 208 Caravan   |  1200 |
 CR2           | Bombardier CRJ-200   |  2700 |
 SU9           | Sukhoi SuperJet-100  |  3000 |
 733           | Boeing 737-300       |  4200 |
 321           | Airbus A321-200      |  5600 | yes
 320           | Airbus A320-200      |  5700 | yes
 319           | Airbus A319-100      |  6700 | yes
 763           | Boeing 767-300      |  7900 | yes
 773           | Boeing 777-300      | 11100 | yes
(9 rows)
~~~

**Вывод:** функция пометила yes у пяти самолётов с дальностью больше 5000 км. У четырёх остальных bin_column остался NULL.

**Примечание о временной таблице:** aircrafts_tmp существует только в текущем соединении. Поэтому CREATE TEMP TABLE, ALTER TABLE, создание функции, её вызов и проверочный SELECT выполнялись в одном интерактивном сеансе psql. После закрытия соединения временная таблица исчезает.

### Итог выполнения ДЗ №10

Упражнения 12–17 выполнены в базе ais, упражнение 18 — в базе demo. Приведённые выше команды и выводы отражают результаты локального выполнения на PostgreSQL 19.0 на macOS. Это отдельная локальная проверка ДЗ №10, а не результат прежнего запуска GitHub Actions.

Подробная копия отчёта доступна также в файле [DZ10.md](DZ10.md).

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

### Запрос 4. Поиск точной фразы «полнотекстовый поиск»

Для поиска фразы с сохранением порядка и соседства слов используется phraseto_tsquery. plainto_tsquery в этом случае был бы менее точным: он проверяет наличие всех слов, но не требует их расположения рядом.

~~~sql
SELECT book_id, book_description
FROM homework.books
WHERE ts_description @@
      phraseto_tsquery('russian', 'полнотекстовый поиск')
ORDER BY book_id;

SELECT book_id,
       ts_rank(ts_description,
               phraseto_tsquery('russian', 'полнотекстовый поиск')) AS rank,
       ts_headline('russian', book_description,
                   phraseto_tsquery('russian', 'полнотекстовый поиск')) AS excerpt
FROM homework.books
WHERE ts_description @@
      phraseto_tsquery('russian', 'полнотекстовый поиск')
ORDER BY rank DESC, book_id;
~~~

**Результат поиска фразы:**

~~~text
 book_id | book_description
---------+----------------------------------------------------------------------
       3 | Полнотекстовый поиск позволяет находить документы по словам и формам слов.
(1 row)
~~~

**Результат ранжирования и подсветки:**

~~~text
 book_id |    rank    |                                         excerpt
---------+------------+------------------------------------------------------------------------------------------
       3 | 0.09910322 | <b>Полнотекстовый</b> <b>поиск</b> позволяет находить документы по словам и формам слов.
(1 row)
~~~



</details>

---

## Финальное задание

<details>
<summary>🔽 Раскрыть финальное задание — проект БД «АвиаТех» 🔽</summary>

Финальный проект выполняется на основе предметной области ДЗ №1 — управление авиапарком и техническим обслуживанием воздушных судов одной авиакомпании. В систему входят модели и самолёты, сотрудники, осмотры, неисправности, заказ-наряды, запасные части и их использование. Рейсы, расписание, билеты и пассажиры исключены из границ проекта.

**Все материалы финального задания находятся в каталоге [Final](Final/).**

### Отчёт и модели

- [Отчёт по проекту](Final/report.md) — описание предметной области, требования к данным и транзакциям, концептуальная и логическая модели, связи и нормализация.
- [Концептуальная ER-диаграмма](Final/diagrams/conceptual_erd.mmd) — исходник диаграммы в Mermaid.
- [README финального проекта](Final/README.md) — состав файлов и инструкция по запуску.

### Физическая реализация PostgreSQL

- [01_schema.sql](Final/sql/01_schema.sql) — создание 10 таблиц, ключей, ограничений, индексов, трёх триггеров с триггерными функциями и двух обычных функций PL/pgSQL.
- [02_seed_data.sql](Final/sql/02_seed_data.sql) — демонстрационные записи.
- [03_checks.sql](Final/sql/03_checks.sql) — проверочные запросы и вызов функций.

### Пять типичных SQL-запросов

1. [Состав авиапарка и технические статусы](Final/queries/01_fleet_status.sql).
2. [История осмотров и работ самолёта](Final/queries/02_aircraft_history.sql).
3. [Открытые неисправности](Final/queries/03_open_defects.sql).
4. [Самолёты с наступившим или приближающимся сроком ТО](Final/queries/04_due_maintenance.sql).
5. [Анализ выполненных работ с оконной функцией](Final/queries/05_work_analysis.sql).

В запросах предусмотрены JOIN, подзапросы, WITH и оконная функция RANK().

### Проверка и резервная копия

Проектные SQL-файлы опубликованы, но их фактическое выполнение на локальном PostgreSQL ещё требуется проверить. После успешного запуска схемы и тестовых данных выполнить проверки из `03_checks.sql`, затем создать дамп:

~~~bash
pg_dump -U postgres -d aviatech -Fc -f aviatech_backup.dump
~~~

Файл резервной копии будет добавлен после реального создания. Он пока не включён в репозиторий; фиктивный дамп не публикуется.

</details>

---

## Источники и оговорки

- Е. П. Моргунов, [учебник «PostgreSQL. Основы языка SQL»](https://postgrespro.ru/education/books/sqlprimer).
- Руководство курса для macOS, приложенное к проекту: выбор demo-small, PostgreSQL 17/18, упражнения ДЗ 1–11.
- [Документация PostgreSQL: типы, запросы и полнотекстовый поиск](https://www.postgresql.org/docs/current/).

Числа в запросах к авиабазе получены на demo-small от 13.10.2016. План и время выполнения относятся к PostgreSQL 17.12 в CI и могут отличаться при другой версии сервера, статистике, кеше или оборудовании. Результаты временных таблиц и пяти записей books воспроизводятся скриптами соответствующих заданий.
