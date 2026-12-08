# Estate hardening: 89 sites, 57 failing checks, four weeks

A read-only configuration audit and hardening pass over a shared hosting account that carries one small aviation business's live applications, two shops, and a long tail of client and personal sites. Done by one person in the evenings, with backups, rollback paths and independent review for every change.

It started at **167 PASS / 57 FAIL / 28 WARN** and stands at **263 PASS / 3 FAIL / 25 WARN** on 2026-12-08, with the remainder being two DNS records that can only be set in the host's control panel and one scheduled task that has just started failing.

Everything here is real: the checks, the numbers, the mistakes, the corrections. Client domains are named because they are public sites; credentials and a handful of host details are not.

## Why it exists

The account had grown to 89 vhosts without ever being reviewed. Several sites ran obsolete application code on a shared PHP user, so a single writable upload folder was a door into every other site's configuration and database. Nothing watched the estate: no uptime check, no failure alert, no record of what "normal" looked like.

Two findings were the kind that end a small business:

- a homework upload form on a dormant learning platform accepted runnable files, behind a free self sign-up — reach into the whole account, no login needed beyond registering;
- a receipt upload with **no login check at all**, same reach, and any file type.

Neither needed exploitation to prove; both were shown by uploading a probe file and reading the result. Everything was done with plain `GET`/`HEAD` requests and code reading — no scans, no payloads, no writes.

## What is in here

| Path | What it is |
|---|---|
| [`docs/01-the-pass.md`](docs/01-the-pass.md) | What was found, in severity order, and what changed |
| [`docs/02-method.md`](docs/02-method.md) | The read-only discipline, the evidence labels, the side effects the review itself caused, rollback and independent review |
| [`docs/03-detection.md`](docs/03-detection.md) | The daily detector: a 263-check regression harness, baseline diffing, missed-run alarm, and how it was proved with an induced failure |
| [`checks/audit.sh`](checks/audit.sh) | The 127-line check script. Read-only and idempotent, one line per check, diffed run to run |
| [`monitor/run-daily.sh`](monitor/run-daily.sh) | The daily wrapper: liveness against a baseline, state diff, alert file, incomplete-run trap |
| [`findings/SUMMARY.md`](findings/SUMMARY.md) | The full severity table for the 31 findings |
| [`findings/ACCEPTED-WARNS.md`](findings/ACCEPTED-WARNS.md) | Every accepted WARN, with a reason and an end condition, signed by independent reviewers |

## Results

| | Baseline 2026-11-19 | 2026-12-08 |
|---|---|---|
| PASS | 167 | 263 |
| FAIL | 57 | 3 |
| WARN | 28 | 25 |

The 3 FAILs are open by design of the tooling, not oversights: `dmarc:smarttech.gy` and `dmarc:abrautosales.gy` have no DMARC record and can only be added in the host panel, and `wp-cron-run:cellularplus.gy` began failing on the release of 2026-12-08. The 25 WARNs are all listed and justified in [`findings/ACCEPTED-WARNS.md`](findings/ACCEPTED-WARNS.md) — a WARN that is not on that list counts as open.

Other measurable outcomes: 45 single-page sites forced to HTTPS, 657 backup/dump/database files moved out of reach of the web root, 6 upload folders given a no-script rule, 11 sites' open self-registration closed or gated, and the first complete off-host backup (27 databases verified complete, 91 site folders, 20 GB).

## How to read it, and what it is not

The audit's own labels are used throughout: `confirmed` means the code path was read end to end or the response was observed, `likely` means one fact could not be checked read-only, `theoretical` means pattern only. Impact is judged as "what a bad day costs", not CVSS theatre.

It is not a penetration test. Nothing was brute-forced, fuzzed or exploited; the two critical items were proved by uploading a `.php` probe and reading the 403. It is not a compliance certification either. What it is: a careful configuration review with the findings written down so they can be closed, and a detector so they stay closed.

## Licence

Check script and monitor wrapper: MIT. Documents: CC BY 4.0.
