# Estado del proyecto y guía para continuar

Este documento resume dónde está el proyecto, cómo comprobarlo y qué falta, para poder retomarlo
desde otra sesión sin depender del historial de conversación.

## Dónde está cada cosa

- Especificación: `PROMPT_MAESTRO.md` y `docs/` (eras, civilizaciones, arquitectura, plan).
- Juego: `game/` con Godot 4.8. La simulación está en `game/scripts/sim`, los datos en
  `game/scripts/data`, los comandos y el estado en `game/scripts/core`, la red en
  `game/scripts/net` y la interfaz en `game/scripts/presentation`.
- Progreso por fase: `docs/progreso/` contiene las fases 2 a 9 y `fase_11.md` como
  avance parcial de campaña.
- Continuación autónoma: `docs/26_prompt_autonomo_fases_siguientes.md`.
- Propuesta gráfica exploratoria: `docs/16_direccion_grafica_fotorrealista.md`; la dirección vigente
  sigue siendo `docs/08_graficos_arte_audio.md`.
- Pruebas: `game/tests`, ejecutadas por `game/tests/run_tests.gd` en CI.

## Cómo comprobar que todo está sano

```
cd game
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://scripts/tools/check_architecture.gd
```

La suite rápida suma 1584 comprobaciones sin fallos y la comprobación de arquitectura revisa 16
archivos de `scripts/sim`; prohíbe nodos, presentación, aleatoriedad global y relojes del sistema. La
CI de GitHub ejecuta lo mismo en cada push a `main`.

La prueba de larga duración del multijugador se ejecuta aparte y tarda unos diez minutos:

```
godot --headless --path game --script res://tests/soak_network.gd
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

En esta máquina da unos 13,7 ms por tick con 201 entidades, muy por debajo de los 50 ms que exige
la frecuencia de 20 Hz, así que hay margen de sobra antes de optimizar. La medida depende del
equipo, por eso no forma parte de la suite de CI.

Las descargas del juego se compilan con las plantillas de exportación de Godot 4.8 instaladas:

```
GODOT_BIN=godot bash game/build_releases.sh
```

Deja en `build/` los zips de Windows y Linux, que son los que se publican como Release en GitHub.
La versión 0.1.0 está publicada con ambos ejecutables y la guía del jugador en
`docs/LEEME_juego.md`. El ejecutable de Linux se comprobó arrancando y dibujando el menú principal.

La sala multijugador se abre como escena propia:

```
godot --path game res://scenes/main_menu.tscn   # menú principal
# o directamente: godot --path game res://scenes/multiplayer/lobby.tscn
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
- Fase 9 completa: contraseña de sala en el saludo, apertura de puerto UPnP sin bloquear la partida,
  diagnóstico de conectividad con estados y consejos, servidor dedicado sin ventana con
  configuración validada y registro rotado, y relay UDP con salas por código, sesión por jugador y
  límite de ancho de banda probado con paquetes reales. La guía está en
  `docs/12_red_y_conectividad.md`.

## Avances parciales

- Gráficos, base parcial: `GraphicsQuality` activa oclusión ambiental, luz indirecta, brillo, niebla
  de profundidad y ajuste de color moderados sobre Godot 4.8 oficial. No usa el fork Mariner, no
  carga assets y no es el overhaul fotorrealista; la propuesta completa sigue sin adoptarse en
  `docs/16_direccion_grafica_fotorrealista.md`.
- Fase 11, campaña, no completada: ya existe una base jugable desde el menú principal con selección
  de misión, briefing, partida 3D, objetivos deterministas, victoria o derrota, reintento limpio,
  vuelta a la campaña y progreso guardado solo al ganar. Las ocho misiones están definidas y
  encadenadas desde `primeros_pasos` hasta `la_marea_de_polvora`. El tutorial añade cinco escenarios
  encadenados con progreso propio y reutiliza la misma selección, partida y evaluación de objetivos.
  El editor de mapas ya tiene un documento editable con guardado versionado, validación e interfaz
  conectada al menú. Las repeticiones locales ya guardan configuración y comandos por tick desde el
  menú de pausa, se listan y reproducen desde el menú principal sobre `MainScreen`, y exigen el mismo
  hash final; la grabación sigue limitada a la partida local. Falta la auditoría de cierre de la Fase
  11. Ver `docs/progreso/fase_11.md`.

## Qué falta y por dónde seguir

1. Fase 10, interfaz y accesibilidad: pantallas de menú completas, interfaz de partida completa,
   tooltips con desglose, remapeo de teclas, escalado, modo daltónico, subtítulos y localización
   español e inglés. Ya están hechos en `LobbyScreen` los huecos de IA con dificultad y
   civilización, el campo de contraseña y el chat de la partida, la pantalla de ajustes con escala, modo daltónico,
   audio, subtítulos y remapeo de teclas, y los tooltips con desglose de costes de `CostReport` el diagnóstico de conectividad dentro de la sala y las marcas sobre el mapa (ping con la tecla G,
   viajan por la red y se dibujan en el minimapa); el menú principal con Jugar, Multijugador, Ajustes y Salir; la pausa dentro de la partida con
   Continuar, Ajustes y Volver al menú, el panel de selección con nombre, vida, ataque y carga, la barra de recursos con población y la tarjeta de órdenes
   (`CommandCard`) que lista lo que produce el edificio seleccionado, con su coste ajustado por civilización, su tooltip y el botón que encola la unidad;
   la localización con `Locale` (catálogo español e inglés, idioma en los ajustes y menú principal, pausa, HUD, barra de recursos y tarjeta de órdenes ya traducidos;
   los textos internos de la pantalla de ajustes y los nombres de unidades y edificios siguen en español), el menú de construcción con `BuildCommand`
   (valida civilización, recursos y terreno, cobra el coste y coloca el edificio; la obra se crea terminada, ver `docs/decisiones.md`) y falta el resto de la fase.
2. Conectar la sala con la partida visible: hecho. Al empezar la partida, `LobbyScreen` entrega la
   sesión con `MatchHandoff` y cambia a `scenes/multiplayer/network_match.tscn`, donde
   `NetworkMatchScreen` hereda la presentación de la partida local y dibuja el `GameState` de
   `NetworkMatch`, manda las órdenes por la sesión de bloqueo y muestra el chat y las marcas del
   equipo. La prueba de ocho clientes ya pasa sobre ENet real (`game/tests/run_enet_many.sh`, en la
   CI): los ocho procesos llegan al tick 160 con el mismo hash y sin desincronizaciones. Al montarla
   se corrigió un fallo grave: el anfitrión reenviaba los lotes de un cliente con el identificador del
   anfitrión, así que los demás los descartaban y la partida se congelaba en el tick 4 en cuanto había
   tres o más jugadores; ahora cada cliente toma el jugador que declara el paquete reenviado y el
   anfitrión solo reenvía lo que ha aceptado. La cámara de la partida ya se abre sobre el centro
   urbano del jugador local con el tamaño real del mapa, así que en red enfoca al jugador correcto.
   La reconexión desde la interfaz ya está: si la conexión cae, `DisconnectPanel` avisa y ofrece
   volver a entrar; `MatchReconnect` prepara una sesión nueva con el token heredado y la pantalla
   repite la conexión, recibe el historial y recarga la partida al día. La prueba de reconexión de
   la CI usa ese mismo camino.
3. IA verificada de extremo a extremo: las cinco dificultades juegan partidas largas sin comandos
   ilegales, respetan el determinismo y rinden en orden creciente (aldeanos 8, 10, 12, 14 y 16 a los
   3000 ticks en la prueba `IA: cada dificultad rinde más que la anterior`). Al comprobarlo se
   corrigieron fallos de fondo que dejaban la economía parada: el campamento inicial no tenía ninguna
   fuente de comida, los aldeanos perseguían todos el mismo recurso, la IA atacaba nodos de recurso
   como si fueran enemigos, metía aldeanos en el ejército, no construía casas ni ahorraba para la
   siguiente era y encolaba investigaciones que luego se rechazaban. Además se ajustó la recolección
   del aldeano (12 ticks por unidad y 12 de carga) porque con los valores anteriores ninguna
   civilización llegaba a la era 2 dentro de una partida. Ver `docs/decisiones.md`.
4. Fase 11 pendiente de auditoría de cierre: campaña, tutorial, editor de mapas y repeticiones
   locales ya están conectados y probados. Después, avanzar con arte y audio y las fases del prompt
   maestro de jugabilidad (emparejamiento 1v1 a 8v8 y FFA, veinte mapas o más, recalibración de
   costes).
5. Sistemas que hoy son datos sin mecánica: construcción y colocación de edificios (bloquea los
   edificios únicos, varias bonificaciones y el gestor de construcción de la IA), reglas especiales
   de civilización, tecnologías únicas, proyectiles visuales, barras de vida y menú de construcción.
6. Lanzamiento: Windows y Linux ya están publicados como Release v0.1.0 con instrucciones. Falta
   macOS (necesita sus plantillas de exportación y una máquina o CI de macOS), firma de código y
   una revisión de los textos de la ficha de la tienda si algún día se publica fuera de GitHub.
7. El relay no atraviesa NAT cerrado: reenvía al puerto del anfitrión, así que este debe ser
   alcanzable desde el relay. Está documentado en `docs/12_red_y_conectividad.md`; superarlo
   exigiría un transporte propio en lugar de ENet.

## Siguiente paso exacto

Auditar el cierre de la Fase 11 con la campaña, el tutorial, el editor de mapas y las repeticiones
locales ya entregados, sin crear otra campaña ni otro controlador de partida. Revisar el recorrido
completo, las pruebas, la arquitectura y la documentación antes de marcar la fase como terminada. No
rehacer `CampaignScreen`, `CampaignMissionScreen`, `MapEditorScreen`, `MainScreen`, el evaluador ni
el multijugador existentes.

## Convenciones que hay que mantener

- Commits en español con Conventional Commits y el trailer
  `Co-authored-by: Perplexity <noreply@perplexity.ai>`.
- La simulación es determinista: nada de relojes, aleatoriedad global ni presentación en
  `scripts/sim`; las matemáticas usan `Fixed` con escala 1000 y los ticks van a 20 Hz.
- Todo lo que afecte al estado se prueba, y cada fase se documenta en `docs/progreso` antes de
  cerrarla.
