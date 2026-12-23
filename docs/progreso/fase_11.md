# Fase 11 — Campaña (avance parcial, no completada)

Estado: avance parcial. La campaña tiene cinco misiones definidas y una base jugable de principio a
fin, pero la Fase 11 no está terminada: faltan las misiones 6 a 8, el tutorial de cinco escenarios,
el editor de mapas y las repeticiones reproducibles. No se sustituyó la escena de partida ni el controlador existentes y el
multijugador no cambió.

## Qué se hizo

- **Datos de campaña.** `CampaignData` contiene las misiones como diccionarios de GDScript, igual
  que el resto de datos del proyecto, y `CampaignMissionDef` los normaliza y valida. Las cinco
  primeras misiones están definidas y encadenadas por sus prerrequisitos, desde `primeros_pasos`
  hasta `la_puerta_de_bronce`; las misiones 3 a 5 reutilizan la misma escena y el mismo controlador
  sin duplicarlos.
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
  `.corrupt`, no impide abrir la campaña y no aporta misiones completadas.
- **Interfaz.** El menú principal abre Campaña; `CampaignScreen` lista misiones válidas, bloquea las
  que dependen de otra y abre un briefing con objetivos y derrota. El panel de objetivos, el panel de
  resultado y los botones de reintentar o volver a la campaña se ajustan al espacio disponible y
  usan desplazamiento cuando la escala de interfaz reduce el alto lógico.
- **Localización.** Todos los textos nuevos de menú, campaña, briefing, objetivos y resultado están
  en español e inglés; las claves de misión también pasan por el validador de campaña.
- **Traspaso de un solo uso.** `CampaignLauncher` entrega la misión seleccionada a la escena
  jugable una sola vez, sin compartir estado con la selección ni con una partida anterior.

## Pruebas

- `test_campaign.gd` añade 64 comprobaciones a la suite. Cubre datos válidos y ordenados, la cadena
  de desbloqueo de las cinco misiones, paridad de claves ES/EN, rechazo de una definición inválida
  sin catálogo parcial, prerrequisito inexistente, construcción repetible y entidades iniciales,
  objetivos deterministas, prioridad de victoria sobre derrota, derrota por pérdida del centro
  urbano, progreso versionado, recuperación de archivo dañado y traspaso de misión de un solo uso.
- La suite completa suma 1335 comprobaciones sin fallos; la comprobación de arquitectura revisa 15
  archivos de `scripts/sim` sin violaciones.
- Se recorrió la escena real desde el menú normal: menú principal, Campaña, primera misión,
  introducción, partida, victoria con órdenes normales de recolección, construcción y
  entrenamiento, reintento con estado inicial limpio, vuelta a la campaña y desbloqueo de la
  segunda misión. También se abrió la segunda misión desde la interfaz.
- Se revisaron capturas de la selección, el briefing, los objetivos y el resultado a escala normal y
  al 200 % para comprobar que no hay textos ni botones recortados.

## Límites conocidos y siguiente paso

- La Fase 11 sigue incompleta: hay cinco misiones de campaña de las ocho previstas, no hay tutorial,
  editor de mapas ni sistema de repeticiones.
- La campaña no incluye un sistema de diálogos; los briefings son texto de misión. El arte y las
  escenas siguen usando la presentación provisional existente.
- No se publicó ninguna Release nueva ni se cambió el multijugador, la escaramuza, la LAN o el modo
  online.
- El siguiente paso es continuar esta misma base: añadir las misiones 6 a 8 en `CampaignData` con
  sus textos ES/EN y pruebas de datos, y después completar el tutorial, el editor y las repeticiones
  de la Fase 11 sin crear una implementación paralela.
