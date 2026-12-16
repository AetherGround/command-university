#!/bin/sh
# Restore a backup made by the backup service:  ./restore.sh backups/FILE.dump
# REPLACES everything in the database with the backup's contents.
set -eu
cd "$(dirname "$0")"
file=${1:-}
if [ -z "$file" ] || [ ! -f "$file" ]; then
    echo "usage: ./restore.sh backups/aetherground-YYYYMMDDTHHMMSSZ.dump" >&2
    exit 1
fi
printf 'This replaces ALL current data with %s. Type "restore" to go on: ' "$file"
read -r answer
[ "$answer" = "restore" ] || { echo "Cancelled."; exit 1; }

old=aetherground_before_$(date -u +%Y%m%d%H%M%S)
docker compose stop backend backup
docker compose exec -T db dropdb -U aetherground --if-exists aetherground_restoring
docker compose exec -T db createdb -U aetherground aetherground_restoring
docker compose exec -T db psql -q -U aetherground -d aetherground_restoring \
    -c "CREATE EXTENSION IF NOT EXISTS timescaledb" -c "SELECT timescaledb_pre_restore()" >/dev/null
docker compose exec -T db pg_restore -U aetherground -d aetherground_restoring --no-owner < "$file"
docker compose exec -T db psql -q -U aetherground -d aetherground_restoring -c "SELECT timescaledb_post_restore()" >/dev/null
# Swap only once the restore has fully worked.
docker compose exec -T db psql -q -U aetherground -d postgres \
    -c "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = 'aetherground' AND pid <> pg_backend_pid()" \
    -c "ALTER DATABASE aetherground RENAME TO $old" \
    -c "ALTER DATABASE aetherground_restoring RENAME TO aetherground" >/dev/null
docker compose start backend backup
echo "Restored. The previous data is kept as database $old;"
echo "remove it when you are sure:  docker compose exec db dropdb -U aetherground $old"
