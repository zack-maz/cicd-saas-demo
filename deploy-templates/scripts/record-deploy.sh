#!/usr/bin/env bash
# Stage 5: one line per deploy. Level 1 evidence; answers most audit questions.
#
#   record-deploy.sh <log.csv> <client> <env> <chart> <digest> <approver> <result> [run-url]
set -euo pipefail
log=$1; shift
[ -f "$log" ] || echo "time,client,env,chart,digest,approver,result,run" > "$log"
ts=$(date -u +%Y-%m-%dT%H:%MZ)
printf '%s,%s,%s,%s,%s,%s,%s,%s\n' "$ts" "$1" "$2" "$3" "$4" "$5" "$6" "${7:-}" >> "$log"
tail -1 "$log"
