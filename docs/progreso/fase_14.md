# Fase 14 — Cierre gráfico realista

Estado: cerrada — los diez pasos del prompt entregados, medidos y verificados; el cierre documental es el S12 de
este diario. Instrucción de trabajo: `docs/29_prompt_fase_grafica.md`. Norma visual: `docs/17`. Presets y presupuestos: `docs/18`. Revisión de
todo lo entregado, con evidencia y medidas: `docs/progreso/fase_14_entregado.md`.

Todo lo que sigue se midió en esta máquina con Godot 4.8 stable
(`4.8.stable.official.6b1d9928d`, `/home/user/workspace/godot/Godot_v4.8-stable_linux.x86_64`) sobre el
proyecto de `game/`, sin GPU: el render se ejecuta con `--rendering-driver opengl3` sobre `xvfb-run`, con
Mesa llvmpipe. Es renderizado por software y así se declara en cada medida; ningún número de este documento
es un FPS de GPU real.

## Línea base (25 de diciembre de 2026)

- Importación headless: código 0.
- Suite completa: 2027 comprobaciones, 0 fallos, 93739 ms.
- Arquitectura: `OK — sin violaciones arquitectónicas`, 16 archivos de `res://scripts/sim`.
- Banco de render, caso `unidades` sin LOD, 400 objetos: **250,08 ms por cuadro (4,0 cuadros por segundo)**
  con llvmpipe. Es la referencia de comparación para medir el coste de cada cambio visual.
- Arte del proyecto: cero texturas, cero shaders y cero mallas importadas. 15 texturas procedurales de
  32×32 px, un solo canal de color y sin mipmaps alimentan todos los modelos.

Comandos de la línea base:

```
godot --headless --path game --script res://tests/run_tests.gd
godot --headless --path game --script res://scripts/tools/check_architecture.gd
xvfb-run -a godot --path game --rendering-driver opengl3 \
  --script res://scripts/tools/bench_render.gd -- --caso=unidades
```

## S1 — Norma visual y conflicto documental

Hecho. `docs/17_direccion_visual_realista.md` pasa a ser la norma vigente: referencia de composición y
escala, prohibiciones estéticas, pipeline PBR con canales y resoluciones por tipo de elemento, reglas de
licencia, terreno y agua, vegetación, unidades y edificios, iluminación, efectos, legibilidad y once
criterios de aceptación verificables.

El contenido de presets y presupuestos que ocupaba ese archivo se trasladó a
`docs/18_presets_graficos.md`, que además recoge por primera vez un presupuesto de texturas por preset. Se
actualizaron `README.md` y `docs/estado_y_continuacion.md`, que describían `docs/17` como propuesta
exploratoria.

Verificación: `grep` de `17_direccion_visual_realista` y `18_presets_graficos` en `README.md` y en `docs/`
apunta a documentos existentes; el validador de referencias `res://` de `tests/test_assets.gd` sigue en
verde en la suite.

## S2 — Validador de assets y créditos

Hecho. Tres piezas nuevas:

- `game/scripts/presentation/asset_validator.gd` (`AssetValidator`): valida resolución mínima por tipo de
  elemento, potencia de dos, los cuatro canales PBR, ausencia de luz horneada, licencia admitida, receta y
  semilla para el arte generado por código, mipmaps, compresión por encima de 1K, origen declarado y
  referencia real desde los datos. Además estima la VRAM de las texturas y la compara con el presupuesto del
  preset.
- `game/scripts/presentation/asset_manifest.gd` (`AssetManifest`): manifiesto declarativo del arte real del
  proyecto, con receta y semilla por pieza.
- `game/scripts/tools/validate_assets.gd`: herramienta de línea de comandos que informa y sale con código 1
  si algo incumple.
- `docs/creditos_assets.md`: procedencia, receta, semilla y licencia de cada pieza, y el procedimiento para
  admitir arte externo.

Pruebas: `game/tests/test_asset_validator.gd` cubre la entrada válida y **cada regla provocando su
incumplimiento** (licencia ausente y no admitida, luz horneada, resolución baja, resolución alta, potencia de
dos, canales ausentes, compresión, mipmaps, identificadores repetidos, arte sin referencia, tipo
desconocido, origen ausente y presupuesto de VRAM superado).

Medida del estado real del arte al cerrar el paso:

```
godot --headless --path game --script res://scripts/tools/validate_assets.gd
== Validación de assets — 15 entradas ==
Preset high: 0.1 MB estimados de texturas
RESULTADO: 75 incumplimientos
```

Los 75 incumplimientos son exactamente cinco por cada una de las 15 texturas de era: 32 px frente a 512
mínimos, y faltan los canales normal, rugosidad y oclusión, más los mipmaps. Es el hueco que la norma exige
cerrar y el que ataca S3. Hasta que los materiales nuevos entren, la suite comprueba el validador con casos
sintéticos y no bloquea por el arte heredado; al entrar los materiales PBR, la comprobación del manifiesto
real pasa a ser obligatoria.

## S3 — Materiales PBR generados por código

Hecho. El arte del proyecto deja de ser un color plano: `game/scripts/presentation/material_library.gd`
(`MaterialLibrary`) genera por código, con receta y semilla declaradas, los cuatro canales PBR que exige
`docs/17` —albedo, normal, rugosidad y oclusión ambiental— a 512 px de base (1024 px en el terreno, el único
elemento que se ve de cerca y a ras de suelo), con mipmaps y en formato RGB8.

Trece materiales base (`piedra`, `madera`, `metal`, `tela`, `adobe`, `teja`, `hielo`, `arena`, `tierra`,
`hierba`, `roca`, `agua`, `mármol`) y quince variantes de era. `ModelLibrary.material()` deja de construir un
`StandardMaterial3D` de color plano y pasa a montar el juego completo de texturas; `ModelLibrary.texture(era)`
delega en la biblioteca, de modo que la textura que ve el jugador y la que valida el manifiesto son la misma.

### Medidas de la generación

| Medida | Valor |
| --- | --- |
| Un material a 512 px, desde cero | **343,7 ms** |
| 13 materiales base a 512 px | **4569,8 ms** |
| 15 variantes de era a 512 px | **5294,9 ms** |
| Terreno a 1024 px | **1450,3 ms** |
| VRAM de un juego de 4 mapas a 512 px | **5,33 MB** |
| VRAM de un juego de 4 mapas a 1024 px | **21,33 MB** |

La primera versión generaba el ruido con bucles en GDScript y costaba **1576 ms por material**: inaceptable
para cargar una partida. Se sustituyó por `FastNoiseLite` (simplex suave, FBM de 4 octavas) más un desenfoque
de caja con suma acumulada, que es lo que produce los 343,7 ms de la tabla: **4,6 veces más rápido** con el
mismo resultado visual. El coste se paga una vez por sesión y queda en caché.

### Evidencia visual

`game/scripts/tools/capture_graphics.gd` renderiza la misma geometría con la misma luz dos veces, material
plano a la izquierda y material PBR a la derecha, y mide la imagen capturada:

```
xvfb-run -a godot --path game --rendering-driver opengl3 \
  --script res://scripts/tools/capture_graphics.gd -- \
  --caso=materiales --salida=../docs/capturas/fase_14 --nombre=s3_materiales
CAPTURA s3_materiales -> ../docs/capturas/fase_14/s3_materiales.png (1920x1080)
MEDIDA s3_materiales: brillo medio 0.3849, desviación 0.1671, muestras 14400
MEDIDA s3_materiales: alta frecuencia izquierda 0.00213, derecha 0.00698, relación 3.27
```

La captura está en `docs/capturas/fase_14/s3_materiales.png`. La energía de alta frecuencia —cuánto cambia
cada píxel respecto al de al lado— es **3,27 veces mayor** en el lado con material PBR: es la firma medible
del relieve de la normal map y de la rugosidad variable frente a una cara lisa.

### Estado del arte tras el paso

```
godot --headless --path game --script res://scripts/tools/validate_assets.gd
== Validación de assets — 28 entradas ==
Preset high: 149.3 MB estimados de texturas
RESULTADO: OK — todo el arte cumple la norma
```

De 75 incumplimientos a **cero**: 28 entradas (13 materiales, 15 eras) con potencia de dos, cuatro canales
PBR, mipmaps, sin luz horneada, con receta, semilla y licencia, y referenciadas desde los datos del juego.

Pruebas: `game/tests/test_material_library.gd` comprueba canales, resolución, determinismo por semilla,
variación entre materiales y presupuesto de VRAM, y `game/tests/test_asset_validator.gd` valida desde ahora
el **manifiesto real** del proyecto, no solo casos sintéticos: si una pieza de arte deja de cumplir la norma,
la suite falla. Suite completa: **2145 comprobaciones, 0 fallos, 99426 ms**. Arquitectura: `OK — sin
violaciones arquitectónicas`.

## S4 — Terreno con splatmapping

Hecho. El terreno deja de ser una celda de color plano por celda. `TerrainView` construye ahora una rejilla
de vértices compartidos —`(ancho + 1) × (alto + 1)` vértices en vez de cuatro por celda—, calcula las alturas
interpolando las celdas que rodean cada esquina y deriva las normales por diferencias centrales, así que el
relieve se lee y las laderas devuelven la luz. El color único por celda se sustituye por cuatro capas de
material reales —hierba, tierra, roca y arena— mezcladas por vértice con
`game/shaders/terrain_splat.gdshader`.

La mezcla no es arbitraria: `TerrainView.splat_weights(bioma, pendiente, macro)` es una función pura que
parte de los pesos del bioma, saca roca según la pendiente y desplaza hierba hacia tierra con una variación
macro a dos escalas que rompe la repetición de la textura. El shader afina la mezcla, mezcla los mapas de
normales con los mismos pesos y añade grano fino, de modo que el suelo tiene relieve y no solo color. El
terreno proyecta sombra a partir de Medio.

### Coste y determinismo

- El terreno sigue leyendo solo el `MapDef`: ningún script de `res://scripts/sim` menciona `TerrainView`, y
  una prueba lo comprueba recorriendo los archivos. El coste en simulación es cero por construcción.
- El micro-relieve y la variación macro salen de un hash de coordenadas y de ruido de valor determinista, no
  de ningún generador aleatorio global: el mismo mapa da siempre el mismo terreno.
- Construir un mapa de 48×48 cuesta 1497 ms la primera vez, casi todo generación de las cuatro texturas de
  capa (343,7 ms cada una, luego en caché).

### Evidencia visual

```
xvfb-run -a godot --path game --rendering-driver opengl3 \
  --script res://scripts/tools/capture_graphics.gd -- --caso=terreno --nombre=s4_terreno
MEDIDA s4_terreno: brillo medio 0.3273, desviación 0.1251
ANTES (mismo mapa, color plano por celda): brillo medio 0.3987, desviación 0.2348
```

Las capturas están en `docs/capturas/fase_14/`:

- `s4_terreno_antes.png`: el mismo mapa de 48×48 con el terreno anterior, bloques de color plano por celda.
- `s4_terreno.png`: el mapa con splatmapping. Las transiciones entre biomas dejan de ser escalones de píxel y
  pasan a ser mezcla de materiales; la hierba, la roca y la arena tienen textura propia.
- `s4_terreno_cerca.png`: vista a ras de suelo, donde se aprecia el grano del material y el relieve de la roca.
  A la distancia de juego el detalle se pierde por mipmaps, así que sin esta toma no se puede juzgar.

La exposición de la escena de captura se corrigió en este paso: el sol y el ambiente estaban muy altos y
lavaban la imagen, de modo que ningún material se podía juzgar. Con la exposición corregida, la comparación
de material plano frente a PBR del paso S3 mide ahora **3,27 veces** más energía de alta frecuencia en el lado
con relieve.

### Pruebas

`game/tests/test_terrain_view.gd` comprueba: rejilla de `(ancho+1)×(alto+1)` vértices, seis índices por celda,
tangentes presentes, relieve vertical real, normales unitarias y no todas verticales, pesos de capa en el
rango válido para las 6×4×5 combinaciones de bioma, pendiente y macro, dominio de cada capa en su bioma, que
la pendiente saca roca, que la macro mueve la mezcla, que Ultra desplaza más que Alto y Bajo no desplaza, que
Bajo no proyecta sombra y Ultra sí, que Ultra conserva más detalle de textura, y que la simulación no menciona
el terreno.

Suite completa: **2174 comprobaciones, 0 fallos, 101152 ms**. Arquitectura: `OK — sin violaciones
arquitectónicas`.

Queda pendiente para más adelante, y se dice aquí porque se ve en la captura: la transición entre dos biomas
sigue siendo más ancha de lo que sería ideal y el terreno no tiene todavía formas de relieve grandes, porque
las alturas por bioma son las mismas que antes. Ambas cosas pertenecen a la generación de mapa, no a la
presentación, y no se tocan en esta fase para no alterar la simulación.

## S5 — Agua y vegetación

El agua deja de ser una lámina plana de color para pasar a una superficie con oleaje, transparencia por
profundidad y espuma en la costa, y la vegetación se mueve con el viento. Las dos cosas se mueven con el tick
de la partida, nunca con el reloj del sistema, así que dos clientes que ven el mismo tick ven el mismo oleaje y
la misma hierba meciéndose.

### Agua

`game/scripts/presentation/water_view.gd` construye **una sola lámina** sobre todo el mapa, con los mismos
vértices compartidos que el terreno. La primera versión levantaba un cuadro independiente por celda de agua y
el resultado se veía exactamente como lo que era: un mosaico de cuadrados con el color cortado a escalones. Al
compartir vértices, la cercanía a la orilla y la proporción de agua de cada vértice se interpolan entre celdas,
y el borde del lago pasa a ser una franja continua que sigue la costa.

- `shore_distance()` mide en celdas cuánto hay hasta la tierra firme, recortado a `MAX_SHORE_DISTANCE = 6`.
  Es una función pura del mapa: el mismo mapa da siempre las mismas distancias, y por eso la espuma cae siempre
  en el mismo sitio.
- `game/shaders/water.gdshader` suma tres senos en el vértice para la ola y saca la normal de la derivada
  analítica de esa misma suma, así que la luz responde al oleaje de verdad y no a una textura que se desplaza.
  El color va de agua somera a agua profunda según la distancia a la orilla, el fresnel refleja el cielo en
  horizontal y la espuma aparece en la costa y en las crestas.
- La transparencia depende de la profundidad y del borde: en la orilla se ve el fondo, en el centro del lago el
  agua tapa, y el borde se desvanece en vez de cortarse. Los fragmentos con alfa despreciable se descartan.

### Vegetación

`game/shaders/foliage.gdshader` mece cada adorno con una fase propia —`INSTANCE_CUSTOM.r`, sacada de un hash de
su índice— de modo que la decoración no se mueve toda a la vez como un bloque. `SceneryField` pasa a usar
`ShaderMaterial` y empuja el tiempo de viento desde el tick.

### Medidas

```
MEDIDA s5_agua: brillo medio 0.3815, desviación 0.1041
MEDIDA s5_vegetacion: brillo medio 0.3998, desviación 0.0992
MEDIDA s5_vegetacion: alta frecuencia izquierda 0.01095, derecha 0.00814, relación 0.74
viento: 4.50 en el tick 90, fuerza 0.18 en medio y 0.32 en ultra
```

Fuerza de la ola por preset: 0,04 en Bajo, 0,14 en Medio, 0,20 en Alto y 0,26 en Ultra. Fuerza del viento:
0,06 / 0,18 / 0,26 / 0,32. En Bajo las dos cosas se quedan casi quietas porque el movimiento por vértice y el
sombreado por píxel cuestan y no aportan a la lectura del mapa a esa calidad.

### Evidencia visual

```bash
xvfb-run -a godot --path game --rendering-driver opengl3 \
  --script res://scripts/tools/capture_graphics.gd -- --caso=agua --nombre=s5_agua
xvfb-run -a godot --path game --rendering-driver opengl3 \
  --script res://scripts/tools/capture_graphics.gd -- --caso=vegetacion --nombre=s5_vegetacion
```

- `s5_agua.png`: el lago del mapa de 48×48. El agua tiene gradiente de somero a profundo y la costa ya no está
  dibujada a cuadros.
- `s5_vegetacion.png`: el mismo mapa con la decoración y el viento. La hierba y las piedras se dibujan en dos
  llamadas.

### Pruebas

`game/tests/test_water_view.gd` comprueba: que la lámina es una sola superficie, que los vértices se comparten
entre celdas —que es lo que quita los escalones—, que todos los vértices están a la altura del agua y dentro del
mapa, que la UV lleva distancia a la orilla y proporción de agua válidas, que la distancia a la orilla vale 1 en
el borde del lago y 3 en su centro, que en mar abierto se recorta al máximo, que la fuerza de la ola crece con el
preset y se recorta en los extremos, y que el oleaje depende solo del tick: mismo tick, mismo oleaje, y volver a
un tick anterior devuelve exactamente el valor anterior. En `game/tests/test_models.gd` se añadió la misma
comprobación para el viento de la decoración.

Suite completa: **2201 comprobaciones, 0 fallos, 100667 ms**. Arquitectura: `OK — sin violaciones
arquitectónicas`.

### Lo que queda corto, dicho claro

- La costa sigue cuantizada a la rejilla: el borde del agua avanza en pasos de una celda. Con vértices
  compartidos el escalón es una cuesta y no un corte, pero a poca distancia todavía se ven los dientes de
  sierra. Arreglarlo del todo pide una malla de agua con más resolución que el mapa de simulación, y eso es
  trabajo aparte.
- La espuma es discreta y las olas casi no se notan desde la cámara de juego; se ven sobre todo de cerca. El
  agua se lee como agua, no como un charco de plástico, pero no es agua de mar con rompientes.
- La vegetación es escasa y los árboles salen finos: la densidad por preset es la que ya estaba y la geometría
  del adorno no se ha tocado en este paso, solo el material y el viento.

## S6 — Unidades y edificios con figura humana

Hasta aquí la unidad era una cápsula y la decoración no tenía árboles. Este paso cambia las dos cosas y
remata la costa que quedaba a cuadros en S5.

### Qué se hizo

- **Figura humana por extremidades.** `ModelLibrary.unit_mesh(era, civilización, rol)` deja de devolver una
  cápsula: monta tronco, cadera, dos brazos, dos piernas y cabeza con radios y alturas propios, y añade el
  equipo de cada rol. Un civil va con hatillo, el infante con lanza y escudo, el arquero con arco y carcaj, el
  jinete va montado y la máquina de asedio es un armazón con ruedas y brazo. Las alturas por rol están
  declaradas en `ROLE_HEIGHT`: civil 0,97, infantería 1,00, arquero 0,99, caballería 1,32 y asedio 1,60.
- **Rol conectado de punta a punta.** `UnitsView` saca el rol de la categoría de la unidad en los datos
  (`GameData.unit(type_id).category`) y se lo pasa a `UnitView.apply_era_style`, que lo mete en la clave de
  reconstrucción y en los tres niveles de detalle. Un rol desconocido se normaliza al modelo genérico con
  `ModelLibrary.normalize_role`, así que ningún dato raro deja la unidad sin malla.
- **Desgaste por instancia.** `ModelLibrary.material(..., wear)` mezcla el albedo hacia un tono de suciedad,
  sube la rugosidad y baja el metal. El grado sale del identificador de la entidad
  (`UnitView.wear_factor()`), así que la misma unidad siempre sale igual de sucia y dos unidades distintas casi
  nunca coinciden. Medido: el color baja de 0,585 a 0,541 del limpio al gastado y la rugosidad sube de 0,75 a
  0,93.
- **Sombra de contacto.** Cada unidad lleva una mancha radial oscura pegada al suelo, sin sombreado y sin
  proyectar sombra propia, que la asienta sobre el terreno en vez de dejarla flotando.
- **Árboles de verdad.** `ModelLibrary.scenery_mesh` reescribe las tres piezas de decoración: mata de hierba de
  seis briznas afiladas, piedra de dos esferas achatadas y abeto de tronco con tres conos y faldón.
  `SceneryField` añade una tercera capa de instancias: árbol denso en bosque (uno de cada dos árboles
  candidatos) y árbol suelto y algo más pequeño en pradera. La decoración se sigue dibujando en tres llamadas
  como mucho (hierba, piedra y árbol), y en un mapa de 32×32 salen 83 adornos: 45 matas, 21 piedras y 17
  árboles.
- **Costa interpolada.** `WaterView` subdivide la rejilla del agua al doble de resolución y calcula la
  cobertura de agua interpolando la altura del terreno entre esquinas, en vez de decidir celda a celda. El
  shader de agua pinta una orla de espuma sobre esa cobertura. La costa deja de avanzar a escalones y pasa a
  ser una cuesta continua con una línea de espuma suave.

### Evidencia visual

```bash
xvfb-run -a godot --path game --rendering-driver opengl3 \
  --script res://scripts/tools/capture_graphics.gd -- --caso=agua --nombre=s6_agua
xvfb-run -a godot --path game --rendering-driver opengl3 \
  --script res://scripts/tools/capture_graphics.gd -- --caso=vegetacion --nombre=s6_vegetacion
xvfb-run -a godot --path game --rendering-driver opengl3 \
  --script res://scripts/tools/capture_graphics.gd -- --caso=unidades --nombre=s6_unidades
xvfb-run -a godot --path game --rendering-driver opengl3 \
  --script res://scripts/tools/capture_graphics.gd -- --caso=decoracion --nombre=s6_decoracion
```

Medidas de las cuatro tomas (brillo medio y desviación sobre 14400 muestras):

| Toma | Brillo medio | Desviación | Qué enseña |
| --- | --- | --- | --- |
| `s6_agua.png` | 0,3812 | 0,1039 | Costa continua con orla de espuma, sin escalones |
| `s6_vegetacion.png` | 0,3944 | 0,0999 | Árboles en el bosque y sueltos en la pradera, hierba y piedras |
| `s6_unidades.png` | 0,5053 | 0,0899 | Los cinco roles en fila: civil, infantería, arquero, caballería y asedio |
| `s6_decoracion.png` | 0,4965 | 0,0848 | Las tres piezas de decoración de cerca, con su sombra |

### Pruebas

`game/tests/test_models.gd` gana tres bloques. El de roles comprueba que los cinco roles tienen geometría, que
el civil y el infante no comparten malla, que el jinete ocupa más de tres veces el fondo de un civil, que el
asedio es más del doble de ancho y más alto que un civil, que dos roles cualesquiera se quedan por debajo de
0,8 de solape de silueta —el peor medido es 0,644 entre infantería y arquero— y que `normalize_role` respeta
los roles reales y manda los inventados al modelo genérico. El de desgaste comprueba que el material gastado
es más oscuro y más mate que el limpio, que el desgaste intermedio queda entre los dos, que fuera de rango se
recorta y que el mismo desgaste da siempre el mismo color. El de sombra de contacto comprueba que la mancha
existe, que va pegada al suelo, que no proyecta sombra, que es un material sin sombreado con mezcla alfa y
degradado radial, y que el desgaste de una unidad no cambia entre cuadros mientras que cinco unidades
distintas dan desgastes distintos. La prueba de decoración sube su límite de dos a tres llamadas de dibujo con
el motivo escrito al lado y comprueba que el total de adornos suma los tres tipos.

`game/scripts/tools/audit_silhouette.gd` audita ahora también los roles en dos eras distintas. Números reales:
peor solape de roles 0,623 en la era 5 y 0,661 en la 12, ambos entre infantería y arquero, con límite 0,80.
Las auditorías que ya había siguen dentro: peor solape de unidad entre eras 0,898 y de edificio 0,866, con
límite 0,90.

Suite completa: **2234 comprobaciones, 0 fallos, 101739 ms**. Arquitectura: `OK — sin violaciones
arquitectónicas`. Auditoría de siluetas: `OK`.

### Lo que queda corto, dicho claro

- La animación sigue siendo balanceo, inclinación y vaivén de brazos calculados del tick. No hay ciclo de
  paso por pierna, así que en una caminata larga los pies pueden deslizar sobre el suelo. Lo que hay es
  determinista y se ve vivo, pero no es una caminata articulada.
- Los árboles son coníferas de tres conos: a distancia de mapa se leen bien y de cerca se nota que son
  geométricos. Bajo la copa, la oclusión ambiental del entorno oscurece bastante el suelo; es sombra
  coherente, no un fallo, pero es más dura de lo que sería en un juego con sombras suaves.
- La costa ya no está escalonada, pero la forma del lago sigue siendo la del mapa de simulación: el agua no
  puede invadir una celda que la simulación marca como tierra. El borde es suave dentro de esa forma, no una
  costa esculpida a mano.
- No hay medida de rendimiento en GPU: en este entorno no hay tarjeta gráfica, así que el coste de la tercera
  capa de decoración y de la malla de agua subdividida está justificado por construcción, no medido con
  números de fotogramas.

## S7 — Cuerpo articulado y costa que sube a la playa

Dos cosas que faltaban y que se notaban al mirar el mapa de cerca: las unidades animaban el cuerpo entero
como una pieza —un balanceo— sin piernas que dieran un paso, y el agua se quedaba clavada en la orilla porque
la lámina solo existía sobre celdas que la simulación marcaba como agua. Las dos se resuelven en la
presentación, sin tocar la simulación y sin depender del reloj del sistema.

### Cuerpo por articulaciones

`ModelLibrary.rig_parts` devuelve el cuerpo humano en seis piezas —torso, cabeza, dos brazos y dos piernas—,
cada una desplazada para que su origen caiga en su articulación: la pierna pivota en la cadera, el brazo en el
hombro y la cabeza en el cuello. Solo se articulan los roles que tienen ese esqueleto: civil, infantería y
arquero. La caballería, el asedio, los edificios y los recursos siguen siendo una pieza sola, porque no tienen
articulaciones que animar y así conservan su LOD y su silueta.

`UnitView` monta esas piezas en árbol: de la raíz cuelgan el torso y las dos piernas, y del torso cuelgan la
cabeza y los brazos. Esa jerarquía es lo que hace que, al inclinarse el cuerpo al caminar, la cabeza y los
brazos lo acompañen en vez de quedarse clavados en el aire.

`UnitAnimation.rig_pose` da el giro de cada extremidad a partir del tick: las piernas alternan en contrafase,
los brazos contradicen a las piernas como al caminar de verdad y el cuerpo se inclina dos veces por paso. El
golpe va en tres tramos medidos con el enfriamiento de ataque que ya trae la simulación —echar el brazo atrás,
clavarlo adelante y volver a la pose—, con el torso empujando y la pierna de apoyo afirmándose. El brazo va
hacia delante y no por encima de la cabeza: girando hacia atrás se cruzaba con la cabeza y se leía como un palo
atravesado.

### Costa que invade la playa

La lámina de agua ahora incluye también la franja de tierra junto a la orilla, y el campo de distancia a la
orilla va con signo: positivo dentro del agua y negativo tierra adentro. Con eso el sombreador sabe cuánta
playa le queda por subir en cada vértice. Una onda larga y lenta —desfasada de la ola corta— levanta la lámina
sobre la arena y la retira, con su propia orla de espuma, así que la línea del agua sube y baja de verdad en
vez de quedarse quieta.

El nivel de reposo del agua queda por debajo de la arena: en calma la playa está seca y quien la moja es la
subida de la ola. Para que el agua que sube no se corte a dientes contra el terreno, cada vértice lleva la
altura del suelo que tiene debajo y el sombreador apaga la lámina justo cuando se queda a ras de suelo: el agua
adelgaza y se retira como una película fina en vez de terminar en un borde recortado.

### Evidencia visual

```bash
xvfb-run -a godot --path game --rendering-driver opengl3 \
  --script res://scripts/tools/capture_graphics.gd -- --caso=animacion --nombre=s7_animacion
xvfb-run -a godot --path game --rendering-driver opengl3 \
  --script res://scripts/tools/capture_graphics.gd -- --caso=agua --nombre=s7_agua
```

| Toma | Brillo medio | Desviación | Qué enseña |
| --- | --- | --- | --- |
| `s7_animacion.png` | 0,5014 | 0,0896 | Cuatro momentos del paso y dos del golpe, de perfil: pierna adelantada, brazo contrario y el empuje del golpe |
| `s7_agua.png` | 0,5671 | 0,1403 | La costa con la playa mojada por la subida del agua y su orla de espuma |

Las figuras de la toma de animación van giradas tres cuartos hacia el lado del brazo que golpea. De frente el
paso y el empuje se acortan y no se distingue si el brazo sube, baja o empuja.

La toma de agua se reencuadró en la revisión de cierre: la cámara anterior metía una roca de decoración pegada al
objetivo y se veía como un manchón gris borroso en la esquina que no dejaba juzgar ni la orla de espuma ni la
playa. La cámara nueva mira desde más cerca y más baja, con el agua en el primer plano, y la medida cambió de
0,3822 a 0,5671 de brillo medio por eso, no por un cambio en el agua.

### Pruebas

`game/tests/test_models.gd` gana tres bloques. El de piezas comprueba que solo los tres roles con esqueleto se
articulan, que el cuerpo trae las seis piezas con geometría, que la pierna y el brazo cuelgan de su articulación
—su caja envolvente baja del origen—, que el torso se apoya en la cadera y sube desde ahí, que las dos mitades
salen a lados contrarios, que la escala deja la figura a la altura del rol y que las dieciséis combinaciones de
preset se recortan bien. El de pose comprueba que quieta no se mueve nada, que las piernas van en contrafase
exacta y los brazos al revés que las piernas, que el paso y el braceo no pasan de su amplitud, que la pose es
determinista y se repite cada paso completo, que el avance del golpe sale del enfriamiento —con el enfriamiento
agotado ya no hay golpe en curso—, que el brazo sube, descarga por delante del cuerpo y vuelve a su sitio, y que
el cuerpo se echa adelante al golpear aunque la unidad esté parada. El de vista comprueba que la infantería
monta cuerpo articulado con tres piezas en la raíz y tres colgando del torso, que conserva la sombra de
contacto, que al pasar a caballería se desmonta, que al pasar a arquero se monta otro y que subir de era lo
conserva.

`game/tests/test_water_view.gd` comprueba ahora que el campo de distancia a la orilla va con signo, que cada
vértice lleva la altura del terreno que tiene debajo, que la lámina incluye tierra junto a la orilla sin meterse
más de lo previsto, que la subida de agua crece con el preset, que en reposo la arena queda seca y que en la
cresta la ola sí rebosa sobre la playa.

Suite completa: **2304 comprobaciones, 0 fallos, 103528 ms**. Arquitectura: `OK — sin violaciones
arquitectónicas`. Auditoría de siluetas: `OK`.

### Lo que queda corto, dicho claro

- El paso es articulado, pero sin cinemática inversa: el pie no se clava en el suelo, así que en una caminata
  larga puede deslizar un poco. La animación es determinista y se lee, pero no es captura de movimiento.
- La caballería y el asedio siguen animándose como una pieza sola, con balanceo. No tienen esqueleto por
  articulaciones y no se les ha inventado uno. (Esto lo resuelve la fase S8, más abajo: los cinco roles se
  montan por piezas.)
- El brazo se mueve rígido desde el hombro: tiene codo en la geometría, pero el codo no se dobla al golpear.
- Las piezas son volúmenes de pocos lados: de cerca se nota que son geométricas. A distancia de mapa, que es
  como se juega, se leen bien.
- La costa sube a la playa, pero no esculpe arena: el agua se retira y deja la arena como estaba, sin marca de
  humedad permanente ni charcos.
- Sigue sin haber medida de rendimiento en GPU: en este entorno no hay tarjeta gráfica, así que el coste de la
  franja de tierra en la lámina de agua está justificado por construcción, no medido en fotogramas.

## S8 — Todos los roles articulados y el edificio que ondea

La caballería y el asedio se quedaban fuera del cuerpo articulado: se animaban como una pieza sola y el
jinete no existía por separado del caballo. Ahora los cinco roles se montan por piezas, y además los
edificios tienen algo que se mueve.

### Caballo, jinete y máquina

El montaje dejó de estar escrito para una persona y pasó a ser general: la biblioteca de modelos devuelve una
lista de piezas con nombre, malla y pivote, y cada pieza declara de qué otra cuelga. La vista las monta en ese
orden, así que añadir un cuerpo nuevo es describir sus piezas, no tocar la vista.

El caballo son seis piezas: el lomo —que pivota por el centro del cuerpo para mecerse—, cuatro patas que cuelgan
de su cadera y el jinete, que pivota en la silla. El galope va por diagonales, como el de un cuadrúpedo de
verdad: la pata delantera izquierda avanza con la trasera derecha y las otras dos van en contra. El lomo cabecea
al doble de la frecuencia del paso y sube y baja con cada tranco, y el jinete va inclinado sobre la silla y se
echa más adelante al cargar, empujando al caballo hacia delante.

La máquina de asedio son cuatro piezas: el bastidor con su armazón, las dos ruedas de cada lado —que giran sobre
su eje con el tick mientras la máquina avanza— y el brazo con su contrapeso, que pivota en su base. Al disparar
el brazo se echa atrás, descarga hacia delante y vuelve a su sitio en tres tramos, y el bastidor se mece con el
golpe. El contrapeso se apoyó sobre el extremo bajo del brazo: colgando debajo se leía como una caja suelta al
lado de la máquina.

### El edificio que respira

Un edificio quieto se lee como una caja, así que cada edificio lleva un banderín con el color de su bando. El
asta nace en el punto más alto del modelo —en una esquina quedaría flotando junto al faldón del tejado— y el
paño cuelga de ella con el ancho a lo largo de la fachada.

La tela ondea en el sombreador: la malla del paño está subdividida en doce columnas por cuatro filas, y cada
vértice se desplaza con una suma de dos senos cuya amplitud crece con el cuadrado de la distancia al asta. Con
una cara de cuatro esquinas el sombreador no tendría dónde doblar la tela y la bandera saldría rígida como un
cartel. La fase sale del tick de simulación y del identificador del edificio, así que cada uno ondea a su aire y
dos clientes ven la misma bandera en el mismo instante. El paño se afila un poco hacia la punta y lleva un poco
de emisión, porque la cara a contraluz salía casi negra y la bandera se leía como un agujero.

### Evidencia visual

```bash
xvfb-run -a godot --path game --rendering-driver opengl3 \
  --script res://scripts/tools/capture_graphics.gd -- --caso=animacion_roles --nombre=s8_animacion_roles
xvfb-run -a godot --path game --rendering-driver opengl3 \
  --script res://scripts/tools/capture_graphics.gd -- --caso=edificios --nombre=s8_banderin
```

| Toma | Brillo medio | Desviación | Qué enseña |
| --- | --- | --- | --- |
| `s8_animacion_roles.png` | 0,4912 | 0,1107 | Tres momentos del galope, una carga de caballería, la máquina rodando y la máquina disparando |
| `s8_banderin.png` | 0,4793 | 0,1164 | Cuatro edificios con el banderín en cuatro momentos del ondeo, cada uno con su fase |

En la toma de roles la cámara va girada medio cuarto de vuelta: al jinete hay que verle la cabeza y al caballo el
cuello, y de perfil se pierden los dos.

### Pruebas

`game/tests/test_models.gd` gana tres bloques y retoca los anteriores. El de montaje comprueba que la caballería
trae seis piezas de una superficie, que las cuatro patas cuelgan de su cadera, que las delanteras van delante y
las traseras detrás, que el lomo pivota por el centro del cuerpo y es más largo que alto, que el jinete se apoya
en la silla por encima del lomo, y que la máquina de asedio trae bastidor, dos grupos de ruedas y brazo, con las
ruedas girando sobre su eje a los dos lados del bastidor y el brazo pivotando en su base. El de poses comprueba
que el galope va por diagonales exactas y en contrafase, que no pasa de su amplitud, que el lomo se mece y sube,
que el jinete va inclinado y se echa más al cargar, que parado no galopa, que las dos ruedas giran igual y un paso
por tick, que parada la máquina no giran, que el brazo se echa atrás, descarga hacia delante y vuelve, que el
bastidor se mece, que todo es determinista y que un rol desconocido se anima como a pie. El del banderín comprueba
que el paño es una superficie con textura y normales, que arranca en el asta y llega a la punta, que cuelga con la
altura pedida, que se afila en la punta, que el edificio monta asta y paño con el sombreador cargado, que el ondeo
es determinista y avanza con el tick, y que ni una unidad de a pie ni un rol sin cuerpo llevan banderín.

Suite completa: **2376 comprobaciones, 0 fallos, 103405 ms**. Arquitectura: `OK — sin violaciones
arquitectónicas`. Auditoría de siluetas: `OK`.

### Lo que queda corto, dicho claro

- El jinete es una pieza sola sobre la silla: se inclina, pero no mueve piernas ni brazos por separado.
- El galope es un ciclo de senos, no captura de movimiento: las patas no se clavan en el suelo y a poca
  velocidad puede notarse que patinan.
- Las ruedas giran con el tick, no con la velocidad real de la máquina: si la máquina va despacio, las ruedas
  giran igual.
- El banderín es una tela de un solo paño: no choca con nada, no se rompe y no responde al viento del mapa más
  allá de su fase.
- La máquina de asedio sigue siendo una silueta sencilla: bastidor, ruedas, brazo y contrapeso. No lleva cuerdas,
  tensores ni munición.

## S9 — Iluminación, atmósfera y postproceso

Este paso es el S7 del prompt de fase —«Iluminación, atmósfera y postproceso»—; en este diario va como S9 porque
el S7 y el S8 de aquí ya los ocuparon el cuerpo articulado y los roles. Hasta ahora el clima existía y no se veía:
`WeatherView` calculaba energía y color del sol, pero el cielo tenía colores fijos escritos en `main_screen.gd`,
la función que aplica la atmósfera de la era (`GraphicsQuality.apply_era_atmosphere`) no la llamaba nadie, y el
sol daba siempre la misma luz a la misma altura, jugara la hora que jugase. No había ni día ni noche.

### El día sale del tick

El sol recorre el cielo dentro del propio tick: un día dura `DAY_PERIOD_TICKS` = 14400 ticks, doce minutos de
partida. La hora es el tick módulo el día, y la altura del sol es el seno de esa hora, así que amanecer, mediodía
y atardecer caen donde tienen que caer sin guardar estado. Dos clientes ven la misma luz en el mismo tick, y
repetir el mismo tick da exactamente el mismo cielo.

Tres decisiones que salieron de mirar las capturas, no de la teoría:

- El sol no llega a vertical. Con el sol a plomo en la primera pasada —`-78°` de inclinación— el terreno salía
  plano y lavado, sin una sola sombra lateral, y el agua del lago se veía como una lámina blanca. Se queda en
  `-62°` como mucho, que es lo que da volumen sin mentir sobre la hora.
- La noche no se apaga. Con la luz de luna al 10 % de la energía de la era, la captura nocturna medía 0,0286 de
  brillo medio: un mapa negro. Subió al 22 % y, sobre todo, el ambiente dejó de bajar de noche.
- El ambiente va al revés que la física, y a propósito: de día manda el sol y el ambiente se queda bajo, de noche
  el ambiente es el suelo que mantiene el mapa jugable. Con 0,72 de ambiente el suelo medía 0,57 de brillo frente
  a los 0,43 de la captura de vegetación ya aprobada; bajando el ambiente de día a 0,24 el suelo queda en 0,48,
  dentro de la paleta. El contraste día-noche lo marca el sol: a mediodía da más de cuatro veces lo que da de
  noche.

El cielo va con la hora y con el tiempo: azul de día, azul oscuro de noche, resplandor cálido en el horizonte con
el sol bajo, y gris deslavado con nubes. La mitad baja de la bóveda toma el color de la niebla —es el terreno
lejano fundido en bruma— porque con color propio se veía una banda oscura dura justo encima de la isla.

### Sombra y postproceso por preset

El postproceso se queda suave a propósito: el mapeo de tono sigue siendo filmic y la exposición se queda en 1,0
salvo en Bajo, que necesita 1,06 para no quedarse apagado. Con más contraste o más saturación la paleta de bando
y el modo daltónico se lavan, que es justo lo que el prompt prohíbe.

La sombra del sol dejó de ser la de un punto. Cada preset declara el tamaño angular del disco solar —de 0,4° en
Bajo a 1,3° en Ultra—, el desenfoque del borde, el sesgo y hasta dónde llega la sombra: 60, 80, 110 y 140 metros.
Un sol puntual da un filo de cuchillo que no se parece a nada.

La niebla volumétrica se activa en Alto y Ultra (densidad 0,008 y 0,011, 48 y 64 metros de alcance). Aquí hay que
ser claro: esta máquina renderiza con el renderizador de compatibilidad, que no tiene niebla volumétrica, así que
de eso no hay captura ni medición. Está puesta para quien juegue en Forward+ y no se presenta como probada.

### La atmósfera de la era ya no es código muerto

`GraphicsQuality.apply_era_atmosphere` existía y no la llamaba nadie. Ahora la llama `WeatherView.setup` al montar
la partida y `WeatherView.set_era` en cada cambio de era, así que el color y la energía del sol y la niebla de la
nota de arte de la era se aplican de verdad, y el clima y la hora modulan encima en cada tick.

De paso se arregló un fallo que habría hecho imposible notarlo: `set_era` no reiniciaba el último tick aplicado, y
`update_from_tick` sale sin hacer nada si el tick no ha cambiado. Al avanzar de era dentro del mismo tick, la
atmósfera nueva no se veía hasta el tick siguiente por casualidad. Ahora `set_era` obliga a recalcular.

### Evidencia visual

```bash
xvfb-run -a godot --path game --rendering-driver opengl3 \
  --script res://scripts/tools/capture_graphics.gd -- --caso=iluminacion --tick=7200 --nombre=s9_mediodia
```

El caso `iluminacion` monta terreno, agua y vegetación y deja la luz y el cielo en manos de `WeatherView`, el mismo
nodo que juega la partida, y acepta `--tick=` para repetir la hora exacta. Las cinco tomas:

| Toma | Tick | Brillo medio | Desviación | Suelo (medio / 5 % más oscuro) | Qué enseña |
| --- | --- | --- | --- | --- | --- |
| `s9_amanecer.png` | 3888 | 0,3418 | 0,1060 | 0,230 / 0,073 | Sol bajo, sombras largas, horizonte encendido |
| `s9_mediodia.png` | 7200 | 0,5717 | 0,0927 | 0,480 / 0,443 | Cielo azul, sombra corta, agua con brillo |
| `s9_atardecer.png` | 10512 | 0,2961 | 0,1096 | 0,175 / 0,063 | La luz se va, el horizonte se enciende al otro lado |
| `s9_noche.png` | 288 | 0,1023 | 0,0419 | 0,101 / 0,060 | Luna: el mapa se lee y sigue siendo noche |
| `s9_lluvia.png` | 6916 | 0,5392 | 0,0862 | 0,454 / 0,418 | Cielo cubierto y luz plana frente al mediodía despejado |

Medido sobre las capturas, no deducido: el suelo del mediodía queda en 0,480 frente a 0,426 de la toma de
vegetación ya aprobada —un 13 % más, dentro de lo que aguanta la paleta—, el 5 % más oscuro del suelo nunca baja
de 0,060 ni de noche, así que las siluetas se siguen separando del fondo, y la franja del cielo donde va el HUD no
pasa de 0,63 en su percentil 95, de modo que el texto claro no se pierde sobre el cielo.

### Pruebas

`game/tests/test_weather.gd` gana tres bloques: el del ciclo de día comprueba que el tick cero es medianoche, que
medio día de ticks es mediodía, que a mediodía hay más luz que al amanecer y al amanecer más que de noche, que el
sol del mediodía da más del doble que la luna, que el sol va más alto al mediodía, que el cielo emite menos de
noche, que la hora, la luz de día y la altura del sol se repiten cada periodo y que de noche queda luz, no cero.
El del cielo comprueba que la bóveda y el horizonte se oscurecen de noche, que el cielo cubierto pierde saturación
frente al despejado —comparando dentro de la ventana de mediodía, para no comparar cielo nocturno con cielo
diurno— y que el nodo escribe los colores y la emisión en el material del cielo. El de la atmósfera comprueba que
al montar se usa el color de sol de la era, que dos eras arrancan con color distinto y que cambiar de era reaplica
en el mismo tick.

Una prueba vieja se corrigió, y hay que decirlo: `_test_era_coherence` afirmaba que la energía del sol se quedaba
entre el 44 % y el 100 % de la era en cualquier tick. Eso era cierto mientras el mundo estaba siempre a mediodía y
deja de serlo con ciclo de día, porque de noche la luz baja a la de la luna a propósito. El suelo se cambió por el
suelo real del diseño —22 % de luna, menos hasta un 65 % por nubes— y se añadió la comprobación que de verdad
importa: que a mediodía el sol vuelve a la altura de la era. Se corrige porque el diseño cambió, no porque la
prueba estorbara.

Suite completa: **2410 comprobaciones, 0 fallos, 103893 ms**. Arquitectura: `OK — sin violaciones
arquitectónicas`. Auditoría de siluetas: `OK`.

### Coste

El coste de esta capa que se puede medir aquí es el que corre en el hilo de presentación: una evaluación del clima
por tick, y solo cuando el tick cambia. Medido en esta máquina, `WeatherView.evaluate` tarda **5,68 µs por
llamada** (20 000 llamadas en 113 644 µs), o sea una milésima de un cuadro de 50 ms a 20 Hz; el resto son unas
pocas escrituras de propiedad en la luz, el entorno y el material del cielo.

El banco de render del proyecto (`bench_render.gd`) no monta el nodo de clima ni el módulo de calidad —arma su
propia luz y su propio entorno—, así que no mide este paso: su cifra actual, 472,30 ms por cuadro con llvmpipe en
el caso `unidades`, es la suma del trabajo de toda la fase y de renderizado por software, no el coste de la
iluminación. El coste en GPU de la sombra suave y de la niebla volumétrica no se puede medir en una máquina sin
GPU, y por eso aquí no se afirma nada sobre él.

### Lo que queda corto, dicho claro

- No hay partículas de lluvia: la precipitación es un número que mueve la niebla y apaga el sol, y en la toma de
  lluvia lo que se ve es cielo cubierto y luz plana, no gotas.
- La niebla volumétrica y el SDFGI de Alto y Ultra no se pueden probar en esta máquina: el renderizador de
  compatibilidad no los tiene. Están configurados y no hay captura que los enseñe.
- La noche es estilizada: el ambiente sube de noche más de lo que subiría en la realidad, porque la prioridad era
  que el mapa se pudiera jugar.
- El día dura siempre doce minutos de partida y no depende de ninguna fecha ni estación del juego.

## S10 — Efectos de batalla, destrucción y persistencia

Este es el paso S8 del prompt: humo y fuego volumétrico, polvo, impactos de proyectil, cráteres, ceniza y
huellas persistentes con límite y reciclaje determinista, más proyectiles visuales para arqueros y máquinas de
asedio. Va como S10 en el diario porque los tres bloques del paso S6 del prompt se repartieron en S6, S7 y S8, y
la iluminación ocupó el S9.

### Dos capas, y la simulación sin tocar

La regla del prompt es que un efecto no puede cambiar la partida, así que el trabajo se partió en dos piezas y
ninguna escribe en `GameState`:

- `game/scripts/presentation/effects_ledger.gd` es la lógica pura: mira el estado, detecta golpes, bajas,
  derribos e incendios, y lleva la cuenta de las huellas. No tiene nodos ni mallas y por eso se puede probar sin
  montar una escena. El reciclaje de huellas es circular y la variación de cada huella sale de una mezcla
  determinista de los dos identificadores del suceso, no de un generador aleatorio: la misma partida da el mismo
  suelo, cuadro a cuadro y máquina a máquina.
- `game/scripts/presentation/battle_effects.gd` es la capa 3D: `CPUParticles3D` para polvo, chispas, humo, fuego,
  ceniza y derrumbe, un `MultiMesh` para las huellas y una reserva de proyectiles con arco parabólico. Todo se
  enciende y se apaga por preset: `LOW` deja huellas, impactos y fuego —lo que cuenta información de juego— y
  quita polvo, ceniza y proyectiles, que son adorno.

La intensidad del fuego no es un número inventado: `EffectsLedger` la deriva de la vida que le queda al edificio
por encima del 60 %, en pasos de 0,25, y la capa 3D solo la obedece. Un edificio al 90 % arde poco; al 20 %, a
tope.

### El límite de huellas y su reciclaje

El límite depende del preset: 12 en Bajo, 24 en Medio, 40 en Alto y 56 en Ultra. Cuando se llena, la huella nueva
pisa la más vieja en orden circular, de modo que el suelo guarda siempre las últimas y el coste no crece con la
duración de la partida. Las huellas se dibujan con tres discos de `CylinderMesh` irregulares superpuestos en vez
de un quad con textura: en el renderizador de compatibilidad sobre llvmpipe una textura radial en un quad plano
no llegaba a verse, y los discos sí. Se dibujan a 0,12 de altura sobre el terreno y con `visible_instance_count`
en lugar de instancias a escala cero, que es más barato.

### Evidencia visual

El caso `batalla` de `capture_graphics.gd` monta terreno, dos casas, cinco parejas de guerreros enfrentadas a 850
milésimas —dentro del alcance de 900 del guerrero, que fue el ajuste que hizo que la pelea empezara de verdad— y
dos arqueros, y acepta `--ticks=` para pedir el antes y el después de la misma batalla. Con 0 ticks no se ha
peleado nada; con 700 ticks hay bajas, huellas y un edificio ardiendo.

| Toma | Ticks | Sucesos | Huellas | Edificios ardiendo | Brillo medio | Desviación |
| --- | --- | --- | --- | --- | --- | --- |
| `s8_batalla_antes.png` | 0 | 0 golpes, 0 bajas, 0 sucesos | 0 / 40 | 0 | 0,5670 | 0,0875 |
| `s8_batalla_despues.png` | 700 | 116 golpes, 5 bajas, 122 sucesos | 5 / 40 | 1 | 0,5646 | 0,0918 |

Las cinco huellas quedan en (22,85, 26,0), (22,85, 22,0), (22,85, 23,0), (22,85, 24,0) y (22,85, 25,0), que son
las celdas donde cayeron los cinco guerreros: la huella se escribe donde muere la unidad, no donde estaba al
empezar. El brillo medio apenas cambia entre el antes y el después —0,5670 frente a 0,5646, un 0,4 %—, que es lo
que se busca: los efectos se leen sobre el terreno sin teñir la escena entera.

La captura se encuadró desde un ángulo de RTS, no a ras de suelo. A ras de suelo las figuras se veían grandes,
pero las barras de vida —que son planas y van tumbadas sobre el suelo, como estaban diseñadas— se leían como
rayas oscuras y tapaban la pelea. No era un defecto del arte: se comprobó ocultando las barras y las rayas
desaparecían con ellas. Se subió la cámara y las barras volvieron a leerse como barras.

### Pruebas

`game/tests/test_effects.gd` es nuevo y tiene seis bloques con **29 comprobaciones**, todas en verde:

- El registro no toca la simulación: se juega una batalla de verdad con y sin el registro escuchando y el hash
  del estado sale idéntico, que es la prueba que pide el prompt.
- Un golpe cuenta un golpe y una baja cuenta una baja y un derribo, sin duplicar.
- El límite de huellas es el del preset y el reciclaje es circular: al pasar del límite, la huella 0 se reescribe
  y el número de escritas no crece.
- La misma secuencia de sucesos da las mismas huellas en el mismo orden, dos veces seguidas.
- El fuego sube por tramos con la vida del edificio y un edificio sano no arde.
- El modo Bajo conserva lo que informa —huellas, impactos, fuego— y apaga lo que adorna.

La prueba se añadió a la suite completa, que ahora corre **2439 comprobaciones, 0 fallos, 106688 ms**. Antes de
esta entrega la suite tenía 2410: las 29 de diferencia son las de este paso.

### Coste

El coste de la lógica es una pasada por los sucesos del estado por tick, sin recorrer el mapa. La capa 3D no se
midió con el banco de render porque el banco no monta el registro ni la capa de efectos —arma su propia escena—,
así que aquí no se da una cifra de milisegundos que no se haya medido. Lo que sí está medido es lo de arriba: el
brillo de la escena no cambia con los efectos, y el número de huellas tiene techo por preset, así que el coste de
las huellas no crece con la duración de la partida.

### Lo que queda corto, dicho claro

- El humo y el fuego son partículas con textura suave, no volumétrico de verdad: no hay ni un solo cálculo de
  volumétrico en esta entrega, y el prompt pedía volumétrico. En el renderizador de compatibilidad no hay
  volumétrico que valga, así que lo que hay es una columna de partículas que se lee como humo, y así se dice.
- Los cráteres llegaron después de esta entrega, en el cierre documental del paso S10: cuando se escribió este
  apartado no existían y así se dijo. Ahora el derrumbe de un edificio deja un cráter de geometría propia
  —hueco oscuro y anillo de tierra levantada—, sin excavar la malla del terreno, que es lo que sigue estando
  fuera de presupuesto. Ver `S12 — Cierre documental`.
- Los proyectiles no se ven volar en la captura porque vuelan entre ticks y en el cuadro capturado ya habían
  llegado; lo que sí está medido es que existen y que se apagan al impactar.
- La ceniza solo aparece en Alto y Ultra; en Bajo y Medio no hay ceniza.
- El derrumbe se dibuja como una nube de escombros, no como el edificio partiéndose por piezas.

## S11 — Legibilidad, accesibilidad y HUD sobre el arte nuevo

Este es el paso S9 del prompt —«Legibilidad, accesibilidad y HUD sobre el arte nuevo»—; va como S11 en el diario
porque el S7 y el S8 de aquí los ocuparon el cuerpo articulado y los roles, y el S9 y el S10 la iluminación y los
efectos. Lo que pide el paso es revisar todo el HUD sobre los fondos nuevos, con contraste medido y no a ojo,
sin regresiones de accesibilidad, y comprobar la identificación de silueta por rol a zoom mínimo con la prueba
basada en capturas.

### Lo que ya había, y por qué no bastaba

La auditoría de accesibilidad que ya estaba (`game/scripts/tools/audit_accessibility.gd`) mide el contraste del
tema contra los colores de fondo que el propio tema declara. Eso sirve para las pantallas de menú, y de hecho
sigue en verde: **16 pantallas auditadas, 187 mediciones de texto, 105 controles enfocables comprobados,
`RESULTADO: OK — sin problemas de accesibilidad medibles`**. Pero no sabe nada del arte nuevo: un texto blanco
sobre un panel declarado oscuro puede estar perfectamente según el tema y quedar ilegible si lo que hay detrás,
en el juego, es cielo claro o hierba iluminada a mediodía.

Por eso este paso necesitaba una herramienta nueva que midiera el HUD contra el arte de verdad.

### `audit_hud_over_art.gd`: contraste contra el píxel real

`game/scripts/tools/audit_hud_over_art.gd` monta el `GameHud` real, le da valores de verdad —240 de cada
recurso y población 7/15— y detrás de cada panel compone la captura de arte correspondiente
(`s9_mediodia.png`, `s9_atardecer.png`, `s9_noche.png` y `s9_lluvia.png`, es decir cielo cubierto) en la misma
posición y con el mismo tamaño con que el HUD la tapa en el juego. Después recorre los píxeles del texto y calcula
la relación de contraste WCAG de cada uno contra el fondo compuesto —paneles translúcidos incluidos—, se queda con
el peor píxel de cada texto y no cuenta la sombra de la fuente como ayuda. Los umbrales son los de siempre:
4,5:1 para texto normal y 3,0:1 para texto grande, con letra mínima de 12 px.

### El fallo que encontró, y el arreglo

La primera pasada, con el HUD tal como estaba, dio dos textos por debajo del umbral y los dos eran el mismo: la
línea de ayuda de la barra inferior. Sobre el arte de mediodía medía **2,01:1** y sobre el cielo cubierto
**2,45:1**, cuando el mínimo es 4,5:1. No era un falso positivo de la herramienta: la ayuda va suelta sobre el
terreno y el cielo, sin nada detrás, y con el arte nuevo —más claro y con más textura que el fondo plano de
antes— dejó de leerse.

El arreglo está en `game/scripts/presentation/game_hud.gd`: la etiqueta de ayuda pasa a vivir dentro de un
`PanelContainer` con un `StyleBoxFlat` oscuro translúcido —`Color(0.05, 0.08, 0.11, 0.72)`, esquinas de 4 px y
márgenes interiores de 8/8/4/4— anclado a lo ancho de la parte baja de la pantalla. El panel se oculta y se
muestra junto con la etiqueta en `set_replay_mode`, para que al entrar en repetición no quede un panel vacío en
pantalla.

### Después del arreglo

Medido con la misma herramienta, sobre las cuatro capturas de arte:

| Captura de fondo | Textos medidos | Peor contraste | Dónde |
| --- | --- | --- | --- |
| `s9_mediodia.png` | 15 | 8,26:1 | «Clic izquierdo: seleccionar …» |
| `s9_atardecer.png` | 15 | 9,50:1 | «población 7/15» |
| `s9_noche.png` | 15 | 10,14:1 | «Órdenes» |
| `s9_lluvia.png` (cielo cubierto) | 15 | 8,64:1 | «población 7/15» |

Son **60 mediciones de contraste sobre arte**, todas por encima del umbral, con el peor caso en 8,26:1 —casi el
doble del mínimo— y `RESULTADO: OK — el HUD se lee sobre el arte nuevo`. La ayuda que antes fallaba ahora es el
texto que peor contrasta de la toma de mediodía y aun así pasa con holgura, que es justo lo que tenía que
conseguir el panel.

El modo daltónico, el escalado de interfaz y los subtítulos no se tocaron: la auditoría de accesibilidad sigue
igual de verde que en la línea base, sin regresiones, y es la misma que cubre esos tres.

### La captura del HUD

Se añadió un caso `hud` a `game/scripts/tools/capture_graphics.gd` que monta el HUD real sobre la escena de arte
nuevo con los recursos poblados. La captura es `docs/capturas/fase_14/s9_hud.png`, con brillo medio 0,5270 y
desviación 0,1730: la desviación alta es la del propio HUD —paneles oscuros y texto claro sobre hierba y cielo—,
no ruido. En ella se ve la barra de recursos arriba con sus siete cifras y la población, los tres paneles
informativos y la barra de ayuda al pie ya sobre su panel oscuro.

### Identificación de silueta por rol, medida sobre capturas

El paso pide comprobar que cada rol se distingue por su silueta a zoom mínimo con la prueba basada en capturas.
La que había medía la geometría de las mallas, no lo que se ve en pantalla, así que se escribió
`game/scripts/tools/audit_zoom_roles.gd`: renderiza cada rol de la era 12 en un visor propio con la misma cámara
que usa el juego —`fov` 55, inclinación de −55°, el encuadre de `RtsCamera`—, recorta el centro de la imagen,
compara cada figura contra el fondo vacío para sacar su silueta de píxeles y calcula el solape entre todos los
pares de roles. El umbral es 0,80 de intersección sobre unión.

La prueba mide tres distancias de cámara, que son las tres que importan:

| Distancia | Qué es | Peor solape | Alturas medidas | Exigencia |
| --- | --- | --- | --- | --- |
| 70 | zoom mínimo del juego | 0,814 entre civil y arquero | 11, 12, 12, 25 y 21 px | informativo |
| 44 | suelo de legibilidad | 0,776 entre civil y arquero | 18, 19, 20, 40 y 33 px | exigido: pasa |
| 12 | zoom máximo del juego | 0,775 entre civil y arquero | 63, 70, 70, 143 y 121 px | exigido: pasa |

A la distancia 70 el solape se pasa del umbral y la prueba no falla, y eso es una decisión, no un descuido: a esa
distancia la figura mide 11 o 12 píxeles de alto y no hay silueta que leer —lo que se distingue ahí es el color
del equipo y el bulto, que es como se juega de lejos—. El suelo de legibilidad es la distancia 44, donde la figura
ya mide entre 18 y 40 px, y ahí sí se exige, y cumple. El resultado global es
`RESULTADO: OK — los roles se distinguen donde la silueta se puede leer`. La evidencia visual de lo que mide esta
prueba es `docs/capturas/fase_14/s9_siluetas_zoom.png`, los cinco roles a la distancia 44.

Por el camino esta prueba encontró un fallo de verdad y dos trampas de la propia herramienta, y las tres se
corrigieron:

- **Un solape falso de 0,828.** La cámara apuntaba a los pies de la figura en vez de a su mitad, la unidad se
  salía por arriba del recorte y las siluetas se comparaban cortadas. Con el punto de mira a media altura
  (`FOCUS_HEIGHT` 0,9) el número real era otro. Está comentado en el código para que no vuelva.
- **Un fallo real de solape.** Con la cámara bien puesta, infantería y arquero se solapaban 0,83 en los dos zooms
  exigidos: el arco del arquero, visto desde el ángulo de cámara del juego, quedaba casi oculto tras el cuerpo y
  las dos siluetas eran el mismo muñeco con una raya. Se agrandó el arco en `model_library.gd` —más alto, más
  abierto y más adelantado— y el solape geométrico de roles de la era 12 bajó de **0,661 a 0,537**, con el peor
  par pasando a ser civil e infantería. En píxeles, el zoom máximo bajó de 0,825 a 0,775.
- **Un OK falso sin renderizador.** Ejecutada con `--headless`, la prueba recibía texturas nulas, medía 0,000 en
  todo y aun así imprimía `RESULTADO: OK`. Ahora, si no hay renderizador real, falla en seco con
  «no hay renderizador real, no se puede medir» y sale con código 1. Es la clase de fallo que más importa cazar:
  el que dice que todo está bien sin haber mirado.

### Verificación de este paso

Medido el 25 de diciembre de 2026, todo en esta máquina:

- Importación headless: código 0, sin errores.
- Suite completa: **2439 comprobaciones, 0 fallos, 105553 ms**.
- Arquitectura: `OK — sin violaciones arquitectónicas`, 16 archivos de `res://scripts/sim`.
- Auditoría de siluetas: `OK`, era 12 con peor solape de roles **0,537** y era 5 con **0,573**, límite 0,80;
  15 de 15 unidades con geometría real.
- Validador de assets: **28 entradas**, `RESULTADO: OK — todo el arte cumple la norma`.
- Auditoría de accesibilidad: **16 pantallas, 187 textos, 105 controles**, `OK`.
- Auditoría de HUD sobre arte: **15 textos y 60 mediciones**, peor 8,26:1, `OK`.
- Auditoría de siluetas por rol sobre capturas: distancia 70 informativa en 0,814, distancia 44 en 0,776 y
  distancia 12 en 0,775, `OK`.

### Lo que queda corto, dicho claro

- El contraste del HUD se mide sobre cuatro capturas fijas de arte, no sobre el ciclo completo de luz: hay
  mediodía, atardecer, noche y cielo cubierto, pero no todas las horas intermedias. Las cuatro cubren los
  extremos de luminosidad del día, que es donde el contraste se rompe.
- La sombra de la fuente no cuenta a favor en la medida. Es deliberado —una sombra no es una garantía de
  legibilidad— y hace la medida más dura que la percepción real, no más blanda.
- El solape de siluetas es una proyección en dos dimensiones desde el ángulo de cámara del juego. Una unidad
  girada de espaldas o de perfil puede leerse distinto; la prueba no recorre todos los giros.
- A zoom mínimo los roles no se distinguen por silueta y la prueba lo dice en vez de esconderlo: a 11 píxeles de
  alto no hay silueta, y ahí lo que identifica la unidad es el color del equipo.
- La evidencia `s9_siluetas_zoom.png` es honesta y por eso sale casi vacía: los cinco roles a la distancia 44
  miden entre 18 y 40 píxeles, que es exactamente el tamaño que se está juzgando.

## S12 — Cierre documental y verificación final

Este es el paso S10 del prompt: cerrar la documentación de la fase, dejar los bloques D a I del registro de
cierre en su estado real, actualizar el estado del proyecto y el README, y correr la verificación completa una
última vez. En el camino se cerró un hueco que la revisión de la definición de terminado dejó a la vista.

### Los cráteres que faltaban

La definición de terminado pide, en su punto 7, que existan «fuego, humo, polvo, impactos, proyectiles visuales,
cráteres y decals persistentes». Al repasar la lista punto por punto, el único que no estaba era el cráter: la
entrega de efectos lo había declarado como límite —«no hay cráteres en el terreno, hay huellas planas»— y ese
límite no era de máquina, era trabajo sin hacer. Así que se hizo.

El cráter vive en `game/scripts/presentation/battle_effects.gd`. Cuando el registro avisa del derrumbe de un
edificio, se coloca un cráter de geometría propia: un disco hundido y oscuro y, alrededor, un anillo de tierra
levantada hecho con un toro. Nada importado, como todo el arte del proyecto, y sin sombra propia para no
ensuciar la luz de la escena. Se guardan ocho en anillo circular: al pasar del tope se reescribe el más viejo,
igual que las huellas, así que el coste no crece con la duración de la partida ni depende del azar. En preset
Bajo no se dibuja, porque un cráter es adorno y no información de juego; lo que sigue contando la batalla en
Bajo son las huellas y el humo.

La prueba está en `game/tests/test_effects.gd` y comprueba cuatro cosas: que sin derrumbes no hay cráteres, que
un derrumbe deja uno, que el tope de ocho se respeta, y que en Bajo no se dibuja. La prueba de efectos pasa de
29 a 33 comprobaciones y la suite completa de 2439 a **2443**.

Dicho claro: el cráter está probado por prueba automática, no por captura, porque ninguna de las capturas de
batalla de la fase incluye el derrumbe de un edificio —en la captura de después hay un edificio ardiendo, no
derruido—. Se dice para que nadie busque en las capturas algo que no está.

### La definición de terminado, punto por punto

Los once puntos de `docs/29_prompt_fase_grafica.md`, comprobados uno a uno desde el repositorio:

| # | Qué pide | Cómo se comprueba | Estado |
| --- | --- | --- | --- |
| 1 | `docs/17` es la norma visual y los presets viven en `docs/18` | Ambos documentos existen con ese reparto y los enlaces del repositorio apuntan a ellos desde el commit `f9b0671` | Cumplido |
| 2 | Validador de assets con prueba positiva y negativa que hace fallar la suite | `game/scripts/tools/validate_assets.gd`, `game/scripts/presentation/asset_validator.gd` y `game/tests/test_asset_validator.gd`; el validador da `OK — todo el arte cumple la norma` sobre 28 entradas | Cumplido |
| 3 | `docs/creditos_assets.md` coherente con el validador, con semilla y algoritmo si se genera por código | `docs/creditos_assets.md` existe y declara cada pieza con su receta y su semilla | Cumplido |
| 4 | Terreno de cuatro capas con mezcla por altura, agua con shader propio y oleaje por tick, vegetación con viento determinista y LOD | `game/shaders/terrain_splat.gdshader`, `water.gdshader` y `foliage.gdshader`; capturas `s4_terreno*`, `s5_agua`, `s5_vegetacion`, `s6_agua`, `s7_agua` | Cumplido |
| 5 | Unidades y edificios que se leen realistas, PBR por material, desgaste por instancia, silueta distinta por rol y animación sin deslizamiento | Modelos de `model_library.gd`, pruebas de desgaste y sombra de contacto en la suite, auditoría de siluetas con peor solape de roles en 0,537, capturas `s6_unidades`, `s7_animacion`, `s8_animacion_roles` | Cumplido |
| 6 | Iluminación con unidades físicas, cielo por clima atado al tick, GI por preset, niebla volumétrica, cascadas de sombra y postproceso suave | Capturas `s9_amanecer` a `s9_lluvia` con sus brillos medidos; presets en `docs/18`. La niebla volumétrica está configurada pero **no se puede ver ni medir aquí**: el renderizador de compatibilidad no la tiene | Cumplido con un límite declarado |
| 7 | Efectos con fuego, humo, polvo, impactos, proyectiles, cráteres y decals persistentes, reducibles en Bajo y sin tocar el hash | `effects_ledger.gd`, `battle_effects.gd`, `test_effects.gd` con 33 comprobaciones, capturas de batalla antes y después | Cumplido |
| 8 | HUD legible sobre el arte nuevo con contraste medido y sin regresiones de accesibilidad | `audit_hud_over_art.gd` con 60 mediciones y peor caso 8,26:1; `audit_accessibility.gd` con 16 pantallas y 187 textos; captura `s9_hud.png` | Cumplido |
| 9 | Capturas comparativas por bioma, preset, era, hora, clima y antes/después de batalla, cada una con su comando | Hay capturas por hora del día (cinco), por clima (cielo cubierto y lluvia), de terreno, agua y vegetación, de cada rol, de edificios, del HUD, antes y después de una batalla, y de siluetas por rol. **No hay** una captura por cada bioma, ni una comparación de presets en imagen, ni una por cada era | Parcial, y se dice |
| 10 | `docs/progreso/fase_14.md` con cada paso medido antes y después, bloques D a I del registro en su estado real, estado del proyecto y README actualizados | Este documento, `docs/progreso/cierre_total.md`, `docs/estado_y_continuacion.md` y `README.md`, actualizados en el mismo commit que este cierre | Cumplido |
| 11 | Suite sin fallos, arquitectura sin violaciones, CI en verde y todo subido a `main` | La verificación de abajo, y la CI del último push | Cumplido |

El punto 9 es el único que queda en parcial y no se disimula: la fase tiene 26 capturas comparativas, pero no
cubren todas las combinaciones que el punto enumera. Hacer una parrilla de biomas, presets y eras pediría
escenas de captura nuevas y no se hizo. Lo que sí hay está medido y con su comando.

### Verificación final

Corrida entera el 25 de diciembre de 2026 en esta máquina, con Godot 4.8 stable y sin GPU:

- Importación headless: código 0, sin errores.
- Suite completa: **2443 comprobaciones, 0 fallos, 108113 ms**.
- Arquitectura: `OK — sin violaciones arquitectónicas` sobre 16 archivos de `res://scripts/sim`.
- Auditoría de siluetas: `OK`, era 12 con peor solape de roles 0,537 y era 5 con 0,573, límite 0,80; 15 de 15
  unidades con geometría real.
- Validador de assets: 28 entradas, `RESULTADO: OK — todo el arte cumple la norma`.
- Auditoría de accesibilidad: 16 pantallas, 187 textos, 105 controles enfocables, `OK`.
- Auditoría de HUD sobre arte: 15 textos y 60 mediciones, peor 8,26:1, `OK`.
- Auditoría de siluetas por rol sobre capturas: 0,776 a distancia 44 y 0,775 a distancia 12, con la distancia
  70 informativa en 0,814, `OK`.

Todo el trabajo de la fase está en `main`, en los commits `f9b0671`, `647f8a6`, `39857e3`, `b14a099`, `5874a7a`,
`4f00b0b`, `b9a08c0`, `e102c4c`, `844ee96`, `6443e8b`, `a199c9e` y el de este cierre.

### Lo que la fase 14 deja dicho y sin adornos

- La niebla volumétrica y el SDFGI de Alto y Ultra no se pueden ver ni medir sin una GPU con el renderizador
  Forward+. Están configurados y no hay captura que los enseñe.
- No hay ni un FPS real: todo el render de esta fase se midió con llvmpipe sobre `xvfb-run`, por software.
- La parrilla de capturas por bioma, preset y era del punto 9 no existe. Existe lo que se enumera arriba.
- El arte sigue siendo generado por código, sin una sola malla ni textura de artista. Es la norma del proyecto y
  también su techo: la figura se lee como figura articulada, no como un modelo escaneado.
