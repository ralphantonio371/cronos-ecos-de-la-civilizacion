# Fase 12 — Arte y audio (cerrada)

Estado: cerrada. El arte del juego se genera por código y se mide: la paleta por era y
civilización, el clima y la iluminación atados al tick de simulación, los modelos de
unidad y edificio de las 15 eras con sus niveles de detalle, las animaciones por tick, las
texturas y materiales, la música adaptativa y los efectos de sonido. Todo lo que se afirma
aquí sale de una prueba, de una auditoría o de una captura del entorno con render real.
No hay archivos de arte externos: el proyecto no tiene ni una imagen, ni un modelo, ni un
sonido importado, y la comprobación de huérfanos lo verifica.

## Resumen de lo medido

- Suite completa: **1891 comprobaciones, 0 fallos**, 87 s.
- Arquitectura: **OK, sin violaciones** sobre 16 archivos de `game/scripts/sim`.
- Accesibilidad: **16 pantallas, 182 textos, 102 controles, 0 problemas**.
- Siluetas: peor solape de unidad **0.864** (eras 8 y 11), de edificio **0.866** (eras 8 y 11).
- Niveles de detalle: era 9 pasa de **272 a 36 y 24 triángulos** con la misma altura.
- Rendimiento con 1200 unidades a 640x360: **90.83 ms por cuadro sin LOD, 18.55 ms con LOD**.
- Adornos con 826 instancias: **6.11 ms por cuadro con una malla por adorno, 5.69 ms con MultiMesh**.
- Simulación: **13.86 ms por tick** con 201 entidades a 20 Hz (presupuesto 50 ms).
- Audio: 6 efectos con pico **0.700** y duración entre **90 y 1200 ms**; música de **2.00 s**
  por capa a 22050 Hz, 4 capas.
- Huérfanos: **190 archivos de texto, 121 referencias revisadas, 0 rotas, 0 archivos de arte
  sin usar**, 15 eras y 24 civilizaciones cubiertas.

## Paleta de arte y arte de interfaz

`game/scripts/presentation/art_palette.gd` define el estilo de las 15 eras (color primario,
secundario, acento, metal, rugosidad, color y energía del sol, densidad de niebla) y el
acento de las 24 civilizaciones. La comprobación de accesibilidad se volvió a ejecutar
después de teñir unidades, edificios y banderas con esa paleta y sigue sin problemas.

Medido por `game/tests/test_art_palette.gd`:

- Una entrada por era y por civilización, con todas las claves de estilo presentes.
- Peor contraste del acento de interfaz sobre el panel: **4.54:1** (era 12), por encima del
  mínimo de 4.5:1 que exige la norma que sigue el proyecto.
- Distancia mínima entre acentos de era: **0.090** (eras 4 y 10); entre acentos de
  civilización: **0.066** (franceses y estadounidenses).
- La era tiñe la unidad sin ocultar el bando: el color resultante queda más cerca del color
  de equipo que del color de era.

La auditoría de accesibilidad se ejecuta con
`godot --headless --path game --script res://scripts/tools/audit_accessibility.gd` y mide
contrastes y tamaños de todos los textos y controles de las pantallas reales.

## Clima, iluminación y efectos atados al tick

`game/scripts/presentation/weather_view.gd` calcula nubosidad, precipitación, viento, altura
y color del sol, niebla y luz ambiental a partir de dos cosas: la era y el tick de
simulación. No lee el reloj del sistema ni el número de cuadros dibujados. Los períodos son
**900 ticks** para las nubes, **611** para el viento y **1500** para el frente de lluvia, de
modo que el patrón se repite y se puede reproducir.

`game/tests/test_weather.gd` comprueba que el mismo tick da el mismo resultado, que dos
ticks distintos dan resultados distintos, que el cambio de era cambia el clima, que
`update_from_tick` no recalcula si el tick no cambió y que todos los valores quedan dentro de
rango. La captura `docs/capturas/fase_12/clima_partida.png` muestra el clima aplicado en una
partida real.

## Modelos, texturas y materiales

`game/scripts/presentation/model_library.gd` construye por código las mallas con
primitivas combinadas. Cada era tiene proporciones, equipo y cubierta propios, y cada
civilización añade un emblema y un número de remaches que salen de su identificador.

Medido por `game/tests/test_models.gd` y `game/scripts/tools/audit_silhouette.gd`:

- **15 de 15 eras** con geometría real de unidad y de edificio (vértices y triángulos > 0) y
  altura no decreciente al avanzar de era.
- Unidad de la era 1: **126 vértices, 116 triángulos, 0.85 de alto**. Era 8: 150 vértices,
  128 triángulos, 1.06. Era 15: **239 vértices, 236 triángulos, 1.27**.
- Edificio de la era 1: **84 vértices, 68 triángulos, 1.08 de alto**. Era 10: 132 vértices,
  60 triángulos, 2.20. La altura del edificio tampoco baja al avanzar de era.
- Prueba de silueta: la malla se proyecta de frente y se rellena en una rejilla de 48x48.
  Cobertura de la unidad de la era 1: **0.189**. Peor solape entre las 15 eras:
  **0.864** en unidades (eras 8 y 11) y **0.866** en edificios (eras 8 y 11), por debajo del
  límite de 0.90 que fija la prueba para considerar que dos eras se distinguen.
- Materiales: una textura procedural de **32x32** por era, con más de 8 colores distintos y
  más de 100 píxeles de diferencia entre dos eras; color, metal y rugosidad salen de la
  paleta; dos civilizaciones no comparten material en la misma era.
- Geometría por civilización: en la era 5 hay más de una variante de recuento de vértices
  entre las 24 civilizaciones, y el emblema es determinista.

`game/scripts/tools/audit_silhouette.gd` imprime los números anteriores era por era y
devuelve 0 solo si todas las siluetas se distinguen. La prueba dentro de la suite compara las
15 eras completas, no una muestra.

### Cambio de modelo al avanzar de era

`UnitsView` pide el estilo de arte en cada cuadro y `UnitView.apply_era_style` rehace la malla
solo si cambiaron la era o la civilización, así que una unidad que ya estaba en el mapa cambia
de modelo al avanzar de era. Antes el estilo se aplicaba solo al crear la vista y las unidades
conservaban el arte de la era anterior hasta desaparecer del mapa; se vio al capturar la partida
con la era forzada. La prueba `Modelos: la unidad cambia de modelo al avanzar de era` comprueba
que repetir el mismo estilo no rehace la malla, que cambiar de era sí cambia el modelo y que la
vista anota la era montada.

Los nodos de recurso usan `ModelLibrary.resource_mesh` y no aceptan el estilo de era: la prueba
de paleta comprueba que conservan su malla. Antes recibían el modelo de unidad al aplicárseles
el estilo.

La captura `unidades_era_1_vs_15.png` muestra la misma zona de la partida en la era 1 y en la
era 15 con la malla de unidad de cada era ya aplicada sobre unidades creadas antes del cambio.

## Animaciones

`game/scripts/presentation/unit_animation.gd` da la pose de la unidad a partir de tres cosas:
la era, el tick de simulación y si la unidad se mueve. El balanceo usa un período de **12
ticks**, con amplitud de **0.045** en vertical, inclinación máxima de **0.10** y giro máximo
de **0.18**. No hay reloj real ni azar global: el mismo tick da la misma pose, y la prueba lo
comprueba tick a tick, incluido que dos unidades distintas no se mueven exactamente igual.

## Niveles de detalle y dibujo instanciado

- `ModelLibrary.unit_mesh_lod` y `building_mesh_lod` generan dos niveles simplificados. La
  unidad de la era 9 mide **272 triángulos en el nivel completo, 36 en el medio y 24 en el
  lejano**, con la misma altura en los tres.
- `UnitView` monta los tres niveles con tramos de distancia contiguos: la malla completa de 0
  a **26** unidades de mundo, el nivel medio de 26 a **55** y el lejano de 55 en adelante. La
  prueba comprueba que los tramos son contiguos y que el último llega al infinito.
- `game/scripts/presentation/scenery_field.gd` reparte matas y piedras de forma determinista
  a partir del mapa y las dibuja con MultiMesh: **dos llamadas de dibujo** para todos los
  adornos. Un mapa de 32x32 recibe 64 adornos (46 matas, 18 piedras) en 2 llamadas, y el
  mismo mapa con la misma semilla da exactamente el mismo número.

Medición de tiempos de cuadro con `game/scripts/tools/bench_render.gd`, cámara y luz reales,
en 640x360 con render por software (llvmpipe), 120 cuadros medidos tras 20 de calentamiento,
dos ejecuciones:

| Caso | Medición 1 | Medición 2 |
| --- | --- | --- |
| 1200 unidades sin LOD | 91.29 ms/cuadro (11.0 fps) | 90.83 ms/cuadro (11.0 fps) |
| 1200 unidades con LOD | 19.51 ms/cuadro (51.3 fps) | 18.55 ms/cuadro (53.9 fps) |
| 826 adornos con una malla cada uno | 6.28 ms/cuadro (159.1 fps) | 6.11 ms/cuadro (163.7 fps) |
| 826 adornos con MultiMesh | 5.78 ms/cuadro (173.0 fps) | 5.69 ms/cuadro (175.9 fps) |

A 1280x720 la misma comparación no muestra diferencia medible (21.60 frente a 21.31 ms con
400 unidades): en esa resolución el render por software está limitado por el relleno de
píxeles y no por la geometría. Se documenta tal como se midió.

La simulación no cambia con estos trabajo: `game/tests/bench_sim.gd` da **4000 ticks en
55446 ms, 13.86 ms por tick, 201 entidades**, con presupuesto de 50 ms por tick a 20 Hz, y
ningún archivo de `game/scripts/sim` se tocó en esta fase.

## Audio

`audio_library.gd` sintetiza las muestras por código, `audio_mixer.gd` decide los volúmenes y
`audio_director.gd` los aplica en la partida. `game/tests/test_audio.gd` mide propiedades
reales de las muestras, no impresiones.

Medido con el repositorio en este estado:

- 6 efectos: selección 90 ms, orden 140 ms, construcción 300 ms, ataque 180 ms, victoria
  1200 ms, derrota 1000 ms. Todos con pico **0.700**, por debajo del límite de 0.85.
- Música: 4 capas (base, ritmo, melodía, tensión), **2.00 s** por capa, muestreo **22050 Hz**.
- Mezcla en calma (era 3, población 5): base 0.75, ritmo 0.00, melodía 0.08, tensión 0.00.
  En combate (era 10, población 30): base 0.45, ritmo 0.55, melodía 0.50, tensión 0.70.
- La prueba comprueba que el silencio total no reproduce nada, que el pausado silencia la
  mezcla, que la tensión sube con el combate y que el director respeta el límite de voces
  simultáneas.

## Comprobación de huérfanos

`game/tests/test_assets.gd` recorre el proyecto entero:

- **189 archivos de texto** y **120 referencias `res://`** revisadas: ninguna rota.
- **0 archivos de arte huérfanos**: no hay imágenes, modelos ni sonidos importados sin usar,
  porque todo el arte se genera por código.
- Cobertura: ninguna era sin paleta, sin modelos o sin textura; ninguna civilización sin
  acento y ningún acento de más.
- Audio: cada efecto definido produce muestras, cada efecto que pide el código existe y cada
  capa de la mezcla tiene música generada.

## Capturas

En `docs/capturas/fase_12/`:

- `clima_partida.png`: clima e iluminación aplicados en una partida real.
- `unidades_y_edificios.png`: unidades y edificio con los modelos de su era.
- `decoracion_multimesh.png`: decoración del terreno dibujada con MultiMesh.
- `unidades_era_1_vs_15.png`: la misma zona con la malla de unidad de la era 1 y de la era 15,
  sobre unidades creadas antes de forzar la era.

Todas se tomaron con render real bajo Xvfb y Mesa por software:

```
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
  --resolution 1280x720 --quit-after 400 scenes/main/main.tscn -- --captura=/tmp/x.png --demo
```

La captura por era añade `--era=N` a los mismos argumentos. La era forzada es una ayuda de
captura: fija la era del jugador humano al arrancar la demo, sin pedir investigación ni avance.

## Límites conocidos

- Los tiempos de cuadro están medidos con render por software (llvmpipe), que es lo que hay
  en este entorno. No se afirma nada sobre el rendimiento en una GPU dedicada.
- La geometría varía por era en unidades y edificios, y por civilización en unidades; los
  edificios comparten forma dentro de la era y cambian de material con la civilización.
- Las siluetas se comparan en proyección frontal. Una diferencia que solo se viera desde
  arriba no la detectaría esta prueba.
