# Estado del proyecto y guía para continuar

Este documento resume dónde está el proyecto, cómo comprobarlo y qué falta, para poder retomarlo
desde otra sesión sin depender del historial de conversación.

## Dónde está cada cosa

- Especificación: `PROMPT_MAESTRO.md` y `docs/` (eras, civilizaciones, arquitectura, plan).
- Juego: `game/` con Godot 4.8. La simulación está en `game/scripts/sim`, los datos en
  `game/scripts/data`, los comandos y el estado en `game/scripts/core`, la red en
  `game/scripts/net` y la interfaz en `game/scripts/presentation`.
- Progreso por fase: `docs/progreso/fase_00.md` a `docs/progreso/fase_07.md`.
- Pruebas: `game/tests`, ejecutadas por `game/tests/run_tests.gd` en CI.

## Cómo comprobar que todo está sano

```
cd game
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://scripts/tools/check_architecture.gd
```

La suite rápida suma 738 comprobaciones sin fallos y la comprobación de arquitectura prohíbe en
`scripts/sim` los nodos, la presentación, la aleatoriedad global y los relojes del sistema. La CI
de GitHub ejecuta lo mismo en cada push a `main`.

La prueba de larga duración del multijugador se ejecuta aparte y tarda unos diez minutos:

```
godot --headless --path game --script res://tests/soak_network.gd
```

Para una captura de la interfaz:

```
timeout 240 xvfb-run -a -s "-screen 0 1600x900x24" env LIBGL_ALWAYS_SOFTWARE=1 godot --path . \
  --rendering-method gl_compatibility --resolution 1600x900 --demo --captura=/tmp/captura.png
```

## Fases terminadas

- Fases 0 a 6 completas: proyecto, núcleo determinista, mapa y movimiento, economía, combate y
  visión, eras y tecnologías, y civilizaciones con extinción y legado.
- Fase 7 en curso: núcleo de red completo y probado (paquetes binarios, bloqueo determinista,
  hashes, sala de espera, descubrimiento UDP, transporte ENet, configuración compartida,
  construcción determinista del mundo y coordinador de partida). La prueba de ocho clientes
  durante treinta minutos simulados ya pasa con transporte simulado. Falta la interfaz de sala, el
  reparto de identificadores al empezar desde la interfaz, la reconexión y conectar ENet con
  `NetworkMatch` para jugar entre procesos reales.

## Qué falta y por dónde seguir

1. Interfaz de sala LAN: crear sala, listar salas descubiertas, unirse por IP, elegir civilización,
   marcar listo y arrancar. Debe usar `LobbyState`, `LanDiscovery`, `NetworkLink` y `NetworkMatch`.
2. Conectar `NetworkMatch` con `main_screen`: hoy la partida local arranca con `CivSelectScreen` y
   un mundo construido aparte. El camino natural es sustituir esa construcción por `MatchBuilder`
   con una configuración local, y añadir el modo red cuando haya sala.
3. Fase 8, IA: gestores de economía, ejército, construcción, exploración y era, con cinco
   dificultades sin trampas y comportamiento por civilización. La IA debe ser determinista y
   ejecutarse igual en todos los clientes.
4. Fases siguientes del plan: online, interfaz completa, campaña y arte, más las fases del prompt
   maestro de jugabilidad (emparejamiento 1v1 a 8v8 y FFA, mapas, recalibración de costes).
5. Sistemas que hoy son datos sin mecánica: construcción y colocación de edificios (bloquea los
   edificios únicos y varias bonificaciones), reglas especiales de civilización, tecnologías
   únicas, proyectiles visuales, barras de vida y menú de construcción.

## Convenciones que hay que mantener

- Commits en español con Conventional Commits y el trailer
  `Co-authored-by: Perplexity <noreply@perplexity.ai>`.
- La simulación es determinista: nada de relojes, aleatoriedad global ni presentación en
  `scripts/sim`; las matemáticas usan `Fixed` con escala 1000 y los ticks van a 20 Hz.
- Todo lo que afecte al estado se prueba, y cada fase se documenta en `docs/progreso` antes de
  cerrarla.
