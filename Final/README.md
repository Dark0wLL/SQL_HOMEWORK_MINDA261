# Финальное задание — «АвиаТех»

Проект БД для учёта авиапарка и технического обслуживания воздушных судов одной авиакомпании.

## Состав
- [Отчёт](report.md) — описание предметной области, требования, модели и нормализация.
- [Концептуальная ER-модель](diagrams/conceptual_erd.mmd) — Mermaid ER diagram.
- [Физическая схема PostgreSQL](sql/01_schema.sql) — 10 таблиц, ограничения, триггеры и PL/pgSQL-функции.
- [Тестовые данные](sql/02_seed_data.sql).
- [Проверки](sql/03_checks.sql).
- [Типичные запросы](queries/) — пять отдельных SQL-файлов.

## Запуск на macOS с Postgres.app
```bash
/Applications/Postgres.app/Contents/Versions/19/bin/createdb -U postgres aviatech
/Applications/Postgres.app/Contents/Versions/19/bin/psql -U postgres -d aviatech -f Final/sql/01_schema.sql
/Applications/Postgres.app/Contents/Versions/19/bin/psql -U postgres -d aviatech -f Final/sql/02_seed_data.sql
/Applications/Postgres.app/Contents/Versions/19/bin/psql -U postgres -d aviatech -f Final/sql/03_checks.sql
```

Запросы выполняются отдельно, например:
```bash
/Applications/Postgres.app/Contents/Versions/19/bin/psql -U postgres -d aviatech -f Final/queries/01_fleet_status.sql
```

## Резервная копия
После успешного запуска и проверки:
```bash
/Applications/Postgres.app/Contents/Versions/19/bin/pg_dump -U postgres -d aviatech -Fc -f aviatech_backup.dump
```

**Важно:** резервная копия должна быть создана после фактического запуска схемы и данных в PostgreSQL. В репозитории пока хранится команда для её создания, а не фиктивный дамп.
