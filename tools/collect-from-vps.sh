#!/bin/bash
# Run ON THE VPS with sudo:  sudo bash collect-from-vps.sh
# Builds /tmp/vps-snapshot.tgz with the live code + server config, secrets excluded.
set -euo pipefail
OUT=/tmp/vps-snapshot; rm -rf "$OUT"; mkdir -p "$OUT"
EXC=(--exclude='.venv' --exclude='venv' --exclude='__pycache__' --exclude='*.pyc'
     --exclude='*.db' --exclude='*.db-*' --exclude='*.sqlite*' --exclude='.env' --exclude='env'
     --exclude='*.tgz' --exclude='*.bak*' --exclude='config.toml' --exclude='*token*'
     --exclude='*secret*' --exclude='node_modules' --exclude='.git')
# 1. photo backup service (live code)
[ -d /opt/anh ] && rsync -a "${EXC[@]}" /opt/anh/ "$OUT/anh-live/"
# 2. Caddy + systemd units + timers written by us
mkdir -p "$OUT/etc/caddy" "$OUT/etc/systemd"
cp -a /etc/caddy/Caddyfile "$OUT/etc/caddy/"
for u in anh aram-bot anh-firewall aram-log-dropbox caddy; do
  for f in /etc/systemd/system/$u.* /etc/systemd/system/$u.service.d; do
    [ -e "$f" ] && cp -a "$f" "$OUT/etc/systemd/"
  done
done
cp -a /etc/systemd/journald@aram.conf "$OUT/etc/systemd/" 2>/dev/null || true
mkdir -p "$OUT/sbin"; cp -a /usr/local/sbin/aram-log-dropbox.py "$OUT/sbin/" 2>/dev/null || true
cp -a /etc/ssh/sshd_config.d/00-anh-harden.conf "$OUT/etc/" 2>/dev/null || true
cp -a /etc/fail2ban/jail.d "$OUT/etc/fail2ban-jail.d" 2>/dev/null || true
nft list ruleset > "$OUT/etc/nft-ruleset.txt" 2>/dev/null || true
# 3. whatever serves :8000 (bot.dinternguyen.com) — record its folder
PID=$(ss -ltnpH 'sport = :8000' | grep -oP 'pid=\K[0-9]+' | head -1 || true)
if [ -n "${PID:-}" ]; then
  CWD=$(readlink -f /proc/$PID/cwd); echo "$CWD" > "$OUT/port8000-cwd.txt"
  tr '\0' ' ' < /proc/$PID/cmdline > "$OUT/port8000-cmd.txt"
  rsync -a "${EXC[@]}" "$CWD/" "$OUT/port8000-app/"
fi
# 4. list of other code-looking folders, for review
ls -la /opt /srv /home/*/ > "$OUT/inventory.txt" 2>&1 || true
systemctl list-units --type=service --state=running --no-pager >> "$OUT/inventory.txt"
# safety: drop anything that looks like a secret
grep -rlIE '(sk-ant-|ghp_|xox[bp]-|AIza[0-9A-Za-z_-]{30}|"refresh_token"|BEGIN [A-Z ]*PRIVATE KEY)' "$OUT" | while read -r f; do
  echo "!! removed (secret-looking): $f"; rm -f "$f"; done || true
tar czf /tmp/vps-snapshot.tgz -C /tmp vps-snapshot
chown "${SUDO_USER:-root}" /tmp/vps-snapshot.tgz
echo "== done: /tmp/vps-snapshot.tgz ($(du -h /tmp/vps-snapshot.tgz | cut -f1))"
