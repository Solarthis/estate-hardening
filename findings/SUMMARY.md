# Findings — severity table

Configuration review of a shared hosting account, 2026-11-19. Read-only. 91 directories, 89 vhosts.

Severity is "what a bad day costs": money, customer trust, downtime. `confirmed` = the code path was read end to end or the response was observed; `likely` = strong evidence, one fact not checkable read-only; `theoretical` = pattern only. Nothing was tested beyond reading code and plain `GET`/`HEAD` requests. All paths are under `~/domains/` unless they start with `~`.

| # | Severity | Finding | Where | Label |
|---|---|---|---|---|
| F01 | Critical | Homework upload accepts runnable files; open sign-up | openlms.matsolutions.gy | confirmed |
| F02 | Critical | Receipt upload accepts runnable files with no login at all | financemmonster.matsolutions.gy | confirmed |
| F03 | Closed (site retired) | Domain registration lapsed; admin password is the default in the code | csp.gy | confirmed |
| F04 | High | One database password protects 19 database users across 21 sites | account-wide | confirmed |
| F05 | High | Old copy still live on the production database, skips 2FA | www.jags.matsolutions.gy | confirmed |
| F06 | High | Old staging copy still live on the production database | www.bustbuy.matsolutions.gy | confirmed |
| F07 | High | Site-editing API has no login and holds a GitHub token | matsolutions.gy/tishanna/studio | confirmed |
| F08 | High | Backups: almost everything kept only on the same account; several months old | account-wide | confirmed |
| F09 | High | Shop scheduled tasks failing on every run (PHP version mismatch) | electronics.viscom.gy | confirmed |
| F10 | High | Any invoice readable without login | financemmonster.matsolutions.gy | confirmed |
| F11 | Withdrawn (not live) | Password-less demo login switched on in production | prime.matsolutions.gy | confirmed (impact likely) |
| F12 | High | Queries built from URL values; weak session handling; one-click admin actions | openlms.matsolutions.gy | confirmed |
| F13 | High | Seeded / trivial passwords still in place | bkint, instrumentspresentation | likely / confirmed |
| F14 | Medium | Nothing watches the estate: no uptime, failure or login alerts | account-wide | confirmed |
| F15 | Medium | Two-step login missing or optional for administrators | both shops, JAGS | confirmed |
| F16 | Medium | "Premium" protection on the shop is not genuine; plugins from a redistributor | electronics.viscom.gy, cellularplus.gy | confirmed |
| F17 | Medium | Mail can be sent in the domains' names (DMARC none/missing, SPF soft) | all 8 live zones | confirmed |
| F18 | Medium | 41 data files sit inside web folders behind a single `.htaccess` rule | 9 sites | confirmed |
| F19 | Medium | 21.8 GB of old copies with customer data kept indefinitely | `~` | confirmed |
| F20 | Medium | Personal data on public pages | birthdays, GDF display, flight display | confirmed (intent to confirm) |
| F21 | Medium | Plain HTTP served without redirect; browser-protection headers missing | 44 hosts / 17–24 hosts | confirmed |
| F22 | Medium | Credentials written into files inside web folders | many sites | confirmed |
| F23 | Medium | WordPress: scheduler triggerable by anyone; update settings have no effect; update pending | both shops | confirmed |
| F24 | Medium | Organiser access granted by unverified email | hackathon.matsolutions.gy | likely |
| F25 | Low | PHP 8.2 leaves security support on 2026-12-31 | 6 sites + command line | confirmed |
| F26 | Low | No CAA records, no DNSSEC | all zones | confirmed |
| F27 | Low | 1.1 GB third-party game asset file publicly downloadable | darkviolet-tarsier-683443 | confirmed |
| F28 | Low | One SSH key opens everything; 5 keys authorised; old key lists left readable | `~/.ssh` | confirmed |
| F29 | Low | Dead vhosts and leftovers | 4 vhosts, several folders | confirmed |
| F30 | Low | Logs and leftover scripts inside web folders | several | confirmed |
| F31 | Low | No version control or deploy automation; server copy is the only current copy for several sites | account-wide | likely |

---

## F01 — openlms: homework upload accepts runnable files (Critical, confirmed)

- **What:** anyone can register as a student; the homework form keeps whatever file extension is sent, and the upload folder has no rule stopping PHP from running.
- **Where:** `openlms.matsolutions.gy/public_html/submit_assignment.php`; `uploads/homework/` (no `.htaccess`).
- **Impact:** every site on the account runs as the same user, so code placed here can read every site's configuration and database — JAGS, Best Buy, both shops. This is the single widest door on the estate. Ranked first because it needs no login beyond a free sign-up and reaches every client.
- **Fix:** staged `.htaccess` rule refusing scripts into `uploads/`. Then in code: allow-list extensions (pdf, doc, docx, jpg, png) and generate the file name server-side.
- **Effort:** 2 minutes for the rule; 30 minutes for the code. **Risk of the fix:** none for the rule — downloads still work.
- **Confirm:** `bash checks/audit.sh | grep 'no-script:openlms'` → PASS.
- **Status:** rule applied and verified (a probe `.php` refused with 403; an existing image still 200). Later the same day: code-level allow-list applied, the three uncalled upload/quiz pages closed, and the whole dormant site put behind a password with only the public certificate check left open. The password gate was then moved to the top of `.htaccess` so the older deny rules also apply to a signed-in maintenance user. **Fixed.**

## F04 — one database password for 19 users and 21 sites (High, confirmed)

- **What:** a single credential family is shared across 19 database users on 21 sites. Any leak — a config file served, a backup downloaded, a dump shared — is a leak of every one of them.
- **Where:** account-wide; secrets masked, values only in the vault.
- **Impact:** the estate behaves as one blast radius. It also makes rotation useless, since rotating means editing 21 config files at once.
- **Fix:** a unique password per database user, set in the host panel, then the matching config file updated one site at a time.
- **Effort:** the largest remaining job, roughly 20 minutes a site with a verify between each. **Risk:** an un-updated config takes that site down until it is corrected.
- **Confirm:** each site returns to its baseline status after its change; the check script's `live:*` and `wp-cron-run:*` checks hold.
- **Status:** owner action, open. This is the top item on the panel worklist.
