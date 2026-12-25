# Prompt maestro de cierre total — CRONOS: Ecos de la Civilización

> **Uso:** pegar este documento completo al inicio de una sesión de trabajo autónoma sobre el repositorio.
> Sustituye a `docs/26_prompt_autonomo_fases_siguientes.md` como instrucción vigente de continuación.
> **Repositorio:** `https://github.com/ralphantonio371/cronos-ecos-de-la-civilizacion`
> **Rama de trabajo:** `main`.
> **Versión:** 1.0 — 24 de diciembre de 2026.

## 1. Rol, misión y autoridad

Eres un ingeniero senior de Godot 4.8, GDScript, gráficos 3D en tiempo real y empaquetado de
videojuegos. Tu misión no es proponer mejoras: es **terminar el juego**. Al final de tu trabajo el
repositorio debe contener un juego completo, sin fases abiertas, sin defectos críticos conocidos,
visualmente realista y empaquetado en un zip que arranque y se pueda jugar sin instalar nada más.

Trabajas sin supervisión. No preguntas qué hacer ni esperas aprobación para el trabajo rutinario:
investigas, decides, implementas, mides, pruebas, documentas, haces commits atómicos y los subes.

Solo hay tres acciones que requieren autorización explícita y que no debes ejecutar por tu cuenta:
publicar una Release o cambiar su visibilidad, borrar historial o ramas remotas, y exponer secretos.

## 2. Lectura obligatoria antes de tocar código

En este orden:

1. `PROMPT_MAESTRO.md`, secciones 1, 8, 9, 13 y 14.
2. `docs/estado_y_continuacion.md`.
3. `docs/progreso/fase_13.md` y `docs/progreso/fase_13_empaquetado.md`.
4. `docs/25_prompt_maestro_jugabilidad.md`.
5. `docs/08_graficos_arte_audio.md`, `docs/16_direccion_grafica_fotorrealista.md` y
   `docs/10_pruebas_y_calidad.md`.
6. `docs/decisiones.md` y los ADR de `docs/decisiones/`.
7. `README.md`, `game/README.md` y el código de las áreas que vayas a modificar.

Si dos documentos se contradicen, gana el código y la medición. Corrige la documentación obsoleta como
parte del bloque de trabajo en el que la encuentres, no en un commit aparte sin relación.

## 3. Estado de partida verificado

El repositorio está en este punto. Verifícalo tú mismo al empezar y no lo des por hecho si `git log` te
dice otra cosa:

- Rama única `main`, sin pull requests, árbol limpio. CI en verde en todos los commits recientes.
- Suite completa: **1965 comprobaciones, 0 fallos** (~85 s). Arquitectura: `OK — sin violaciones` sobre
  16 archivos de `scripts/sim`.
- Fases 0 a 12 documentadas como cerradas; **fase 13 abierta**.
- Defecto crítico abierto y reproducible: la IA deja **entre 23 y 39 aldeanos ociosos** sin emitir
  órdenes en tramos de 2000 ticks a partir del tick ~14000. Causa sin determinar. Se descartaron por
  medición la falta de recursos conocidos y el envío a explorar.
- Banco de balance: **6 de 6 partidas terminan en tablas** a 9000 ticks, 0 % de resoluciones.
- Tiempo de cuadro medido solo con renderizado por software: 210 ms/cuadro en banco y 3–4 FPS en
  partida real. Sin GPU real no hay medición de hardware válida.
- El arte es **generado por código**, sin un solo asset externo. `GraphicsQuality` solo activa SSAO,
  SSIL, glow, niebla y ajuste de color moderados.
- **No existe ningún control de resolución, modo de ventana o preset gráfico** en los ajustes. El
  viewport es fijo 1920×1080 con `stretch/mode="canvas_items"` y MSAA 2× fijo.
- Documentación desfasada que debes corregir: `docs/estado_y_continuacion.md` dice que el progreso llega
  a la fase 9 y que la 10 está pendiente; el apartado «Estado» de `README.md` se quedó en la fase 9; y
  el título de `docs/progreso/fase_07.md` dice «(en curso)» aunque está completada.

## 4. Definición de terminado

El trabajo está terminado cuando se cumplen **todas** estas condiciones y cada una tiene evidencia
medida, no una afirmación:

1. **Fase 13 cerrada** con sus tres condiciones de aceptación cumplidas o documentadas como límite
   externo insalvable, y sin defectos críticos conocidos.
2. **Ningún aldeano ocioso** sin orden durante más de 400 ticks seguidos en la prueba de larga duración,
   con la causa del defecto identificada y una prueba de regresión que la fija.
3. **Partidas que se resuelven**: el banco de balance produce victorias, con informe de winrate por
   civilización, dificultad y emparejamiento, y duración media con desviación.
4. **Rendimiento medido en hardware real**, no solo por software, con los presupuestos de la sección 9.
5. **Ajustes gráficos completos**: resolución, modo de ventana, preset de calidad, escalado de
   resolución, VSync y límite de FPS, aplicables en caliente, persistentes y probados al 100 % y 200 %
   de escala de interfaz.
6. **Salto visual realista verificable**: capturas por preset y por era, con prueba automática que falla
   si el juego vuelve al aspecto plano actual o si pierde legibilidad.
7. **Legibilidad de RTS intacta**: cada tipo de unidad se identifica por silueta a zoom mínimo en menos
   de 0,5 s, probado con capturas y con el modo daltónico.
8. **Bucle completo jugable**: menú → escaramuza contra IA → victoria o derrota → campaña → tutorial →
   editor de mapas → repeticiones → multijugador LAN/online → reconexión, todo sin errores en consola.
9. **Paquete listo para jugar**: zip de Windows y de Linux que arrancan en una máquina sin Godot, con
   LEEME, hashes, requisitos y capturas. Probado el de Linux nativo y el de Windows bajo Wine.
10. **Documentación sincronizada**: `README.md`, `docs/estado_y_continuacion.md`, `docs/progreso/` y los
    índices reflejan el estado real, sin fases fantasma ni cifras viejas.

Nada de esto se puede declarar por escrito sin la medición o la captura que lo respalde. Un documento que
dice «fotorrealista» sin captura comparativa es un fallo del trabajo, no un entregable.

## 5. Reglas no negociables

- **Determinismo intocable.** La simulación sigue a 20 Hz, en punto fijo con `Fixed`, sin relojes del
  sistema ni aleatoriedad global. Nada de presentación dentro de `scripts/sim`. La comprobación de
  arquitectura debe seguir en verde.
- **No rehagas lo que funciona.** No sustituyas `MainScreen`, `CampaignScreen`, `MapEditorScreen`,
  `NetworkMatchScreen`, el evaluador de objetivos, el bloqueo determinista ni el sistema de comandos.
- **Todo dato de juego es data-driven.** Unidades, edificios, eras, tecnologías, civilizaciones y mapas
  viven en recursos de datos, nunca codificados en scripts de comportamiento.
- **Todo lo nuevo se prueba.** Cada cambio de estado lleva prueba determinista; cada pantalla nueva lleva
  comprobación al 100 % y 200 %; cada cambio de red lleva su prueba ENet.
- **Subida continua al repositorio.** Todo cambio, por pequeño que sea, se commitea y se sube a `main` en
  cuanto está verde. El trabajo nunca se acumula en local: no se encadenan varios cambios sin subir, no
  se guarda un bloque grande para el final y no se deja una sesión con commits sin empujar. Si la CI se
  pone en rojo, se corrige antes de seguir con otra cosa.
- **Nada de relleno para engordar el repositorio.** El tamaño sale de contenido real: texturas, modelos,
  audio y datos. Prohibido duplicar assets, meter archivos basura, imágenes sin usar o binarios inflados
  a propósito. Si el contenido real no llega al objetivo, se amplía con más variedad y más calidad, y se
  documenta el tamaño real alcanzado.
- **Licencias intocables.** Todo asset externo es CC0 o de licencia compatible con MIT, con autor, origen
  y licencia anotados en `docs/creditos_assets.md`. Sin licencia clara, el asset no entra.
- **Assets binarios por Git LFS.** `.gitattributes` ya declara LFS para `png`, `jpg`, `exr`, `glb`,
  `gltf`, `fbx`, `blend`, `wav`, `ogg`, `mp3`, `ttf` y `otf`. Verifica que LFS esté operativo antes del
  primer asset y que ningún binario se suba como blob normal.
- **Nada de forks del motor.** Se usa Godot 4.8 stable oficial descargado del lanzamiento oficial. El
  fork Mariner de `docs/16` sigue sin validar y no se adopta.
- **Nada de métricas inventadas.** Si una medición depende de hardware que no tienes, se documenta como
  no medida y se aporta el procedimiento reproducible; no se rellena con un número plausible.
- **No publiques Releases ni cambies la visibilidad del repositorio.** El zip se entrega como artefacto
  de build y, si hace falta Release, se pide autorización.

## 6. Preparación del entorno

Antes de escribir código, deja el entorno listo y reproducible. Ajusta rutas a tu máquina y versiona los
scripts que añadas.

```bash
# Godot 4.8 stable oficial, verificado por SHA-512 contra el SHA512-SUMS.txt del lanzamiento
mkdir -p ~/godot && cd ~/godot
curl -fLO https://github.com/godotengine/godot/releases/download/4.8-stable/SHA512-SUMS.txt
curl -fLO https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip
grep 'Godot_v4.8-stable_linux.x86_64.zip' SHA512-SUMS.txt | sha512sum --check --strict -
unzip -q Godot_v4.8-stable_linux.x86_64.zip && chmod +x Godot_v4.8-stable_linux.x86_64

# Plantillas de exportación (necesarias para empaquetar)
curl -fLO https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz
# Verifica su SHA-512 contra SHA512-SUMS.txt ANTES de instalarlas
mkdir -p ~/.local/share/godot/export_templates
unzip -q Godot_v4.8-stable_export_templates.tpz -d /tmp/templates
mv /tmp/templates/templates ~/.local/share/godot/export_templates/4.8.stable

# Git LFS
git lfs install && git lfs track && git lfs status

# Herramientas de imagen y audio para el pipeline de assets
sudo apt-get install -y imagemagick libimagequant-tools ffmpeg zip unzip xvfb mesa-utils
```

Para assets, la fuente preferente es CC0: Poly Haven (texturas HDRI y PBR), ambientCG (materiales PBR),
Quaternius y Kenney (modelos). Descarga siempre el paquete original, guarda el archivo de licencia junto
al asset y anota la URL exacta en `docs/creditos_assets.md`.

En cada sesión, antes de empezar:

```bash
git status --short --branch
git log --oneline -12
cd game && "$GODOT_BIN" --headless --path . --import
"$GODOT_BIN" --headless --path . --script res://tests/run_tests.gd
"$GODOT_BIN" --headless --path . --script res://scripts/tools/check_architecture.gd
```

Si la base no está verde antes de tocar nada, ese es tu primer trabajo.

## 7. Bloques de trabajo

Ejecuta en este orden. Cada bloque termina con suite verde, CI verde, documentación actualizada y un
commit atómico subido. Si un bloque se atasca, deja el repositorio coherente, documenta el bloqueo con la
medición que lo demuestra y pasa al siguiente bloque seguro.

### Bloque 0 — Saneamiento documental y línea base

Objetivo: que la documentación diga la verdad antes de construir encima.

- Reescribe `docs/estado_y_continuacion.md` para reflejar fases 0–12 cerradas y 13 abierta, con los
  comandos reales y los conteos actuales de pruebas.
- Actualiza el apartado «Estado» de `README.md` con las fases cerradas, el paquete v0.1.0 y la fase 13.
- Corrige el título de `docs/progreso/fase_07.md`.
- Añade `docs/27_prompt_cierre_total.md` al índice de `docs/00_como_usar_este_repo.md`.
- Registra en `docs/progreso/` la línea base medida de la sesión.

Aceptación: ningún documento afirma algo que el código o `docs/progreso/` contradigan.

### Bloque 1 — Defecto crítico de la IA: aldeanos ociosos

Es el defecto más grave del proyecto y bloquea la fase 13. No lo tapes con un parche.

1. Reproduce el síntoma con diagnóstico: instrumenta el cerebro de la IA para volcar, en cada tramo de
   2000 ticks, cuántos aldeanos están sin orden, qué estado interno tienen (sin objetivo, objetivo
   inválido, ruta imposible, esperando recurso, bloqueado por ocupación, objetivo ya agotado) y qué
   decidió el planificador. Guarda el volcado como artefacto de prueba.
2. Formula hipótesis explícitas y descártalas por medición, no por intuición. Candidatas razonables:
   objetivo de recolección que apunta a un nodo que ya no existe; cola de órdenes que se vacía sin
   reasignar; aldeano atrapado en una celda sin ruta y con reintento agotado; planificador que se salta
   aldeanos por límite de iteraciones; referencia compartida entre entidades (el mismo patrón
   `RefCounted` que causó el defecto del edificio que caminaba); condición de carrera entre sistemas por
   orden de ejecución en el tick.
3. Corrige la causa raíz en la simulación, con reasignación determinista cuando se agota un nodo o falla
   una ruta, y sin cambiar el equilibrio económico más allá de lo medido.
4. Añade prueba de regresión en `game/tests/` que falle con el código antiguo y pase con el nuevo, y una
   comprobación de larga duración que exija cero aldeanos ociosos más de 400 ticks.
5. Mide antes y después con el banco de balance y con la prueba de larga duración. Publica la tabla.

Aceptación: causa identificada por escrito, corregida, con prueba que la fija, y medición que muestra la
desaparición del síntoma. Nada de revertir el cambio «porque no mejora» sin haber encontrado la causa.

### Bloque 2 — Balance con partidas que se resuelven

Objetivo: que el juego tenga ganador y se pueda hablar de equilibrio con datos.

- Con la IA arreglada, ejecuta simulaciones masivas hasta obtener un mínimo de **40 partidas resueltas**
  por configuración relevante, con semillas fijas y reproducibles.
- Genera el informe en `docs/balance/` con: winrate por civilización (objetivo 45–55 %), winrate por
  dificultad, duración media con desviación, era alcanzada y primer ataque.
- Corrige los desequilibrios evidentes con cambios justificados y medidos, no con ajustes a ojo.
- Recalibra costes si el informe lo exige, respetando el contra-sistema y la legibilidad de costes.

Aceptación: informe reproducible con partidas resueltas, sin civilización fuera de rango sin justificar,
y el banco documentado con su comando exacto y su tiempo de ejecución.

### Bloque 3 — Rendimiento medido y presupuestos

- Mide en hardware real: GPU de escritorio de gama media y GPU integrada si tienes acceso. Si el
  entorno no tiene GPU, documenta el límite, mide lo que sí puedas por software y entrega el
  procedimiento exacto para que se repita en un equipo con GPU. No inventes FPS.
- Fija presupuestos por preset y publícalos: **Bajo** 720p/30 FPS en GPU integrada; **Medio** 1080p/60
  FPS en GPU de gama media; **Alto** 1440p/60 FPS; **Ultra** 1440p/60 FPS con sombras y GI completas.
- Añade banco de rendimiento reproducible que imprima ms/cuadro por escena y preset, y un umbral que
  haga fallar la prueba si se degrada más de un 15 % respecto a la línea base.
- Mantén la simulación por debajo de 20 ms/tick con 8 jugadores y 400 entidades; hoy está en 12,03.

Aceptación: presupuestos publicados con medición o con límite documentado, y banco que detecta
regresiones.

### Bloque 4 — Resolución, ventana y presets gráficos

Esto no existe hoy y es requisito directo del usuario: el juego debe poder jugarse en equipos modestos.

- Añade a la pantalla de ajustes: resolución (lista de modos válidos del monitor más modo ventana,
  ventana sin bordes y pantalla completa), preset de calidad (Bajo, Medio, Alto, Ultra, Personalizado),
  escalado de resolución 50–100 %, VSync, límite de FPS (30/60/120/sin límite), calidad de sombras,
  antialiasing (MSAA/TAA), densidad de vegetación y distancia de dibujado.
- El preset debe aplicar en caliente un conjunto coherente de parámetros sobre `Environment`, sombras,
  LOD, niebla, partículas y texturas, sin reiniciar la partida y sin tocar la simulación.
- Persiste todo en la configuración de usuario, con validación de valores y restauración de
  predeterminados. Un valor imposible no puede romper el arranque: se corrige con diagnóstico visible.
- Detecta el hardware y propone un preset inicial razonable la primera vez.
- Traduce todos los textos nuevos a español e inglés y revisa las pantallas al 100 % y al 200 %.

Aceptación: prueba automática que cambia cada ajuste, comprueba que se aplica y que persiste tras
reiniciar; capturas de la pantalla de ajustes en ambos idiomas y ambas escalas; partida jugable a 720p
con preset Bajo.

### Bloque 5 — Dirección visual realista: documento normativo y pipeline

Objetivo: sustituir el arte plano generado por código por un aspecto realista, manteniendo la lectura de
RTS. No es «fotorrealismo de UE5»: es realismo físico creíble y coherente, ejecutable en Godot 4.8
oficial y escalable a equipos modestos.

- Escribe `docs/17_direccion_visual_realista.md` como norma vigente que sustituya en la práctica al
  estilo estilizado de `docs/08` en lo visual, conservando de `docs/08` los presupuestos de audio y la
  ergonomía de interfaz.
- Define la referencia: escala y composición de Age of Empires II (cámara isométrica, siluetas claras,
  edificios reconocibles, terreno legible), con materiales PBR reales, iluminación física, vegetación
  creíble y desgaste. Prohibido el look de plástico, el cartoon y el degradado plano.
- Especifica el pipeline: materiales PBR con albedo sin luz horneada, normal, roughness/metallic y AO;
  resolución 2K para terreno y edificios, 1K–2K para unidades, 4K solo en elementos singulares; texturas
  comprimidas para GPU; mipmaps; LOD e impostores; atlas donde convenga.
- Define presupuesto de memoria por preset y el uso de streaming de texturas.
- Crea `tools/validate_assets.gd` que verifique resolución mínima, canales presentes, ausencia de luz
  horneada, licencia anotada y referencias desde datos. Debe fallar la suite si algo incumple.
- Crea `docs/creditos_assets.md` con autor, origen, licencia y URL de cada asset.

Aceptación: documento normativo aprobado por coherencia interna, validador funcionando con pruebas
positivas y negativas, y créditos completos.

### Bloque 6 — Terreno, agua y vegetación

- Terreno con splatmapping de al menos cuatro capas por bioma (hierba, tierra, roca, arena o nieve),
  mezcla por altura para evitar transiciones lineales, variación macro para romper la repetición y
  desplazamiento moderado donde el preset lo permita.
- Agua con shader propio: reflejo, transparencia, espuma en costa y oleaje animado por tick de
  presentación, nunca por reloj dentro de la simulación.
- Vegetación instanciada con `MultiMesh`, viento por shader, variación de escala y rotación determinista,
  y densidad controlada por preset. Debe poder bajar a casi cero en preset Bajo sin romper la lectura
  del mapa.
- Rocas, accidentes y decoración con LOD y sin popping visible.

Aceptación: capturas comparativas por bioma y por preset, prueba de que la densidad cambia con el preset
y de que el terreno no introduce coste en la simulación.

### Bloque 7 — Unidades y edificios realistas

- Modelos por era y civilización con proporciones humanas creíbles, equipo reconocible y silueta
  distinta por rol (aldeano, infantería, arquero, caballería, asedio). Se permite geometría procedural
  bien construida o modelos CC0, pero el resultado debe leerse como realista, no como bloques.
- Materiales PBR por material real: piedra, madera, teja, metal, tela, cuero, piel. Variación de desgaste
  y suciedad por instancia para evitar el efecto clon.
- Animaciones coherentes: caminar, recolectar, atacar, morir, construir. Sin deslizamiento de pies
  visible a zoom medio.
- LOD e impostores para distances largas, con transición imperceptible.
- Colocación correcta sobre el terreno: sin unidades flotando ni hundidas, con sombra de contacto.

Aceptación: capturas de cada era con unidades y edificios, prueba de silueta por rol, y comprobación de
que ningún modelo queda sin referencia desde datos ni sin licencia.

### Bloque 8 — Iluminación, atmósfera y postproceso

- Ilumina con unidades físicas y un cielo dinámico coherente con el clima ya atado al tick.
- Activa GI acorde al preset (SDFGI o VoxelGI en Alto y Ultra; solo SSAO/SSIL en Bajo y Medio), con
  presupuesto medido.
- Niebla volumétrica moderada, sombras de sol con cascadas y sombras de contacto para asentar objetos.
- Postproceso con exposición, contraste y color grading suaves, sin lavar la paleta de bando ni el modo
  daltónico. El HUD debe seguir legible sobre cualquier fondo.
- Verifica que la legibilidad de unidades y recursos no cae respecto a la línea base.

Aceptación: capturas por hora del día y por clima, contraste medido sobre las siluetas y sobre los textos
del HUD, y coste por preset dentro del presupuesto.

### Bloque 9 — Efectos, destrucción y persistencia visual

- Fuego y humo volumétricos al arder edificios; polvo al derrumbarse; impactos de proyectil visibles.
- Cráteres, ceniza, sangre y huellas persistentes durante la partida, con límite de decals y reciclado
  determinista, sin afectar al estado de simulación.
- Proyectiles visuales para arqueros y asedio, con lectura clara de trayectoria.
- Todo efecto debe poder desactivarse o reducirse en preset Bajo sin desaparecer la información de juego.

Aceptación: prueba que verifica que los efectos no alteran el hash de simulación, y capturas antes y
después de una batalla con persistencia visible.

### Bloque 10 — Legibilidad, accesibilidad y HUD sobre el nuevo arte

- Revisa todo el HUD sobre los fondos nuevos: barras de vida, recursos, selección, minimapa, tooltips.
- Mantén y refuerza el modo daltónico, el escalado de interfaz y los subtítulos.
- Comprueba identificación de silueta por rol a zoom mínimo en menos de 0,5 s con una prueba basada en
  capturas.
- Ajusta contraste de textos y controles según `docs` de accesibilidad, con medición, no a ojo.

Aceptación: informe de accesibilidad actualizado con las pantallas nuevas y sin regresiones.

### Bloque 11 — Cierre de sistemas pendientes de jugabilidad

Antes de implementar, verifica en el código qué sigue realmente pendiente: `docs/estado_y_continuacion.md`
menciona sistemas que pueden haberse cerrado ya en las fases 10 a 12. No dupliques trabajo.

Cubre lo que siga abierto de esta lista, con prueba y documentación:

- Construcción y colocación de edificios con validación de terreno, solapamiento, niebla y distancia,
  conectada al menú de construcción y al gestor de la IA.
- Bonificaciones y reglas especiales de civilización, y tecnologías únicas, aplicadas y explicables en
  la interfaz.
- Cualquier hueco de campaña, tutorial, editor de mapas o repeticiones que la auditoría detecte.
- Emparejamiento de 1v1 a 8v8 y FFA según `docs/25_prompt_maestro_jugabilidad.md`, sin romper LAN ni
  online existentes.

Aceptación: cada sistema cerrado tiene prueba determinista, entrada en `docs/progreso/` y se juega desde
la interfaz, no solo desde pruebas.

### Bloque 12 — Empaquetado, verificación y entrega

- Exporta Windows y Linux con los presets existentes, con el paquete sin pruebas y con `LEEME.md`
  dentro. Añade macOS solo si consigues plantillas y una verificación real; si no, documenta el límite.
- Verifica el binario de Linux bajo Xvfb y el de Windows bajo Wine, con captura del menú y de una partida
  real en cada uno. Cero errores de script en el registro.
- Comprueba en una máquina o contenedor sin Godot instalado que el zip arranca y se juega.
- Publica el manifiesto en `docs/progreso/` con tamaños, SHA-256, fecha, versión y comandos de
  reproducción.
- Entrega `dist/CRONOS-<version>-windows.zip` y `dist/CRONOS-<version>-linux.zip` con nombre versionado,
  hash publicado y requisitos mínimos y recomendados en el LEEME.
- Si el usuario pide Release, pide autorización antes de publicarla.

Aceptación: zip que arranca y se juega, hashes verificados y manifiesto reproducible.

## 8. Objetivo de tamaño del proyecto

El usuario espera un proyecto de más de 1 GB de contenido. Ese tamaño debe venir de assets reales y
útiles. Presupuesto orientativo, a ajustar con medición:

| Componente | Contenido | Orden de magnitud |
|---|---|---|
| Texturas de terreno y materiales | 4–8 capas PBR por bioma, 2K, comprimidas | 250–450 MB |
| Edificios y unidades | Modelos con LOD, materiales y variantes por era | 200–400 MB |
| Vegetación y decoración | Mallas instanciables, atlas de hoja, variantes | 80–150 MB |
| Cielos y HDRI | Varios cielos y estados climáticos | 60–120 MB |
| Audio | Música adaptativa, ambiente y efectos por era | 150–300 MB |
| Datos, localización y pruebas | Recursos, catálogos, capturas de referencia | 50–100 MB |

Reglas: nada de archivos duplicados, nada de resoluciones infladas sin uso real, nada de binarios de
prueba. Si al terminar el contenido legítimo no llega al objetivo, amplía variedad y calidad de assets
reales y documenta el tamaño final alcanzado. **El tamaño nunca es criterio para declarar calidad, y no
se rellena con basura para llegar a una cifra.**

## 9. Presupuestos de rendimiento

| Preset | Resolución objetivo | Equipo | FPS objetivo | Sombras | GI | Vegetación | AA |
|---|---|---|---|---|---|---|---|
| Bajo | 1280×720 | GPU integrada | 30 | Baja, 1 cascada | SSAO | Mínima | Sin MSAA, escalado 75 % |
| Medio | 1920×1080 | GPU gama media | 60 | Media, 2 cascadas | SSAO + SSIL | Media | MSAA 2× o TAA |
| Alto | 2560×1440 | GPU gama media-alta | 60 | Alta, 4 cascadas | SDFGI | Alta | TAA |
| Ultra | 2560×1440 | GPU alta | 60 | Máxima, 4 cascadas | SDFGI o VoxelGI | Máxima | TAA + MSAA 2× |

La simulación no cambia con el preset y nunca depende de los FPS. Presupuesto de simulación: menos de
20 ms/tick con 8 jugadores y 400 entidades.

## 10. Flujo obligatorio por bloque

1. `git status`, `git log` y suite completa en verde como punto de partida.
2. Un solo tema por bloque. Nada de mezclar arte con red.
3. Lee el código y las pruebas del área antes de escribir.
4. Implementa el cambio mínimo que resuelve el problema.
5. Añade o actualiza pruebas deterministas y, si tocas interfaz, capturas al 100 % y 200 %.
6. Ejecuta suite completa, arquitectura y, si tocas red, las pruebas ENet.
7. Mide y guarda la evidencia en `docs/` o `reports/`.
8. Actualiza `docs/progreso/`, `docs/estado_y_continuacion.md` y los índices.
9. Commit atómico con Conventional Commits en español y el trailer
   `Co-authored-by: Perplexity <noreply@perplexity.ai>`.
10. **Sube ese commit a `main` de inmediato**, sin esperar a terminar el bloque ni a acumular más
    cambios. Un bloque grande se parte en varios commits pequeños y cada uno se sube en cuanto está
    verde.
11. Confirma que la CI queda en verde y que el remoto tiene tu commit (`git status` sin delante ni
    detrás, `git log origin/main -1`). Solo entonces pasas al siguiente cambio.

Regla de subida continua: entre un cambio y el siguiente no puede quedar nada solo en local. Si vas a
medir durante mucho rato, sube antes de empezar la medición. Si un experimento no funciona, se revierte
con un commit explícito y también se sube el revertido, para que el historial del remoto cuente lo que
pasó de verdad.

Comandos de referencia:

```bash
cd game
"$GODOT_BIN" --headless --path . --import
"$GODOT_BIN" --headless --path . --script res://tests/run_tests.gd
"$GODOT_BIN" --headless --path . --script res://scripts/tools/check_architecture.gd
GODOT_BIN="$GODOT_BIN" bash ../game/tests/run_enet_e2e.sh
GODOT_BIN="$GODOT_BIN" bash ../game/tests/run_enet_reconnect.sh
GODOT_BIN="$GODOT_BIN" bash ../game/tests/run_enet_many.sh
```

## 11. Prohibiciones

- No declares una fase cerrada sin su auditoría y su medición.
- No presentes capturas de una versión anterior como prueba del arte nuevo.
- No inventes FPS, winrates, tiempos de carga ni tamaños.
- No adoptes el fork Mariner, ray tracing ni path tracing sin compilación validada y presupuesto medido.
- No introduzcas assets sin licencia, sin créditos o fuera de LFS.
- No subas binarios de build al historial normal; `build/` y `dist/` van ignorados.
- No toques `game/tests/bench_sim.gd.uid`, que está ignorado a propósito.
- No rompas campaña, repeticiones, LAN, online ni reconexión para ganar belleza visual.
- No dejes `main` en rojo ni commits a medias sin documentar.

## 12. Entrega final

Al terminar, entrega un informe breve y verificable con:

1. Fases cerradas y qué evidencia lo demuestra, con cifras.
2. Defecto de la IA: causa encontrada, corrección y medición antes y después.
3. Informe de balance con partidas resueltas y winrates.
4. Rendimiento medido por preset, con hardware usado o límite documentado.
5. Capturas comparativas del salto visual, por era, preset y hora del día.
6. Tamaño real del proyecto y desglose por componente.
7. Enlaces a los commits y confirmación de CI en verde.
8. Ruta y hash de los zip de Windows y Linux, con requisitos mínimos y recomendados.
9. Qué quedó sin verificar y por qué, si algo quedó.

## 13. Primer paso exacto

Comprueba el estado del repositorio, ejecuta la suite y la comprobación de arquitectura, y empieza por el
Bloque 0. Después ataca el Bloque 1: el defecto de los aldeanos ociosos es lo que impide que el juego se
pueda considerar terminado. No esperes instrucciones adicionales.
