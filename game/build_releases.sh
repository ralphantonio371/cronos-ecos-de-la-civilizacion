#!/usr/bin/env bash
# Compila las exportaciones descargables del juego.
#
# Uso:
#   GODOT_BIN=/ruta/a/godot bash game/build_releases.sh
#
# Genera en build/: CRONOS-windows.zip, CRONOS-linux.zip y CRONOS-macos.zip si
# las plantillas de exportación de esa plataforma están instaladas.
set -euo pipefail

GODOT_BIN="${GODOT_BIN:-godot}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="$(cd "$ROOT/.." && pwd)/build"

if ! command -v "$GODOT_BIN" >/dev/null 2>&1 && [ ! -x "$GODOT_BIN" ]; then
	echo "No encuentro Godot. Define GODOT_BIN con la ruta al ejecutable." >&2
	exit 1
fi

mkdir -p "$OUT/windows" "$OUT/linux"

echo "Importando el proyecto"
"$GODOT_BIN" --headless --path "$ROOT" --import >/dev/null

echo "Exportando Windows"
"$GODOT_BIN" --headless --path "$ROOT" --export-release "Windows" "$OUT/windows/CRONOS.exe"

echo "Exportando Linux"
"$GODOT_BIN" --headless --path "$ROOT" --export-release "Linux" "$OUT/linux/CRONOS.x86_64"

cp "$ROOT/../docs/LEEME_juego.md" "$OUT/windows/LEEME.md" 2>/dev/null || true
cp "$ROOT/../docs/LEEME_juego.md" "$OUT/linux/LEEME.md" 2>/dev/null || true

( cd "$OUT/windows" && zip -q -r ../CRONOS-windows.zip . )
( cd "$OUT/linux" && zip -q -r ../CRONOS-linux.zip . )

echo "Listo:"
ls -lh "$OUT"/CRONOS-*.zip
