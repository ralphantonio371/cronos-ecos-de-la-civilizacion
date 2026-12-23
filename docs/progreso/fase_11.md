# Fase 11 — Campaña (avance parcial, no completada)

Estado: avance parcial. La campaña tiene las ocho misiones definidas y encadenadas, el tutorial
cinco escenarios jugables, el editor de mapas tiene documento, validación e interfaz conectada al
menú y el núcleo de repeticiones ya guarda, carga y reproduce una partida con el mismo hash final.
La Fase 11 todavía no está terminada: falta conectar las repeticiones con la interfaz jugable. No se
sustituyó la escena de partida ni el controlador existentes y el multijugador no cambió.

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
  el juego. La interfaz y la grabación desde una partida quedan pendientes.
- **Interfaz.** El menú principal abre Jugar, Tutorial, Campaña, Editor, Multijugador, Ajustes y
  Salir; `CampaignScreen` lista misiones válidas, bloquea las que dependen de otra y abre un briefing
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
  escenario de combate y el objetivo de era.
- `test_map_editor.gd` cubre la generación determinista del documento, la edición de terreno, los
  límites de los puntos de inicio, la conversión repetible a `MapDef`, el guardado y la carga
  versionados y el diagnóstico de JSON dañado, versión desconocida o terreno inválido.
- `test_replay.gd` cubre la serialización estable, el guardado y la carga versionados, la
  reconstrucción determinista, el avance, el retroceso y la comparación del hash final, además del
  diagnóstico de archivo vacío, truncado, versión desconocida, bytes sobrantes, configuración no
  soportada, comando fuera del final, checksum de mapa distinto y hash divergente.
- La suite completa suma 1469 comprobaciones sin fallos; la comprobación de arquitectura revisa 15
  archivos de `scripts/sim` sin violaciones.
- Se recorrió la escena real desde el menú normal: menú principal, Campaña, primera misión,
  introducción, partida, victoria con órdenes normales de recolección, construcción y
  entrenamiento, reintento con estado inicial limpio, vuelta a la campaña y desbloqueo de la
  segunda misión. También se abrió la segunda misión desde la interfaz.
- Se revisaron capturas de la selección, el briefing, los objetivos y el resultado a escala normal y
  al 200 % para comprobar que no hay textos ni botones recortados. La pantalla de selección del
  tutorial y su acceso desde el menú también se revisaron al 100 % y al 200 %; el contenido largo
  queda dentro de un área desplazable. El editor de mapas y el nuevo botón del menú se revisaron al
  100 % y al 200 %: la paleta, las acciones, el mapa y el panel de estado caben sin recortes, y el
  menú conserva el desplazamiento para los botones que no entran en el alto lógico.

## Límites conocidos y siguiente paso

- La Fase 11 sigue incompleta: las ocho misiones, el tutorial, el editor de mapas y el núcleo de
  repeticiones están entregados, pero falta grabar y reproducir repeticiones desde la interfaz.
- La campaña no incluye un sistema de diálogos; los briefings son texto de misión. El arte y las
  escenas siguen usando la presentación provisional existente.
- No se publicó ninguna Release nueva ni se cambió el multijugador, la escaramuza, la LAN o el modo
  online.
- El recorrido jugable completo del tutorial se comprobará en la auditoría de cierre de la fase. El
  siguiente paso es conectar el núcleo de repeticiones con `MainScreen`, grabar las partidas locales
  y ofrecer reproducción, pausa, velocidades y salto de tick sin tocar el multijugador.
