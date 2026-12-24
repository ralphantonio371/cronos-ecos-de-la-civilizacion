# Fase 10 — Interfaz y accesibilidad (avance parcial, no completada)

Estado: avance parcial. La interfaz está localizada en español e inglés y el juego no tiene textos
sin traducir en las pantallas que ve el jugador; los ajustes cubren escalado, modo daltónico,
subtítulos, volúmenes y remapeo de teclas, y las unidades y edificios muestran su vida en la
partida. La Fase 10 no se marca terminada porque su auditoría de accesibilidad todavía no se hizo
con medidas: no hay comprobación de contraste ni de tamaño mínimo de texto, y eso es un criterio de
aceptación explícito del plan.

## Qué se hizo

- **Catálogo de textos.** `Locale` reúne 606 claves por idioma, con paridad comprobada por una
  prueba que falla si un idioma tiene una clave que le falta al otro. Todo texto nuevo de la
  interfaz pasa por ahí; no quedan cadenas fijas en las pantallas del jugador.
- **Nombres de datos traducidos al pintar.** Unidades, edificios, eras, tecnologías,
  civilizaciones, lemas, recursos y dificultades muestran su nombre en el idioma activo, pero los
  datos siguen guardando el español: la simulación, los hashes y las pruebas no dependen del idioma.
  Cada definición expone `localized_name()` y las civilizaciones además `localized_epithet()`.
- **Sala multijugador.** La pantalla completa (título, campos, botones, avisos, diagnóstico de
  UPnP, chat, lista de jugadores e IA) se armaba con texto fijo en español; ahora usa el catálogo,
  incluidos los mensajes con datos y el sufijo «(tú)».
- **Panel de era y selector de civilización.** Son las dos pantallas que quedaban sin localizar.
  El panel abrevia los recursos según el idioma y el selector usa el lema traducido de cada
  civilización.
- **Interfaz de partida.** El HUD describe recursos, edificios, combate y carga con textos del
  catálogo, y los avisos de civilización, era, red y el rótulo de información siguen el idioma.
- **Ajustes completos.** Escalado de interfaz, modo daltónico con cuatro paletas que cambian de
  verdad los colores de estado, volúmenes de música y efectos, subtítulos y remapeo de teclas. La
  pantalla está localizada y cada cambio se guarda y se recupera.
- **Vida visible.** `HealthBar` dibuja la vida sobre unidades y edificios con los colores de la
  paleta activa, de modo que el modo daltónico también alcanza a esta información.
- **Tooltips con desglose.** `CostReport` explica coste, motivo de bloqueo y desglose por recurso,
  y es la fuente de los tooltips de construcción, era e investigación.

## Lo que falta para cerrarla

- **Auditoría de accesibilidad con medidas.** Falta comprobar contraste de cada texto sobre su
  fondo, tamaño mínimo legible, navegación completa con teclado y comportamiento con escalado al
  200 %. Hoy hay soporte (escala, paletas, remapeo) pero no hay medición que lo respalde.
- **Mensajes de consola.** Los avisos que solo salen por consola (guardado de captura, campaña
  inválida) y las herramientas de servidor dedicado y relay siguen en español. No los ve el
  jugador en pantalla, así que quedaron fuera de esta fase.
- **Recorrido completo sin placeholders.** No hay `TODO` ni funciones vacías en los scripts, pero
  el recorrido de las quince eras con la interfaz final todavía no se grabó de principio a fin.

## Pruebas

- `game/tests/test_locale.gd` comprueba paridad de claves, formato y cambio de idioma.
- `game/tests/test_data_locale.gd` comprueba que el español de los datos no cambió, que las 186
  entradas visibles tienen los dos idiomas, que ningún lema quedó copiado del español y que los
  textos de pantalla y las abreviaturas cambian con el idioma.
- `game/tests/test_health_bar.gd` comprueba geometría, proporción y colores de la barra de vida.
- La suite completa cerró en 1680 comprobaciones y 0 fallos, y `check_architecture.gd` sigue sin
  violaciones.
