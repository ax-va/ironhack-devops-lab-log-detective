#!/usr/bin/env bash
# alert.sh: says ALERT when too many requests failed.   Usage: ./alert.sh <logfile> <threshold-percent>
# Everything is done except the decision at the end (Part 4 of the lab).
set -euo pipefail

# ---------- Done for you: check the arguments and the file ----------
[ $# -eq 2 ] || { echo "usage: $0 <logfile> <threshold-percent>" >&2; exit 2; }
log="$1"; threshold="$2"
[ -r "$log" ] || { echo "error: cannot read $log" >&2; exit 2; }

# ---------- Done for you: count all requests and the 5xx ones, then the percentage ----------
read -r total bad < <(awk '{t++} $9 ~ /^5/ {b++} END {print t+0, b+0}' "$log")
pct=$(awk -v b="$bad" -v t="$total" 'BEGIN { printf "%.2f", (t ? 100 * b / t : 0) }')   # for example 2.34

# ---------- Done for you: is the percentage above the threshold? ----------
# Bash cannot compare decimals like 2.34 > 1, so awk does it. "too_high" is true or false.
if awk -v p="$pct" -v th="$threshold" 'BEGIN { exit !(p > th) }'; then too_high=true; else too_high=false; fi

# ---------- TODO: the decision ----------
# If $too_high is true:  print   ALERT: <pct>% of requests failed with 5xx (<bad> of <total>), threshold <threshold>%
#                        and exit 1
# Otherwise:             print   OK: <pct>% 5xx (<bad> of <total>), threshold <threshold>%
#                        and exit 0
# Shape:   if [ "$too_high" = true ]; then ... ; else ... ; fi

if [ "$too_high" = true ]; then
    echo "ALERT: ${pct}% of requests failed with 5xx ($bad of $total), threshold ${threshold}%"
    exit 1
else
    echo "OK: ${pct}% 5xx ($bad of $total), threshold ${threshold}%"
    exit 0
fi
