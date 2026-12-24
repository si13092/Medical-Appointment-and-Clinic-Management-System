# Backup and Restore Strategy

| Level | Tool | Frequency | Retention | Purpose |
|---|---|---|---|---|
| Logical backup (custom format) | `pg_dump -Fc` | daily, 02:00 | 7 days | fast full restore, selective table restore |
| Logical backup (plain SQL) | `pg_dump` | weekly | 4 weeks | readable, can be committed/reviewed |
| Physical backup + WAL archiving | `pg_basebackup` + `archive_command` | weekly base + continuous WAL | 2 weeks | Point-In-Time Recovery (PITR) |

## Daily automation (cron)
```
0 2 * * * /path/to/clinic-db/scripts/backup.sh clinic_db >> /var/log/clinic_backup.log 2>&1
```

## Restore procedures
1. **Full restore into a new DB:** `bash scripts/restore.sh backups/clinic_db_<stamp>.dump clinic_db_restored`
2. **Single table (e.g. someone deleted payments):**
   `pg_restore -d clinic_db -t payments --data-only backups/clinic_db_<stamp>.dump`
3. **From plain SQL:** `psql -d new_db -f backups/clinic_db_<stamp>.sql`
4. **PITR (disaster):** restore latest base backup, set `restore_command` and
   `recovery_target_time = '2026-12-21 14:30:00'` in `postgresql.conf`, create `recovery.signal`, start server.

## Verification
After each restore run row-count checks (`SELECT COUNT(*) FROM clinic.appointments;`) and compare with production.
A backup that was never test-restored is not a backup, so restore is tested weekly on a separate database.

## Security
Backups contain patient data: store them encrypted, restrict file permissions (`chmod 600`), keep one copy off-site.

## Import / Export (Lab 17)
```
\copy clinic.patients TO 'patients.csv' CSV HEADER
\copy clinic.patients(first_name,last_name,birth_date,gender,phone) FROM 'new_patients.csv' CSV HEADER
```
