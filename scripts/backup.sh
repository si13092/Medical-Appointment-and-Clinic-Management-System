#!/usr/bin/env bash
# Logical backup of the clinic database. Usage: ./backup.sh [dbname]
set -euo pipefail
export PGUSER=postgres
export PATH="$PATH:/c/Program Files/PostgreSQL/18/bin"
DB="${1:-Clinic_db}"
DIR="/c/Users/isa88/OneDrive/clinic_backups"
STAMP="$(date +%Y%m%d_%H%M%S)"
mkdir -p "$DIR"

# 1) Custom format (compressed, supports selective + parallel restore)
pg_dump -Fc -d "$DB" -f "$DIR/${DB}_${STAMP}.dump"
# 2) Plain SQL (human readable, good for git / review)
pg_dump -d "$DB" --no-owner -f "$DIR/${DB}_${STAMP}.sql"

# Keep only the last 7 days
find "$DIR" -type f \( -name '*.dump' -o -name '*.sql' \) -mtime +7 -delete
echo "Backup finished: $DIR/${DB}_${STAMP}.dump"
