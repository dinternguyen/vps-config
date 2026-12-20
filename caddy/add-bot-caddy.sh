#!/bin/bash
# Add Caddy site bot.dinternguyen.com -> 127.0.0.1:8000 (run with sudo)
set -euo pipefail
CF=/etc/caddy/Caddyfile
TS=$(date +%Y%m%d-%H%M%S)
echo "== port 8000 listener:"; ss -ltnp | grep ':8000 ' || echo "(nothing listening on 8000 yet)"
if grep -q '^bot\.dinternguyen\.com' "$CF"; then
  echo "== bot.dinternguyen.com already in $CF, not adding again"
else
  cp -a "$CF" "$CF.bak-$TS"
  cat >> "$CF" <<'BLOCK'

bot.dinternguyen.com {
	encode gzip
	reverse_proxy 127.0.0.1:8000
}
BLOCK
  echo "== added block, backup $CF.bak-$TS"
fi
if ! caddy validate --config "$CF" --adapter caddyfile; then
  echo "!! validate failed, restoring backup"; [ -f "$CF.bak-$TS" ] && cp -a "$CF.bak-$TS" "$CF"; exit 1
fi
systemctl reload caddy
sleep 8
echo "== caddy status:"; systemctl is-active caddy
journalctl -u caddy --since "-1min" --no-pager | grep -iE 'bot\.dinternguyen|certificate|error' | tail -n 15 || true
echo "== test:"; curl -sS -o /dev/null -w 'https://bot.dinternguyen.com -> HTTP %{http_code}\n' --max-time 20 https://bot.dinternguyen.com/ || true
