# Web interface

Flask + psycopg2. The site is a thin layer: working-hours check, double-booking protection,
audit log and invoice status are done by the database (functions, triggers, constraints).

## Pages
- **Приёмы** `/` list from view `v_appointment_details`, filter by date/status, buttons *Принят / Не пришёл / Отмена* (UPDATE → trigger writes to `appointment_status_log`; click the appointment number to see the log)
- **Записать** `/book` choose patient, doctor, date; free slots are loaded from the DB; button calls `book_appointment()`
- **Пациенты** `/patients` list + add (INSERT with CHECK constraints)
- **Счета** `/invoices` button *Оплатить остаток* inserts a payment → trigger updates invoice status

## Run (Windows, Git Bash)
```bash
cd app
pip install -r requirements.txt
export PGPASSWORD=your_postgres_password     # never write the password in code
export PGDATABASE=Clinic_db                  # your database name (default Clinic_db)
python app.py
```
Open http://localhost:5000
Defaults: user `postgres`, host `localhost`, port `5432`. Override with `PGUSER`, `PGHOST`, `PGPORT`.
