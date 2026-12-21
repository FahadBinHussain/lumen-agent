#!/bin/sh
set -e

# optional: join the home tailnet in userspace mode (no /dev/net/tun on
# Render free). tailscaled exposes a SOCKS5 server on 127.0.0.1:1055 that
# routes non-tailnet traffic through the configured exit node, so
# WhatsApp/Messenger egress from the home IP without any
# socks5-proxy/sockschain sidecar. The exit node is NOT hardcoded:
# boot value comes from $LUMEN_EXIT_NODE (may be empty), and Jarvis
# switches it at runtime via POST /api/exit-node to whichever of
# Fahad's devices is online (2026-12-21).
# Log-noise filter (identified 2026-08-17): tailscaled's netstack runs a port
# discovery/HTTP-probe loop that dials the container's own listeners with
# HTTP-ish first bytes (0x48 'H'). Every probe that lands on a SOCKS listener
# logs "Unsupported SOCKS version: [72]" at ~1-2/s, which drowns the Render
# logs. Filter the noise out of tailscaled's stderr (cosmetic fix; probes are
# harmless rejects).
LOG_FILTER='Unsupported SOCKS version|incompatible SOCKS version|socks5: client connection failed|peerapi: unknown peer|RATELIMIT'
if [ -n "$TS_AUTHKEY" ]; then
  # --state=mem: (WITH colon) = in-memory state; tailscaled then sets
  # LoginEphemeral on the client. NOTE (2026-10-15): under a non-ephemeral key
  # the node still gets no server-side `Ephemeral` mark, so no auto-removal -
  # reliable cleanup needs an EPHEMERAL AUTH KEY in TS_AUTHKEY. bare `mem`
  # silently fell back to a FileStore writing ./mem and registered a NORMAL
  # node - one ghost device per container boot.
  /app/tailscaled --tun=userspace-networking --socks5-server=127.0.0.1:1055 --state=mem: 2>&1 | grep --line-buffered -vE "$LOG_FILTER" &
  EXIT_ARG=""
  if [ -n "$LUMEN_EXIT_NODE" ]; then
    EXIT_ARG="--exit-node=$LUMEN_EXIT_NODE"
  fi
  /app/tailscale up --authkey="$TS_AUTHKEY" --hostname=lumen-render --accept-dns=false $EXIT_ARG --timeout=40s
  echo "entrypoint: tailscale userspace node up ($(/app/tailscale ip -4)), exit node ${LUMEN_EXIT_NODE:-none (waiting for Jarvis)}"
  if [ -z "$WHATSAPP_PROXY_URL" ]; then
    export WHATSAPP_PROXY_URL="socks5://127.0.0.1:1055"
  fi
  if [ -z "$MESSENGER_PROXY_URL" ]; then
    export MESSENGER_PROXY_URL="socks5://127.0.0.1:1055"
  fi
else
  echo "entrypoint: TS_AUTHKEY unset, skipping tailscale mesh join"
fi

exec ./element-orion serve -config /app/config/production.yaml
