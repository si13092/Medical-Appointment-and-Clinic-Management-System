SET search_path TO clinic;

SELECT d.first_name, d.last_name, s.name AS specialty, d.consultation_fee
FROM doctors d JOIN specialties s USING (specialty_id)
WHERE d.is_active
ORDER BY d.consultation_fee;

SELECT first_name, last_name, DATE_PART('year', AGE(birth_date))::int AS age
FROM patients
WHERE AGE(birth_date) > interval '50 years'
ORDER BY age DESC;

SELECT * FROM v_appointment_details
WHERE start_time::date = '2026-12-28'
ORDER BY start_time, doctor;

SELECT status, COUNT(*) AS cnt
FROM appointments GROUP BY status ORDER BY cnt DESC;

SELECT patient_id, first_name, last_name, phone FROM patients WHERE email IS NULL;

SELECT * FROM doctors WHERE last_name ILIKE 'a%';



SELECT a.appointment_id, a.start_time, p.last_name AS patient,
       d.last_name AS doctor, dep.name AS department, r.room_number
FROM appointments a
JOIN patients p ON p.patient_id = a.patient_id
JOIN doctors d ON d.doctor_id = a.doctor_id
JOIN rooms r ON r.room_id = a.room_id
JOIN departments dep ON dep.department_id = r.department_id
WHERE a.status = 'completed'
ORDER BY a.start_time LIMIT 15;

SELECT d.doctor_id, d.last_name
FROM doctors d
LEFT JOIN appointments a ON a.doctor_id = d.doctor_id AND a.start_time::date = '2026-12-28'
WHERE a.appointment_id IS NULL;

SELECT p.last_name, m.name AS medication, pr.dosage, pr.duration_days
FROM prescriptions pr
JOIN medical_records mr ON mr.record_id = pr.record_id
JOIN appointments a ON a.appointment_id = mr.appointment_id
JOIN patients p ON p.patient_id = a.patient_id
JOIN medications m ON m.medication_id = pr.medication_id
ORDER BY p.last_name LIMIT 15;




SELECT d.last_name, COUNT(i.invoice_id) AS invoices, SUM(i.amount) AS billed
FROM doctors d
JOIN appointments a ON a.doctor_id = d.doctor_id
JOIN invoices i ON i.appointment_id = a.appointment_id
GROUP BY d.doctor_id, d.last_name
HAVING SUM(i.amount) > 3000
ORDER BY billed DESC;


SELECT s.name, ROUND(AVG(d.consultation_fee), 2) AS avg_fee, COUNT(*) AS doctors
FROM specialties s JOIN doctors d USING (specialty_id)
GROUP BY s.name ORDER BY avg_fee DESC;


SELECT m.name, COUNT(*) AS times_prescribed
FROM prescriptions pr JOIN medications m USING (medication_id)
GROUP BY m.name ORDER BY times_prescribed DESC LIMIT 5;