SET search_path TO clinic;


BEGIN;
    SELECT book_appointment(1, 1, 1, '2026-12-30 09:00', 30, 'Checkup') AS new_id \gset
    INSERT INTO invoices(appointment_id, amount)
         SELECT :new_id, consultation_fee FROM doctors WHERE doctor_id = 1;
COMMIT;
SELECT * FROM appointments WHERE start_time = '2026-12-30 09:00';


SELECT COUNT(*) AS before_cnt FROM appointments;
BEGIN;
    INSERT INTO appointments(patient_id, doctor_id, room_id, start_time, end_time, reason)
    VALUES (2, 2, 3, '2026-12-30 10:00', '2026-12-30 10:30', 'Will be rolled back');
    SELECT COUNT(*) AS inside_tx FROM appointments;      
ROLLBACK;
SELECT COUNT(*) AS after_rollback FROM appointments;      


BEGIN;
    INSERT INTO appointments(patient_id, doctor_id, room_id, start_time, end_time)
    VALUES (5, 1, 1, '2026-12-28 10:10', '2026-12-28 10:40');
ROLLBACK;


BEGIN;
    INSERT INTO patients(first_name,last_name,birth_date,gender,phone)
    VALUES ('Test','Savepoint','2000-01-01','M','+996000000000');
    SAVEPOINT after_patient;
    INSERT INTO patients(first_name,last_name,birth_date,gender,phone)
    VALUES ('Bad','Gender','2000-01-01','X','+996000000001');   
    ROLLBACK TO SAVEPOINT after_patient;                        
SELECT first_name FROM patients WHERE last_name IN ('Savepoint','Gender');  

BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
    SELECT COUNT(*) FROM appointments WHERE status = 'scheduled';
    SELECT COUNT(*) FROM appointments WHERE status = 'scheduled';
COMMIT;

