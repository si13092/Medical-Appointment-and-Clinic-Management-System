SET search_path TO clinic;

CREATE OR REPLACE FUNCTION log_status_change() RETURNS trigger AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO appointment_status_log(appointment_id, old_status, new_status)
        VALUES (NEW.appointment_id, NULL, NEW.status);
    ELSIF NEW.status IS DISTINCT FROM OLD.status THEN
        INSERT INTO appointment_status_log(appointment_id, old_status, new_status)
        VALUES (NEW.appointment_id, OLD.status, NEW.status);
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_appointment_status
AFTER INSERT OR UPDATE OF status ON appointments
FOR EACH ROW EXECUTE FUNCTION log_status_change();

CREATE OR REPLACE FUNCTION refresh_invoice_status() RETURNS trigger AS $$
DECLARE
    v_paid  NUMERIC;
    v_total NUMERIC;
BEGIN
    SELECT COALESCE(SUM(amount), 0) INTO v_paid  FROM payments WHERE invoice_id = NEW.invoice_id;
    SELECT amount INTO v_total FROM invoices WHERE invoice_id = NEW.invoice_id;
    UPDATE invoices
       SET status = CASE WHEN v_paid >= v_total THEN 'paid'::invoice_status
                         WHEN v_paid > 0        THEN 'partial'::invoice_status
                         ELSE 'unpaid'::invoice_status END
     WHERE invoice_id = NEW.invoice_id;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_payment_invoice
AFTER INSERT ON payments
FOR EACH ROW EXECUTE FUNCTION refresh_invoice_status();

CREATE OR REPLACE FUNCTION book_appointment(
    p_patient INT, p_doctor INT, p_room INT,
    p_start TIMESTAMP, p_minutes INT DEFAULT 30, p_reason TEXT DEFAULT NULL
) RETURNS INT AS $$
DECLARE
    v_id INT;
    v_ok BOOLEAN;
BEGIN
    SELECT EXISTS (
        SELECT 1 FROM doctor_schedules s
         WHERE s.doctor_id = p_doctor
           AND s.weekday   = EXTRACT(ISODOW FROM p_start)
           AND p_start::time >= s.start_time
           AND (p_start + make_interval(mins => p_minutes))::time <= s.end_time
    ) INTO v_ok;

    IF NOT v_ok THEN
        RAISE EXCEPTION 'Doctor % does not work at %', p_doctor, p_start;
    END IF;

    INSERT INTO appointments(patient_id, doctor_id, room_id, start_time, end_time, reason)
    VALUES (p_patient, p_doctor, p_room, p_start, p_start + make_interval(mins => p_minutes), p_reason)
    RETURNING appointment_id INTO v_id;
    RETURN v_id;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE VIEW v_appointment_details AS
SELECT a.appointment_id, a.start_time, a.end_time, a.status,
       p.first_name || ' ' || p.last_name AS patient,
       d.first_name || ' ' || d.last_name AS doctor,
       s.name AS specialty, dep.name AS department, r.room_number
FROM appointments a
JOIN patients p       ON p.patient_id = a.patient_id
JOIN doctors d        ON d.doctor_id  = a.doctor_id
JOIN specialties s    ON s.specialty_id = d.specialty_id
JOIN rooms r          ON r.room_id = a.room_id
JOIN departments dep  ON dep.department_id = r.department_id;
