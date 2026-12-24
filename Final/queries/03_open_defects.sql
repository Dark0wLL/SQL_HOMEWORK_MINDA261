-- 3. Открытые неисправности: самолёт, серьёзность, дата и осмотр.
SELECT a.registration_number,
       d.defect_id,
       d.description,
       d.severity,
       d.status,
       d.detected_at,
       e.full_name AS inspector
FROM defect d
JOIN inspection i ON i.inspection_id = d.inspection_id
JOIN aircraft a ON a.aircraft_id = i.aircraft_id
JOIN employee e ON e.employee_id = i.employee_id
WHERE d.status <> 'resolved'
  AND d.severity IN ('high', 'critical')
  AND d.detected_at >= (
      SELECT min(d2.detected_at)
      FROM defect d2
      WHERE d2.status <> 'resolved'
  )
ORDER BY CASE d.severity WHEN 'critical' THEN 1 WHEN 'high' THEN 2 ELSE 3 END,
         d.detected_at;
