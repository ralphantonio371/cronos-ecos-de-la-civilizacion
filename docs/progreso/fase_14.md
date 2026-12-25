# Fase 14 — Cierre gráfico realista

Estado: en curso. Instrucción de trabajo: `docs/29_prompt_fase_grafica.md`. Norma visual: `docs/17`.
Presets y presupuestos: `docs/18`.

Todo lo que sigue se midió en esta máquina con Godot 4.8 stable
(`4.8.stable.official.6b1d9928d`, `/home/user/workspace/godot/Godot_v4.8-stable_linux.x86_64`) sobre el
proyecto de `game/`, sin GPU: el render se ejecuta con `--rendering-driver opengl3` sobre `xvfb-run`, con
Mesa llvmpipe. Es renderizado por software y así se declara en cada medida; ningún número de este documento
es un FPS de GPU real.

## Línea base (25 de diciembre de 2026)

- Importación headless: código 0.
- Suite completa: 2027 comprobaciones, 0 fallos, 93739 ms.
- Arquitectura: `OK — sin violaciones arquitectónicas`, 16 archivos de `res://scripts/sim`.
- Banco de render, caso `unidades` sin LOD, 400 objetos: **250,08 ms por cuadro (4,0 cuadros por segundo)**
  con llvmpipe. Es la referencia de comparación para medir el coste de cada cambio visual.
- Arte del proyecto: cero texturas, cero shaders y cero mallas importadas. 15 texturas procedurales de
  32×32 px, un solo canal de color y sin mipmaps alimentan todos los modelos.

Comandos de la línea base:

```
godot --headless --path game --script res://tests/run_tests.gd
godot --headless --path game --script res://scripts/tools/check_architecture.gd
xvfb-run -a godot --path game --rendering-driver opengl3 \
  --script res://scripts/tools/bench_render.gd -- --caso=unidades
```

## S1 — Norma visual y conflicto documental

Hecho. `docs/17_direccion_visual_realista.md` pasa a ser la norma vigente: referencia de composición y
escala, prohibiciones estéticas, pipeline PBR con canales y resoluciones por tipo de elemento, reglas de
licencia, terreno y agua, vegetación, unidades y edificios, iluminación, efectos, legibilidad y once
criterios de aceptación verificables.

El contenido de presets y presupuestos que ocupaba ese archivo se trasladó a
`docs/18_presets_graficos.md`, que además recoge por primera vez un presupuesto de texturas por preset. Se
actualizaron `README.md` y `docs/estado_y_continuacion.md`, que describían `docs/17` como propuesta
exploratoria.

Verificación: `grep` de `17_direccion_visual_realista` y `18_presets_graficos` en `README.md` y en `docs/`
apunta a documentos existentes; el validador de referencias `res://` de `tests/test_assets.gd` sigue en
verde en la suite.

## S2 — Validador de assets y créditos

Hecho. Tres piezas nuevas:

- `game/scripts/presentation/asset_validator.gd` (`AssetValidator`): valida resolución mínima por tipo de
  elemento, potencia de dos, los cuatro canales PBR, ausencia de luz horneada, licencia admitida, receta y
  semilla para el arte generado por código, mipmaps, compresión por encima de 1K, origen declarado y
  referencia real desde los datos. Además estima la VRAM de las texturas y la compara con el presupuesto del
  preset.
- `game/scripts/presentation/asset_manifest.gd` (`AssetManifest`): manifiesto declarativo del arte real del
  proyecto, con receta y semilla por pieza.
- `game/scripts/tools/validate_assets.gd`: herramienta de línea de comandos que informa y sale con código 1
  si algo incumple.
- `docs/creditos_assets.md`: procedencia, receta, semilla y licencia de cada pieza, y el procedimiento para
  admitir arte externo.

Pruebas: `game/tests/test_asset_validator.gd` cubre la entrada válida y **cada regla provocando su
incumplimiento** (licencia ausente y no admitida, luz horneada, resolución baja, resolución alta, potencia de
dos, canales ausentes, compresión, mipmaps, identificadores repetidos, arte sin referencia, tipo
desconocido, origen ausente y presupuesto de VRAM superado).

Medida del estado real del arte al cerrar el paso:

```
godot --headless --path game --script res://scripts/tools/validate_assets.gd
== Validación de assets — 15 entradas ==
Preset high: 0.1 MB estimados de texturas
RESULTADO: 75 incumplimientos
```

Los 75 incumplimientos son exactamente cinco por cada una de las 15 texturas de era: 32 px frente a 512
mínimos, y faltan los canales normal, rugosidad y oclusión, más los mipmaps. Es el hueco que la norma exige
cerrar y el que ataca S3. Hasta que los materiales nuevos entren, la suite comprueba el validador con casos
sintéticos y no bloquea por el arte heredado; al entrar los materiales PBR, la comprobación del manifiesto
real pasa a ser obligatoria.
