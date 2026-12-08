# 01 — The pass

Chronology and substance. Severity is "what a bad day costs": money, customer trust, downtime.

## Starting position

A shared hosting account, 91 directories, 89 vhosts, one PHP user for all of them. No monitoring, no baseline, no inventory of who could sign in where. Backups almost entirely on the same account they were protecting, several of them months old. Eight live DNS zones with no DMARC and soft SPF, so anyone could send mail in the domains' names.

The estate is not a corporate one. It is one person's: a charter airline's live booking, stores and flight-pack applications; two small shops on WooCommerce; a brain-injury clinic's intake; school and personal pages; a handful of client sites. That shape decides the method — there is no change window and no second engineer, so every change needs a way back and a second pair of eyes on the reasoning.

## What was found, in order of cost

Full detail and evidence pointers are in [`findings/SUMMARY.md`](../findings/SUMMARY.md). The order is deliberate: the two at the top are the ones that reach every other site.

**F01 — Critical, confirmed.** A dormant learning platform's homework upload kept whatever extension was sent, and its upload folder had no rule stopping PHP from running. Anyone could register as a student for free. Because every vhost runs as the same user, code placed there reads every other site's configuration and database. Closed at three levels: no-script rule, extension allow-list plus server-generated names, then the three uncalled pages closed and the whole dormant site put behind a maintenance login with only the public certificate check left open. The password gate was afterwards moved to the top of `.htaccess` so the older deny rules also apply to a signed-in maintenance user.

**F02 — Critical, confirmed.** A second upload form, for expense receipts, checked for no session at all: no sign-up, no login, any file type. Same reach as F01. Closed the same day — login required, image/PDF allow-list, server-side naming, and the page plus its includes refused to direct requests.

**F04 — High, confirmed.** One database password served 19 database users across 21 sites. A leak anywhere is a leak everywhere. The fix is per-user passwords in the host panel; it is the largest remaining risk because it needs the panel, one database at a time.

**F05, F06 — High, confirmed.** Two old copies of applications were still live against the production database: the previous JAGS copy, which skips the two-step login, and an old staging copy of the shop. Both read and wrote production. Closed by cut-over guards, then by forwarding every hostname to the live site and refusing the old scheduler and script paths.

**F07 — High, confirmed.** A site-editing API with no login, holding a GitHub token, able to publish. Now behind a login, its folder read-only to the deploy user so a release cannot replace the gate files, with the background ping left open.

**F10 — High, confirmed.** Any invoice readable without login. Closed with the page and its includes.

**F08, F19 — High and Medium.** Backups kept on the account they protect, and 21.8 GB of old copies containing customer data kept indefinitely. Answered with the first complete off-host backup to this machine and deletion of the superseded sets.

**F09, F23 — High, Medium.** Both shops' scheduled tasks were failing on every run from a PHP version mismatch, and WordPress's scheduler could be triggered by any visitor. Repaired, and the scheduler closed to web visitors on both while keeping real cron working.

**F14 — Medium.** Nothing watched the estate. See [`03-detection.md`](03-detection.md).

Then the middle band, in groups: two-step login missing or optional on every admin surface (F15); a "premium" security product on a shop that turned out to be a redistributor's plugins (F16); DMARC absent or in monitor mode across all zones, SPF soft (F17); 41 data files inside web folders behind one rule (F18); credentials written into files inside web folders (F22); public personal data (F20); no HTTPS redirect and no browser-protection headers (F21); organiser access granted on an unverified email (F24).

Bottom band: PHP 8.2 leaving security support on 2026-12-31 (F25); no CAA and no DNSSEC (F26); a 1.1 GB third-party asset file publicly downloadable (F27); one SSH key opening everything with five authorised and old key lists readable (F28); dead vhosts (F29); logs and leftover scripts in web folders (F30); no version control, so for several sites the server copy is the only current copy (F31).

## What changed

Grouped, because 31 findings and 40-odd change records do not belong in a paragraph:

- **Doors:** both critical upload paths closed at rule and code level; login added where missing; the site-editing API gated; debug, dump and table-reset scripts refused; 6 upload folders given a no-script rule.
- **Old copies:** retired by forwarding and refusal, not deletion, so a rollback is a line of config.
- **Sessions and auth:** the quiz app's writes tied to the signed-in player, private 30-day sessions, score and name bounds, same-site check; upper bounds added to four anonymous-write endpoints; admin forced onto HTTPS on both shops.
- **Files:** 657 backup, dump and database files outside web folders set to owner-only; the open SSH key disabled; old key lists and shell history made private.
- **Mail and transport:** HTTPS redirect on 45 single-page sites; PHP error logs no longer servable anywhere on the company site.
- **Resilience:** complete off-host backup, all 27 databases verified complete; daily detector installed and proved.
- **Knowledge:** authentication map of all 89 sites, dependency inventory, uncertainty ledger, accepted-warns register signed by reviewers.

## Corrections along the way

Recorded because a report that only lists wins is a brochure.

- The first attempt to disable the unrecognised SSH key **did not apply** and was logged as done. An independent reviewer caught it; it was redone and verified, and the check script now tests for the key's fingerprint specifically.
- **F11 was withdrawn.** A demo login was reported as live in production; it is not — with `PUBLIC_DEMO=true` the compiled build answers `503 DEMO_DISABLED`. Recorded as withdrawn rather than quietly dropped.
- The WooCommerce update's way back is plugin files only, not a database import, as first written.
- A "polling display device" that appeared in logs turned out to be the audit's own requests.

## Where it stands

263 PASS / 3 FAIL / 25 WARN, with every WARN justified and signed. Still owner-only because they need the host panel: unique database passwords, DKIM and DMARC for two zones, DMARC policy raised on the rest, CAA records, FTP and sub-user review, and retiring one dead vhost. Still open on the engineering side: credentials-in-files (F22), public personal data (F20), PHP 8.3 upgrade, and version control for the sites that have none.
