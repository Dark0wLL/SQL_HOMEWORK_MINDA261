-- Базовые проверки после загрузки схемы и демонстрационных данных.
SELECT 'aircraft' AS table_name, count(*) AS rows_count FROM aircraft
UNION ALL SELECT 'inspection', count(*) FROM inspection
UNION ALL SELECT 'defect', count(*) FROM defect
UNION ALL SELECT 'work_order', count(*) FROM work_order
UNION ALL SELECT 'spare_part', count(*) FROM spare_part;

-- Остатки после списания деталей должны быть неотрицательными.
SELECT part_number, part_name, stock_quantity
FROM spare_part
ORDER BY part_number;

-- Проверка обычной функции истории.
SELECT * FROM get_aircraft_maintenance_history(2);

-- Проверка обычной функции завершения заказ-наряда:
-- раскомментировать после проверки демонстрационных данных:
-- SELECT complete_work_order(1, 'Работы завершены, узел проверен');
-- SELECT * FROM aircraft ORDER BY aircraft_id;
