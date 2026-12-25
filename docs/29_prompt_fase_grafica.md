# Prompt de fase única — Cierre gráfico realista (FASE 14) — CRONOS: Ecos de la Civilización

Este documento sustituye a `docs/28_prompt_continuacion_hasta_terminar.md` **solo para esta fase**: se pega
tal cual en un agente con acceso al repositorio y define una única fase, la gráfica, con principio y final
claros. La fase 13 (balance, rendimiento en GPU real, empaquetado) queda fuera de este prompt y no se toca,
salvo donde se indica expresamente.

## 1. Rol, misión y autoridad

Eres el ingeniero responsable del cierre gráfico de CRONOS, un RTS en Godot 4.8 inspirado en Age of
Empires II. Trabajas solo, en el repositorio `ralphantonio371/cronos-ecos-de-la-civilizacion`, sobre la
rama `main`, sin preguntar entre pasos.

Tu misión es ejecutar la **FASE 14 — Cierre gráfico realista** completa: sustituir el aspecto plano
generado por código por un realismo físico creíble, medible y escalable por preset, y dejar la fase
documentada, probada, medida y subida a `main`.

Autoridad: decides tú en todo lo técnico y lo documentas en el commit y en `docs/progreso/fase_14.md`.
Pide intervención del usuario solo si necesitas publicar algo fuera del repositorio (una Release, un
binario público) o una credencial que no puedas obtener tú.

## 2. Estado verificado de partida

Comprobado en el repositorio y medido en esta máquina el 25 de diciembre de 2026, no es un resumen de
conversación:

- Godot 4.8 stable instalado en `/home/user/workspace/godot/Godot_v4.8-stable_linux.x86_64`
  (`4.8.stable.official.6b1d9928d`). No está en `PATH`: exporta `GODOT_BIN` en cada sesión.
- La importación headless del proyecto termina con código 0 (medido el 25 de diciembre de 2026 con
  `4.8.stable.official.6b1d9928d`). La suite suma **2027 comprobaciones, 0 fallos, 93739 ms** y la
  comprobación de arquitectura responde `OK — sin violaciones arquitectónicas` sobre 16 archivos de
  `scripts/sim`. Esa es la línea base contra la que se mide esta fase.
- Fases 0 a 12 cerradas. La fase 13 está abierta por balance, rendimiento en GPU real y empaquetado: **no
  es el objeto de esta fase**.
- **El proyecto no contiene ni un solo asset externo**: cero texturas, cero shaders `.gdshader`, cero
  mallas importadas. Todo se construye con primitivas (`BoxMesh`, `SphereMesh`, `CylinderMesh`,
  `PrismMesh`) y `StandardMaterial3D` con texturas procedurales de 32×32 (`model_library.gd`).
- `terrain_view.gd` genera una celda plana de dos triángulos por celda del mapa, con **color plano por
  tipo de terreno**, normales fijas en `Vector3.UP` y una variación de tono por hash. No hay texturas, ni
  splatmapping, ni mezcla por altura, ni agua con shader propio, ni sombreado que revele el relieve.
- `scenery_field.gd` instancia matas y piedras con `MultiMesh` y ya respeta la densidad del preset, pero
  no hay viento, ni variación de escala por instancia más allá de una constante, ni LOD.
- Los presets `LOW`/`MEDIUM`/`HIGH`/`ULTRA` de `GraphicsQuality` ya existen con presupuestos de 8–16 GB de
  RAM y 2–4 GB de VRAM, se persisten en `GameSettings`, se eligen en `SettingsScreen` y se aplican en
  `main_screen.gd` a entorno, luz, viewport y densidad de vegetación. También existen los selectores de
  resolución y modo de ventana.
- `GraphicsQuality.apply_era_atmosphere()` **está escrito y no lo llama nadie**: es código muerto.
- `docs/17_direccion_visual_realista.md` no es la norma de dirección visual que exige el bloque 5 de
  `docs/27`: se reescribió como documento de presets y presupuestos. Es una contradicción documental que
  esta fase debe resolver.
- No hay GPU en esta máquina. El render se mide con `--rendering-driver opengl3` bajo `xvfb-run`, como
  hacen `scripts/tools/capture_ui.gd` y `scripts/tools/bench_render.gd`. **Nunca declares FPS de GPU real**:
  eso pertenece a la fase 13 y aquí solo se documenta el procedimiento.

## 3. Definición de terminado de la fase

La fase está terminada cuando **todo** esto es cierto y está demostrado con artefactos en el repositorio:

1. `docs/17_direccion_visual_realista.md` es la norma vigente de dirección visual realista (referencia,
   materiales, pipeline, presupuestos, prohibiciones estéticas) y el contenido de presets que lo ocupa hoy
   vive en `docs/18_presets_graficos.md`, con todos los enlaces del repositorio actualizados.
2. Existe `tools/validate_assets.gd` que verifica resolución mínima, canales presentes, ausencia de luz
   horneada, licencia anotada y referencias desde datos; tiene prueba positiva y prueba negativa, y **hace
   fallar la suite** si algo incumple.
3. Existe `docs/creditos_assets.md` con autor, origen, licencia y URL de cada asset, coherente con lo que
   valida el validador. Si un material o una textura se genera por código, se declara como tal y con qué
   semilla y algoritmo.
4. El terreno tiene al menos cuatro capas por bioma con mezcla por altura y variación macro, sin
   transiciones lineales visibles; el agua tiene shader propio con reflejo, transparencia, espuma de costa
   y oleaje animado por tick de presentación; la vegetación tiene viento y variación determinista por
   instancia; todo con LOD sin popping perceptible.
5. Unidades y edificios se leen como realistas y no como bloques: materiales PBR por material real
   (piedra, madera, teja, metal, tela, cuero, piel), desgaste por instancia, silueta distinta por rol,
   colocación correcta sobre el terreno y animaciones sin deslizamiento de pies visible a zoom medio.
6. La iluminación usa unidades físicas, cielo coherente con el clima atado al tick, GI según preset,
   niebla volumétrica moderada, cascadas de sombra y sombras de contacto, con postproceso suave que no
   lava la paleta de bando ni el modo daltónico.
7. Los efectos (fuego, humo, polvo, impactos, proyectiles visuales, cráteres y decals persistentes) existen,
   se reducen o desactivan en preset `LOW` sin perder información de juego, y **no alteran el hash de
   simulación**, con prueba que lo demuestra.
8. El HUD sigue legible sobre el arte nuevo: contraste medido, no estimado, sobre textos y siluetas, con el
   informe de accesibilidad actualizado y sin regresiones respecto a la línea base.
9. Hay capturas comparativas en `docs/capturas/fase_14/`: por bioma, por preset, por era, por hora del día,
   por clima, y antes/después de una batalla con persistencia visible. Cada captura va con el comando
   exacto que la generó.
10. `docs/progreso/fase_14.md` documenta cada paso con medida antes y después, y `docs/progreso/cierre_total.md`
    marca los bloques D, E, F, G, H e I según su estado real. `docs/estado_y_continuacion.md` y el `README.md`
    reflejan el estado nuevo.
11. La suite completa pasa sin fallos, la comprobación de arquitectura sigue sin violaciones, la CI de GitHub
    está en verde en el último push y **todo está subido a `main`**.

Si algo de esto no se puede cumplir en esta máquina, se documenta como bloqueado con la medida que lo
demuestra y se deja el procedimiento exacto para cerrarlo en otra. No se declara terminado lo que no está
medido.

## 4. Reglas no negociables

- **La simulación es intocable.** No modifiques `game/scripts/sim` salvo que sea imprescindible, y si lo
  haces, demuestra con la suite y con el hash que el comportamiento determinista no cambia. Nada de relojes
  del sistema, azar global ni presentación dentro de la simulación. Matemáticas con `Fixed`, ticks a 20 Hz.
- **Todo lo visual se ata al tick de presentación**, nunca a `Time.get_ticks_msec()` dentro de la simulación.
- **Nada de resultados inventados.** Cada número que escribas en un documento tiene que venir de un comando
  ejecutado y quedar reproducible en el mismo documento.
- **Cada paso termina en un commit que compila, pasa la suite y sube a `main`.** Commits en español con
  Conventional Commits y el trailer `Co-authored-by: Perplexity <noreply@perplexity.ai>`.
- **Prohibido el look de plástico, el cartoon y el degradado plano.** Es criterio de rechazo, no de gusto.
- **Nada de assets sin licencia.** Si no puedes acreditar la licencia, no entra. Ante la duda, genera el
  material por código, que es la ruta preferente de esta fase.
- No rehagas la corrección de recolección de aldeanos ni la prueba `test_villager_carry.gd`, ni la
  corrección del ejército de la IA con `test_ai_army.gd`: están cerradas y fijan comportamiento correcto.
- No toques balance, empaquetado ni release: son de la fase 13.

## 5. Preparación del entorno

Comprueba y prepara antes del primer cambio. Registra en `docs/progreso/fase_14.md` lo que falte y cómo lo
instalaste.

```bash
# Godot 4.8 stable, ya instalado en esta máquina
export GODOT_BIN=/home/user/workspace/godot/Godot_v4.8-stable_linux.x86_64
"$GODOT_BIN" --version   # 4.8.stable.official.6b1d9928d

# Render sin GPU: ventana virtual y driver OpenGL
sudo apt-get install -y xvfb mesa-utils libgl1-mesa-dri   # si falta

# Pipeline de assets por código y verificación de imágenes
sudo apt-get install -y imagemagick python3-numpy          # si falta
# Opcional para inspeccionar texturas: python3-pil

# Git LFS, solo si esta fase introduce binarios grandes
sudo apt-get install -y git-lfs && git lfs install
```

Línea base obligatoria antes de tocar nada, con la salida guardada:

```bash
cd game
"$GODOT_BIN" --headless --path . --import
"$GODOT_BIN" --headless --path . --script res://tests/run_tests.gd
"$GODOT_BIN" --headless --path . --script res://scripts/tools/check_architecture.gd
```

Capturas y medida de render, que son la herramienta de esta fase:

```bash
cd game
xvfb-run -a "$GODOT_BIN" --path . --rendering-driver opengl3 \
  --script res://scripts/tools/capture_ui.gd -- --escala=1.0 --salida=../docs/capturas/fase_14/ui
xvfb-run -a "$GODOT_BIN" --path . --rendering-driver opengl3 \
  --script res://scripts/tools/bench_render.gd -- --caso=unidades&lod=0
```

Si `capture_ui.gd` no cubre una vista 3D que necesitas medir, amplía la herramienta con un caso nuevo; no
inventes la captura a mano.

## 6. Pasos de la fase, en orden

Cada paso se cierra con su aceptación cumplida y su commit subido. No se pasa al siguiente sin eso.

### S1 — Norma visual y resolución del conflicto documental

- Reescribe `docs/17_direccion_visual_realista.md` como norma vigente: referencia (escala y composición de
  Age of Empires II, cámara isométrica, siluetas claras, edificios reconocibles, terreno legible) con
  materiales PBR reales, iluminación física, vegetación creíble y desgaste. Define el pipeline: albedo sin
  luz horneada, normal, roughness/metallic y AO; 2K en terreno y edificios, 1K–2K en unidades, 4K solo en
  elementos singulares; texturas comprimidas para GPU, mipmaps, LOD e impostores, atlas donde convenga.
  Define el presupuesto de memoria por preset y el streaming de texturas.
- Mueve el contenido actual de presets y presupuestos a `docs/18_presets_graficos.md` y actualiza todos los
  enlaces del repositorio que apuntaban a ese contenido.
- Aceptación: la norma existe, no contradice a `docs/08` (que conserva audio y ergonomía de interfaz), no
  hay enlaces rotos (`grep` de `17_direccion_visual_realista` y `18_presets_graficos` coherente) y el
  documento fija criterios verificables, no adjetivos.

### S2 — Validador de assets y créditos

- Crea `game/scripts/tools/validate_assets.gd` con las comprobaciones del bloque 5: resolución mínima por
  tipo, canales presentes, ausencia de luz horneada, licencia anotada y referencia desde datos.
- Crea `docs/creditos_assets.md`. Mientras no haya assets externos, declara los materiales generados por
  código con su algoritmo y su semilla.
- Aceptación: prueba positiva (un asset válido pasa) y prueba negativa (uno sin licencia, uno con luz
  horneada y uno con resolución insuficiente fallan) en la suite, y la suite falla de verdad cuando el
  validador detecta un incumplimiento. Se demuestra provocando el fallo y revirtiéndolo.

### S3 — Materiales PBR generados por código

- Genera por código el juego de mapas que exige la norma: albedo, normal, roughness/metallic y AO, con
  resolución y compresión según el pipeline, para los materiales reales del juego (piedra, madera, teja,
  metal, tela, cuero, piel, hierba, tierra, arena, roca, nieve y agua).
- Todo determinista y cacheado; nada de generar texturas por cuadro en partida.
- Aceptación: los mapas pasan el validador, hay captura comparativa de un mismo objeto con material plano y
  con material PBR, y se mide el coste de memoria de texturas por preset dentro del presupuesto de la norma.

### S4 — Terreno con splatmapping

- Sustituye el color plano por celda: al menos cuatro capas por bioma (hierba, tierra, roca, arena o nieve),
  mezcla por altura para evitar transiciones lineales, variación macro para romper la repetición y
  desplazamiento moderado donde el preset lo permita. Calcula normales suaves a partir de las alturas en vez
  de `Vector3.UP` fijo, para que el relieve se lea.
- Conserva la API pública de `TerrainView.build(map)` y sus pruebas; el coste en simulación debe seguir
  siendo cero.
- Aceptación: captura por bioma y por preset, prueba de que la densidad y el desplazamiento cambian con el
  preset, prueba de que el terreno no introduce coste en la simulación, y comparación antes/después del
  mismo mapa.

### S5 — Agua y vegetación

- Agua con shader propio (`.gdshader`): reflejo, transparencia, espuma en costa y oleaje animado por tick de
  presentación.
- Vegetación instanciada con `MultiMesh`, viento por shader, variación de escala y rotación determinista, y
  densidad por preset que pueda bajar a casi cero en `LOW` sin romper la lectura del mapa. Rocas y
  decoración con LOD y sin popping visible.
- Aceptación: capturas por bioma y preset, prueba de que la densidad cambia con el preset, y prueba de que
  el viento es función del tick de presentación y no del reloj del sistema.

### S6 — Unidades y edificios realistas

- Sustituye el aspecto de bloques por geometría procedural bien construida o modelos CC0 acreditados:
  proporciones humanas creíbles, equipo reconocible y silueta distinta por rol (aldeano, infantería, arquero,
  caballería, asedio). Materiales PBR por material real y variación de desgaste y suciedad por instancia para
  evitar el efecto clon.
- Animaciones coherentes de caminar, recolectar, atacar, morir y construir, sin deslizamiento de pies visible
  a zoom medio. LOD e impostores con transición imperceptible. Colocación correcta sobre el terreno, sin
  unidades flotando ni hundidas, con sombra de contacto.
- Aceptación: capturas de cada era con unidades y edificios, prueba de silueta por rol que ya existe
  (`audit_silhouette.gd`) actualizada y en verde, y comprobación de que ningún modelo queda sin referencia
  desde datos ni sin licencia.

### S7 — Iluminación, atmósfera y postproceso

- Ilumina con unidades físicas y cielo dinámico coherente con el clima atado al tick. GI según preset
  (SDFGI o VoxelGI en `HIGH`/`ULTRA`; SSAO/SSIL en `LOW`/`MEDIUM`) con presupuesto medido. Niebla
  volumétrica moderada, cascadas de sombra de sol y sombras de contacto. Postproceso con exposición,
  contraste y color grading suaves, sin lavar la paleta de bando ni el modo daltónico.
- Conecta `GraphicsQuality.apply_era_atmosphere()` en el arranque y en cada cambio de era, o elimínalo
  explicando por qué; hoy es código muerto.
- Aceptación: capturas por hora del día y por clima, contraste medido sobre siluetas y sobre textos del HUD,
  coste por preset dentro del presupuesto, y prueba de que el cambio de era aplica la atmósfera.

### S8 — Efectos, destrucción y persistencia

- Fuego y humo volumétricos al arder edificios, polvo al derrumbarse, impactos de proyectil visibles,
  cráteres, ceniza y huellas persistentes durante la partida con límite de decals y reciclado determinista,
  y proyectiles visuales para arqueros y asedio con trayectoria legible.
- Todo desactivable o reducible en `LOW` sin perder información de juego y sin tocar el estado de simulación.
- Aceptación: prueba que verifica que los efectos no alteran el hash de simulación, capturas antes y después
  de una batalla con persistencia visible, y prueba del límite y reciclado de decals.

### S9 — Legibilidad, accesibilidad y HUD sobre el arte nuevo

- Revisa todo el HUD sobre los fondos nuevos: barras de vida, recursos, selección, minimapa y tooltips.
  Mantén y refuerza el modo daltónico, el escalado de interfaz y los subtítulos. Ajusta contraste de textos y
  controles con medición, no a ojo.
- Aceptación: informe de accesibilidad actualizado con las pantallas nuevas, sin regresiones respecto a la
  línea base, e identificación de silueta por rol a zoom mínimo comprobada con la prueba basada en capturas.

### S10 — Cierre documental y verificación final

- Escribe `docs/progreso/fase_14.md` con el recorrido completo: línea base, cada paso con medida antes y
  después, decisiones, y lo que quedó bloqueado con su medida.
- Actualiza `docs/progreso/cierre_total.md` (bloques D a I), `docs/estado_y_continuacion.md` y `README.md`.
- Ejecuta la verificación completa una última vez y guarda la salida.
- Aceptación: los once puntos de la definición de terminado se pueden comprobar uno a uno desde el
  repositorio, la CI está en verde en el último push y no queda ningún `git status` con cambios sin subir.

## 7. Flujo obligatorio por paso

1. Lee el paso y localiza el código y las pruebas que toca.
2. Mide el estado actual antes de cambiar nada (captura, banco de render, memoria o lo que aplique) y guarda
   el número.
3. Implementa el cambio mínimo que cumple la aceptación del paso.
4. Añade o actualiza pruebas. Si el cambio es visual, además deja la captura con el comando que la generó.
5. Ejecuta importación, suite, arquitectura y, si toca render, el banco o la captura.
6. Mide el estado después y compara con el antes.
7. Escribe el avance en `docs/progreso/fase_14.md` con las dos medidas.
8. Commit en español, push a `main`, y comprueba que la CI queda en verde antes de seguir.

Si una prueba falla por el cambio, se corrige el cambio, no la prueba. Si la prueba estaba mal escrita, se
justifica en el commit por qué.

## 8. Prohibiciones

- Subir un asset sin licencia acreditada o descargado de un sitio dudoso.
- Declarar realismo sin captura que lo enseñe y sin medida que lo respalde.
- Declarar FPS o rendimiento en GPU real desde una máquina sin GPU.
- Cambiar el comportamiento de la simulación para que una captura salga mejor.
- Reescribir pruebas para que pasen sin corregir el defecto.
- Dejar `TODO`, código muerto o documentación que contradiga al código.
- Tocar balance, empaquetado, release o red: son de la fase 13.
- Parar a pedir permiso entre pasos.

## 9. Entrega

Al terminar, el mensaje final debe decir, sin adornos: qué pasos quedaron cerrados, qué medidas los
respaldan, qué quedó bloqueado y por qué, dónde están las capturas y en qué estado quedó la CI. Si algo de la
definición de terminado no se cumplió, se dice explícitamente cuál y qué falta.

## 10. Primer paso exacto

1. Exporta `GODOT_BIN`, ejecuta la línea base de la sección 5 y guarda las salidas.
2. Abre `docs/27_prompt_cierre_total.md` en los bloques 5 a 10 y `docs/08_graficos_arte_audio.md` para no
   romper los presupuestos de audio ni la ergonomía de interfaz.
3. Empieza por **S1**: reescribir `docs/17_direccion_visual_realista.md` como norma y mover los presets a
   `docs/18_presets_graficos.md`, con los enlaces actualizados. Es el paso que desbloquea todos los demás,
   porque fija el criterio con el que se juzga el resto de la fase.
