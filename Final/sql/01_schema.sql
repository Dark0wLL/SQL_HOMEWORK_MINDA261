-- АвиаТех: физическая схема PostgreSQL
-- Создайте пустую БД aviatech и выполните этот файл.

CREATE TABLE aircraft_model (
    model_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    manufacturer varchar(100) NOT NULL,
    model_name varchar(100) NOT NULL,
    CONSTRAINT uq_aircraft_model UNIQUE (manufacturer, model_name)
);

CREATE TABLE aircraft (
    aircraft_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    model_id bigint NOT NULL REFERENCES aircraft_model(model_id),
    registration_number varchar(20) NOT NULL UNIQUE,
    manufacture_year smallint NOT NULL CHECK (manufacture_year BETWEEN 1950 AND 2100),
    technical_status varchar(20) NOT NULL
        CHECK (technical_status IN ('operational', 'maintenance', 'grounded', 'retired')),
    next_maintenance_date date
);

CREATE TABLE employee (
    employee_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name varchar(200) NOT NULL,
    job_title varchar(100) NOT NULL,
    phone varchar(30),
    email varchar(254) UNIQUE,
    is_active boolean NOT NULL DEFAULT true
);

CREATE TABLE maintenance_type (
    maintenance_type_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    type_name varchar(120) NOT NULL UNIQUE,
    standard_interval_days integer CHECK (standard_interval_days IS NULL OR standard_interval_days > 0),
    description text
);

CREATE TABLE inspection (
    inspection_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    aircraft_id bigint NOT NULL REFERENCES aircraft(aircraft_id),
    employee_id bigint NOT NULL REFERENCES employee(employee_id),
    inspected_at timestamptz NOT NULL,
    result varchar(20) NOT NULL CHECK (result IN ('passed', 'issues_found', 'failed')),
    notes text
);

CREATE TABLE defect (
    defect_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    inspection_id bigint NOT NULL REFERENCES inspection(inspection_id),
    description text NOT NULL,
    detected_at timestamptz NOT NULL,
    severity varchar(20) NOT NULL CHECK (severity IN ('low', 'medium', 'high', 'critical')),
    status varchar(20) NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'in_progress', 'resolved')),
    resolved_at timestamptz,
    CONSTRAINT ck_defect_resolution CHECK (
        (status = 'resolved' AND resolved_at IS NOT NULL)
        OR (status <> 'resolved' AND resolved_at IS NULL)
    )
);

CREATE TABLE work_order (
    work_order_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    aircraft_id bigint NOT NULL REFERENCES aircraft(aircraft_id),
    maintenance_type_id bigint NOT NULL REFERENCES maintenance_type(maintenance_type_id),
    defect_id bigint UNIQUE REFERENCES defect(defect_id),
    planned_date date NOT NULL,
    started_at timestamptz,
    completed_at timestamptz,
    status varchar(20) NOT NULL DEFAULT 'planned'
        CHECK (status IN ('planned', 'in_progress', 'completed', 'cancelled')),
    result text,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ck_work_order_dates CHECK (
        completed_at IS NULL OR (started_at IS NOT NULL AND completed_at >= started_at)
    )
);

CREATE TABLE work_order_employee (
    work_order_id bigint NOT NULL REFERENCES work_order(work_order_id) ON DELETE CASCADE,
    employee_id bigint NOT NULL REFERENCES employee(employee_id),
    assignment_role varchar(100) NOT NULL,
    assigned_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (work_order_id, employee_id)
);

CREATE TABLE spare_part (
    spare_part_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    part_number varchar(80) NOT NULL UNIQUE,
    part_name varchar(200) NOT NULL,
    unit varchar(20) NOT NULL,
    stock_quantity numeric(12,2) NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0)
);

CREATE TABLE work_order_part (
    work_order_id bigint NOT NULL REFERENCES work_order(work_order_id) ON DELETE CASCADE,
    spare_part_id bigint NOT NULL REFERENCES spare_part(spare_part_id),
    quantity_used numeric(12,2) NOT NULL CHECK (quantity_used > 0),
    PRIMARY KEY (work_order_id, spare_part_id)
);

CREATE INDEX ix_aircraft_model_id ON aircraft(model_id);
CREATE INDEX ix_inspection_aircraft_date ON inspection(aircraft_id, inspected_at DESC);
CREATE INDEX ix_defect_status_severity ON defect(status, severity);
CREATE INDEX ix_work_order_aircraft_date ON work_order(aircraft_id, planned_date);
CREATE INDEX ix_work_order_status ON work_order(status);

-- Триггерная функция: проверяет, что после списания остаток не станет отрицательным.
CREATE OR REPLACE FUNCTION fn_check_spare_stock()
RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
    v_available numeric(12,2);
BEGIN
    SELECT stock_quantity INTO v_available
    FROM spare_part
    WHERE spare_part_id = NEW.spare_part_id
    FOR UPDATE;

    IF v_available IS NULL THEN
        RAISE EXCEPTION 'Запасная часть % не найдена', NEW.spare_part_id;
    END IF;

    IF TG_OP = 'INSERT' THEN
        IF v_available < NEW.quantity_used THEN
            RAISE EXCEPTION 'Недостаточно запаса: доступно %, требуется %',
                v_available, NEW.quantity_used;
        END IF;
    ELSIF TG_OP = 'UPDATE' THEN
        IF OLD.spare_part_id = NEW.spare_part_id THEN
            IF v_available + OLD.quantity_used < NEW.quantity_used THEN
                RAISE EXCEPTION 'Недостаточно запаса для изменения расхода';
            END IF;
        ELSE
            IF v_available < NEW.quantity_used THEN
                RAISE EXCEPTION 'Недостаточно запаса новой детали';
            END IF;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

-- Триггерная функция: списывает/возвращает детали при изменении расхода.
CREATE OR REPLACE FUNCTION fn_apply_spare_stock()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE spare_part
        SET stock_quantity = stock_quantity - NEW.quantity_used
        WHERE spare_part_id = NEW.spare_part_id;
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE spare_part
        SET stock_quantity = stock_quantity + OLD.quantity_used
        WHERE spare_part_id = OLD.spare_part_id;
        RETURN OLD;
    ELSE
        IF OLD.spare_part_id = NEW.spare_part_id THEN
            UPDATE spare_part
            SET stock_quantity = stock_quantity + OLD.quantity_used - NEW.quantity_used
            WHERE spare_part_id = NEW.spare_part_id;
        ELSE
            UPDATE spare_part
            SET stock_quantity = stock_quantity + OLD.quantity_used
            WHERE spare_part_id = OLD.spare_part_id;
            UPDATE spare_part
            SET stock_quantity = stock_quantity - NEW.quantity_used
            WHERE spare_part_id = NEW.spare_part_id;
        END IF;
        RETURN NEW;
    END IF;
END;
$$;

CREATE TRIGGER trg_work_order_part_check
BEFORE INSERT OR UPDATE ON work_order_part
FOR EACH ROW EXECUTE FUNCTION fn_check_spare_stock();

CREATE TRIGGER trg_work_order_part_stock
AFTER INSERT OR UPDATE OR DELETE ON work_order_part
FOR EACH ROW EXECUTE FUNCTION fn_apply_spare_stock();

-- Триггерная функция: при завершении обслуживания обновляет плановую дату следующего ТО.
CREATE OR REPLACE FUNCTION fn_update_next_maintenance()
RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
    v_interval integer;
BEGIN
    IF NEW.status = 'completed' AND OLD.status IS DISTINCT FROM NEW.status THEN
        SELECT standard_interval_days INTO v_interval
        FROM maintenance_type
        WHERE maintenance_type_id = NEW.maintenance_type_id;

        IF v_interval IS NOT NULL THEN
            UPDATE aircraft
            SET next_maintenance_date = COALESCE(NEW.completed_at::date, CURRENT_DATE) + v_interval
            WHERE aircraft_id = NEW.aircraft_id;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_work_order_next_maintenance
AFTER UPDATE OF status ON work_order
FOR EACH ROW EXECUTE FUNCTION fn_update_next_maintenance();

-- Обычная функция: возвращает историю осмотров и заказ-нарядов самолёта.
CREATE OR REPLACE FUNCTION get_aircraft_maintenance_history(p_aircraft_id bigint)
RETURNS TABLE (
    event_date timestamptz,
    event_type text,
    event_status text,
    details text
)
LANGUAGE plpgsql AS $$
BEGIN
    RETURN QUERY
    SELECT i.inspected_at, 'inspection'::text, i.result::text,
           COALESCE(i.notes, 'Осмотр')
    FROM inspection i
    WHERE i.aircraft_id = p_aircraft_id
    UNION ALL
    SELECT COALESCE(w.completed_at, w.started_at, w.planned_date::timestamp at time zone 'UTC'),
           'work_order'::text, w.status::text,
           COALESCE(w.result, mt.type_name)
    FROM work_order w
    JOIN maintenance_type mt ON mt.maintenance_type_id = w.maintenance_type_id
    WHERE w.aircraft_id = p_aircraft_id
    ORDER BY 1 DESC;
END;
$$;

-- Обычная функция: завершает заказ-наряд и записывает результат.
CREATE OR REPLACE FUNCTION complete_work_order(p_work_order_id bigint, p_result text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
    IF p_result IS NULL OR btrim(p_result) = '' THEN
        RAISE EXCEPTION 'Необходимо указать результат работ';
    END IF;

    UPDATE work_order
    SET status = 'completed',
        started_at = COALESCE(started_at, CURRENT_TIMESTAMP),
        completed_at = CURRENT_TIMESTAMP,
        result = p_result
    WHERE work_order_id = p_work_order_id
      AND status IN ('planned', 'in_progress');

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Заказ-наряд % не найден или уже закрыт', p_work_order_id;
    END IF;
END;
$$;
