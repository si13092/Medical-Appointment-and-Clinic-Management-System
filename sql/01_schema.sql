
DROP SCHEMA IF EXISTS clinic CASCADE;
CREATE SCHEMA clinic;
SET search_path TO clinic;

CREATE EXTENSION IF NOT EXISTS btree_gist;

CREATE TYPE appointment_status AS ENUM ('scheduled', 'completed', 'cancelled', 'no_show');
CREATE TYPE payment_method     AS ENUM ('cash', 'card', 'insurance', 'transfer');
CREATE TYPE invoice_status     AS ENUM ('unpaid', 'partial', 'paid');

CREATE TABLE specialties (
    specialty_id  SERIAL PRIMARY KEY,
    name          VARCHAR(80) NOT NULL UNIQUE
);

CREATE TABLE departments (
    department_id SERIAL PRIMARY KEY,
    name          VARCHAR(80)  NOT NULL UNIQUE,
    floor         SMALLINT     NOT NULL CHECK (floor BETWEEN 0 AND 20)
);

CREATE TABLE rooms (
    room_id       SERIAL PRIMARY KEY,
    department_id INT         NOT NULL REFERENCES departments(department_id) ON DELETE RESTRICT,
    room_number   VARCHAR(10) NOT NULL,
    UNIQUE (department_id, room_number)
);

CREATE TABLE medications (
    medication_id SERIAL PRIMARY KEY,
    name          VARCHAR(100) NOT NULL UNIQUE,
    form          VARCHAR(30)  NOT NULL,             
    unit_price    NUMERIC(8,2) NOT NULL CHECK (unit_price >= 0)
);

CREATE TABLE doctors (
    doctor_id        SERIAL PRIMARY KEY,
    first_name       VARCHAR(50)  NOT NULL,
    last_name        VARCHAR(50)  NOT NULL,
    specialty_id     INT          NOT NULL REFERENCES specialties(specialty_id),
    department_id    INT          NOT NULL REFERENCES departments(department_id),
    license_number   VARCHAR(20)  NOT NULL UNIQUE,
    email            VARCHAR(120) NOT NULL UNIQUE CHECK (email LIKE '%_@_%.__%'),
    phone            VARCHAR(20)  NOT NULL,
    hire_date        DATE         NOT NULL DEFAULT CURRENT_DATE,
    consultation_fee NUMERIC(8,2) NOT NULL CHECK (consultation_fee >= 0),
    is_active        BOOLEAN      NOT NULL DEFAULT TRUE
);

CREATE TABLE patients (
    patient_id   SERIAL PRIMARY KEY,
    first_name   VARCHAR(50)  NOT NULL,
    last_name    VARCHAR(50)  NOT NULL,
    birth_date   DATE         NOT NULL CHECK (birth_date <= CURRENT_DATE),
    gender       CHAR(1)      NOT NULL CHECK (gender IN ('M', 'F')),
    phone        VARCHAR(20)  NOT NULL,
    email        VARCHAR(120) UNIQUE,
    address      VARCHAR(200),
    registered_at TIMESTAMP   NOT NULL DEFAULT now()
);

CREATE TABLE doctor_schedules (
    schedule_id SERIAL PRIMARY KEY,
    doctor_id   INT      NOT NULL REFERENCES doctors(doctor_id) ON DELETE CASCADE,
    weekday     SMALLINT NOT NULL CHECK (weekday BETWEEN 1 AND 7),
    start_time  TIME     NOT NULL,
    end_time    TIME     NOT NULL,
    CHECK (end_time > start_time),
    UNIQUE (doctor_id, weekday)
);

CREATE TABLE appointments (
    appointment_id SERIAL PRIMARY KEY,
    patient_id     INT NOT NULL REFERENCES patients(patient_id) ON DELETE RESTRICT,
    doctor_id      INT NOT NULL REFERENCES doctors(doctor_id)   ON DELETE RESTRICT,
    room_id        INT NOT NULL REFERENCES rooms(room_id),
    start_time     TIMESTAMP NOT NULL,
    end_time       TIMESTAMP NOT NULL,
    status         appointment_status NOT NULL DEFAULT 'scheduled',
    reason         VARCHAR(200),
    created_at     TIMESTAMP NOT NULL DEFAULT now(),
    CHECK (end_time > start_time),
    CONSTRAINT no_doctor_overlap EXCLUDE USING gist (
        doctor_id WITH =,
        tsrange(start_time, end_time) WITH &&
    ) WHERE (status <> 'cancelled')
);

CREATE TABLE medical_records (
    record_id      SERIAL PRIMARY KEY,
    appointment_id INT NOT NULL UNIQUE REFERENCES appointments(appointment_id) ON DELETE CASCADE,
    diagnosis      VARCHAR(200) NOT NULL,
    notes          TEXT,
    created_at     TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE prescriptions (
    record_id     INT NOT NULL REFERENCES medical_records(record_id) ON DELETE CASCADE,
    medication_id INT NOT NULL REFERENCES medications(medication_id),
    dosage        VARCHAR(60) NOT NULL,
    duration_days SMALLINT    NOT NULL CHECK (duration_days > 0),
    PRIMARY KEY (record_id, medication_id)
);

CREATE TABLE invoices (
    invoice_id     SERIAL PRIMARY KEY,
    appointment_id INT NOT NULL UNIQUE REFERENCES appointments(appointment_id),
    amount         NUMERIC(10,2) NOT NULL CHECK (amount >= 0),
    status         invoice_status NOT NULL DEFAULT 'unpaid',
    issued_at      TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE payments (
    payment_id SERIAL PRIMARY KEY,
    invoice_id INT NOT NULL REFERENCES invoices(invoice_id) ON DELETE CASCADE,
    amount     NUMERIC(10,2) NOT NULL CHECK (amount > 0),
    method     payment_method NOT NULL,
    paid_at    TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE appointment_status_log (
    log_id         SERIAL PRIMARY KEY,
    appointment_id INT NOT NULL REFERENCES appointments(appointment_id) ON DELETE CASCADE,
    old_status     appointment_status,
    new_status     appointment_status NOT NULL,
    changed_at     TIMESTAMP NOT NULL DEFAULT now()
);
