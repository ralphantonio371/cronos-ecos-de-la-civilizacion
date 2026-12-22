#!/usr/bin/env bash
# Prueba de reconexión con ENet real: el cliente juega, se cae en el tick 40,
# vuelve con su token y reconstruye el estado por repetición. Ambos procesos
# deben terminar el tick 120 con el mismo hash y sin desincronizaciones.
set -uo pipefail

GODOT="${GODOT_BIN:-godot}"
PROJECT="$(cd "$(dirname "$0")/.." && pwd)"
HOST_LOG="$(mktemp)"
CLIENT_LOG="$(mktemp)"
HOST_PID=""

cleanup() {
	if [ -n "$HOST_PID" ]; then
		kill -9 "$HOST_PID" 2>/dev/null || true
	fi
	rm -f "$HOST_LOG" "$CLIENT_LOG"
}
trap cleanup EXIT

"$GODOT" --headless --path "$PROJECT" --import >/dev/null 2>&1

timeout -k 2 90 "$GODOT" --headless --path "$PROJECT" --script res://tests/net_reconnect_host_probe.gd >"$HOST_LOG" 2>&1 &
HOST_PID=$!
sleep 2
timeout -k 2 90 "$GODOT" --headless --path "$PROJECT" --script res://tests/net_reconnect_client_probe.gd >"$CLIENT_LOG" 2>&1
CLIENT_STATUS=$?
wait "$HOST_PID" 2>/dev/null
HOST_STATUS=$?
HOST_PID=""

HOST_LINE="$(grep -m1 '^ANFITRION ' "$HOST_LOG" || true)"
CLIENT_LINE="$(grep -m1 '^CLIENTE ' "$CLIENT_LOG" || true)"

if [ "$HOST_STATUS" -ne 0 ] || [ "$CLIENT_STATUS" -ne 0 ] || [ -z "$HOST_LINE" ] || [ -z "$CLIENT_LINE" ]; then
	echo "FALLO: la prueba de reconexión no terminó correctamente"
	echo "--- anfitrión"; tail -20 "$HOST_LOG"
	echo "--- cliente"; tail -20 "$CLIENT_LOG"
	exit 1
fi

HOST_HASH="$(printf '%s\n' "$HOST_LINE" | sed -n 's/.* hash=\([0-9-]*\).*/\1/p')"
CLIENT_HASH="$(printf '%s\n' "$CLIENT_LINE" | sed -n 's/.* hash=\([0-9-]*\).*/\1/p')"
RESYNC_HASH="$(printf '%s\n' "$CLIENT_LINE" | sed -n 's/.*resync_hash=\([0-9-]*\).*/\1/p')"

echo "$HOST_LINE"
echo "$CLIENT_LINE"

if [ "$HOST_HASH" != "$CLIENT_HASH" ]; then
	echo "FALLO: el cliente reconectado no coincide con el anfitrión"
	exit 1
fi

if [ -z "$RESYNC_HASH" ] || [ "$RESYNC_HASH" = "0" ]; then
	echo "FALLO: no se registró el hash de la reconstrucción"
	exit 1
fi

if printf '%s\n%s\n' "$HOST_LINE" "$CLIENT_LINE" | grep -q 'desyncs=[1-9]'; then
	echo "FALLO: se detectaron desincronizaciones"
	exit 1
fi

echo "RESULTADO: OK (reconexión ENet, hash final $HOST_HASH, hash reconstruido $RESYNC_HASH)"
