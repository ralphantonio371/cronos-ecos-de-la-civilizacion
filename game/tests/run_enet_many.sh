#!/usr/bin/env bash
# Prueba de extremo a extremo con ocho procesos reales: un anfitrión y siete
# clientes que arrancan la misma partida y deben coincidir en tick y hash, sin
# desincronizaciones. Es la comprobación de carga de la sala completa.
set -uo pipefail

GODOT="${GODOT_BIN:-godot}"
PROJECT="$(cd "$(dirname "$0")/.." && pwd)"
PORT="${CRONOS_PORT:-27993}"
PLAYERS="${CRONOS_PLAYERS:-8}"
TARGET_TICK="${CRONOS_TARGET_TICK:-160}"
CLIENTS=$((PLAYERS - 1))
export CRONOS_PORT="$PORT"
export CRONOS_PLAYERS="$PLAYERS"
export CRONOS_TARGET_TICK="$TARGET_TICK"
LOGS_DIR="$(mktemp -d)"
HOST_LOG="$LOGS_DIR/host.log"

cleanup() {
	rm -rf "$LOGS_DIR"
}
trap cleanup EXIT

"$GODOT" --headless --path "$PROJECT" --import >/dev/null 2>&1

timeout 180 "$GODOT" --headless --path "$PROJECT" --script res://tests/net_many_host_probe.gd >"$HOST_LOG" 2>&1 &
HOST_PID=$!
sleep 3

CLIENT_PIDS=()
for index in $(seq 0 $((CLIENTS - 1))); do
	CRONOS_CLIENT_INDEX="$index" timeout 180 "$GODOT" --headless --path "$PROJECT" --script res://tests/net_many_client_probe.gd >"$LOGS_DIR/client_$index.log" 2>&1 &
	CLIENT_PIDS+=($!)
done

FAILED=0
for pid in "${CLIENT_PIDS[@]}"; do
	if ! wait "$pid"; then
		FAILED=1
	fi
done
wait "$HOST_PID" || FAILED=1

LINES="$(grep -h '^PARTIDA ' "$HOST_LOG" "$LOGS_DIR"/client_*.log 2>/dev/null || true)"
COUNT="$(printf '%s\n' "$LINES" | grep -c '^PARTIDA ' || true)"
echo "$LINES"

if [ "$FAILED" -ne 0 ] || [ "$COUNT" -ne "$PLAYERS" ]; then
	echo "FALLO: no terminaron los procesos (informes=$COUNT de $PLAYERS)"
	echo "--- anfitrión"; tail -20 "$HOST_LOG"
	for index in $(seq 0 $((CLIENTS - 1))); do echo "--- cliente $index"; tail -10 "$LOGS_DIR/client_$index.log"; done
	exit 1
fi

HASHES="$(printf '%s\n' "$LINES" | sed -n 's/.*hash=\([0-9-]*\).*/\1/p' | sort -u)"
TICKS="$(printf '%s\n' "$LINES" | sed -n 's/.*tick=\([0-9]*\).*/\1/p' | sort -u)"
if [ "$(printf '%s\n' "$HASHES" | wc -l)" -ne 1 ] || [ "$(printf '%s\n' "$TICKS" | wc -l)" -ne 1 ]; then
	echo "FALLO: los procesos no coinciden en tick o hash"
	exit 1
fi

if [ "$(printf '%s\n' "$TICKS" | head -1)" -lt "$TARGET_TICK" ]; then
	echo "FALLO: la partida no llegó al tick $TARGET_TICK"
	exit 1
fi

if printf '%s\n' "$LINES" | grep -q 'desyncs=[1-9]'; then
	echo "FALLO: se detectaron desincronizaciones"
	exit 1
fi

echo "OK: $PLAYERS procesos con el mismo hash en el tick $(printf '%s\n' "$TICKS" | head -1)"
