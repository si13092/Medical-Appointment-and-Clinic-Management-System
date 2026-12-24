SET search_path TO clinic;

DROP TABLE IF EXISTS appointments_bench;
CREATE TABLE appointments_bench AS
SELECT g AS id,
       (random()*19999 + 1)::int AS patient_id,
       (random()*7 + 1)::int AS doctor_id,
       timestamp '2025-01-01' + (random()*730) * interval '1 day' AS start_time,
       (ARRAY['scheduled','completed','cancelled','no_show'])[(random()*3 + 1)::int] AS status
FROM generate_series(1, 300000) g;
ANALYZE appointments_bench;


EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF) SELECT * FROM appointments_bench WHERE patient_id = 777;


CREATE INDEX idx_bench_patient ON appointments_bench(patient_id);
ANALYZE appointments_bench;
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF) SELECT * FROM appointments_bench WHERE patient_id = 777;


EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF)
SELECT * FROM appointments_bench
WHERE doctor_id = 3 AND start_time BETWEEN '2026-03-01' AND '2026-03-31';

CREATE INDEX idx_bench_doctor_time ON appointments_bench(doctor_id, start_time);
ANALYZE appointments_bench;
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF)
SELECT * FROM appointments_bench
WHERE doctor_id = 3 AND start_time BETWEEN '2026-03-01' AND '2026-03-31';

-- ---------- 4) Partial index: only the rows we actually query ----------
CREATE INDEX idx_bench_scheduled ON appointments_bench(start_time) WHERE status = 'scheduled';
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF)
SELECT * FROM appointments_bench WHERE status = 'scheduled' AND start_time > '2026-12-01';

CREATE INDEX idx_appointments_patient ON appointments(patient_id);
CREATE INDEX idx_appointments_start   ON appointments(start_time);
CREATE INDEX idx_appointments_status  ON appointments(status) WHERE status = 'scheduled';
CREATE INDEX idx_doctors_specialty    ON doctors(specialty_id);
CREATE INDEX idx_payments_invoice     ON payments(invoice_id);
CREATE INDEX idx_patients_lastname    ON patients(lower(last_name));   -- case-insensitive search

EXPLAIN SELECT * FROM patients WHERE lower(last_name) = 'bekova';

DROP TABLE appointments_bench;
