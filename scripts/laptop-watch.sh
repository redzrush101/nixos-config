#!/usr/bin/env bash
# Watch nixos-laptop from this machine. Logs every check; exits nonzero
# (which pages the operator) after LIMIT consecutive ping failures.
# Usage: laptop-watch.sh [interval_secs] [fail_limit]
set -u
INTERVAL="${1:-60}"
LIMIT="${2:-5}"
HOST="nixos-laptop"
LOG="/tmp/opencode/laptop-watch.log"
HTTPS_URL="https://nixos-laptop.tail9be892.ts.net:8443/pair"
export PATH="/run/current-system/sw/bin:$PATH"
mkdir -p "$(dirname "$LOG")"
log() { printf '%s %s\n' "$(date -u +%FT%TZ)" "$1" >> "$LOG"; }
log "watch-start interval=${INTERVAL}s limit=${LIMIT}"
fail=0
while true; do
  if timeout 15 tailscale ping -c 1 "$HOST" >/dev/null 2>&1; then
    if curl -s -m 8 -o /dev/null -w '%{http_code}' "$HTTPS_URL" 2>/dev/null | grep -q '^200$'; then
      t3state="t3-up"
    else
      t3state="t3-DOWN"
    fi
    fail=0
    log "ok ${t3state}"
  else
    fail=$((fail + 1))
    log "ping-FAIL ${fail}/${LIMIT}"
    if [ "$fail" -ge "$LIMIT" ]; then
      log "LAPTOP-DOWN announced"
      exit 42
    fi
  fi
  sleep "$INTERVAL"
done
