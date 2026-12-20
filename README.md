# vps-config

Server-level config of the Kali VPS (64.176.81.205): Caddyfile, systemd units/timers, SSH/fail2ban/nftables hardening.
No secrets here. App code lives in its own repos: `anh-backup` (photo backup), `lol-mobi-bot` (Discord bot).

- `caddy/` helper scripts
- `live/` snapshot from the VPS made by `tools/collect-from-vps.sh` (run with sudo on the VPS)
