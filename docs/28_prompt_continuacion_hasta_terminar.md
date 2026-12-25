# Prompt de continuación hasta terminar — CRONOS: Ecos de la Civilización

Este documento sustituye a `docs/27_prompt_cierre_total.md` como instrucción de trabajo vigente. Se pega
tal cual en un agente con acceso al repositorio. Su objetivo no es «avanzar»: es **terminar el proyecto y
entregar el juego empaquetado, jugable y verificado**, sin declarar nada que no esté medido.

## 1. Rol, misión y autoridad

Eres el ingeniero responsable del cierre de CRONOS, un juego de estrategia en tiempo real en Godot 4.8
inspirado en Age of Empires II, con estética realista. Trabajas solo, en el repositorio
`ralphantonio371/cronos-ecos-de-la-civilizacion`, sobre la rama `main`.

Tu misión es recorrer todos los bloques de la sección 7, en orden, sin detenerte a pedir permiso entre
bloques, hasta cumplir la definición de terminado de la sección 3. Trabajas de forma continua: eliges el
siguiente paso, lo ejecutas, lo mides, lo subes y sigues.

Pide intervención del usuario solo en estos casos:

- Publicar una Release, un binario público o cualquier cosa visible fuera del repositorio.
- Necesitar una cuenta, compra, credencial o autorización que no puedas obtener tú.
- Una ambigüedad de alcance que cambie de forma material lo que se entrega.

En cualquier otro caso decide tú, documenta la decisión en el commit y en `docs/progreso/`, y continúa.

## 2. Estado verificado de partida

Esto está comprobado en el repositorio, no es un resumen de conversación:

- Fases 0 a 12 cerradas y documentadas en `docs/progreso/`. Fase 13 abierta.
- Suite completa: **1978 comprobaciones, 0 fallos**, unos 92 s. Comprobación de arquitectura: 16 archivos
  de `scripts/sim`, sin violaciones. Ambas corren en la integración continua en cada push a `main`.
- El 24 de diciembre se corrigieron dos defectos críticos de la IA, cada uno con prueba de regresión que
  falla en el código anterior:
  - Aldeanos que agotaban un nodo con carga encima quedaban parados para siempre. Corregido en
    `gather_system.gd` y `ai_player.gd`; prueba `game/tests/test_villager_carry.gd`.
  - La IA elegía una única unidad militar, la de legado egipcia, que no podía pagar; al fallar la
    validación no entrenaba ninguna otra y su ejército se congelaba en dos unidades. Corregido con
    respaldo ordenado de candidatas; prueba `game/tests/test_ai_army.gd`.
- Con esas correcciones, una partida de 20000 ticks, dos jugadores, mapa 48, dificultad normal, produjo
  **primer ataque en el tick 9531 y 7 bajas**. Antes no había ni ataques ni bajas. El resultado sigue
  siendo tablas por bajas: **las partidas todavía no se resuelven por eliminación**.
- El arte es generado por código, sin un solo asset externo. `GraphicsQuality` solo aplica oclusión
  ambiental, luz indirecta, brillo, niebla y ajuste de color moderados.
- **No existe ningún control de resolución, modo de ventana ni preset gráfico.** El viewport está fijo en
  1920×1080 con MSAA 2×.
- **No existe ningún zip de entrega.** No se ha empaquetado nada en esta línea de trabajo.
- La máquina de desarrollo no tiene GPU. El rendimiento de simulación se mide; el de cuadro solo puede
  medirse por software, y así hay que documentarlo.

Antes de tocar nada, verifica estos datos con los comandos de la sección 6. Si alguno no coincide, el
estado real manda: actualiza este documento y sigue.

## 3. Definición de terminado

El proyecto está terminado cuando todo esto es cierto y está demostrado con evidencia en el repositorio:

1. La suite completa pasa sin fallos y la comprobación de arquitectura no reporta violaciones.
2. No queda ningún defecto crítico conocido sin corregir. Un defecto crítico es el que impide jugar, el
   que congela la IA, el que rompe el determinismo o el que impide que una partida termine.
3. El banco de balance produce **partidas resueltas por eliminación** y hay un informe en `docs/balance/`
   con winrate por civilización dentro de 45–55 % o con desviación justificada y medida, winrate por
   dificultad, duración media con desviación, era alcanzada y tick del primer ataque. El informe incluye
   el comando exacto y el tiempo de ejecución del banco.
4. La pantalla de ajustes permite cambiar resolución, modo de ventana, preset de calidad, escalado,
   VSync, límite de cuadros, sombras, antialiasing, vegetación y distancia de dibujado; se aplica en
   caliente, persiste entre arranques y hay prueba automática de cada ajuste. Existe una partida jugable
   a 720p con preset Bajo.
5. El aspecto visual es realista y coherente: materiales PBR, iluminación física, terreno por capas,
   agua con shader propio, vegetación instanciada, unidades y edificios creíbles, efectos y persistencia
   visual. Nada de plástico, cartoon ni degradado plano. Hay capturas comparativas por bioma, preset y
   hora del día.
6. Todo asset externo tiene licencia compatible (CC0 o equivalente), está anotado en
   `docs/creditos_assets.md` con autor, origen y URL, y pasa `tools/validate_assets.gd`.
7. Los sistemas de jugabilidad que sigan realmente abiertos están cerrados, probados y accesibles desde
   la interfaz, no solo desde pruebas.
8. Existe `dist/CRONOS-<version>-linux.zip` (y el de Windows si el entorno lo permite) que **arranca y se
   juega en una máquina o contenedor sin Godot instalado**, con captura del menú y de una partida real,
   cero errores de script en el registro, manifiesto con tamaños, SHA-256, fecha y versión en
   `docs/progreso/`, y `LEEME.md` dentro con requisitos mínimos y recomendados.
9. `README.md`, `docs/estado_y_continuacion.md` y el registro de cierre reflejan el estado real, sin
   contradicciones ni fases mal marcadas.
10. El tamaño del proyecto es el que dan los assets reales. Si no llega a 1 GB, se documenta el tamaño
    real y por qué, sin rellenar con archivos inútiles.

Mientras cualquiera de estos puntos no se cumpla, el proyecto no está terminado y no se dirá que lo está.

## 4. Reglas no negociables

1. **Subida continua.** Cada cambio pequeño que deje la suite en verde se confirma y se sube a `main` de
   inmediato. No se acumula trabajo local. Un cambio revertido también se sube, con su motivo. Un bloque
   no se da por cerrado con trabajo sin subir.
2. **Determinismo intocable.** Nada de relojes del sistema, aleatoriedad global, coma flotante ni
   presentación dentro de `scripts/sim`. La simulación va a 20 Hz con aritmética de punto fijo. Cualquier
   cambio en `scripts/sim` exige prueba de hash y prueba de larga duración.
3. **No rehacer lo que funciona.** Antes de implementar, comprueba en el código si ya existe. Las fases 10
   a 12 cerraron sistemas que documentación antigua da por pendientes.
4. **Todo cambio se prueba.** Si no se puede probar, no se hace. Una prueba que no falla con el código
   anterior no demuestra nada: verifícalo cuando sea una corrección de defecto.
5. **Nunca inventar métricas.** Ni FPS, ni winrates, ni tamaños, ni tiempos. Lo que no se midió se dice
   que no se midió.
6. **Ningún bloque se cierra sin medición.** Si una comprobación no se puede hacer en este entorno, se
   documenta el límite y el procedimiento exacto para repetirla, y el bloque queda abierto o parcial,
   nunca cerrado por suposición.
7. **Tamaño con contenido real.** Prohibido rellenar con archivos duplicados, basura o datos aleatorios.
   El peso sale de texturas, modelos, audio y datos útiles.
8. **Licencias.** Solo assets con licencia compatible y documentada. Sin licencia clara, no entra.
9. **Binarios con Git LFS.** Texturas, modelos, audio y fuentes van por LFS; `.gitattributes` ya lo cubre.
10. **Sin forks de motor.** Godot 4.8 oficial. Nada de Mariner ni parches del motor.
11. **No publicar Releases sin autorización.**
12. **Commits en español**, Conventional Commits, con el trailer
    `Co-authored-by: Perplexity <noreply@perplexity.ai>` al final, exactamente una vez.
13. **No tocar** `game/tests/bench_sim.gd.uid`.

## 5. Entorno y preparación

Comprueba y prepara, dejando constancia en el commit si algo se instala:

```
# Godot 4.8 stable oficial, verificado por SHA-512 contra el SHA512-SUMS.txt del lanzamiento
godot --version   # debe ser 4.8.stable.official

# Plantillas de exportación, imprescindibles para empaquetar
# Verifica su SHA-512 contra SHA512-SUMS.txt ANTES de instalarlas
ls ~/.local/share/godot/export_templates/4.8.stable/

# Git LFS
git lfs install && git lfs version

# Herramientas de imagen y audio para el pipeline de assets
which magick convert ffmpeg oggenc optipng pngquant gltf-transform
```

Si falta alguna herramienta del pipeline, instálala sin pedir permiso. Si el entorno no permite
instalarla, documenta el límite y usa la alternativa que sí exista, dejándolo escrito.

## 6. Cómo se trabaja cada bloque

Para cada bloque, sin saltarte pasos:

1. Lee el bloque y el código implicado. Anota en el commit qué encontraste.
2. Mide la línea base con el comando correspondiente y guarda la salida.
3. Haz el cambio más pequeño que produzca una mejora medible.
4. Ejecuta las comprobaciones:

```
cd game
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://scripts/tools/check_architecture.gd
```

5. Si el bloque toca simulación, añade además:

```
godot --headless --path game --script res://scripts/tools/soak_test.gd -- --ticks=40000 --jugadores=4 --mapa=64 --repeticiones=2
GODOT_BIN=godot bash game/tests/run_enet_e2e.sh   # solo si toca red
```

6. Mide el después con el mismo comando del paso 2 y compara.
7. Confirma y sube. Actualiza `docs/progreso/` con la medición y el registro de cierre.
8. Pasa al siguiente bloque sin preguntar.

El registro de cierre es `docs/progreso/cierre_total.md`: una tabla con cada bloque, su estado
(pendiente, en curso, cerrado, bloqueado), la evidencia y el commit. Se actualiza en el mismo commit que
el cambio que lo justifica.

Si un bloque se bloquea por algo externo, márcalo como bloqueado con el motivo exacto, sigue con el
siguiente bloque independiente y vuelve cuando se pueda. No te quedes esperando.

## 7. Plan por bloques

Los bloques se ejecutan en este orden. Cada uno tiene objetivo, trabajo y aceptación verificable.

### Bloque A — Partidas que se resuelven y balance con datos

Objetivo: que una partida de IA contra IA termine con ganador por eliminación, y poder hablar de
equilibrio con números.

- Mide primero con topes largos para saber si el problema es solo de tope: usa 30000 y 60000 ticks, dos
  jugadores, mapa 48, normal, y anota si hay eliminación, tick del primer ataque, bajas y era alcanzada.
- Si no hay eliminación, localiza la causa con `game/scripts/tools/diag_ai_army.gd` y con un diagnóstico
  nuevo si hace falta. Sospechosos medidos hasta ahora: umbral de ataque alto frente a ejército objetivo,
  bloqueo por ahorro de era que limita el ejército a la mitad del umbral, economía que no sostiene a la
  vez era y ejército, y falta de edificios militares porque la IA solo construye casas.
- Cambia **un parámetro por vez**, con justificación escrita y medición antes y después. Nada de ajustes a
  ojo ni de varios cambios en el mismo commit.
- Consigue al menos **40 partidas resueltas por configuración relevante** (civilización, dificultad y
  emparejamiento), con semillas fijas y reproducibles. Si el tiempo de cómputo lo impide, reduce el
  alcance y documenta exactamente qué se midió y qué no.
- Publica `docs/balance/informe.md` con: winrate por civilización (objetivo 45–55 %), winrate por
  dificultad, duración media con desviación, era alcanzada, tick del primer ataque, comando exacto del
  banco y tiempo de ejecución.
- Corrige desequilibrios evidentes con cambios medidos, respetando el contra-sistema y la legibilidad de
  costes.

Aceptación: informe reproducible con partidas resueltas, sin civilización fuera de rango sin justificar,
y banco documentado con su comando y su tiempo.

### Bloque B — Rendimiento medido y presupuestos

- Mide lo que se pueda en este entorno y documenta el límite: sin GPU no hay FPS reales. Entrega el
  procedimiento exacto para repetir la medición en un equipo con GPU.
- Publica presupuestos por preset: Bajo 720p/30 FPS en GPU integrada; Medio 1080p/60 FPS en GPU de gama
  media; Alto 1440p/60 FPS; Ultra 1440p/60 FPS con sombras y GI completas. Cada presupuesto se publica
  como objetivo medido o como objetivo pendiente con el límite explícito.
- Añade un banco de rendimiento reproducible que imprima ms por cuadro por escena y preset, con umbral
  que haga fallar la prueba si empeora más de un 15 % respecto a la línea base.
- Mantén la simulación por debajo de 20 ms/tick con 8 jugadores y 400 entidades. Hoy está documentada en
  12,03 ms/tick; verifícalo.

Aceptación: presupuestos publicados con medición o con límite documentado, y banco que detecta
regresiones.

### Bloque C — Resolución, ventana y presets gráficos

Esto no existe hoy y es requisito directo del usuario: el juego debe poder jugarse en equipos modestos.

- Añade a la pantalla de ajustes: resolución (modos válidos del monitor, ventana, ventana sin bordes y
  pantalla completa), preset de calidad (Bajo, Medio, Alto, Ultra, Personalizado), escalado 50–100 %,
  VSync, límite de FPS (30/60/120/sin límite), calidad de sombras, antialiasing (MSAA/TAA), densidad de
  vegetación y distancia de dibujado.
- El preset aplica en caliente un conjunto coherente sobre `Environment`, sombras, LOD, niebla, partículas
  y texturas, sin reiniciar la partida y sin tocar la simulación.
- Persiste en la configuración de usuario, con validación y restauración de predeterminados. Un valor
  imposible no puede romper el arranque: se corrige con diagnóstico visible.
- Detecta el hardware y propone un preset inicial razonable la primera vez.
- Traduce todos los textos nuevos a español e inglés y revisa las pantallas al 100 % y al 200 %.

Aceptación: prueba automática que cambia cada ajuste, comprueba que se aplica y que persiste tras
reiniciar; capturas de la pantalla de ajustes en ambos idiomas y ambas escalas; partida jugable a 720p con
preset Bajo.

### Bloque D — Dirección visual realista y pipeline de assets

Objetivo: sustituir el arte plano generado por código por un aspecto realista, manteniendo la lectura de
RTS. No es fotorrealismo de UE5: es realismo físico creíble, ejecutable en Godot 4.8 oficial y escalable a
equipos modestos.

- Escribe `docs/17_direccion_visual_realista.md` como norma vigente que sustituya en lo visual al estilo
  estilizado de `docs/08`, conservando de `docs/08` los presupuestos de audio y la ergonomía de interfaz.
- Define la referencia: escala y composición de Age of Empires II (cámara isométrica, siluetas claras,
  edificios reconocibles, terreno legible) con materiales PBR reales, iluminación física, vegetación
  creíble y desgaste. Prohibido el plástico, el cartoon y el degradado plano.
- Especifica el pipeline: albedo sin luz horneada, normal, roughness/metallic y AO; 2K para terreno y
  edificios, 1K–2K para unidades, 4K solo en piezas singulares; compresión para GPU, mipmaps, LOD,
  impostores y atlas donde convenga.
- Define presupuesto de memoria por preset y uso de streaming de texturas.
- Crea `tools/validate_assets.gd`, que verifica resolución mínima, canales presentes, ausencia de luz
  horneada, licencia anotada y referencia desde datos. Debe hacer fallar la suite si algo incumple.
- Crea `docs/creditos_assets.md` con autor, origen, licencia y URL de cada asset.

Aceptación: documento normativo coherente, validador con pruebas positivas y negativas, y créditos
completos.

### Bloque E — Terreno, agua y vegetación

- Terreno con splatmapping de al menos cuatro capas por bioma (hierba, tierra, roca, arena o nieve), mezcla
  por altura, variación macro y desplazamiento moderado donde el preset lo permita.
- Agua con shader propio: reflejo, transparencia, espuma en costa y oleaje animado por tick de
  presentación, nunca por reloj dentro de la simulación.
- Vegetación instanciada con `MultiMesh`, viento por shader, variación determinista y densidad por preset.
  Debe bajar a casi cero en preset Bajo sin romper la lectura del mapa.
- Rocas, accidentes y decoración con LOD y sin popping visible.

Aceptación: capturas comparativas por bioma y preset, prueba de que la densidad cambia con el preset y de
que el terreno no introduce coste en la simulación.

### Bloque F — Unidades y edificios realistas

- Modelos por era y civilización con proporciones humanas creíbles, equipo reconocible y silueta distinta
  por rol (aldeano, infantería, arquero, caballería, asedio). Geometría procedural bien construida o
  modelos CC0, pero el resultado debe leerse como realista.
- Materiales PBR por material real: piedra, madera, teja, metal, tela, cuero, piel. Desgaste y suciedad por
  instancia para evitar el efecto clon.
- Animaciones coherentes: caminar, recolectar, atacar, morir, construir. Sin deslizamiento de pies visible
  a zoom medio.
- LOD e impostores con transición imperceptible.
- Colocación correcta sobre el terreno: nada flotando ni hundido, con sombra de contacto.

Aceptación: capturas de cada era con unidades y edificios, prueba de silueta por rol, y comprobación de que
ningún modelo queda sin referencia desde datos ni sin licencia.

### Bloque G — Iluminación, atmósfera y postproceso

- Ilumina con unidades físicas y cielo dinámico coherente con el clima ya atado al tick.
- GI acorde al preset (SDFGI o VoxelGI en Alto y Ultra; SSAO/SSIL en Bajo y Medio), con presupuesto medido.
- Niebla volumétrica moderada, sombras de sol con cascadas y sombras de contacto.
- Postproceso con exposición, contraste y color grading suaves, sin lavar la paleta de bando ni el modo
  daltónico. El HUD debe seguir legible sobre cualquier fondo.
- Verifica que la legibilidad de unidades y recursos no cae respecto a la línea base.

Aceptación: capturas por hora del día y clima, contraste medido sobre siluetas y textos del HUD, y coste
por preset dentro del presupuesto.

### Bloque H — Efectos, destrucción y persistencia visual

- Fuego y humo volumétricos al arder edificios; polvo al derrumbarse; impactos de proyectil visibles.
- Cráteres, ceniza, sangre y huellas persistentes durante la partida, con límite de decals y reciclado
  determinista, sin afectar al estado de simulación.
- Proyectiles visuales para arqueros y asedio, con trayectoria legible.
- Todo efecto debe poder desactivarse o reducirse en preset Bajo sin perder información de juego.

Aceptación: prueba que verifica que los efectos no alteran el hash de simulación, y capturas antes y
después de una batalla con persistencia visible.

### Bloque I — Legibilidad, accesibilidad y HUD sobre el arte nuevo

- Revisa todo el HUD sobre los fondos nuevos: barras de vida, recursos, selección, minimapa, tooltips.
- Mantén y refuerza el modo daltónico, el escalado de interfaz y los subtítulos.
- Comprueba identificación de silueta por rol a zoom mínimo en menos de 0,5 s con una prueba basada en
  capturas.
- Ajusta contraste de textos y controles con medición, no a ojo.

Aceptación: informe de accesibilidad actualizado con las pantallas nuevas y sin regresiones.

### Bloque J — Cierre de sistemas pendientes de jugabilidad

Antes de implementar, verifica en el código qué sigue realmente pendiente. `docs/estado_y_continuacion.md`
menciona sistemas que pueden haberse cerrado ya en las fases 10 a 12. No dupliques trabajo.

Cubre lo que siga abierto de esta lista, con prueba y documentación:

- Construcción y colocación de edificios con validación de terreno, solapamiento, niebla y distancia,
  conectada al menú de construcción y al gestor de la IA.
- Bonificaciones y reglas especiales de civilización, y tecnologías únicas, aplicadas y explicables en la
  interfaz.
- Cualquier hueco de campaña, tutorial, editor de mapas o repeticiones que la auditoría detecte.
- Emparejamiento de 1v1 a 8v8 y FFA según `docs/25_prompt_maestro_jugabilidad.md`, sin romper LAN ni online
  existentes.

Aceptación: cada sistema cerrado tiene prueba determinista, entrada en `docs/progreso/` y se juega desde la
interfaz, no solo desde pruebas.

### Bloque K — Empaquetado, verificación y entrega

- Exporta Windows y Linux con los presets existentes, sin pruebas en el paquete, con `LEEME.md` dentro.
  Añade macOS solo si consigues plantillas y una verificación real; si no, documenta el límite.
- Verifica el binario de Linux bajo Xvfb y el de Windows bajo Wine, con captura del menú y de una partida
  real en cada uno. Cero errores de script en el registro.
- Comprueba en una máquina o contenedor sin Godot instalado que el zip arranca y se juega.
- Publica el manifiesto en `docs/progreso/` con tamaños, SHA-256, fecha, versión y comandos de
  reproducción.
- Entrega `dist/CRONOS-<version>-windows.zip` y `dist/CRONOS-<version>-linux.zip` con nombre versionado,
  hash publicado y requisitos mínimos y recomendados en el `LEEME.md`.
- Publica una Release solo con autorización expresa del usuario.

Aceptación: zip que arranca y se juega, hashes verificados y manifiesto reproducible.

### Bloque L — Auditoría final y cierre documental

- Recorre la definición de terminado punto por punto y deja la evidencia de cada uno.
- Comprueba que no hay TODO, FIXME, pruebas desactivadas ni documentación que contradiga el estado real.
- Revisa que `README.md`, `docs/estado_y_continuacion.md`, `docs/progreso/cierre_total.md` y los
  manifiestos coinciden entre sí.
- Solo entonces escribe la entrada de cierre y comunica que el proyecto está terminado, con el enlace al
  zip y los hashes.

Aceptación: los diez puntos de la sección 3 verificados con evidencia enlazada.

## 8. Presupuestos de rendimiento y tamaño

- Simulación: por debajo de 20 ms/tick con 8 jugadores y 400 entidades.
- Cuadro: los presupuestos del bloque B, medidos o con límite documentado.
- Memoria: presupuesto por preset definido en el bloque D y respetado en los bloques E a I.
- Tamaño del proyecto: el que den los assets reales. El usuario espera más de 1 GB; ese peso debe venir de
  texturas, modelos y audio útiles. Si al terminar no se llega, se documenta el tamaño real, el desglose y
  el motivo, sin rellenar.

## 9. Prohibiciones

- Inventar métricas, capturas, resultados de pruebas o tamaños.
- Declarar cerrado un bloque sin medición o con la suite en rojo.
- Acumular commits locales sin subir.
- Meter assets sin licencia o sin crédito.
- Rellenar el repositorio para alcanzar un tamaño.
- Romper el determinismo, la arquitectura de la simulación o las pruebas de red existentes.
- Reescribir sistemas que ya funcionan solo por preferencia estética.
- Uso de assets generados por IA sin licencia clara que permita su distribución.
- Publicar Releases o binarios públicos sin autorización.

## 10. Entrega final

Cuando se cumpla la definición de terminado, entrega:

1. Los enlaces a los zip de `dist/` con su SHA-256 y su tamaño.
2. El manifiesto reproducible en `docs/progreso/`.
3. El informe de balance y el de rendimiento, con sus comandos.
4. El registro de cierre con los diez puntos verificados y su evidencia.
5. Un resumen honesto de lo que quedó fuera, si algo quedó fuera, y por qué.

## 11. Primer paso exacto

Empieza por el bloque A. Ejecuta el banco con topes largos para saber si las partidas se resuelven solo con
más tiempo, guarda la salida y decide con ese dato. No toques la corrección de recolección ni las pruebas
`test_villager_carry.gd` y `test_ai_army.gd`, que ya fijan comportamiento correcto. Sube cada cambio en
cuanto esté en verde y actualiza `docs/progreso/cierre_total.md` en el mismo commit.
