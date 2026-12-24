-- 5. Анализ выполненных работ за период с ранжированием сотрудников по числу работ.
WITH completed AS (
    SELECT w.work_order_id, w.aircraft_id, w.completed_at,
           e.employee_id, e.full_name
    FROM work_order w
    JOIN work_order_employee we USING (work_order_id)
    JOIN employee e USING (employee_id)
    WHERE w.status = 'completed'
      AND w.completed_at >= CURRENT_DATE - INTERVAL '1 year'
)
SELECT c.full_name,
       count(DISTINCT c.work_order_id) AS completed_orders,
       RANK() OVER (ORDER BY count(DISTINCT c.work_order_id) DESC) AS employee_rank,
       string_agg(DISTINCT a.registration_number, ', ') AS aircraft,
       COALESCE(sum(wop.quantity_used), 0) AS parts_units_used
FROM completed c
JOIN aircraft a USING (aircraft_id)
JOIN work_order w USING (work_order_id)
LEFT JOIN work_order_part wop USING (work_order_id)
GROUP BY c.employee_id, c.full_name
ORDER BY employee_rank, c.full_name;
