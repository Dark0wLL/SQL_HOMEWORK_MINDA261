-- 1. Состав авиапарка и текущий технический статус.
SELECT a.registration_number,
       am.manufacturer,
       am.model_name,
       a.manufacture_year,
       a.technical_status,
       a.next_maintenance_date
FROM aircraft a
JOIN aircraft_model am ON am.model_id = a.model_id
ORDER BY a.registration_number;
