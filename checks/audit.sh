#!/bin/bash
# checks/audit.sh — quarterly configuration check. READ-ONLY and idempotent.
# Run on the hosting account:  bash ~/security-audit-2026-11-19/checks/audit.sh > audit-$(date +%F).txt
# Paths below are as run in the original audit folder on the account and on the owner's Mac;
# change $HOME and the monitor path to match wherever you put this.
# Prints one line per check: PASS / FAIL / WARN <id> <detail>. Diff the output between quarters.
# Only GET/HEAD requests to the account's own vhosts, one every 0.5 s. Writes nothing.
D=$HOME/domains
UA='owner-audit/1.0'
p(){ printf '%-4s %-28s %s\n' "$1" "$2" "$3"; }
nc(){ case "$1" in *\?*) printf '%s&_ac=%s' "$1" "$RANDOM$RANDOM";; *) printf '%s?_ac=%s' "$1" "$RANDOM$RANDOM";; esac; }   # cache-buster: the CDN may serve stale copies
code(){ timeout 20 curl -s -o /dev/null -A "$UA" --max-time 15 -w '%{http_code}' "$(nc "$1")" 2>/dev/null; sleep 0.5; }
final(){ timeout 30 curl -s -o /dev/null -L --max-redirs 5 -A "$UA" --max-time 25 -w '%{http_code} %{url_effective}' "$(nc "$1")" 2>/dev/null | sed -E 's/[?&]_ac=[0-9]+//'; sleep 0.5; }
expect(){ # id url allowed-codes-regex description
  c=$(code "$2"); if echo "$c" | grep -qE "^($3)$"; then p PASS "$1" "$4 ($c)"; else p FAIL "$1" "$4 — got $c, want $3"; fi; }

echo "# audit run $(date -u +%FT%TZ)"

# --- 1. every vhost answers -------------------------------------------------
for v in $(ls -1 "$D" | grep -vE '^(private|aerostores_storage|csp\.gy)$'); do
  c=$(code "https://$v/")
  case "$c" in 200|301|302|303) p PASS "live:$v" "$c";; 000) p FAIL "live:$v" "no answer / does not resolve";; *) p WARN "live:$v" "$c";; esac
done

# --- 2. plain HTTP redirects to HTTPS --------------------------------------
for v in $(ls -1 "$D" | grep -vE '^(private|aerostores_storage|csp\.gy)$'); do
  c=$(code "http://$v/")
  case "$v:$c" in *:301|*:308) p PASS "https-redirect:$v" "$c";; *:000) p WARN "https-redirect:$v" "no answer";; darkviolet-tarsier-683443.hostingersite.com:*) p WARN "https-redirect:$v" "http returns $c - left as is on purpose (game saves are stored per http/https origin; owner decision)";; *) p FAIL "https-redirect:$v" "http returns $c";; esac
done

# --- 3. things that must not be downloadable -------------------------------
for v in bestbuy.gy bustbuy.matsolutions.gy openlms.matsolutions.gy; do expect "env:$v" "https://$v/.env" '403|404' ".env not served"; done
expect "dump:bestbuy.gy" "https://bestbuy.gy/database.sql" '403|404' "database.sql not served"
expect "invoices-db" "https://invoices.matsolutions.gy/data/mat.db" '403|404' "invoice database not served"
expect "invoices-key" "https://invoices.matsolutions.gy/data/secret.key" '403|404' "invoice key not served"
for v in cellularplus.gy electronics.viscom.gy jagsaviation.gy; do expect "errorlog:$v" "https://$v/error_log" '403|404' "error_log not served"; done

# --- 4. doors that must be closed ------------------------------------------
r=$(final "https://www.jags.matsolutions.gy/lobby.php"); case "$r" in "200 https://jagsaviation.gy/lobby.php"*) p PASS "oldcopy:www.jags" "display page ends on the live site";; *) p FAIL "oldcopy:www.jags" "www lobby.php ends at: $r";; esac
for h in jags.matsolutions.gy www.jags.matsolutions.gy; do body=$(timeout 30 curl -sL --max-redirs 5 -A "$UA" --max-time 25 -w '\n__code=%{http_code}' "$(nc "https://$h/index.php?page=login")" 2>/dev/null); case "$body" in *__code=200*|*__code=302*|*__code=301*) if printf '%s' "$body" | grep -qi 'type="password"'; then p FAIL "oldcopy:login:$h" "the old copy still shows a sign-in form"; else p PASS "oldcopy:login:$h" "no sign-in form served by the old copy"; fi;; *__code=403*|*__code=404*|*__code=410*) p PASS "oldcopy:login:$h" "old copy closed (${body##*__code=})";; *) p WARN "oldcopy:login:$h" "could not fetch the page (${body##*__code=})";; esac; sleep 0.5; done
for h in jags.matsolutions.gy www.jags.matsolutions.gy; do r=$(final "https://$h/gmsi.php"); case "$r" in "200 https://jagsaviation.gy/gmsi.php"*) p PASS "oldcopy:gmsi:$h" "ends on the live site";; *) p FAIL "oldcopy:gmsi:$h" "ends at: $r";; esac; done
expect "oldcopy:jags-cron" "https://jags.matsolutions.gy/cron/send_compliance_digest.php" '403|404' "old scheduled-task scripts not served"
r=$(final "https://www.bustbuy.matsolutions.gy/admin/"); case "$r" in *" https://bestbuy.gy/"*) p PASS "oldcopy:www.bustbuy" "ends on bestbuy.gy";; *) p FAIL "oldcopy:www.bustbuy" "ends at: $r";; esac
expect "studio-api" "https://matsolutions.gy/tishanna/studio/api.php?a=state" '401|403' "studio API asks for a login"
expect "studio-folder" "https://matsolutions.gy/tishanna/studio/studio.js" '401|403' "studio files ask for a login"
expect "studio-tick" "https://matsolutions.gy/tishanna/studio/api.php?a=tick" '200' "background ping still answers"
expect "studio-public-site" "https://matsolutions.gy/tishanna/" '200' "public pages still served"
expect "matthew-editor" "https://matsolutions.gy/matthew/edit.php" '401|403' "page editor asks for a login (a publish of the Matthew site can remove this - re-add the block if it FAILs)"
expect "matthew-public-site" "https://matsolutions.gy/matthew/" '200' "public page still served"
expect "bkint-docs" "https://bkint.matsolutions.gy/README.md" '403|404' "design documents not served"
expect "bkint-erp-db" "https://bkint.matsolutions.gy/erp/data/erp.sqlite" '403|404' "ERP database not served"
expect "error-log-rule" "https://matsolutions.gy/placard/error_log" '403|404' "PHP error logs not served on the company site"
expect "quizapp-up" "https://quizapp.matsolutions.gy/" '200' "quiz app still served"
SD="$D/matsolutions.gy/public_html/tishanna/studio"
[ "$(stat -c %a "$SD" 2>/dev/null)" = 555 ] && p PASS "studio-folder-readonly" "a release cannot replace the gate files" || p FAIL "studio-folder-readonly" "studio folder is writable ($(stat -c %a "$SD" 2>/dev/null)); a release could remove the gate"
grep -q 'Require valid-user' "$SD/.htaccess" 2>/dev/null && [ -f "$SD/tick.php" ] && p PASS "studio-gate-files" ".htaccess gate and tick.php present" || p FAIL "studio-gate-files" "gate file missing or changed"
if grep -qE "github_token.{0,6}[A-Za-z0-9_]{20,}" "$HOME/domains/tishanna_data/config.php" "$HOME/domains/matsolutions.gy/tishanna_data/config.php" 2>/dev/null; then p WARN "studio-token" "a GitHub token is configured: confirm the repo contains studio/.htaccess, studio/tick.php and the gated api.php before any release"; else p PASS "studio-token" "no GitHub token configured (no automatic releases)"; fi
c=$(code "https://flightschedule.matsolutions.gy/display.php"); case "$c" in 401|403) p PASS "flightschedule-display" "display.php behind the password ($c)";; 200) p WARN "flightschedule-display" "display.php is public (documented as intended; owner confirmation pending)";; *) p WARN "flightschedule-display" "got $c";; esac
for f in openlms.matsolutions.gy/public_html/uploads financemmonster.matsolutions.gy/public_html/uploads jagsaviation.gy/public_html/assets/aircraft jagsaviation.gy/public_html/uploads idkmlue.matsolutions.gy/public_html/uploads merrychistmasaliyah.matsolutions.gy/public_html/uploads; do
  if [ -f "$D/$f/.htaccess" ] && grep -qiE 'Require all denied|php_flag engine off' "$D/$f/.htaccess"; then p PASS "no-script:$f" "rule present"; else p FAIL "no-script:$f" "no rule stopping scripts"; fi
done
for u in financemmonster.matsolutions.gy/register.php financemmonster.matsolutions.gy/add_expense.php financemmonster.matsolutions.gy/view_invoice.php openlms.matsolutions.gy/submit_quiz.php; do expect "closed:$u" "https://$u" '403|404' "page closed"; done
expect "openlms-gate" "https://openlms.matsolutions.gy/login.php" '401' "dormant site asks for the maintenance login"
expect "openlms-certificate" "https://openlms.matsolutions.gy/certificate.php" '200' "public certificate check still open"
for v in cellularplus.gy electronics.viscom.gy; do
  f=$D/$v/public_html/wp-content/uploads/.htaccess
  if [ -f "$f" ] && grep -qiE 'php' "$f"; then p PASS "wp-uploads:$v" "PHP rule present in uploads"; else p WARN "wp-uploads:$v" "no PHP rule in wp-content/uploads"; fi
  n=$(nice -n 19 find "$D/$v/public_html/wp-content/uploads" -xdev -name '*.php' -size +1k 2>/dev/null | head -50 | wc -l)
  [ "$n" = 0 ] && p PASS "wp-uploads-php:$v" "no PHP files in uploads" || p FAIL "wp-uploads-php:$v" "$n PHP files in uploads"
  c=$(timeout 20 curl -s -o /dev/null -I -A "$UA" --max-time 15 -w '%{http_code}' "https://$v/wp-cron.php?_ac=$RANDOM" 2>/dev/null); sleep 0.5   # HEAD only; PHP still runs wp-cron.php for a HEAD, so this is only safe while the 403 block is in place - which is what the check verifies
  case "$c" in 403|404) p PASS "wp-cron-web:$v" "task queue closed to web visitors ($c)";; *) p FAIL "wp-cron-web:$v" "wp-cron.php answers $c to web visitors";; esac
  grep -qE "define\(\s*['\"]FORCE_SSL_ADMIN['\"]\s*,\s*true" "$D/$v/public_html/wp-config.php" 2>/dev/null && p PASS "wp:FORCE_SSL_ADMIN:$v" "set" || p WARN "wp:FORCE_SSL_ADMIN:$v" "not set"
  for k in DISALLOW_FILE_EDIT DISALLOW_FILE_MODS; do
    grep -qE "define\(\s*['\"]$k['\"]\s*,\s*true" "$D/$v/public_html/wp-config.php" 2>/dev/null && p PASS "wp:$k:$v" "set" || { if [ "$k" = DISALLOW_FILE_MODS ] && grep -qE "define\(\s*['\"]DISALLOW_FILE_EDIT['\"]\s*,\s*true" "$D/$v/public_html/wp-config.php" 2>/dev/null; then p PASS "wp:$k:$v" "deliberately not set (plugin updates must stay possible); file editor is off"; else p WARN "wp:$k:$v" "not set"; fi; }
  done
  m=$(stat -c %a "$D/$v/public_html/wp-config.php" 2>/dev/null); case "$m" in 600|640|400|440) p PASS "wp-config-mode:$v" "$m";; *) p WARN "wp-config-mode:$v" "$m (want 600)";; esac
done

# retired site stays closed (csp.gy: registration lapsed, client no longer served)
if [ -d "$D/csp.gy" ]; then for u in / /uploads/1771448703_RU16250_2022.pdf /admin_login.php; do c=$(timeout 20 curl -sk -o /dev/null --max-time 15 --resolve csp.gy:443:77.37.94.21 -w '%{http_code}' "https://csp.gy$u"); sleep 0.5; case "$c" in 403|404) p PASS "retired:csp.gy$u" "closed ($c)";; *) p FAIL "retired:csp.gy$u" "retired site answers $c";; esac; done; else p PASS "retired:csp.gy" "vhost removed"; fi
ns=$(timeout 10 dig +short +time=4 +tries=1 NS csp.gy | head -1); [ -z "$ns" ] && p PASS "retired:csp.gy-dns" "name not registered" || p WARN "retired:csp.gy-dns" "csp.gy is now delegated to $ns - check who registered it"

# --- 5. WordPress health ----------------------------------------------------
for v in cellularplus.gy electronics.viscom.gy; do
  r=$D/$v/public_html
  last=$(grep "site=$v " "$HOME/shop-ops/cron-runs.log" 2>/dev/null | tail -1); ts=${last%% *}; age=999999; [ -n "$ts" ] && age=$(( ( $(date -u +%s) - $(date -u -d "$ts" +%s 2>/dev/null || echo 0) ) / 60 ))
  if [ -z "$last" ]; then p FAIL "wp-cron-run:$v" "no run recorded"; elif [ "$age" -gt 20 ]; then p FAIL "wp-cron-run:$v" "scheduler silent for $age minutes (last: $last)"; else case "$last" in *exit=0) p PASS "wp-cron-run:$v" "last scheduled run ok, $age min ago";; *) p FAIL "wp-cron-run:$v" "last scheduled run failed: $last";; esac; fi
  n=$(timeout 120 nice -n 19 wp plugin list --update=available --format=count --path="$r" --skip-plugins --skip-themes 2>/dev/null)
  [ "${n:-x}" = 0 ] && p PASS "wp-updates:$v" "no plugin updates waiting" || p WARN "wp-updates:$v" "${n:-?} plugin updates waiting"
  n=$(timeout 120 nice -n 19 wp core check-update --format=count --path="$r" --skip-plugins --skip-themes 2>/dev/null)
  if [ -z "$n" ]; then p WARN "wp-core:$v" "could not check"; elif [ "$n" = 0 ]; then p PASS "wp-core:$v" "core current"; else p WARN "wp-core:$v" "core update waiting"; fi
done

# --- 6. files in docroots that should live elsewhere -----------------------
n=$(nice -n 19 find "$D"/*/public_html -xdev -maxdepth 4 -type f \( -name '.env' -o -name '*.sql' -o -name '*.sql.gz' -o -name '*.sqlite' -o -name '*.db' -o -name '*.bak' -o -name '*.tgz' \) 2>/dev/null | head -500 | wc -l)
[ "$n" = 0 ] && p PASS "docroot-data-files" "none" || p WARN "docroot-data-files" "$n .env/dump/database/backup files inside docroots (protected only by .htaccess)"
n=$(nice -n 19 find "$D"/*/public_html -xdev -maxdepth 3 -type f -name 'error_log' 2>/dev/null | head -100 | wc -l)
[ "$n" = 0 ] && p PASS "docroot-error-logs" "none" || p WARN "docroot-error-logs" "$n error_log files inside docroots"
n=$(nice -n 19 find "$D"/*/public_html -xdev -perm -o+w -not -type l 2>/dev/null | head -100 | wc -l)
[ "$n" = 0 ] && p PASS "world-writable" "none in docroots" || p FAIL "world-writable" "$n world-writable paths in docroots"

# --- 7. home directory hygiene ---------------------------------------------
m=$(stat -c %a "$HOME"); case "$m" in 700|710|711|750) p PASS "home-mode" "$m";; *) p FAIL "home-mode" "$m";; esac
n=$(nice -n 19 find "$HOME" -xdev -maxdepth 4 -type f \( -name '*.sql' -o -name '*.sql.gz' -o -name '*.tar.gz' -o -name '*.tgz' -o -name '*.zip' -o -name '*.sqlite' -o -name '*.db' -o -name '*.tar' \) -not -path '*/public_html/*' -not -path '*/node_modules/*' -perm /o+r 2>/dev/null | head -2000 | wc -l)
[ "$n" = 0 ] && p PASS "backup-modes" "all dumps/archives private" || p WARN "backup-modes" "$n dumps/archives readable by 'other' (want 600)"
new=$(nice -n 19 find "$HOME" -xdev -maxdepth 4 -type f \( -name '*.sql' -o -name '*.sql.gz' \) -not -path '*/public_html/*' -printf '%T@\n' 2>/dev/null | sort -n | tail -1 | cut -d. -f1)
if [ -n "$new" ]; then age=$(( ( $(date +%s) - new ) / 86400 )); [ "$age" -le 7 ] && p PASS "newest-db-dump" "$age days old" || p WARN "newest-db-dump" "$age days old (want <= 7)"; else p FAIL "newest-db-dump" "no database dump found"; fi
n=$(grep -cE '^(ssh-|ecdsa-|sk-)' "$HOME/.ssh/authorized_keys" 2>/dev/null); p WARN "ssh-keys" "${n:-0} keys can log in — confirm you recognise each: ssh-keygen -lf ~/.ssh/authorized_keys"
if ssh-keygen -lf "$HOME/.ssh/authorized_keys" 2>/dev/null | grep -q "B4Z9dcKfyYIONnPtNaRzwBnc"; then p FAIL "ssh-disabled-key" "the unrecognised key (SHA256:B4Z9...) can log in again"; else p PASS "ssh-disabled-key" "unrecognised key stays disabled"; fi
for f in "$HOME/.ssh/authorized_keys" "$HOME/.bash_history"; do m=$(stat -c %a "$f" 2>/dev/null); [ "$m" = 600 ] && p PASS "mode:$(basename "$f")" "600" || p WARN "mode:$(basename "$f")" "${m:-missing}"; done
m=$(stat -c %a "$HOME/security-audit-2026-11-19/vault/secrets.txt" 2>/dev/null); [ "$m" = 600 ] && p PASS "vault-mode" "600" || p WARN "vault-mode" "${m:-missing}"

# --- 8. DNS and mail --------------------------------------------------------
for z in matsolutions.gy jagsaviation.gy cellularplus.gy viscom.gy bestbuy.gy smarttech.gy abrautosales.gy kbsengineering.gy; do
  ns=$(timeout 10 dig +short +time=4 +tries=1 NS $z | head -1)
  if [ -z "$ns" ]; then p FAIL "dns:$z" "zone does not resolve (registration lapsed?)"; continue; else p PASS "dns:$z" "delegated"; fi
  d=$(timeout 10 dig +short +time=4 +tries=1 TXT _dmarc.$z | tr -d '"')
  case "$d" in *p=reject*|*p=quarantine*) p PASS "dmarc:$z" "enforcing";; *p=none*) p WARN "dmarc:$z" "p=none (monitor only)";; *) p FAIL "dmarc:$z" "no DMARC record";; esac
  s=$(timeout 10 dig +short +time=4 +tries=1 TXT $z | tr -d '"' | grep -i 'v=spf1')
  case "$s" in *-all*) p PASS "spf:$z" "-all";; *~all*) p WARN "spf:$z" "~all (soft)";; '') p FAIL "spf:$z" "no SPF";; *) p WARN "spf:$z" "$s";; esac
done

# --- 9. certificates --------------------------------------------------------
for h in matsolutions.gy jagsaviation.gy cellularplus.gy electronics.viscom.gy viscom.gy bestbuy.gy smarttech.gy abrautosales.gy kbsengineering.gy gdf.matsolutions.gy; do
  e=$(echo | timeout 20 openssl s_client -connect $h:443 -servername $h 2>/dev/null | openssl x509 -noout -enddate 2>/dev/null | cut -d= -f2)
  if [ -z "$e" ]; then p FAIL "cert:$h" "could not read certificate"; else d=$(( ( $(date -d "$e" +%s) - $(date +%s) ) / 86400 )); [ "$d" -ge 21 ] && p PASS "cert:$h" "$d days left" || p FAIL "cert:$h" "$d days left"; fi
  sleep 0.5
done
echo "# end"
