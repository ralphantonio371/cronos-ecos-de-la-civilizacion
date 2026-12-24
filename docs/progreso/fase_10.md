# Fase 10 — Interfaz y accesibilidad (cerrada)

Estado: cerrada. La interfaz está localizada en español e inglés y el juego no tiene textos sin
traducir en las pantallas que ve el jugador; los ajustes cubren escalado, modo daltónico,
subtítulos, volúmenes y remapeo de teclas, y las unidades y edificios muestran su vida en la
partida. La auditoría de accesibilidad está medida sobre las pantallas reales: 16 pantallas, 182
textos y 102 controles, con 0 problemas de contraste, 0 textos por debajo del tamaño mínimo y 0
controles interactivos inalcanzables con el teclado. Además, la partida está capturada en las
quince eras, que era lo que faltaba para dar por recorrida la interfaz final.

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

## Recorrido por las quince eras

La partida está capturada con render real en cada una de las quince eras, con la interfaz final y
el panel de era mostrando la era y las tecnologías que le tocan. Las capturas están en
`docs/capturas/fase_10/eras/`, con un archivo por era (`era_01.png` a `era_15.png`), y se tomaron
así:

```
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
  --resolution 1280x720 --quit-after 400 scenes/main/main.tscn -- --captura=/tmp/era_N.png \
  --demo --era=N
```

`--era=N` fija la era del jugador humano al arrancar la demo, igual que hace el constructor de
campaña, sin pedir investigación ni avance. Es una ayuda de captura, no una regla de juego: en una
partida normal la era solo cambia con el avance que paga el jugador.

Las quince capturas muestran la misma escena y el panel de era cambia de era y de tecnologías en
cada una. La civilización de la demo es siempre la misma, así que el aviso de límite de era que
aparece en el panel a partir de la era 6 es el de esa civilización, no un fallo de la interfaz.

## Lo que queda fuera de la fase

La auditoría de accesibilidad no deja nada pendiente: contraste, tamaño de letra, teclado y
escalado al 200 % están medidos, y el 200 % además con capturas. Queda una cosa fuera de esa
auditoría:

- **Mensajes de consola.** Los avisos que solo salen por consola (guardado de captura, campaña
  inválida) y las herramientas de servidor dedicado y relay siguen en español. No los ve el jugador
  en pantalla, así que quedaron fuera de esta fase.

## Escalado al 200 % medido con capturas

La medición headless no era reproducible, así que se montó render real: Xvfb con Mesa por software
(llvmpipe) a 1920x1080 y el juego arrancado con `--rendering-driver opengl3`. La herramienta es
`game/scripts/tools/capture_ui.gd`: abre cada pantalla, aplica el factor de escalado que usa el
ajuste de interfaz (`content_scale_factor`), espera a que la ventana termine de configurarse, mide
el desborde de cada control visible fuera del área visible y guarda una captura PNG.

Medición inicial, con el repositorio antes de este arreglo:

- Escala 100 %: 9 pantallas, 0 px de desborde en todas.
- Escala 200 %: área visible 960x540 y cuatro pantallas se salían — ajustes 83 px, sala 130 px,
  civilizaciones 160 px y desconexión 952 px.

La de desconexión resultó ser un artefacto del propio medidor: ese panel se construye solo al
mostrarse (`show_disconnect`), así que se estaba midiendo un diálogo vacío y sin maquetar. Ahora la
herramienta lo abre antes de medir y comprueba también el `visible` de los `CanvasLayer`, de modo
que una pantalla oculta no cuenta como medida. Otros dos fallos del instrumento se corrigieron por
el camino: las pantallas anteriores seguían vivas en el árbol al medir la siguiente y contaminaban
la medida, y el ajuste de panel se aplicaba antes de que existiera su contenido.

El arreglo de las tres pantallas restantes es `game/scripts/presentation/fit_panel.gd`: el panel
conserva su tamaño deseado cuando cabe, se recorta al área visible dejando 24 px de margen cuando no
cabe, y su contenido pasa a un contenedor con desplazamiento. A tamaño normal el aspecto no cambia
porque el tamaño deseado cabe de sobra.

Medición final, con las capturas en `docs/capturas/fase_10/`:

- Escala 100 %: 9 pantallas, 0 px de desborde. Aspecto sin cambios en las capturas `_100.png`.
- Escala 200 %: 9 pantallas, 0 px de desborde, con desplazamiento donde el contenido no cabe en
  960x540 (capturas `_200.png`).
- Accesibilidad tras el arreglo: 16 pantallas y paneles, 182 textos y 102 controles enfocables, 0
  problemas, igual que antes, así que el contraste y los tamaños no retrocedieron.

Comando de la medición:

```
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 \
  --resolution 1920x1080 --script res://scripts/tools/capture_ui.gd -- --escala=2.0 --salida=/tmp/capturas
```

## Pruebas

- `game/tests/test_locale.gd` comprueba paridad de claves, formato y cambio de idioma.
- `game/tests/test_data_locale.gd` comprueba que el español de los datos no cambió, que las 186
  entradas visibles tienen los dos idiomas, que ningún lema quedó copiado del español y que los
  textos de pantalla y las abreviaturas cambian con el idioma.
- `game/tests/test_health_bar.gd` comprueba geometría, proporción y colores de la barra de vida.
- `game/scripts/tools/audit_accessibility.gd` es la auditoría de accesibilidad: 16 pantallas, 182
  textos y 102 controles enfocables medidos, sin problemas.
- `game/scripts/tools/capture_ui.gd` mide el escalado al 200 % con render real: 9 pantallas y 0 px
  de desborde, con las capturas en `docs/capturas/fase_10/`.
- La suite completa cerró en 1680 comprobaciones y 0 fallos, y `check_architecture.gd` sigue sin
  violaciones.
