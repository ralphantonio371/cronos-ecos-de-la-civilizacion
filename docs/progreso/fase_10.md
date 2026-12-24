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

## Auditoría de accesibilidad medida

`game/scripts/tools/audit_accessibility.gd` construye las pantallas de verdad en modo headless y
mide sobre ellas, sin revisar el código a ojo. Se ejecuta con
`godot --headless --path . --script res://scripts/tools/audit_accessibility.gd` y devuelve 0 si
todo cumple o 1 si algo falla, así que puede usarse como puerta en integración continua.

Los umbrales son los de WCAG AA: contraste 4.5:1 para texto normal, 3.0:1 para texto grande
(24 px o más) y letra mínima de 12 px. El contraste se calcula componiendo el fondo real que hay
detrás de cada texto (rectángulos de color y paneles con su transparencia), no contra un fondo
supuesto.

Medición con el repositorio en este estado:

- 16 pantallas y paneles auditados: menú principal, ajustes, sala multijugador, selección de
  civilización, campaña, navegador de repeticiones, editor de mapas, pausa, desconexión, panel de
  era, carta de unidad, menú de construcción, HUD, barra de recursos y paneles de objetivos y
  resultado de campaña.
- 182 textos medidos y 102 controles enfocables comprobados.
- Resultado: 0 problemas de contraste, 0 textos por debajo del tamaño mínimo y 0 controles
  interactivos inalcanzables con el teclado.

Al medir aparecieron dos falsos positivos del propio auditor, ya corregidos: el `SpinBox` de
puerto delegaba el foco en su `LineEdit` interno y se daba por inalcanzable, y una comprobación
preliminar de recorrido con teclado dependía de `find_next_valid_focus()`, que en headless
devuelve `null` fuera de una ventana con foco. Lo que se afirma sobre el teclado es lo que mide la
prueba: que todo control interactivo tiene modo de foco distinto de `FOCUS_NONE` y no está
deshabilitado, que es la condición para que el motor lo incluya en el recorrido.

## Lo que falta para cerrarla

- **Escalado al 200 %.** No está medido. Se intentó medir en headless aplicando el mismo factor que
  usa el ajuste de interfaz (`content_scale_factor = 2.0`) y comparando cada control con el área
  visible resultante, pero la medida no resultó reproducible: la misma pantalla daba 656 px y
  después 1196 px de desborde según el cuadro de referencia, porque en headless no se recalcula el
  diseño de todos los controles al cambiar el factor. Un número así no sirve, de modo que la
  comprobación se retiró del auditor antes que publicar una cifra inestable. Queda pendiente
  medirla sobre una ventana real con captura, que es la única forma fiable de hacerlo.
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
- `game/scripts/tools/audit_accessibility.gd` es la auditoría de accesibilidad: 16 pantallas, 182
  textos y 102 controles enfocables medidos, sin problemas.
- La suite completa cerró en 1680 comprobaciones y 0 fallos, y `check_architecture.gd` sigue sin
  violaciones.
