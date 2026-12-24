SET search_path TO clinic;

INSERT INTO specialties(name) VALUES
 ('Therapist'),('Cardiologist'),('Pediatrician'),('Neurologist'),('Dermatologist'),('Orthopedist');

INSERT INTO departments(name, floor) VALUES
 ('General Medicine',1),('Cardiology',2),('Pediatrics',1),('Neurology',3);

INSERT INTO rooms(department_id, room_number) VALUES
 (1,'101'),(1,'102'),(2,'201'),(2,'202'),(3,'111'),(4,'301');

INSERT INTO doctors(first_name,last_name,specialty_id,department_id,license_number,email,phone,hire_date,consultation_fee) VALUES
 ('Aigul','Asanova',1,1,'KG-1001','a.asanova@clinic.kg','+996700100001','2019-03-01',800),
 ('Bakyt','Toktogulov',2,2,'KG-1002','b.toktogulov@clinic.kg','+996700100002','2016-09-15',1500),
 ('Nurzat','Isaeva',3,3,'KG-1003','n.isaeva@clinic.kg','+996700100003','2020-01-20',900),
 ('Erlan','Mamytov',4,4,'KG-1004','e.mamytov@clinic.kg','+996700100004','2018-06-10',1600),
 ('Cholpon','Kasymova',5,1,'KG-1005','c.kasymova@clinic.kg','+996700100005','2021-11-05',1000),
 ('Tilek','Abdyrakhmanov',6,1,'KG-1006','t.abdyrakhmanov@clinic.kg','+996700100006','2017-04-12',1200),
 ('Gulnara','Sydykova',1,1,'KG-1007','g.sydykova@clinic.kg','+996700100007','2022-02-14',750),
 ('Marat','Zhunusov',2,2,'KG-1008','m.zhunusov@clinic.kg','+996700100008','2015-08-30',1700);


INSERT INTO doctor_schedules(doctor_id, weekday, start_time, end_time)
SELECT d.doctor_id, w, '09:00', '18:00' FROM doctors d, generate_series(1,5) w;

INSERT INTO patients(first_name,last_name,birth_date,gender,phone,email,address) VALUES
 ('Aizada','Bekova','1995-04-12','F','+996555000001','aizada@mail.kg','Bishkek, Chui 120'),
 ('Beksultan','Omurzakov','1988-11-02','M','+996555000002','beksultan@mail.kg','Bishkek, Manas 45'),
 ('Dinara','Satybaldieva','2015-07-21','F','+996555000003',NULL,'Bishkek, Toktogul 77'),
 ('Emil','Kenzhebaev','1979-01-30','M','+996555000004','emil@mail.kg','Bishkek, Ibraimov 10'),
 ('Fatima','Rakhmanova','2001-09-09','F','+996555000005','fatima@mail.kg','Bishkek, Kievskaya 3'),
 ('Kanat','Zhaparov','1965-12-25','M','+996555000006','kanat@mail.kg','Bishkek, Jibek Jolu 200'),
 ('Liana','Orozova','2018-03-14','F','+996555000007',NULL,'Bishkek, Sovetskaya 15'),
 ('Mirlan','Tursunov','1992-06-18','M','+996555000008','mirlan@mail.kg','Bishkek, Abdrakhmanov 88'),
 ('Nargiza','Alieva','1983-02-27','F','+996555000009','nargiza@mail.kg','Bishkek, Gorky 5'),
 ('Orozbek','Saparbaev','1957-08-08','M','+996555000010','orozbek@mail.kg','Bishkek, Mira 60'),
 ('Perizat','Kadyrova','2010-10-10','F','+996555000011',NULL,'Bishkek, Frunze 31'),
 ('Ruslan','Dzhumabaev','1999-05-05','M','+996555000012','ruslan@mail.kg','Bishkek, Lev Tolstoy 9'),
 ('Saltanat','Usupova','1975-03-03','F','+996555000013','saltanat@mail.kg','Bishkek, Chui 300'),
 ('Timur','Nurlanov','2005-12-12','M','+996555000014','timur@mail.kg','Bishkek, Ahunbaev 12'),
 ('Ulan','Baiterekov','1990-07-07','M','+996555000015','ulan@mail.kg','Bishkek, Moskovskaya 41'),
 ('Venera','Aitmatova','1986-09-19','F','+996555000016','venera@mail.kg','Bishkek, Panfilov 22'),
 ('Zhanar','Sultanova','1998-01-15','F','+996555000017','zhanar@mail.kg','Bishkek, Isanova 2'),
 ('Adilet','Karimov','1971-04-04','M','+996555000018','adilet@mail.kg','Bishkek, Razzakov 19'),
 ('Burul','Esenalieva','2003-11-23','F','+996555000019','burul@mail.kg','Bishkek, Shopokov 7'),
 ('Chyngyz','Mukanov','1994-08-14','M','+996555000020','chyngyz@mail.kg','Bishkek, Kurmanjan Datka 1');

INSERT INTO medications(name, form, unit_price) VALUES
 ('Paracetamol 500mg','tablet',30),('Ibuprofen 400mg','tablet',55),('Amoxicillin 500mg','capsule',120),
 ('Aspirin Cardio 100mg','tablet',90),('Loratadine 10mg','tablet',70),('Omeprazole 20mg','capsule',85),
 ('Nurofen Syrup','syrup',210),('Vitamin D3','drops',160);

INSERT INTO appointments(patient_id, doctor_id, room_id, start_time, end_time, status, reason)
SELECT ((n*7) % 20) + 1,
       (n % 8) + 1,
       ((n % 8) % 6) + 1,
       ts, ts + interval '30 minutes',
       CASE WHEN n % 10 = 0 THEN 'cancelled'::appointment_status
            WHEN n % 10 = 1 THEN 'no_show'::appointment_status
            ELSE 'completed'::appointment_status END,
       (ARRAY['Routine checkup','Headache','Chest pain','Skin rash','Back pain','Cough and fever','Follow-up visit'])[(n % 7) + 1]
FROM (SELECT n, timestamp '2026-12-07 09:00'
              + ((n / 8) / 5) * interval '1 day'
              + ((n / 8) % 5) * interval '30 minutes' AS ts
      FROM generate_series(0, 79) n) x;

INSERT INTO appointments(patient_id, doctor_id, room_id, start_time, end_time, status, reason)
SELECT ((n*3) % 20) + 1, (n % 8) + 1, ((n % 8) % 6) + 1,
       ts, ts + interval '30 minutes', 'scheduled', 'Scheduled consultation'
FROM (SELECT n, timestamp '2026-12-28 10:00'
              + ((n / 8) / 3) * interval '1 day'
              + ((n / 8) % 3) * interval '30 minutes' AS ts
      FROM generate_series(0, 39) n) x;

INSERT INTO medical_records(appointment_id, diagnosis, notes)
SELECT appointment_id,
       (ARRAY['Acute bronchitis','Hypertension stage 1','Migraine','Contact dermatitis','Lumbar strain','Seasonal allergy','Healthy - no findings'])[(appointment_id % 7) + 1],
       'Visit completed, patient advised accordingly'
FROM appointments WHERE status = 'completed';

INSERT INTO prescriptions(record_id, medication_id, dosage, duration_days)
SELECT record_id, (record_id % 8) + 1, '1 unit 2x daily', 7 FROM medical_records;
INSERT INTO prescriptions(record_id, medication_id, dosage, duration_days)
SELECT record_id, ((record_id + 3) % 8) + 1, '1 unit daily', 14 FROM medical_records WHERE record_id % 3 = 0;

INSERT INTO invoices(appointment_id, amount, issued_at)
SELECT a.appointment_id, d.consultation_fee, a.end_time
FROM appointments a JOIN doctors d USING (doctor_id)
WHERE a.status = 'completed';

INSERT INTO payments(invoice_id, amount, method, paid_at)
SELECT invoice_id,
       CASE WHEN invoice_id % 7 = 0 THEN amount / 2 ELSE amount END,
       (ARRAY['cash','card','insurance','transfer'])[(invoice_id % 4) + 1]::payment_method,
       issued_at + interval '1 hour'
FROM invoices WHERE invoice_id % 7 <> 1 AND invoice_id % 7 <> 4;
