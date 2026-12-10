### Part 0 

```console
$ ./setup.sh
Wrote data/access.log: 47620 lines, 5.6M
First lines:
192.0.2.42 - - [10/Nov/2026:00:00:03 +0000] "GET /healthz HTTP/1.1" 200 60 "-" "kube-probe/1.30" 0.005
192.0.2.40 - - [10/Nov/2026:00:00:08 +0000] "GET /stats HTTP/1.1" 200 873 "-" "Mozilla/5.0 (X11; Linux x86_64) Firefox/126.0" 0.068
10.20.9.104 - - [10/Nov/2026:00:00:22 +0000] "GET /r/s9t0u117 HTTP/1.1" 302 152 "-" "Mozilla/5.0 (Macintosh) Safari/605.1" 0.071

Format: ip - - [time] "METHOD path HTTP/1.1" status bytes "-" "user-agent" request_seconds
```

### Part 1: Recon - Learn the format

Word Count with `-l` -> Line Count by `\n`

```console
$ wc -l data/access.log
47620 data/access.log
```

```console
$ head -1 data/access.log
192.0.2.42 - - [10/Nov/2026:00:00:03 +0000] "GET /healthz HTTP/1.1" 200 60 "-" "kube-probe/1.30" 0.005
```

```console
$ tail -1 data/access.log
192.0.2.40 - - [10/Nov/2026:23:59:44 +0000] "GET /healthz HTTP/1.1" 200 60 "-" "kube-probe/1.30" 0.008
```
Define `awk` columns

- `$1` - Client IP
- `$4` - Timestamp
- `$6` - HTTP Method
- `$7` - Request Path
- `$9` - Status Code
- `$NF` - Request Duration (sec)

```console
$ head -3 data/access.log | awk '{print $1, $4, $6, $7, $9, $NF}'
192.0.2.42 [10/Nov/2026:00:00:03 "GET /healthz 200 0.005
192.0.2.40 [10/Nov/2026:00:00:08 "GET /stats 200 0.068
10.20.9.104 [10/Nov/2026:00:00:22 "GET /r/s9t0u117 302 0.071
```

#### Status Code Distribution

```console
$ awk '{print $9}' data/access.log | head
200
200
302
200
200
302
200
302
200
200
```

```console
$ awk '{print $9}' data/access.log | sort | head
200
200
200
200
200
200
200
200
200
200
```

```console
$ awk '{print $9}' data/access.log | sort | uniq -c
   9692 200
   8615 201
  23022 302
    834 400
    600 401
   3745 404
   1112 502
```

```console
$ awk '{print $9}' data/access.log | sort | uniq -c | sort -rn
  23022 302
   9692 200
   8615 201
   3745 404
   1112 502
    834 400
    600 401
```

- `uniq -c` counts occurrences of consecutive identical lines.

- Alternatively, we can use an associative array in `awk` (like a dictionary in Python), 
accessing its elements with square brackets `[]`.

```console
$ awk '{count[$9]++} END {for (status in count) print count[status], status}' data/access.log | sort -rn
23022 302
9692 200
8615 201
3745 404
1112 502
834 400
600 401
```

#### Calculate the 5xx error rate

```console
$ awk '$9 ~ /^5/ {n++} END {printf "%.2f%%\n", n/NR*100}' data/access.log
2.34%
```

- `~` - matches a regular expression (regex match operator).
- `/` - opening regex delimiter.
- `^` - matches the beginning of a string.
- `/` - closing regex delimiter.

### Part 2: Investigate - The four stories

#### The Outage

```console
$ awk '$9 ~ /^5/ {print $7}' data/access.log | sort | uniq -c | sort -rn
   1112 /shorten
```

- All 1,112 server errors (HTTP 502) affected the `/shorten` endpoint.

```console
$ awk '$9 ~ /^5/ {print substr($4,14,5)}' data/access.log | sort | uniq -c
    163 03:12
    148 03:13
    166 03:14
    187 03:15
    139 03:16
    148 03:17
    161 03:18
```
- The outage occurred between 03:12 and 03:19 UTC.
- The worst minute was 03:15, with 187 failed requests.

#### The Scraper

```console
$ awk '{print $1}' data/access.log | sort | uniq -c | sort -rn | head -5
   3500 198.51.100.77
    600 203.0.113.9
    259 10.20.1.98
    253 10.20.5.26
    249 192.0.2.78
```

User Agent

```console
$ awk -F'"' '$1 ~ /^198[.]51[.]100[.]77 / {print $6}' data/access.log | sort | uniq -c
   3500 python-requests/2.31
```

Top 10 Request Paths

```console
$ awk '$1 == "198.51.100.77" {print $7}' data/access.log | sort | uniq -c | sort -rn | head -10
      4 /r/p6q7r8849
      4 /r/p6q7r8797
      4 /r/p6q7r86
      4 /r/j0k1l278
      4 /r/j0k1l210
      4 /r/g7h8i9429
      4 /r/g7h8i9402
      4 /r/g7h8i9187
      4 /r/d4e5f6898
      4 /r/d4e5f6873
```

HTTP Status Code

```console
$ awk '$1 == "198.51.100.77" {print $9}' data/access.log | sort | uniq -c | sort -rn
   2062 404
   1438 302
```

- The IP 198.51.100.77 made 3,500 requests using `python-requests/2.31`. 
- Of these, 2,062 returned HTTP 404 and 1,438 returned HTTP 302. 
- The high request volume, diverse short-link paths and high failure rate 
suggest automated link enumeration rather than normal user activity.

#### The Password Guesser

Status Code `401 Unauthorized`

```console
$ awk '$9 == 401 {print $1, $7}' data/access.log | sort | uniq -c | sort -rn
    600 203.0.113.9 /admin/login
```
```console
$ awk '$9 == 401 {print substr($4,14,5)}' data/access.log | sort | uniq -c
     63 22:00
     54 22:01
     39 22:02
     61 22:03
     61 22:04
     74 22:05
     52 22:06
     64 22:07
     62 22:08
     70 22:09
```

- The IP 203.0.113.9 generated 600 HTTP 401 responses on /admin/login between 22:00 and 22:09 UTC, 
averaging 60 failed requests per minute. 
- This pattern suggests a brute-force password attack.

#### The Slow Hour

Endpoint handling longer than 3 seconds

```console
$ awk '$NF > 3 {print $7}' data/access.log | sort | uniq -c | sort -rn
   1112 /shorten
    120 /stats
```

```console
$ awk '$NF > 3 {print substr($4,14,5)}' data/access.log | sort | uniq -c
    163 03:12
    148 03:13
    166 03:14
    187 03:15
    139 03:16
    148 03:17
    161 03:18
     13 14:00
     16 14:01
      8 14:02
     10 14:03
      9 14:04
     14 14:05
     14 14:06
      5 14:07
     14 14:08
     17 14:09
```

```console
$ awk '$NF > 3 {print $7, substr($4,14,5)}' data/access.log | sort | uniq -c
    163 /shorten 03:12
    148 /shorten 03:13
    166 /shorten 03:14
    187 /shorten 03:15
    139 /shorten 03:16
    148 /shorten 03:17
    161 /shorten 03:18
     13 /stats 14:00
     16 /stats 14:01
      8 /stats 14:02
     10 /stats 14:03
      9 /stats 14:04
     14 /stats 14:05
     14 /stats 14:06
      5 /stats 14:07
     14 /stats 14:08
     17 /stats 14:09
```

```console
$ awk '$NF > 3 && $7 == "/stats" {print $9}' data/access.log | sort | uniq -c
    120 200
```

- Between 14:00 and 14:09 UTC, 120 requests to `/stats` took more than three seconds. 
- All returned HTTP 200, indicating performance degradation rather than an outage.

### Part 2: Break it - DDoS Hypothesis

Number of unique IPs requested `/shorten` between 3:12 and 3:19

```console
$ awk '$7 == "/shorten" && substr($4,14,5) >= "03:12" && substr($4,14,5) < "03:19" {print $1}' data/access.log | sort -u | wc -l
198
```

Baseline between 2:00 and 2:59

```console
$ awk '$7 == "/shorten" && substr($4,14,2) == "02" {print $1}' data/access.log | sort -u | wc -l
53
```

Number of requests to `/shorten`

```console
$ awk '$7 == "/shorten" && substr($4,14,5) >= "03:12" && substr($4,14,5) < "03:19"' data/access.log | wc -l
1119
```

Baseline

```console
$ awk '$7 == "/shorten" && substr($4,14,2) == "02"' data/access.log | wc -l
66
```

- During the outage, 198 unique IPs generated 1,119 requests to `/shorten` in seven minutes, 
compared to 53 IPs and 66 requests during the baseline hour. 
- The request rate increased approximately 145-fold. 
- This supports the DDoS hypothesis, but the access log alone cannot confirm the root cause.

### Part 3: Build `analyze.sh`

#### TODO 1

Add

```bash
awk '$9 ~ /^5/ {print $7}' "$log" | sort | uniq -c | sort -k1,1nr -k2,2 | head -5 | awk '{print $1, $2}'
```

Check

```console
$ ./analyze.sh data/access.log
TOTAL 47620
STATUS 2xx 18307
STATUS 3xx 23022
STATUS 4xx 5179
STATUS 5xx 1112
TOP_IPS
3500 198.51.100.77
600 203.0.113.9
259 10.20.1.98
253 10.20.5.26
249 10.20.5.248
TOP_5XX_PATHS
1112 /shorten
PEAK_5XX_MINUTE none 0
```

#### TODO 2

Replace

```bash
true | { read -r line || true; echo "${line:-PEAK_5XX_MINUTE none 0}"; }
```

with

```bash
awk '$9 ~ /^5/ {print substr($4,14,5)}' "$log" |
    sort |
    uniq -c |
    sort -k1,1nr -k2,2 |
    head -1 |
    awk '{print "PEAK_5XX_MINUTE", $2, $1}' |
    { read -r line || true; echo "${line:-PEAK_5XX_MINUTE none 0}"; }
```

Check

```comsole
$ ./analyze.sh data/access.log
TOTAL 47620
STATUS 2xx 18307
STATUS 3xx 23022
STATUS 4xx 5179
STATUS 5xx 1112
TOP_IPS
3500 198.51.100.77
600 203.0.113.9
259 10.20.1.98
253 10.20.5.26
249 10.20.5.248
TOP_5XX_PATHS
1112 /shorten
PEAK_5XX_MINUTE 03:15 187
```

### Part 4: Build `alert.sh`

#### TODO

Add

```bash
if [ "$too_high" = true ]; then
    echo "ALERT: ${pct}% of requests failed with 5xx ($bad of $total), threshold ${threshold}%"
    exit 1
else
    echo "OK: ${pct}% 5xx ($bad of $total), threshold ${threshold}%"
    exit 0
fi
```

Check

```console
$ ./alert.sh data/access.log 1
echo $?
ALERT: 2.34% of requests failed with 5xx (1112 of 47620), threshold 1%
1
```

```console
$ ./alert.sh data/access.log 3
echo $?
OK: 2.34% 5xx (1112 of 47620), threshold 3%
0
```

```console
$ ./alert.sh
echo $?
usage: ./alert.sh <logfile> <threshold-percent>
2
```

### Part 5: Verification

```console
$ ./verify.sh
== analyze.sh ==
PASS  analyze.sh exists and is executable
PASS  analyze.sh uses strict mode
PASS  output matches exactly on the incident log
PASS  output matches exactly on a different log (no hard-coding)
PASS  works on a log with no server errors at all
PASS  a missing file gives exit code 2 and a message
PASS  no argument gives a usage message and exit code 2
== alert.sh ==
PASS  alert.sh exists and is executable
PASS  2.3% errors with threshold 1% -> ALERT, exit 1
PASS  2.3% errors with threshold 5% -> OK, exit 0
PASS  quiet log with threshold 0.5% -> OK
PASS  no arguments: usage and exit code 2

ALL CHECKS PASSED (12/12)
```

### Teardown

```console
 ./teardown.sh
./verify-teardown.sh
Lab environment removed.
PASS  data/ (the generated log) is gone

TEARDOWN VERIFIED (1/1)
```
