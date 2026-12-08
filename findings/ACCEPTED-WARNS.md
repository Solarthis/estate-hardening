# Accepted WARNs in `checks/audit.sh`

Register of every WARN the check script reports and why it is accepted. A WARN that is not listed here is not accepted and must be treated as open.
Signed: sentences proposed by independent reviewer R07 (`phase2/reviews/R07.md`) and checked against the script's output by independent reviewer R08 (`phase2/reviews/R08.md`, "all 24 WARNs are covered"); wording corrected where R08 found it inaccurate; the last row added in answer to R08 4-2 and signed by independent reviewer R13 (phase2/reviews/R13.md).

| WARN id | Why it is accepted | Ends when |
|---|---|---|
| `live:deepskyblue-quail-394062.hostingersite.com` (404) | The owner took this personal page down on 2026-11-08; 404 is the intended answer | the vhost is deleted in hPanel |
| `live:lantern.matsolutions.gy` (404) | The app has no page at `/`; 404 at the root is how it has always answered | the owner publishes a root page or removes the vhost |
| `live:merrychistmasaliyah.matsolutions.gy` (404) | The owner's own takedown of 2026-11-08 answers 404 for everything (ledger U13) | the site is reopened or deleted |
| `live:openlms.matsolutions.gy` (401) | Dormant platform deliberately behind the maintenance login (P2-B06/B10) | the owner reopens or removes it |
| `flightschedule-display` | `display.php` is a public wall display by design (F20, ledger U16) | the owner confirms in writing, or gates it |
| `wp-updates:cellularplus.gy`, `wp-updates:electronics.viscom.gy` | One plugin update waiting (WooCommerce); to be applied after a backup in a quiet hour | the update is applied |
| `docroot-data-files` | Data and backup files inside web folders, each refused by its site's deny rules (checked by `env:*`, `dump:*`, `invoices-*`); moving them out is tracked under F18 | the files are moved above `public_html` |
| `docroot-error-logs` | `error_log` files inside web folders, refused by the site rules (`errorlog:*` PASS); kept for diagnosis | logs are rotated out of the docroots |
| `ssh-keys` | Standing reminder to confirm the four authorised keys each quarter; the unrecognised key stays disabled (`ssh-disabled-key` PASS) | never (reminder) |
| `dmarc:` matsolutions.gy, jagsaviation.gy, cellularplus.gy, viscom.gy, bestbuy.gy, kbsengineering.gy | DMARC in monitor mode; needs two weeks of reports before moving to `quarantine`; change is made in hPanel (owner) | the owner raises the policy |
| `spf:` all eight zones | Soft `~all` kept until every sending service is listed; moved to `-all` last | the owner tightens the record |
| `https-redirect:darkviolet-tarsier-683443.hostingersite.com` | Plain HTTP left as is on purpose: the game stores saves per http/https origin, so a forced redirect would hide existing saves from players who use the http address (R08) | the owner decides to migrate or retire the game |

Not accepted, open: `dmarc:smarttech.gy` and `dmarc:abrautosales.gy` report FAIL (no DMARC record at all) — owner action in hPanel.
