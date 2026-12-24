# Medical Appointment and Clinic Management System

Final project, Databases course.

## Description
Database for a clinic: patients, doctors, schedules, appointments, medical records,
prescriptions, invoices and payments. Overlapping appointments for the same doctor are
rejected by the database itself (exclusion constraint), so double booking is impossible even with concurrent users.

## ER diagram
```mermaid
erDiagram
    SPECIALTIES ||--o{ DOCTORS : has
    DEPARTMENTS ||--o{ DOCTORS : employs
    DEPARTMENTS ||--o{ ROOMS : contains
    DOCTORS ||--o{ DOCTOR_SCHEDULES : works
    PATIENTS ||--o{ APPOINTMENTS : books
    DOCTORS ||--o{ APPOINTMENTS : conducts
    ROOMS ||--o{ APPOINTMENTS : hosts
    APPOINTMENTS ||--o| MEDICAL_RECORDS : produces
    APPOINTMENTS ||--o| INVOICES : billed_by
    APPOINTMENTS ||--o{ APPOINTMENT_STATUS_LOG : logs
    MEDICAL_RECORDS ||--o{ PRESCRIPTIONS : includes
    MEDICATIONS ||--o{ PRESCRIPTIONS : used_in
    INVOICES ||--o{ PAYMENTS : paid_by
```


## Normalization (3NF)
- **1NF:** all columns atomic; no repeating groups (a patient's many visits live in `appointments`).
- **2NF:** no partial dependencies: `prescriptions` has composite key (record_id, medication_id), and
  `dosage`/`duration_days` depend on the whole key, while medication name/price live in `medications`.
- **3NF:** no transitive dependencies: specialty and department names are in their own tables, doctor
  fee depends only on `doctor_id`, invoice data is separated from appointments.

## Structure
```
sql/01_schema.sql              tables, PK/FK, CHECK, UNIQUE, EXCLUDE
sql/02_functions_triggers.sql  triggers, book_appointment(), view
sql/03_seed_data.sql           sample data (8 doctors, 20 patients, 120 appointments)
sql/04_queries.sql             basic + advanced queries (joins, CTE, window functions)
sql/05_transactions.sql        COMMIT / ROLLBACK / SAVEPOINT / isolation demo
sql/06_indexes.sql             EXPLAIN ANALYZE before/after indexes
scripts/backup.sh, restore.sh, run_all.sh
docs/backup_restore_strategy.md
```

## Lab topics covered
Tables/types/constraints (6), PK (7), FK (8), design (9), views (10), CRUD (11), SELECT (12),
aggregates (13), JOINs (14), advanced queries (15), transactions/ACID (16), import/export/backup (17).
