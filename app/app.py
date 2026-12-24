import os
from datetime import datetime, date

import psycopg2
import psycopg2.errors
from psycopg2.extras import RealDictCursor
from flask import Flask, render_template, request, redirect, url_for, flash, jsonify

app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY", "dev-only-secret")


def get_conn():
    return psycopg2.connect(
        dbname=os.environ.get("PGDATABASE", "Clinic_db"),
        user=os.environ.get("PGUSER", "postgres"),
        password=os.environ.get("PGPASSWORD", ""),
        host=os.environ.get("PGHOST", "localhost"),
        port=os.environ.get("PGPORT", "5432"),
        options="-c search_path=clinic",
    )


def run(sql, params=None, fetch=True):
    
    conn = get_conn()
    try:
        with conn, conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(sql, params)
            return cur.fetchall() if fetch else None
    finally:
        conn.close()


def db_error_text(e):
    if isinstance(e, psycopg2.errors.ExclusionViolation):
        return "У этого врача уже есть приём в это время."
    msg = e.diag.message_primary if getattr(e, "diag", None) and e.diag.message_primary else str(e)
    if "does not work at" in msg:
        return "Врач в это время не работает."
    return msg


@app.errorhandler(psycopg2.Error)
def handle_db_error(e):
    flash("Ошибка базы данных: " + db_error_text(e), "error")
    return redirect(request.referrer or url_for("index"))



@app.route("/")
def index():
    day = request.args.get("day", "")
    status = request.args.get("status", "")
    sql = "SELECT * FROM v_appointment_details WHERE TRUE"
    params = []
    if day:
        sql += " AND start_time::date = %s"
        params.append(day)
    if status:
        sql += " AND status = %s::appointment_status"
        params.append(status)
    sql += " ORDER BY start_time DESC LIMIT 100"
    return render_template("index.html", rows=run(sql, params), day=day, status=status)


@app.route("/book", methods=["GET", "POST"])
def book():
    if request.method == "POST":
        f = request.form
        start = datetime.strptime(f["date"] + " " + f["time"], "%Y-%m-%d %H:%M")
        room = run("""SELECT r.room_id FROM rooms r JOIN doctors d USING (department_id)
                      WHERE d.doctor_id = %s ORDER BY r.room_id LIMIT 1""", (f["doctor_id"],))[0]["room_id"]
        # Calls the DB function: it checks working hours; the EXCLUDE constraint blocks overlaps
        new_id = run("SELECT book_appointment(%s,%s,%s,%s,30,%s) AS id",
                     (f["patient_id"], f["doctor_id"], room, start, f.get("reason") or None))[0]["id"]
        flash(f"Приём №{new_id} создан.", "ok")
        return redirect(url_for("index"))
    patients = run("SELECT patient_id, first_name || ' ' || last_name AS name FROM patients ORDER BY last_name")
    doctors = run("""SELECT d.doctor_id, d.first_name || ' ' || d.last_name AS name, s.name AS specialty
                     FROM doctors d JOIN specialties s USING (specialty_id) WHERE d.is_active ORDER BY d.last_name""")
    return render_template("book.html", patients=patients, doctors=doctors, today=date.today().isoformat())


@app.route("/api/slots")
def slots():
    rows = run("""
        SELECT to_char(slot, 'HH24:MI') AS t
        FROM doctor_schedules s,
             generate_series(%(d)s::date + s.start_time,
                             %(d)s::date + s.end_time - interval '30 minutes',
                             interval '30 minutes') slot
        WHERE s.doctor_id = %(doc)s
          AND s.weekday = EXTRACT(ISODOW FROM %(d)s::date)
          AND NOT EXISTS (SELECT 1 FROM appointments a
                          WHERE a.doctor_id = s.doctor_id AND a.status <> 'cancelled'
                            AND tsrange(a.start_time, a.end_time) && tsrange(slot, slot + interval '30 minutes'))
        ORDER BY slot""", {"d": request.args.get("date"), "doc": request.args.get("doctor")})
    return jsonify([r["t"] for r in rows])


@app.post("/appointments/<int:aid>/<action>")
def change_status(aid, action):
    new = {"cancel": "cancelled", "complete": "completed", "noshow": "no_show"}.get(action)
    if not new:
        return "Unknown action", 400
    run("UPDATE appointments SET status = %s::appointment_status WHERE appointment_id = %s AND status = 'scheduled'",
        (new, aid), fetch=False)       
    flash(f"Приём №{aid}: статус «{new}».", "ok")
    return redirect(request.referrer or url_for("index"))


@app.route("/appointments/<int:aid>/log")
def log(aid):
    rows = run("SELECT old_status, new_status, changed_at FROM appointment_status_log "
               "WHERE appointment_id = %s ORDER BY log_id", (aid,))
    return render_template("log.html", rows=rows, aid=aid)



@app.route("/patients", methods=["GET", "POST"])
def patients():
    if request.method == "POST":
        f = request.form
        run("""INSERT INTO patients(first_name,last_name,birth_date,gender,phone,email,address)
               VALUES (%s,%s,%s,%s,%s,%s,%s)""",
            (f["first_name"], f["last_name"], f["birth_date"], f["gender"], f["phone"],
             f.get("email") or None, f.get("address") or None), fetch=False)
        flash("Пациент добавлен.", "ok")
        return redirect(url_for("patients"))
    rows = run("""SELECT p.patient_id, p.first_name, p.last_name, p.birth_date, p.phone,
                         COUNT(a.appointment_id) FILTER (WHERE a.status = 'completed') AS visits
                  FROM patients p LEFT JOIN appointments a USING (patient_id)
                  GROUP BY p.patient_id ORDER BY p.last_name""")
    return render_template("patients.html", rows=rows)



@app.route("/invoices")
def invoices():
    rows = run("""SELECT i.invoice_id, p.first_name || ' ' || p.last_name AS patient, i.amount, i.status,
                         COALESCE((SELECT SUM(amount) FROM payments WHERE invoice_id = i.invoice_id), 0) AS paid
                  FROM invoices i JOIN appointments a USING (appointment_id) JOIN patients p USING (patient_id)
                  ORDER BY (i.status = 'paid'), i.invoice_id DESC LIMIT 100""")
    return render_template("invoices.html", rows=rows)


@app.post("/invoices/<int:iid>/pay")
def pay(iid):
   
    run("""INSERT INTO payments(invoice_id, amount, method)
           SELECT i.invoice_id,
                  i.amount - COALESCE((SELECT SUM(amount) FROM payments WHERE invoice_id = i.invoice_id), 0),
                  %s::payment_method
           FROM invoices i WHERE i.invoice_id = %s AND i.status <> 'paid'""",
        (request.form["method"], iid), fetch=False)
    flash(f"Счёт №{iid} оплачен.", "ok")
    return redirect(url_for("invoices"))


if __name__ == "__main__":
    app.run(debug=True)
