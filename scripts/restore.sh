#!/usr/bin/env bash
# Restore a custom-format dump into a NEW database. Usage: ./restore.sh file.dump [target_db]
set -euo pipefail
FILE="${1:?usage: ./restore.sh file.dump [target_db]}"
export PGUSER=postgres
export PATH="$PATH:/c/Program Files/PostgreSQL/18/bin"
TARGET="${2:-Clinic_db_restored}"
dropdb --if-exists "$TARGET"
createdb "$TARGET"
pg_restore -d "$TARGET" --no-owner "$FILE"
psql -d "$TARGET" -c "SELECT COUNT(*) AS appointments FROM clinic.appointments;"
echo "Restored into $TARGET"
