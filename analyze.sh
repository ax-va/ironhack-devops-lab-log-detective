#!/usr/bin/env bash
# analyze.sh: summarises an access log.   Usage: ./analyze.sh <logfile>
# The checks, TOTAL, STATUS and TOP_IPS are done for you as examples.
# Your job: the two TODO sections at the end (Part 3 of the lab).
#
# Reminder, the awk fields of one log line:  $1 = client IP   $4 = time   $7 = path   $9 = status
set -euo pipefail

# ---------- Done for you: check the argument and the file ----------
usage() { echo "usage: $0 <logfile>" >&2; exit 2; }
[ $# -eq 1 ] || usage
log="$1"
[ -r "$log" ] || { echo "error: cannot read $log" >&2; exit 2; }

# ---------- Example 1: TOTAL, the number of lines ----------
echo "TOTAL $(wc -l < "$log" | tr -d ' ')"

# ---------- Example 2: STATUS, how many 2xx, 3xx, 4xx, 5xx ----------
# awk counts the first digit of the status ($9) in n["2xx"], n["3xx"]... then prints the four lines,
# with 0 for a class that never appears ("+0").
awk '{ n[substr($9,1,1) "xx"]++ }
     END { split("2xx 3xx 4xx 5xx", k, " "); for (i = 1; i <= 4; i++) printf "STATUS %s %d\n", k[i], n[k[i]] + 0 }' "$log"

# ---------- Example 3: TOP_IPS, the 5 clients with the most requests ----------
# print the IP | sort | count each | most first (and A-Z on a tie) | keep 5 | print "count value"
echo "TOP_IPS"
awk '{print $1}' "$log" | sort | uniq -c | sort -k1,1nr -k2,2 | head -5 | awk '{print $1, $2}'

# ---------- TODO 1: TOP_5XX_PATHS, the 5 paths with the most 5xx errors ----------
# Copy the TOP_IPS pipeline above and change ONE thing: instead of  awk '{print $1}'
# use an awk that keeps only the 5xx lines and prints the path:   awk '$9 ~ /^5/ {print $7}'
echo "TOP_5XX_PATHS"
awk '$9 ~ /^5/ {print $7}' "$log" | sort | uniq -c | sort -k1,1nr -k2,2 | head -5 | awk '{print $1, $2}'

# ---------- TODO 2: PEAK_5XX_MINUTE, the minute with the most 5xx, and its count ----------
# The same idea again, with three differences:
#   - print the minute of each 5xx line:   awk '$9 ~ /^5/ {print substr($4,14,5)}'    (prints HH:MM)
#   - keep only the top line:               head -1   (instead of head -5)
#   - print it as:                          awk '{print "PEAK_5XX_MINUTE", $2, $1}'
# When the log has no 5xx at all, the pipeline prints nothing. The last line below handles that:
# it prints your pipeline's line, or "PEAK_5XX_MINUTE none 0" when there is none.
# Put your pipeline in place of  true  (keep the  | { ... }  part).

# true | { read -r line || true; echo "${line:-PEAK_5XX_MINUTE none 0}"; }

awk '$9 ~ /^5/ {print substr($4,14,5)}' "$log" |
    sort |
    uniq -c |
    sort -k1,1nr -k2,2 |
    head -1 |
    awk '{print "PEAK_5XX_MINUTE", $2, $1}' |
    { read -r line || true; echo "${line:-PEAK_5XX_MINUTE none 0}"; }