#!/usr/bin/env bash
# Prueba de extremo a extremo con ENet real: dos procesos Godot, un anfitrión y
# un cliente, que arrancan la misma partida y deben terminar el tick 160 con el
# mismo hash determinista y sin desincronizaciones.
set -uo pipefail

GODOT="${GODOT_BIN:-godot}"
PROJECT="$(cd "$(dirname "$0")/.." && pwd)"
HOST_LOG="$(mktemp)"
CLIENT_LOG="$(mktemp)"

cleanup() {
	rm -f "$HOST_LOG" "$CLIENT_LOG"
}
trap cleanup EXIT

"$GODOT" --headless --path "$PROJECT" --import >/dev/null 2>&1

timeout 90 "$GODOT" --headless --path "$PROJECT" --script res://tests/net_host_probe.gd >"$HOST_LOG" 2>&1 &
HOST_PID=$!
sleep 2
timeout 90 "$GODOT" --headless --path "$PROJECT" --script res://tests/net_client_probe.gd >"$CLIENT_LOG" 2>&1
CLIENT_STATUS=$?
wait "$HOST_PID"
HOST_STATUS=$?

HOST_LINE="$(grep -m1 '^ANFITRION ' "$HOST_LOG" || true)"
CLIENT_LINE="$(grep -m1 '^CLIENTE ' "$CLIENT_LOG" || true)"

if [ "$HOST_STATUS" -ne 0 ] || [ "$CLIENT_STATUS" -ne 0 ] || [ -z "$HOST_LINE" ] || [ -z "$CLIENT_LINE" ]; then
	echo "FALLO: la prueba ENet no terminó correctamente"
	echo "--- anfitrión"; tail -20 "$HOST_LOG"
	echo "--- cliente"; tail -20 "$CLIENT_LOG"
	exit 1
fi

HOST_HASH="$(printf '%s\n' "$HOST_LINE" | sed -n 's/.*hash=\([0-9-]*\).*/\1/p')"
CLIENT_HASH="$(printf '%s\n' "$CLIENT_LINE" | sed -n 's/.*hash=\([0-9-]*\).*/\1/p')"
HOST_TICK="$(printf '%s\n' "$HOST_LINE" | sed -n 's/.*tick=\([0-9]*\).*/\1/p')"
CLIENT_TICK="$(printf '%s\n' "$CLIENT_LINE" | sed -n 's/.*tick=\([0-9]*\).*/\1/p')"

echo "$HOST_LINE"
echo "$CLIENT_LINE"

if [ "$HOST_TICK" != "160" ] || [ "$CLIENT_TICK" != "160" ] || [ "$HOST_HASH" != "$CLIENT_HASH" ]; then
	echo "FALLO: los procesos no coinciden en tick o hash"
	exit 1
fi

if printf '%s\n%s\n' "$HOST_LINE" "$CLIENT_LINE" | grep -q 'desyncs=[1-9]'; then
	echo "FALLO: se detectaron desincronizaciones"
	exit 1
fi

echo "RESULTADO: OK (ENet real, tick 160, hash $HOST_HASH)"
