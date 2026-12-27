#!/usr/bin/env bash
# Runs A2 (SSH and app login) against the cloud app server, rate-limited, 5 times each.
# Appends rows to results/before.csv and prints progress. Meant to run in the background.
set -u
cd "$(dirname "$0")/.."
target=10.20.2.10 delay=12
record() { echo "cloud,$1,$2,$3,$4,$5,$6,$7,$8" >> results/before.csv; }
det() {
  local d a
  d=$(bash attacks/detect.sh "$1" "$2" 2>/dev/null)
  a=$(sed -n 's/^alerts:[[:space:]]*\([0-9]*\).*/\1/p' <<<"$d")
  C=$(sed -n 's/^collected:[[:space:]]*\([0-9]*\).*/\1/p' <<<"$d")
  SECS=$(sed -n 's/.*(\([0-9]*\)s after.*/\1/p' <<<"$d")
  DET=$([ "${a:-0}" -gt 0 ] && echo yes || echo no)
}

echo "A2 cloud SSH, rate-limited (~5 tries/min)"
for run in 1 2 3 4 5; do
  start=$(date +%s)
  read -r s n < <(bash local/scripts/lab-ssh.sh 2212 "bash -s $target $delay" < attacks/a2-ssh-slow.sh)
  sleep 8; det 10.10.10.66 "$start"
  record A2-ssh "$run" "$s" "$target" "$n" "$DET" "${SECS:-}" "rate-limited ~5/min"
  echo "  ssh run $run: success=$s attempts=$n detected=$DET ${SECS:+(${SECS}s)}"
done

echo "A2 cloud app login, rate-limited (~5 tries/min)"
for run in 1 2 3 4 5; do
  start=$(date +%s)
  read -r s n < <(bash local/scripts/lab-ssh.sh 2212 "bash -s $target $delay" < attacks/a2-app.sh)
  sleep 8; det 10.10.10.66 "$start"
  note="rate-limited ~5/min"; [ "$DET" = no ] && note="$note; collected=$C, not alerted"
  record A2-app "$run" "$s" "$target" "$n" "$DET" "${SECS:-}" "$note"
  echo "  app run $run: success=$s attempts=$n detected=$DET collected=$C"
done
echo "A2 cloud done."
