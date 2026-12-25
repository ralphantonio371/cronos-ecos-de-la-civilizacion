# Estado del proyecto y guía para continuar

Este documento resume dónde está el proyecto, cómo comprobarlo y qué falta, para poder retomarlo
desde otra sesión sin depender del historial de conversación. Está actualizado al 25 de diciembre de
2026, con las mediciones de esa sesión.

## Dónde está cada cosa

- Especificación: `PROMPT_MAESTRO.md` y `docs/` (eras, civilizaciones, arquitectura, plan).
- Juego: `game/` con Godot 4.8. La simulación está en `game/scripts/sim`, los datos en
  `game/scripts/data`, los comandos y el estado en `game/scripts/core`, la red en
  `game/scripts/net` y la interfaz en `game/scripts/presentation`.
- Progreso por fase: `docs/progreso/` contiene las fases 2 a 13, el manifiesto de empaquetado
  `fase_13_empaquetado.md`, el banco de balance `fase_13_balance.csv` y la remedición posterior a la
  corrección de la IA en `fase_13_balance_post_fix.csv`.
- Continuación autónoma: la instrucción vigente para cerrar el proyecto es
  `docs/28_prompt_continuacion_hasta_terminar.md`; `docs/27_prompt_cierre_total.md` queda como detalle por
  bloques y `docs/26_prompt_autonomo_fases_siguientes.md` como histórico.
- Fase gráfica aislada: `docs/29_prompt_fase_grafica.md` define la fase 14 (cierre gráfico realista) como
  fase única con su propia definición de terminado, para ejecutarla sin abrir las demás.
- Dirección visual: `docs/17_direccion_visual_realista.md` es la norma vigente desde el 25 de diciembre de
  2026; los presets y presupuestos están en `docs/18_presets_graficos.md`. `docs/08_graficos_arte_audio.md`
  conserva su vigencia para audio y ergonomía de interfaz, y `docs/16_direccion_grafica_fotorrealista.md`
  queda como propuesta histórica.
- Pruebas: `game/tests`, ejecutadas por `game/tests/run_tests.gd` en CI.

## Cómo comprobar que todo está sano

```
cd game
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://scripts/tools/check_architecture.gd
```

La suite rápida suma **2443 comprobaciones sin fallos** y tardó 108113 ms en la medición del 25 de diciembre
de 2026 con Godot 4.8 stable (`4.8.stable.official.6b1d9928d`). La comprobación de arquitectura revisa
**16 archivos** de `scripts/sim`: prohíbe nodos, presentación, aleatoriedad global y relojes del sistema, y
respondió `OK — sin violaciones arquitectónicas`. La CI de GitHub ejecuta lo mismo en cada push a `main`.

Las auditorías del arte y de la interfaz se ejecutan aparte de la suite. Las que necesitan render de verdad
—las capturas y la auditoría de siluetas por rol— se lanzan sobre `xvfb-run` con el driver `opengl3`, porque en
`--headless` no hay renderizador y la auditoría de siluetas falla a propósito en vez de medir ceros:

```
cd game
godot --headless --path . --script res://scripts/tools/audit_silhouette.gd
godot --headless --path . --script res://scripts/tools/validate_assets.gd
godot --headless --path . --script res://scripts/tools/audit_accessibility.gd
godot --headless --path . --script res://scripts/tools/audit_hud_over_art.gd
xvfb-run -a godot --path . --rendering-driver opengl3 --script res://scripts/tools/audit_zoom_roles.gd
```

La prueba de larga duración del multijugador se ejecuta aparte y tarda unos diez minutos:

```
godot --headless --path game --script res://tests/soak_network.gd
```

La prueba de larga duración de la IA y del determinismo se ejecuta así:

```
godot --headless --path game --script res://scripts/tools/soak_test.gd -- --ticks=40000 --jugadores=4 --mapa=64 --repeticiones=2
```

Medición del 24 de diciembre: 105389 y 106094 ms (2.63 y 2.65 ms/tick), memoria plana y mismo hash
final en las dos ejecuciones; sin fugas ni bloqueos.

El diagnóstico del comportamiento de la IA, que fue el que localizó el bloqueo de aldeanos, se lanza
con:

```
godot --headless --path game --script res://scripts/tools/diag_ai_idle.gd -- --ticks=20000 --jugadores=4 --mapa=64
```

Las pruebas de red con procesos reales se lanzan desde la raíz del repositorio:

```
GODOT_BIN=godot bash game/tests/run_enet_e2e.sh
GODOT_BIN=godot bash game/tests/run_enet_reconnect.sh
```

El servidor dedicado, el diagnóstico de conectividad y el relay se prueban así:

```
godot --headless --path game --script res://scripts/main/dedicated_server.gd -- --help
godot --headless --path game --script res://scripts/tools/check_connectivity.gd -- --port 27015
godot --headless --path game --script res://scripts/main/relay_server.gd -- --port 27016 --rooms 2
```

La guía de red completa está en `docs/12_red_y_conectividad.md` y el despliegue del relay en
`relay/README.md`.

El rendimiento de la simulación se mide con una partida de ocho jugadores con IA en un mapa de
96×96 durante 4000 ticks:

```
godot --headless --path game --script res://tests/bench_sim.gd
```

En esta máquina dio 13,7 ms por tick con 201 entidades en la medición de la fase 13, muy por debajo
de los 50 ms que exige la frecuencia de 20 Hz. La medida depende del equipo, por eso no forma parte
de la suite de CI.

Las descargas del juego se compilan con las plantillas de exportación de Godot 4.8 instaladas:

```
GODOT_BIN=godot bash game/build_releases.sh
```

Deja en `build/` los zips de Windows y Linux. El manifiesto de la fase 13 documenta la publicación de
la versión 0.1.0 con ambos ejecutables; esa compilación no se repitió en la sesión del 24 de
diciembre.

La sala multijugador se abre como escena propia:

```
godot --path game res://scenes/main_menu.tscn   # menú principal
# o directamente: godot --path game res://scenes/multiplayer/lobby.tscn
```

## Fases terminadas

- **Fases 0 a 6 completas:** proyecto, núcleo determinista, mapa y movimiento, economía, combate y
  visión, eras y tecnologías, y civilizaciones con extinción y legado.
- **Fase 7 completa:** paquetes binarios, bloqueo determinista, hashes, sala de espera, descubrimiento
  UDP, transporte ENet entre procesos reales y reconexión con reconstrucción por historial.
- **Fase 8 completa:** IA determinista con economía, producción, tecnología, eras, ejército y
  exploración; cinco dificultades sin trampas.
- **Fase 9 completa:** contraseña de sala, UPnP, diagnóstico de conectividad, servidor dedicado sin
  ventana y relay UDP con salas por código.
- **Fase 10 cerrada:** interfaz localizada en español e inglés, ajustes de escalado, modo daltónico,
  subtítulos, volúmenes y remapeo de teclas, y auditoría de accesibilidad medida sobre las pantallas
  reales.
- **Fase 11 cerrada:** campaña de ocho misiones, tutorial de cinco escenarios, editor de mapas con
  documento versionado y repeticiones locales, con auditoría de cierre y recorrido completo.
- **Fase 12 cerrada:** arte generado por código y medido, con paleta por era y civilización, clima e
  iluminación atados al tick, modelos y LOD de las quince eras, animaciones, música adaptativa y
  efectos.
- **Fase 14 cerrada:** cierre gráfico realista, con los diez pasos del prompt entregados y medidos: norma visual y
  validador de assets, materiales PBR por código, terreno con splatmapping, agua con oleaje y vegetación con
  viento, unidades y edificios con figura humana y animación articulada, iluminación con ciclo de día atado al
  tick, efectos de batalla con huellas, cráteres y persistencia, y HUD medido contra el arte real. El recorrido
  completo con sus medidas está en `docs/progreso/fase_14.md` y la revisión de cierre en
  `docs/progreso/fase_14_entregado.md`. Quedan dos límites declarados: la niebla volumétrica y el SDFGI de Alto y
  Ultra no se pueden ver ni medir sin GPU, y la parrilla de capturas por bioma, preset y era no existe.
- **Fase 13 abierta.** Ver el detalle en `docs/progreso/fase_13.md`. El 24 de diciembre se corrigió el
  defecto crítico que congelaba la IA: los aldeanos que agotaban un nodo con carga encima quedaban
  parados para siempre y la economía se moría. Está localizado, corregido, con prueba de regresión y
  medido antes y después. El mismo día se corrigió un segundo bloqueo: la IA elegía una unidad de legado
  que no podía pagar y, al fallar la validación, no entrenaba ninguna otra, así que su ejército se
  congelaba en dos unidades y nunca atacaba. Sigue abierta porque las partidas del banco todavía no se
  resuelven por eliminación y porque el tiempo de cuadro no se ha medido en una GPU real.

## Lo que sigue abierto

1. **Balance con partidas resueltas.** La IA ya forma ejército y combate: en una partida de 20000
   ticks hubo primer ataque en el tick 9531 y 7 bajas. Pero el rival no cae dentro del tope y el
   resultado queda en tablas por bajas. Falta ajustar con mediciones el ritmo de la agresión y el coste
   de las eras, y repetir el banco hasta tener ganadores para publicar winrates por civilización y
   duración media.
2. **Rendimiento en hardware real.** La simulación cumple de sobra, pero el tiempo de cuadro solo se
   midió con renderizado por software (3 a 4 cuadros por segundo en partida real). Sin GPU en la
   máquina de medida, el objetivo de cuadros por segundo no se puede dar por cumplido.
3. **Salto visual realista: cerrado en la fase 14.** El pipeline PBR, el terreno por capas, las unidades y
   edificios con figura humana, la iluminación atada al tick y los efectos persistentes están entregados y
   medidos; el arte sigue siendo generado por código, que es la norma del proyecto. Lo que no se puede cerrar
   aquí es la niebla volumétrica y el SDFGI de Alto y Ultra, que piden una GPU con el renderizador Forward+.
4. **Resolución y presets gráficos.** Ya existen los presets `LOW`/`MEDIUM`/`HIGH`/`ULTRA` con presupuestos de 8–16 GB RAM y 2–4 GB VRAM (`GraphicsQuality.PRESET_SPECS`), persistencia en `GameSettings`, selector en `SettingsScreen`, aplicación en `main_screen.gd`, `SceneryField` (densidad MultiMesh), `TerrainView` (normales y sombreado PBR por píxel) y `WeatherView` (respeta el preset para no reactivar niebla en `LOW`).
  Ya se añadió el selector de resolución (`1280×720`, `1600×900`, `1920×1080`, `2560×1440`) y modo de ventana (`windowed`, `borderless`, `fullscreen`) con persistencia en `GameSettings` y aplicación segura en `DisplayServer` (con guardia `headless`), se corrigieron dos errores de paréntesis en `SettingsScreen` y se añadieron pruebas unitarias en `test_weather.gd` y `test_graphics.gd`, quedando pendiente únicamente la medición de FPS en GPU real.
   
5. **Lanzamiento.** Windows y Linux están documentados como Release v0.1.0 con instrucciones. Falta
   macOS, que necesita sus plantillas y una máquina o CI de macOS, y la firma de código.
6. **Relay y NAT.** El relay no atraviesa NAT cerrado: reenvía al puerto del anfitrión, así que este
   debe ser alcanzable desde el relay. Está documentado en `docs/12_red_y_conectividad.md`.

## Siguiente paso exacto

La fase gráfica (14) está cerrada: sus bloques D a I del registro de cierre están en cerrado. Lo que queda del
proyecto no es gráfico: los bloques B (rendimiento medido y presupuestos), C (resolución y presets), J
(jugabilidad pendiente), K (empaquetado y entrega) y L (auditoría final), más el bloque A, que sigue en curso.
Seguir `docs/27_prompt_cierre_total.md` desde el bloque 2: el bloque 1, el defecto de los aldeanos
ociosos, y el bloqueo del ejército de la IA ya están cerrados y documentados en
`docs/progreso/fase_13.md`. El bloque 2 pide conseguir
partidas que se resuelvan y publicar el informe de balance con ganadores. No rehagas la corrección de
recolección ni la prueba de regresión `game/tests/test_villager_carry.gd`, que ya fijan el
comportamiento correcto.

## Convenciones que hay que mantener

- Commits en español con Conventional Commits y el trailer
  `Co-authored-by: Perplexity <noreply@perplexity.ai>`.
- La simulación es determinista: nada de relojes, aleatoriedad global ni presentación en
  `scripts/sim`; las matemáticas usan `Fixed` con escala 1000 y los ticks van a 20 Hz.
- Todo lo que afecte al estado se prueba, y cada fase se documenta en `docs/progreso` antes de
  cerrarla.
