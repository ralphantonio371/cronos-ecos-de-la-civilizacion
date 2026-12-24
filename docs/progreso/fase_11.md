# Fase 11 — Campaña (cerrada)

Estado: cerrada. La auditoría de cierre y el recorrido por la interfaz de principio a fin están
medidos y pasan. La campaña tiene las ocho
misiones definidas y encadenadas, el tutorial cinco escenarios jugables, el editor de mapas tiene
documento, validación e interfaz conectada al menú y las repeticiones ya se guardan, listan y
reproducen desde la interfaz sobre la presentación local existente. La auditoría de cierre mide las
cadenas, la construcción determinista de cada misión y el editor, el recorrido por la interfaz va
desde elegir misión hasta ver el resultado y volver, y todo pasa. No se sustituyó la escena de
partida ni el controlador existentes y el multijugador no cambió.

## Auditoría de cierre medida

`game/scripts/tools/audit_campaign.gd` mide de punta a punta lo que no se puede afirmar mirando
solo las pruebas unitarias: recorre las misiones reales del repositorio y comprueba la cadena
completa, la construcción de cada partida y el editor. Se ejecuta con
`godot --headless --path . --script res://scripts/tools/audit_campaign.gd` y devuelve 0 si todo
cumple o 1 si algo falla.

Medición con el repositorio en este estado:

- **Campaña:** 8 misiones, 0 errores de validación y las 8 alcanzables desde la primera siguiendo
  los prerrequisitos. Se usan 3 tipos de condición de objetivo, todos declarados por el catálogo.
- **Tutorial:** 5 escenarios, 0 errores de validación y los 5 alcanzables desde el primero. Se usan
  5 tipos de condición de objetivo, todos declarados.
- **Construcción determinista:** 26 construcciones de partida verificadas (cada una de las 13
  misiones y escenarios construida dos veces por separado), con el mismo hash de estado en las dos
  construcciones de cada misión. Ninguna quedó vacía.
- **Editor de mapas:** un mapa generado de 64x64 (4096 celdas, 4 puntos de inicio) valida, se
  guarda y se vuelve a cargar con el mismo contenido, y al convertirlo a `MapDef` conserva tamaño y
  puntos de inicio.

Las repeticiones no se miden en esta auditoría porque su ciclo completo (codificar, decodificar,
cargar, reejecutar y comparar el hash final) ya está cubierto por `game/tests/test_replay.gd`, que
se ejecuta dentro de la suite completa y pasa.

## Recorrido por la interfaz medido

`game/scripts/tools/audit_campaign_flow.gd` impulsa la interfaz real, no una maqueta: instancia la
escena de campaña, pulsa los mismos botones que un jugador y comprueba el estado en cada paso. Se
ejecuta con render real bajo Xvfb y Mesa por software, porque la interfaz necesita medir y dibujar:

```
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 \
  --resolution 1920x1080 --script res://scripts/tools/audit_campaign_flow.gd -- --salida=/tmp/flujo
```

Medición con el repositorio en este estado:

- 8 misiones listadas en la pantalla de campaña.
- Pulsar la primera misión abre el informe de misión: sí.
- El informe ofrece el botón de empezar y pulsarlo abre la pantalla de partida: sí.
- La misión entregada existe en los datos y construye partida determinista: sí.
- El panel de resultado se muestra con el botón de volver a la campaña y ese botón emite la señal
  correspondiente: sí.
- El progreso de la misión se guarda y se relee con la misión recordada: sí.
- Pasos del recorrido verificados: 7. Resultado: OK.

Capturas tomadas en ese mismo recorrido, en `docs/capturas/fase_11/`:

- `1_seleccion.png`: la pantalla de campaña con las ocho misiones.
- `2_briefing.png`: el informe de misión abierto tras pulsar la primera misión.
- `3_partida.png`: la pantalla de partida abierta al empezar la misión.
- `4_resultado.png`: el panel de resultado con el botón de volver a la campaña.

La evaluación de objetivos y la prioridad de la victoria sobre la derrota no se vuelven a medir en
esta auditoría porque ya están cubiertas por `game/tests/test_campaign.gd` dentro de la suite; aquí
se comprueba lo que solo se puede ver con la interfaz en marcha, que es que el recorrido se completa
y que el resultado se muestra y devuelve a la campaña.

## Qué se hizo

- **Datos de campaña.** `CampaignData` contiene las misiones como diccionarios de GDScript, igual
  que el resto de datos del proyecto, y `CampaignMissionDef` los normaliza y valida. Las ocho
  misiones están definidas y encadenadas por sus prerrequisitos, desde `primeros_pasos` hasta `la_marea_de_polvora`;
  reutilizan la misma escena y el mismo controlador sin duplicarlos.
- **Validación sin cierres.** Una misión inválida se descarta con un diagnóstico que identifica
  misión y campo, y la pantalla de campaña sigue abriendo. Se validan identificadores, orden,
  prerrequisitos, traducciones ES/EN, mapa, jugadores, civilización y era, dificultad de IA,
  posiciones de inicio, recursos, entidades y condiciones de objetivos y derrota.
- **Construcción determinista.** `CampaignMatchBuilder` reutiliza `MapGenerator`, `GameState` y
  `Spawner` para crear el mundo de la misión. La misma definición produce el mismo estado inicial,
  con los jugadores, recursos, edificios, unidades y nodos indicados por los datos.
- **Objetivos sobre la simulación.** `CampaignRuntime` evalúa condiciones sobre el estado
  determinista en cada tick avanzado: recursos en banco, número de edificios y número de unidades.
  No depende del reloj real, de los cuadros renderizados ni del idioma de la interfaz. Si victoria y
  derrota coinciden en el mismo tick, la victoria tiene prioridad; la decisión está implementada y
  probada.
- **Partida de campaña.** `CampaignMissionScreen` hereda de `MainScreen` y solo sustituye el mundo,
  los jugadores y el arranque de la simulación. Reutiliza el HUD, la cámara, la presentación 3D y los
  sistemas existentes, añade los cerebros de IA de la misión y detiene el bucle al obtener un
  resultado. Al reintentar se reconstruye la escena y el estado inicial, sin arrastrar objetivos,
  eventos ni progreso de la partida anterior.
- **Progreso.** `CampaignProgress` guarda un archivo versionado en `user://campaign_progress.json`.
  Solo se marca una misión al ganar, nunca al perder o abandonar. Un archivo dañado se aparta como
  `.corrupt`, no impide abrir la campaña y no aporta misiones completadas. El tutorial usa
  `user://tutorial_progress.json`, también versionado y separado del progreso de campaña.
- **Tutorial.** `CampaignData` mantiene un catálogo independiente de cinco escenarios encadenados:
  moverse, recolectar, construir, combatir y avanzar de era. `CampaignScreen` reutiliza la misma
  interfaz mediante `catalog = &"tutorial"` y `CampaignMissionScreen` usa el mismo controlador y la
  misma partida; solo cambian el catálogo, el progreso y la vuelta a la selección. El objetivo
  `era_at_least` se evalúa sobre el estado determinista, sin depender del reloj ni de la interfaz.
- **Editor de mapas (núcleo).** `MapEditorDocument` guarda un mapa editable con terreno y puntos de
  inicio en un JSON versionado de `user://`. Valida tamaño, tipos de celda, número de inicios,
  duplicados y transitabilidad, y convierte a `MapDef` para reutilizar la simulación y la vista. Un
  archivo ausente no es corrupción; un JSON dañado, una versión desconocida o un terreno inválido
  dejan diagnóstico y no cierran la aplicación.
- **Editor de mapas (interfaz).** `MapEditorScreen` y `MapEditorView` se abren desde el botón Editor
  del menú principal y usan `MapEditorDocument` sin duplicar la simulación. La vista pinta el terreno
  con los colores de `TerrainView`, permite elegir agua, arena, hierba, bosque, roca u oro y colocar
  o quitar puntos de inicio; los botones Nuevo mapa, Cargar, Guardar y Validar muestran el estado o
  los diagnósticos dentro de la pantalla. Un archivo dañado no cierra el juego: deja el mensaje y el
  botón Nuevo mapa sigue disponible.
- **Repeticiones (núcleo).** `ReplayDocument` guarda en un archivo binario versionado el tipo y los
  bytes de la configuración inicial, el checksum del mapa, la frecuencia de simulación, el tick y el
  hash finales y los comandos con su tick; no guarda posiciones ni entidades. `ReplayPlayer`
  reconstruye la partida con `MatchConfig` y `MatchBuilder`, reejecuta los comandos sobre los mismos
  sistemas y compara el hash final. Un archivo ausente, vacío, truncado, con versión desconocida,
  checksum distinto, comandos inválidos o hash divergente deja un diagnóstico localizado y no cierra
  el juego.
- **Repeticiones (interfaz).** La partida local ofrece Guardar repetición en el menú de pausa y el
  menú principal abre un navegador de archivos `.crn` con validación y diagnóstico por entrada.
  `ReplayScreen` reutiliza `MainScreen` para mostrar el mundo, el HUD, la cámara y el minimapa, sin
  añadir un `GameLoop` a la escena: `ReplayPlayer` es el único que avanza el estado y la entrada de
  la presentación no puede añadir órdenes. La reproducción permite pausa, velocidades 1×, 2×, 4× y
  8×, salto de tick, cambio de perspectiva y comprobación del hash final. Al guardar se excluyen las
  órdenes que todavía están en la cola con un tick futuro, porque aún no forman parte del estado
  alcanzado. La grabación sigue limitada a la partida local; campaña y red no se alteran.
- **Interfaz.** El menú principal abre Jugar, Tutorial, Campaña, Editor, Repeticiones, Multijugador,
  Ajustes y Salir; `CampaignScreen` lista misiones válidas, bloquea las que dependen de otra y abre un briefing
  con objetivos y derrota. El panel de objetivos, el panel de resultado y los botones de reintentar o
  volver a la campaña o al tutorial se ajustan al espacio disponible y usan desplazamiento cuando la
  escala de interfaz reduce el alto lógico.
- **Localización.** Todos los textos nuevos de menú, editor, campaña, tutorial, briefing, objetivos y
  resultado están en español e inglés; las claves de misión y los diagnósticos del editor también
  pasan por la localización correspondiente.
- **Traspaso de un solo uso.** `CampaignLauncher` entrega la misión seleccionada a la escena
  jugable una sola vez, sin compartir estado con la selección ni con una partida anterior.

## Pruebas

- `test_campaign.gd` cubre datos válidos y ordenados, la cadena de desbloqueo de las ocho misiones,
  paridad de claves ES/EN, rechazo de una definición inválida sin catálogo parcial, prerrequisito
  inexistente, construcción repetible y entidades iniciales, objetivos deterministas, prioridad de
  victoria sobre derrota, derrota por pérdida del centro urbano, progreso versionado, recuperación de
  archivo dañado y traspaso de misión de un solo uso. Para el tutorial comprueba el catálogo
  separado, los cinco escenarios y su cadena, el progreso propio, la construcción determinista del
  escenario de combate y el objetivo de era. Además construye de forma repetible las ocho misiones y
  los cinco escenarios del tutorial, compara sus hashes y comprueba que cada misión expone todos sus
  objetivos.
- `test_map_editor.gd` cubre la generación determinista del documento, la edición de terreno, los
  límites de los puntos de inicio, la conversión repetible a `MapDef`, el guardado y la carga
  versionados y el diagnóstico de JSON dañado, versión desconocida o terreno inválido.
- `test_replay.gd` cubre la serialización estable, el guardado y la carga versionados, la
  reconstrucción determinista, el avance, el retroceso y la comparación del hash final, además del
  diagnóstico de archivo vacío, truncado, versión desconocida, bytes sobrantes, configuración no
  soportada, comando fuera del final, checksum de mapa distinto y hash divergente. También comprueba
  que el guardado excluye órdenes todavía en cola y que el traspaso de la interfaz es de un solo uso.
- La suite completa actual suma 1680 comprobaciones sin fallos; incluye las pruebas de seguridad de red,
  la base de presentación y la cobertura determinista de todas las misiones y escenarios. La comprobación
  de arquitectura revisa 16 archivos de `scripts/sim` sin violaciones.
- Se recorrió la escena real desde el menú normal: menú principal, Campaña, primera misión,
  introducción, partida, victoria con órdenes normales de recolección, construcción y
  entrenamiento, reintento con estado inicial limpio, vuelta a la campaña y desbloqueo de la
  segunda misión. También se abrió la segunda misión desde la interfaz.
- Se revisaron capturas de la selección, el briefing, los objetivos y el resultado a escala normal y
  al 200 % para comprobar que no hay textos ni botones recortados. La pantalla de selección del
  tutorial y su acceso desde el menú también se revisaron al 100 % y al 200 %; el contenido largo
  queda dentro de un área desplazable. El editor de mapas y el nuevo botón del menú se revisaron al
  100 % y al 200 %: la paleta, las acciones, el mapa y el panel de estado caben sin recortes, y el
  menú conserva el desplazamiento para los botones que no entran en el alto lógico. El navegador de
  repeticiones, los controles de reproducción y el menú de pausa con Guardar repetición se revisaron
  también al 100 % y al 200 %: las tarjetas válidas y dañadas, el estado, los botones y la velocidad
  caben sin recortes; el menú principal mantiene su desplazamiento con la nueva entrada.
- La reproducción se ejercitó sobre las escenas reales: avance por tiempo de presentación, pausa,
  salto de tick, reconstrucción al retroceder, cambio de perspectiva, comprobación del hash final y
  diagnóstico de archivo dañado. Una orden enviada a la presentación no cambió el estado ni entró en
  la repetición.

## Límites conocidos

- La campaña no incluye un sistema de diálogos; los briefings son texto de misión. El arte y las
  escenas siguen usando la presentación provisional existente.
- Las repeticiones se limitan a la partida local. La campaña y las partidas en red no se graban para
  no alterar su flujo ni el multijugador.
- No se publicó ninguna Release nueva ni se cambió el multijugador, la escaramuza, la LAN o el modo
  online.
- El recorrido automático de la auditoría de flujo cubre la campaña; el tutorial comparte la misma
  pantalla, el mismo controlador y el mismo panel de resultado, y su catálogo y su progreso están
  cubiertos por `test_campaign.gd`, pero no tiene una captura propia del recorrido.
