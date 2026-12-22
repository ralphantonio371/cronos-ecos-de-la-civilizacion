# Estado del proyecto y guía para continuar

Este documento resume dónde está el proyecto, cómo comprobarlo y qué falta, para poder retomarlo
desde otra sesión sin depender del historial de conversación.

## Dónde está cada cosa

- Especificación: `PROMPT_MAESTRO.md` y `docs/` (eras, civilizaciones, arquitectura, plan).
- Juego: `game/` con Godot 4.8. La simulación está en `game/scripts/sim`, los datos en
  `game/scripts/data`, los comandos y el estado en `game/scripts/core`, la red en
  `game/scripts/net` y la interfaz en `game/scripts/presentation`.
- Progreso por fase: `docs/progreso/fase_00.md` a `docs/progreso/fase_08.md`.
- Pruebas: `game/tests`, ejecutadas por `game/tests/run_tests.gd` en CI.

## Cómo comprobar que todo está sano

```
cd game
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://scripts/tools/check_architecture.gd
```

La suite rápida suma 954 comprobaciones sin fallos y la comprobación de arquitectura prohíbe en
`scripts/sim` los nodos, la presentación, la aleatoriedad global y los relojes del sistema. La CI
de GitHub ejecuta lo mismo en cada push a `main`.

La prueba de larga duración del multijugador se ejecuta aparte y tarda unos diez minutos:

```
godot --headless --path game --script res://tests/soak_network.gd
```

Las pruebas de red con procesos reales se lanzan desde la raíz del repositorio:

```
GODOT_BIN=godot bash game/tests/run_enet_e2e.sh
GODOT_BIN=godot bash game/tests/run_enet_reconnect.sh
```

La sala multijugador se abre como escena propia:

```
godot --path game res://scenes/multiplayer/lobby.tscn
```

Para una captura de la interfaz:

```
timeout 240 xvfb-run -a -s "-screen 0 1600x900x24" env LIBGL_ALWAYS_SOFTWARE=1 godot --path . \
  --rendering-method gl_compatibility --resolution 1600x900 --demo --captura=/tmp/captura.png
```

## Fases terminadas

- Fases 0 a 6 completas: proyecto, núcleo determinista, mapa y movimiento, economía, combate y
  visión, eras y tecnologías, y civilizaciones con extinción y legado.
- Fase 7 completa: paquetes binarios, bloqueo determinista, hashes, sala de espera con interfaz,
  descubrimiento UDP, transporte ENet entre procesos reales, configuración compartida, construcción
  determinista del mundo, coordinador de partida y reconexión con reconstrucción por historial. La
  prueba de ocho clientes durante treinta minutos simulados pasa sin desincronizaciones, y las
  pruebas de CI juegan sobre ENet real y reconectan un cliente con hash coincidente.
- Fase 8 completa: IA determinista con economía, producción, tecnología, eras, ejército y
  exploración; cinco dificultades sin trampas; configuración con huecos de IA y su dificultad; el
  anfitrión ejecuta los cerebros y difunde sus lotes por el bloqueo determinista, con cliente
  sincronizado en la prueba de red. Ocho cerebros conviven en una partida y dos ejecuciones con la
  misma semilla terminan con el mismo hash.

## Qué falta y por dónde seguir

1. Fase 9, multijugador online: relevo cuando el anfitrión no es accesible directamente, apertura
   de puerto UPnP, servidor dedicado headless y pruebas de dos procesos a través de internet o de
   un relay local. La base LAN y el bloqueo determinista ya están probados y no deben cambiarse.
2. Exponer los huecos de IA en `LobbyScreen`: botón para añadir una IA, selector de dificultad,
   mostrarla en la lista de jugadores y pasarla a `MatchConfig`. La configuración, la serialización
   y la ejecución en red ya funcionan; solo falta el control de interfaz.
3. Conectar la sala con la partida visible: hoy `LobbyScreen` muestra el estado de la partida en
   red, pero la vista 3D sigue siendo la partida local de `main_screen`. El camino natural es
   extraer la presentación para que dibuje un `GameState` de `NetworkMatch` y reutilizarla en los
   dos modos.
4. Chat y pings en la interfaz. El chat ya viaja y se prueba por red; falta la caja de texto y el
   botón de ping.
5. Fases siguientes del plan: interfaz completa, campaña y arte, más las fases del prompt maestro
   de jugabilidad (emparejamiento 1v1 a 8v8 y FFA, mapas, recalibración de costes).
6. Sistemas que hoy son datos sin mecánica: construcción y colocación de edificios (bloquea los
   edificios únicos, varias bonificaciones y el gestor de construcción de la IA), reglas especiales
   de civilización, tecnologías únicas, proyectiles visuales, barras de vida y menú de construcción.

## Convenciones que hay que mantener

- Commits en español con Conventional Commits y el trailer
  `Co-authored-by: Perplexity <noreply@perplexity.ai>`.
- La simulación es determinista: nada de relojes, aleatoriedad global ni presentación en
  `scripts/sim`; las matemáticas usan `Fixed` con escala 1000 y los ticks van a 20 Hz.
- Todo lo que afecte al estado se prueba, y cada fase se documenta en `docs/progreso` antes de
  cerrarla.
