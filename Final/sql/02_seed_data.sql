-- Демонстрационные данные для «АвиаТех»
BEGIN;

INSERT INTO aircraft_model (manufacturer, model_name) VALUES
('Airbus', 'A320'),
('Boeing', '737-800');

INSERT INTO aircraft (model_id, registration_number, manufacture_year, technical_status, next_maintenance_date) VALUES
(1, 'LY-ABC', 2016, 'operational', CURRENT_DATE + 10),
(1, 'LY-DEF', 2018, 'maintenance', CURRENT_DATE - 2),
(2, 'LY-GHI', 2014, 'grounded', CURRENT_DATE + 30);

INSERT INTO employee (full_name, job_title, phone, email) VALUES
('Иван Петров', 'Инженер по техническому обслуживанию', '+37060000001', 'i.petrov@example.com'),
('Мария Соколова', 'Авиатехник', '+37060000002', 'm.sokolova@example.com'),
('Алексей Орлов', 'Старший инженер', '+37060000003', 'a.orlov@example.com');

INSERT INTO maintenance_type (type_name, standard_interval_days, description) VALUES
('Плановое ТО', 180, 'Регламентное техническое обслуживание'),
('Диагностика', NULL, 'Диагностика технического состояния'),
('Ремонт', NULL, 'Устранение выявленных неисправностей');

INSERT INTO inspection (aircraft_id, employee_id, inspected_at, result, notes) VALUES
(1, 1, CURRENT_TIMESTAMP - INTERVAL '20 days', 'passed', 'Замечаний нет'),
(2, 2, CURRENT_TIMESTAMP - INTERVAL '5 days', 'issues_found', 'Обнаружен износ узла'),
(3, 3, CURRENT_TIMESTAMP - INTERVAL '3 days', 'failed', 'Требуется ремонт');

INSERT INTO defect (inspection_id, description, detected_at, severity, status) VALUES
(2, 'Износ тормозного узла', CURRENT_TIMESTAMP - INTERVAL '5 days', 'high', 'in_progress'),
(3, 'Неисправность гидравлической системы', CURRENT_TIMESTAMP - INTERVAL '3 days', 'critical', 'open');

INSERT INTO work_order (aircraft_id, maintenance_type_id, defect_id, planned_date, started_at, status, result) VALUES
(2, 3, 1, CURRENT_DATE - 2, CURRENT_TIMESTAMP - INTERVAL '1 day', 'in_progress', NULL),
(1, 1, NULL, CURRENT_DATE + 5, NULL, 'planned', NULL),
(3, 3, 2, CURRENT_DATE - 1, NULL, 'planned', NULL);

INSERT INTO work_order_employee (work_order_id, employee_id, assignment_role) VALUES
(1, 1, 'Ответственный инженер'),
(1, 2, 'Авиатехник'),
(2, 3, 'Ответственный инженер');

INSERT INTO spare_part (part_number, part_name, unit, stock_quantity) VALUES
('BRK-100', 'Тормозная колодка', 'шт.', 20),
('HYD-200', 'Гидравлический фильтр', 'шт.', 12),
('SEAL-300', 'Уплотнительное кольцо', 'шт.', 50);

-- Расходы демонстрируют работу триггеров складского учёта.
INSERT INTO work_order_part (work_order_id, spare_part_id, quantity_used) VALUES
(1, 1, 2),
(1, 3, 4);

COMMIT;
