# 03 — Detection

A finding that is not watched comes back. F14 in the severity table was "nothing watches the estate", and it was answered with a detector rather than a promise.

## The shape

Two independent layers, both installed on the owner's own machine, neither of them on the account:

1. **Liveness.** 88 hostnames, each with an expected status code in `baseline-codes.tsv`. A mismatch is re-tried once after five seconds to ride out a blip, then raised.
2. **State diff.** The 263-check read-only script runs over SSH and its output is reduced to `check-id <tab> PASS|FAIL|WARN`. That is compared with the immediately preceding run. Only the directions that matter alert: PASS→FAIL, WARN→FAIL, PASS→WARN, and a check that stops being reported at all.

Improvements are recorded too, in a "not a problem" block, so an interrupted deploy cannot hide inside the noise — the 45-site HTTPS redirect was visible as it landed.

## Failure modes it also watches

- **Itself.** A `trap` writes an `INCOMPLETE` alert if a run stops before the end, with the line number. An audit that dies silently looks identical to an audit that passed.
- **Not running at all.** A run more than 36 hours after the last log line raises `MISSED`. This has already fired twice on real causes (the machine asleep), which is how the owner learned the one true limit: if this Mac stops running it altogether, nothing here can tell you — so the log is glanced at weekly by hand.
- **Standing failures.** Any FAIL is re-raised every Monday while it persists, plus on change. Two DMARC records have been re-raised weekly since 2026-11-20, which is why they are still at the top of the list instead of drifting out of memory.

## Proof it works

It was not declared working. A deny rule was applied to one live page (`ghostwhite-dove`) and the next run produced:

```
Estate check 2026-11-20T015634 — 2 item(s) need a look

SITE  ghostwhite-dove-829156.hostingersite.com answers 403 (baseline 200)
CHECK live:ghostwhite-dove-829156.hostingersite.com: PASS -> WARN
```

Both layers fired on the same event, and the alert named the file to open. The page was then restored.

The `MISSED` path also proved itself with real traffic on 2026-12-06 after a 47-hour gap, and the `INCOMPLETE` trap with a deliberately interrupted run.

## Alert hygiene

Every alert is a file in `alerts/`, named by timestamp, listing each item with the check id and the changed value, and pointing at the raw output. It is designed to be read once and deleted, not to become a dashboard nobody opens.

WARNs are not allowed to accumulate as noise: each one must be in [`findings/ACCEPTED-WARNS.md`](../findings/ACCEPTED-WARNS.md) with a reason and the condition that ends it, signed by an independent reviewer, or it counts as open. The register currently covers all 25, and the reviewers checked the coverage against the script's actual output rather than against a summary of it.

## Cost of the detector

One `GET` per site with a cache-buster, one every half second; a read-only script on the server at nice 19; roughly 90 seconds total, once a day at 06:30 local, and only while the owner is logged in. No agent, no vendor, no data leaving the account beyond its own vhosts.
