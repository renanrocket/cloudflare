#!/bin/sh
# Saudável = TODOS os túneis configurados estão conectados à Cloudflare (endpoint /ready de cada um).
set -u
COUNT="${TUNNEL_COUNT:-1}"
BASE="${TUNNEL_METRICS_BASE:-20240}"
i=1
while [ "$i" -le "$COUNT" ]; do
    cloudflared tunnel --metrics "127.0.0.1:$((BASE + i))" ready >/dev/null 2>&1 || exit 1
    i=$((i + 1))
done
