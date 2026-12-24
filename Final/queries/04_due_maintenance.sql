-- 4. Самолёты с наступившим сроком ТО или сроком в ближайшие 30 дней.
WITH due_aircraft AS (
    SELECT a.aircraft_id, a.registration_number, a.technical_status,
           a.next_maintenance_date,
           a.next_maintenance_date - CURRENT_DATE AS days_remaining
    FROM aircraft a
    WHERE a.next_maintenance_date <= CURRENT_DATE + 30
)
SELECT registration_number, technical_status, next_maintenance_date,
       days_remaining,
       CASE WHEN days_remaining < 0 THEN 'Просрочено'
            WHEN days_remaining = 0 THEN 'Срок сегодня'
            ELSE 'В ближайшие 30 дней' END AS maintenance_notice
FROM due_aircraft
ORDER BY next_maintenance_date;
