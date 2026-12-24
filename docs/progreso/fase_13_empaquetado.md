# Fase 13 — Empaquetado de Windows y Linux

Estado: medido en esta máquina el 24 de diciembre de 2026. Los binarios no se
versionan: `build/` está en `.gitignore`. Lo que se versiona es este manifiesto,
con tamaños, hashes e instrucciones para reproducir la compilación.

## Plantillas de exportación

Godot 4.8 no trae plantillas. Se descargaron del lanzamiento oficial y se
verificó su hash **antes** de instalarlas:

- Archivo: `Godot_v4.8-stable_export_templates.tpz`, 1351038273 bytes.
- SHA512 calculado: `1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307`
- SHA512 publicado en `SHA512-SUMS.txt` del lanzamiento: el mismo.
- Instaladas en `~/.local/share/godot/export_templates/4.8.stable/` (36 archivos).

## Compilación

```
GODOT_BIN=/ruta/a/Godot_v4.8-stable_linux.x86_64 bash game/build_releases.sh
```

El script importa el proyecto y exporta los dos presets de `game/export_presets.cfg`
(Windows y Linux) en modo release, copia `docs/LEEME_juego.md` como `LEEME.md` y
empaqueta cada carpeta en un zip.

## Artefactos medidos

| Artefacto | Bytes | SHA256 |
|---|---|---|
| `build/CRONOS-linux.zip` | 30994721 | `1118c792afa5b35b04ac8b1608abd555d8656df448405bf973ac00ee04b695c3` |
| `build/CRONOS-windows.zip` | 38087067 | `d83d34073e5024c881f32609c36ddfc701177b8a13a1972a6c34f279cd00412b` |
| `build/linux/CRONOS.x86_64` | 76508696 | `fbd5bbc0d3d620a9b91b949684034e1f144a35823d50c80d69280930884ef19d` |
| `build/windows/CRONOS.exe` | 105084696 | `e061a75ba6731753ac78ff9624c9b4f567df6d132309382ca00bb96edaf1b226` |

## Verificación del paquete

**El paquete excluye las pruebas.** Los dos presets llevan
`exclude_filter="tests/*"`. Comprobado sobre el registro de exportación del preset
de Linux: se almacenan 291 archivos bajo `res://` y **ninguno** pertenece a
`res://tests/` (cero coincidencias de `Storing File: res://tests/`).

**El binario de Linux arranca y dibuja.** Se ejecutó el binario exportado bajo
Xvfb con Mesa llvmpipe a 1280x720 y se capturó la ventana:

- Comando: `Xvfb :97 -screen 0 1280x720x24` y luego
  `./build/linux/CRONOS.x86_64 --rendering-driver opengl3 --resolution 1280x720`.
- Captura: `docs/capturas/fase13_binario_linux.png` (menú principal completo).
- Errores de script en el registro: 0.

**El binario de Windows arranca y dibuja bajo Wine.** No había Wine instalado y
la cuenta no es root, así que no se pudo usar el paquete del sistema. Se usó una
compilación portable de Wine, verificada por SHA256 antes de ejecutarla:

- Archivo: `wine-12.0-rc2-staging-amd64-wow64.tar.xz`, descargado de
  Kron4ek/Wine-Builds. SHA256 calculado:
  `50844ef4b170df5184c1c88f42d6946982502ddeb16be0a2972398b999b5e311`, idéntico al
  publicado en `sha256sums.txt`.
- Ejecución: `wine build/windows/CRONOS.exe --rendering-driver opengl3 --resolution 1280x720`
  bajo Xvfb. `wine --version` responde `wine-12.0-rc2 (Staging)`.
- Captura: `docs/capturas/fase13_binario_windows_wine.png` (menú principal completo).
- Avisos del registro, todos no críticos: sin tarjeta de sonido (`wasapi` cae al
  driver mudo) y `Failed to get SDR white level`, que afecta solo al brillo HDR.

## Límites conocidos de esta verificación

- Windows se verificó **bajo Wine**, no en Windows real. Que arranque en Wine no
  demuestra que arranque en un Windows sin capa de traducción.
- Los dos binarios se ejecutaron con **renderizado por software** (llvmpipe). No
  se midió el rendimiento en una GPU real porque esta máquina no tiene una.
- Las plantillas instaladas son las oficiales de Godot 4.8 stable; el juego no se
  firmó digitalmente, así que Windows puede mostrar un aviso de editor
  desconocido.
