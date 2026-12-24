# SQL Homework — PostgreSQL

Материалы курса «Язык SQL» по учебнику Е. П. Моргунова и руководству по настройке PostgreSQL на macOS.

## Полный комплект проекта

Полный проект находится в архиве `sql-course-homework.tar.xz`, который хранится в репозитории в четырёх бинарных частях:

- `archive_parts/part-01.bin`
- `archive_parts/part-02.bin`
- `archive_parts/part-03.bin`
- `archive_parts/part-04.bin`

Чтобы скачать части, собрать архив и распаковать проект, выполните:

```bash
./download_and_unpack.sh
```

Скрипт скачает части из ветки `main`, объединит их и распакует проект в каталог `sql-course-homework/`.

Внутри находятся папки `docs/`, `sql/`, `final/` и `optional/clientrental/`, а также подробный README и список источников.

## Важное замечание

SQL-файлы подготовлены по учебным материалам, но не были исполнены на локальной демобазе PostgreSQL в этой среде. Перед сдачей проверьте сценарии на старой учебной базе «Авиаперевозки» от 13.10.2016. Задания по транзакциям требуют двух независимых сессий `psql`; планы выполнения зависят от окружения.

## Источники

- [Учебник SQL — Postgres Pro](https://postgrespro.ru/education/books/sqlprimer)
- [PostgreSQL Documentation](https://www.postgresql.org/docs/current/)
