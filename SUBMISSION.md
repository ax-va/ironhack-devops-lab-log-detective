# Submission

Fork URL: https://github.com/ax-va/ironhack-devops-lab-log-detective

## Files to commit

- [ ] `analyze.sh` and `alert.sh`: your two scripts, committed to the repo

## Questions

Answer in your own words. Where a question asks for output, paste it in a code block.

### Q1. Tell the story of the night in 5-8 lines: when did the outage start and end, which endpoint failed, and what was the peak minute? Back every claim with the command that produced it.

**Your answer:**

- The outage started at 03:12 UTC on November 10, 2026.

- The last HTTP 502 error occurred at 03:18 UTC, giving a seven-minute incident window.

- The affected endpoint was `/shorten`.

- A total of 1,112 requests failed with HTTP 502.

- The peak minute was 03:15 UTC, with 187 failed requests.

- The following commands provide evidence for these findings:
    - `awk '$9 == 502 {print substr($4,14,5)}' data/access.log | sort | uniq -c`
    - `awk '$9 == 502 {print $7}' data/access.log | sort | uniq -c`
    - `./analyze.sh data/access.log`

### Q2. Which IP is scraping Clippy and how do you know it is a bot and not a busy customer? Which IP is attacking the admin login and what evidence shows it?

**Your answer:**

- The IP address 198.51.100.77 generated 3,500 requests using the `python-requests/2.31` User-Agent. 
- It requested numerous different `/r/` paths, resulting in 2,062 HTTP 404 responses and 1,438 HTTP 302 responses. 
- This pattern strongly suggests automated enumeration rather than normal customer activity.

- The IP address 203.0.113.9 generated 600 requests to `/admin/login` between 22:00 and 22:09 UTC. 
- All requests returned HTTP 401, averaging 60 failed attempts per minute. 
- This pattern strongly suggests a brute-force login attack.

### Q3. Paste the output of `./verify.sh`. It must end with **ALL CHECKS PASSED**.

**Your answer:**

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

### Q4. **Tear down.** Paste the output of `./verify-teardown.sh`. It must end with **TEARDOWN VERIFIED**.

**Your answer:**

```console
 ./teardown.sh
./verify-teardown.sh
Lab environment removed.
PASS  data/ (the generated log) is gone

TEARDOWN VERIFIED (1/1)
```