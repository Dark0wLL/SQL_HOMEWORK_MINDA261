-- 2. История осмотров и работ для самолёта с заданным регистрационным номером.
SELECT a.registration_number,
       i.inspected_at AS event_time,
       'Осмотр' AS event_type,
       i.result AS event_status,
       COALESCE(i.notes, '') AS details,
       e.full_name AS responsible_employee
FROM aircraft a
JOIN inspection i ON i.aircraft_id = a.aircraft_id
JOIN employee e ON e.employee_id = i.employee_id
WHERE a.registration_number = 'LY-DEF'
UNION ALL
SELECT a.registration_number,
       COALESCE(w.completed_at, w.started_at, w.planned_date::timestamp AT TIME ZONE 'UTC'),
       'Техническая работа',
       w.status,
       COALESCE(w.result, mt.type_name),
       string_agg(emp.full_name, ', ')
FROM aircraft a
JOIN work_order w ON w.aircraft_id = a.aircraft_id
JOIN maintenance_type mt ON mt.maintenance_type_id = w.maintenance_type_id
LEFT JOIN work_order_employee we ON we.work_order_id = w.work_order_id
LEFT JOIN employee emp ON emp.employee_id = we.employee_id
WHERE a.registration_number = 'LY-DEF'
GROUP BY a.registration_number, w.completed_at, w.started_at, w.planned_date,
         w.status, w.result, mt.type_name
ORDER BY event_time DESC;
