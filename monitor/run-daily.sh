#!/bin/bash
# Daily estate check for Hostinger account u886474586 — runs on Michael's Mac (LaunchAgent gy.matsolutions.estate-audit).
# READ-ONLY: plain GET requests to the account's own sites and the read-only checks/audit.sh on the server.
# Writes:   runs/<date>-liveness.tsv, runs/<date>-audit.txt, runs/<date>-state.tsv, monitor.log
# Alerts:   alerts/ALERT-<date>-<time>.txt whenever (a) a site answers with a code other than its baseline,
#           (b) any audit check changes state since the previous run, or (c) the server cannot be reached.
# Run by hand:  bash ~/security-audit-2026-11-19/monitor/run-daily.sh
# SSH alias `hostinger-agape` and the $M path are the author's; point both at your own. The
# remote script path is `~/security-audit-2026-11-19/checks/audit.sh`.
set -u
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin:/usr/local/bin"
M="$HOME/security-audit-2026-11-19/monitor"
mkdir -p "$M/runs" "$M/alerts"
day=$(date +%F); now=$(date +%FT%H%M%S); log="$M/monitor.log"
live="$M/runs/$now-liveness.tsv"; audit="$M/runs/$now-audit.txt"; state="$M/runs/$now-state.tsv"   # one set of files per run, so two runs on one day compare properly
alert="$M/alerts/ALERT-$now.txt"; tmp=$(mktemp -t estate-audit) || exit 1
SSH="ssh -o BatchMode=yes -o ConnectTimeout=20 -o ServerAliveInterval=30 hostinger-agape"
problems=0
note(){ printf '%s\n' "$*" >> "$tmp"; problems=$((problems+1)); }
finished=0
trap 'if [ "$finished" != 1 ]; then { echo "Estate check $now stopped before finishing (line $LINENO)."; echo "Partial notes:"; cat "$tmp" 2>/dev/null; } > "$M/alerts/ALERT-$now-INCOMPLETE.txt"; printf "%s INCOMPLETE run stopped early; see alerts\n" "$now" >> "$log"; fi' EXIT
# a missed run: more than 36 hours since the previous log line
if [ -s "$log" ]; then
  last=$(tail -1 "$log" | cut -c1-17); last_s=$(date -j -f "%Y-%m-%dT%H%M%S" "$last" +%s 2>/dev/null || echo 0)
  if [ "$last_s" -gt 0 ]; then gap=$(( ( $(date +%s) - last_s ) / 3600 )); [ "$gap" -gt 36 ] && note "MISSED  no run recorded for $gap hours (previous: $last). The Mac was off, asleep or logged out at 06:30."; fi
fi

# ---- 1. liveness against baseline (host <tab> expected code) -------------------------------------
: > "$live"
while IFS=$'\t' read -r host want; do
  [ -z "$host" ] && continue; case "$host" in \#*) continue;; esac
  got=$(curl -s -o /dev/null -L --max-redirs 5 --max-time 25 -A 'owner-audit/1.0' -w '%{http_code}' "https://$host/?_ac=$RANDOM$RANDOM" 2>/dev/null)
  if [ "$got" != "$want" ]; then   # one retry after a pause, to ride out a blip
    sleep 5; got=$(curl -s -o /dev/null -L --max-redirs 5 --max-time 25 -A 'owner-audit/1.0' -w '%{http_code}' "https://$host/?_ac=$RANDOM$RANDOM" 2>/dev/null)
  fi
  printf '%s\t%s\t%s\n' "$host" "$want" "$got" >> "$live"
  [ "$got" != "$want" ] && note "SITE  $host answers $got (baseline $want)"
  sleep 0.5
done < "$M/baseline-codes.tsv"
sites=$(wc -l < "$live" | tr -d ' ')

# ---- 2. the server-side check script -------------------------------------------------------------
if $SSH 'cd ~/security-audit-2026-11-19 && timeout 900 nice -n 19 bash checks/audit.sh' > "$audit" 2> "$audit.err"; then
  # state file: check-id <tab> PASS|FAIL|WARN
  awk '$1=="PASS"||$1=="FAIL"||$1=="WARN"{print $2 "\t" $1}' "$audit" | sort -u -k1,1 > "$state"
  prev=$(ls -1 "$M"/runs/*-state.tsv 2>/dev/null | grep -v "/$now-state.tsv" | sort | tail -1)
  if [ -n "$prev" ]; then
    join -t $'\t' -a1 -a2 -e MISSING -o 0,1.2,2.2 "$prev" "$state" | awk -F'\t' '$2!=$3' > "$tmp.diff"
    while IFS=$'\t' read -r id was is; do
      case "$was>$is" in
        "PASS>FAIL"|"WARN>FAIL"|"MISSING>FAIL") note "CHECK $id: $was -> $is   $(grep -m1 -E "^FAIL +$id " "$audit" | cut -c35-200)";;
        "PASS>WARN") note "CHECK $id: $was -> $is   $(grep -m1 -E "^WARN +$id " "$audit" | cut -c35-200)";;
        *">MISSING") note "CHECK $id: no longer reported (was $was)";;
        *) printf 'improved or new: %s %s -> %s\n' "$id" "$was" "$is" >> "$tmp.good";;
      esac
    done < "$tmp.diff"
  fi
  counts=$(awk '{c[$2]++} END{printf "%d PASS / %d FAIL / %d WARN", c["PASS"], c["FAIL"], c["WARN"]}' "$state")
else
  note "SERVER  could not run checks/audit.sh over SSH: $(head -c 300 "$audit.err" | tr '\n' ' ')"
  counts="audit not run"
fi

# ---- 3. record ------------------------------------------------------------------------------------
if [ -s "$state" ]; then
  awk -F'\t' '$2=="FAIL"{print $1}' "$state" | sort > "$M/current-fails.new"
  if ! cmp -s "$M/current-fails.new" "$M/current-fails.txt" 2>/dev/null || [ "$(date +%u)" = 1 ]; then
    if [ -s "$M/current-fails.new" ]; then note "STANDING  $(wc -l < "$M/current-fails.new" | tr -d ' ') check(s) currently FAIL: $(tr '\n' ' ' < "$M/current-fails.new")"; fi
  fi
  mv -f "$M/current-fails.new" "$M/current-fails.txt"
fi
if [ "$problems" -gt 0 ]; then
  { echo "Estate check $now — $problems item(s) need a look"; echo; cat "$tmp"; echo
    echo "Liveness: $live"; echo "Audit output: $audit"; [ -s "$tmp.good" ] && { echo; echo "Also changed (not a problem):"; cat "$tmp.good"; }
    echo; echo "What to do: open the audit output, find the line, and compare with ~/security-audit-2026-11-19 reports (00-README.md on the server)."; } > "$alert"
  printf '%s ALERT %s item(s); %s sites checked; audit %s; see %s\n' "$now" "$problems" "$sites" "$counts" "$alert" >> "$log"
  osascript -e "display notification \"$problems item(s) need a look — see monitor/alerts\" with title \"Estate check\"" >/dev/null 2>&1 || true
else
  printf '%s OK %s sites at baseline; audit %s\n' "$now" "$sites" "$counts" >> "$log"
fi
finished=1
rm -f "$tmp" "$tmp.diff" "$tmp.good"
exit 0
