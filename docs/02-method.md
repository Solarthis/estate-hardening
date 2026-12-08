# 02 — Method

The rules existed before the first request, because the account is live and belongs to other people.

## Read-only, and stated as such

Every request was `GET` or `HEAD`, to the account's own vhosts, one every 0.5 s. `HEAD` only on paths where a `HEAD` does not start work. No `POST` was sent to a state-changing URL, nobody signed in anywhere, and the secrets vault was not opened until the report was being written. Where a fact could only be got by triggering something, it is labelled `likely` rather than `confirmed`.

The check script carries the same rule in its header, so it stays true when it is run by someone who has not read this document.

## Labels

- `confirmed` — the code path was read end to end, or the response was observed.
- `likely` — strong evidence, one fact not checkable read-only.
- `theoretical` — pattern only.

A finding without a label is a rumour. This kept the severity table honest: most of what looked alarming from the outside landed as `likely` until a code path was actually read.

## Side effects the review itself caused

All three are recorded in the findings document, not buried:

1. A single `HEAD /wp-cron.php` on one shop ran an 11-day backlog of overdue scheduled jobs, including its backup plugin, which pruned the 2026-11-08 set under its own keep-2 rule. The shop was verified healthy afterwards.
2. A `HEAD` reached `fix_clients.php`, a table-reset script. It was refused by the site's own rule and did not run.
3. A read-only SQLite schema listing left empty `-wal`/`-shm` companions beside 47 write-ahead-logging databases. They contain no data and were left in place, because removing them under an open database is the riskier choice.

## Rollback first

Every change has, before it is applied:

- a backup of the file being replaced, in `rollback/`, named for the finding;
- the exact apply, verify and rollback commands, in `PROGRESS.log`, in order;
- a stated risk, and a stated way to confirm success that does not depend on the same action.

A change with no rollback line does not get applied. This is what keeps a one-person estate workable: at any point the answer to "put it back" is one command, not a restore.

## Independent review

Changes were reviewed by a second agent that did not write them, working from the diff, the commands and the stated intent, with the lead's written answers to its objections. Review records are numbered `R01`…`R13` and are cited by the accepted-warns register. Review is where the unapplied SSH-key change, the WooCommerce rollback error, and the withdrawn F11 came from. A change is not closed until its review is accepted.

Where the lead disagreed with a reviewer, the disagreement and the reason are in the record rather than averaged away.

## Uncertainty ledger

Facts that are not known and could change a finding's severity are kept in a numbered ledger (`U01`…) and referenced from the findings that depend on them — for example, whether a public wall display is intended to be public (`U16`), or whether the owner of a takedown site intends it to return (`U13`). A finding whose severity rests on an unknown stays at the lower label until the unknown is answered.

## Scope discipline

The audit stopped at the boundary of the account. Where a fact lived in the host's control panel, it was written down as owner action with the clicks, not guessed at. Two DMARC records remain FAIL for exactly this reason; the check script keeps reporting them so the panel work is not forgotten.
