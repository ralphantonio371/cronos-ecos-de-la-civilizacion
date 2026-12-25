# Dirección visual realista — norma vigente

Este documento es la norma visual del proyecto desde el 25 de diciembre de 2026. Sustituye en lo visual
al estilo estilizado de `docs/08_graficos_arte_audio.md`, que conserva su vigencia para los presupuestos de
audio y la ergonomía de interfaz. Los presets, la escalabilidad y los presupuestos de memoria viven en
`docs/18_presets_graficos.md`; aquí se define a qué debe parecerse el juego y con qué pipeline se consigue.

La propuesta exploratoria de `docs/16_direccion_grafica_fotorrealista.md` queda como histórico: no es la
norma y no se implementa tal cual.

## 1. Qué significa realismo en este proyecto

Realismo físico creíble y coherente, no fotorrealismo de gran producción. El objetivo es que un jugador
reconozca un bosque, una cantera, un tejado de teja o una muralla de piedra sin que se lo digan, y que los
materiales se comporten como los materiales reales bajo una luz creíble.

La referencia de composición es **Age of Empires II**: cámara isométrica fija, siluetas claras a zoom
mínimo, edificios reconocibles por función a simple vista, terreno legible donde se distingue de un vistazo
qué se puede pisar y qué no, y una paleta por civilización que se lee sin confundirse con el terreno. La
referencia de material es **física real**: piedra con poro y desgaste, madera con veta y dirección, teja con
solape, metal con óxido donde se moja, tela con trama, cuero con grano, piel con subsuperficie.

Escala: una celda del mapa es la unidad de referencia de la simulación y en presentación corresponde a la
huella de un aldeano con su equipo. Las proporciones humanas de las unidades son las reales; un edificio de
vivienda no puede tener la altura de tres personas ni una torre la de una casa.

## 2. Prohibiciones estéticas

Son criterio de rechazo, no de gusto:

- **Look de plástico:** superficies sin variación de rugosidad, brillos uniformes, colores planos saturados.
- **Cartoon:** contornos negros, proporciones caricaturescas, colores primarios puros sin desaturación.
- **Degradado plano:** superficies de un solo color por polígono, transiciones de terreno lineales, cielo de
  dos tonos sin gradiente atmosférico.
- **Textura repetida visible:** el mismo patrón reconocible enrejado a lo largo del mapa.
- **Luz horneada en el albedo:** sombras pintadas en la textura de color. El albedo no lleva luz.
- **Información solo por color:** cualquier elemento de juego que se distinga únicamente por tono, sin forma,
  silueta o patrón que lo respalde en modo daltónico.

## 3. Pipeline de materiales

Todo material es PBR con estos canales, sin excepciones:

| Canal | Contenido | Formato y compresión |
| --- | --- | --- |
| Albedo | Color base sin luz ni sombra horneada | sRGB, comprimido para GPU por encima de 1K |
| Normal | Detalle de relieve, espacio tangente | Lineal, sin compresión con pérdida agresiva |
| Roughness / Metallic | Rugosidad y metalicidad, empaquetados | Lineal, un solo mapa cuando el material lo permita |
| AO | Oclusión ambiental de contacto | Lineal, multiplicado en el shader, nunca horneado en el albedo |

Resoluciones por tipo de elemento:

- **Terreno:** 2K por capa de bioma en preset Alto y Ultra, 1K en Medio, 512 en Bajo.
- **Edificios:** 2K en Alto y Ultra, 1K en Medio, 512 en Bajo.
- **Unidades:** 1K–2K según preset, nunca por debajo de 512 para que el detalle aguante el zoom máximo.
- **Elementos singulares** (maravillas, centros urbanos de era avanzada): 4K permitido, contado aparte en el
  presupuesto.

Reglas técnicas obligatorias:

- Mipmaps generados en toda textura que se vea a distancia.
- Compresión de textura para GPU en todo lo que supere 1K, con el formato elegido por tipo de canal.
- Streaming de texturas: una textura que el preset no usa no se carga en memoria.
- Atlas donde convenga para reducir llamadas de dibujo, sin mezclar materiales distintos en el mismo atlas.
- Las texturas generadas por código se documentan con su receta, su resolución y su semilla, y pasan por el
  mismo validador que las importadas.

## 4. Origen de los assets y licencias

Ruta preferente: **materiales y texturas generados por código**, deterministas y reproducibles, porque no
arrastran dudas de licencia y encajan con el resto del proyecto.

Ruta permitida: assets externos con licencia acreditable (CC0 o equivalente), anotados en
`docs/creditos_assets.md` con autor, origen, licencia y URL, y verificados por `tools/validate_assets.gd`.

Prohibido: cualquier asset sin licencia acreditable, cualquier textura descargada sin trazabilidad y
cualquier material cuyo albedo lleve luz horneada.

## 5. Terreno y agua

- Al menos cuatro capas por bioma: hierba, tierra, roca y arena o nieve según el bioma.
- Mezcla por altura del terreno para que las transiciones no sean lineales, más variación macro de baja
  frecuencia que rompa la repetición a escala de mapa.
- Normales suaves calculadas a partir de las alturas del mapa: el relieve tiene que leerse con la luz, no
  solo por el color.
- Desplazamiento moderado de vértices donde el preset lo permita; nunca en `LOW`.
- El agua tiene shader propio: reflejo, transparencia con profundidad, espuma en la costa y oleaje animado
  por el tick de presentación. El agua no modifica la simulación.
- La legibilidad manda: un jugador tiene que distinguir camino, bosque, roca y agua a zoom mínimo.

## 6. Vegetación y decoración

- Vegetación instanciada con `MultiMesh`, con viento por shader y variación determinista de escala y rotación
  por instancia, para que no se vea el efecto clon.
- Densidad gobernada por el preset, capaz de bajar a casi cero en `LOW` sin romper la lectura del mapa.
- Rocas y accidentes con LOD y sin popping visible.
- La vegetación no tapa unidades ni recursos: la altura y la densidad se eligen por legibilidad.

## 7. Unidades y edificios

- Proporciones humanas creíbles y equipo reconocible. Silueta distinta por rol: aldeano, infantería, arquero,
  caballería, asedio. Se distingue el rol a zoom mínimo sin leer la interfaz.
- Materiales PBR por material real: piedra, madera, teja, metal, tela, cuero, piel.
- Variación de desgaste y suciedad por instancia (no por instancia única, sino con variación determinista)
  para evitar el efecto clon.
- Animaciones coherentes de caminar, recolectar, atacar, morir y construir, sin deslizamiento de pies visible
  a zoom medio.
- LOD e impostores para distancias largas, con transición imperceptible.
- Colocación correcta sobre el terreno: nada flotando, nada hundido, con sombra de contacto que asiente el
  objeto.
- Se permite geometría procedural bien construida o modelos CC0 acreditados; lo que no se permite es que el
  resultado se lea como bloques.

## 8. Iluminación, atmósfera y postproceso

- Iluminación con unidades físicas y cielo dinámico coherente con el clima, que ya está atado al tick.
- GI según preset: SDFGI o VoxelGI en Alto y Ultra, solo SSAO/SSIL en Bajo y Medio, dentro del presupuesto.
- Niebla volumétrica moderada, sombras de sol con cascadas y sombras de contacto.
- Postproceso con exposición, contraste y color grading suaves. La paleta de bando y el modo daltónico no se
  lavan nunca: si el postproceso reduce la separación entre bandos, se corrige el postproceso.
- La atmósfera por era se aplica al arrancar y en cada cambio de era.

## 9. Efectos y persistencia

- Fuego y humo volumétricos al arder un edificio, polvo al derrumbarse, impactos de proyectil visibles.
- Cráteres, ceniza y huellas persistentes durante la partida, con límite de decals y reciclado determinista.
- Proyectiles visuales para arqueros y asedio con trayectoria legible.
- Todo efecto se reduce o se desactiva en `LOW` sin que desaparezca información de juego, y ninguno altera el
  hash de la simulación.

## 10. Legibilidad y accesibilidad sobre el arte nuevo

- El HUD sigue siendo legible sobre cualquier fondo: contraste medido, no estimado, sobre textos y controles.
- Las barras de vida, los recursos, la selección, el minimapa y los tooltips mantienen su lectura sobre el
  terreno nuevo.
- Se conservan y refuerzan el modo daltónico, el escalado de interfaz y los subtítulos.
- La identificación de silueta por rol a zoom mínimo se comprueba con una prueba basada en capturas, no a
  ojo.

## 11. Criterios de aceptación de la norma

Un cambio visual se acepta cuando cumple todo esto:

1. Sus materiales tienen los cuatro canales del apartado 3, sin luz horneada en el albedo.
2. Su resolución y su compresión respetan el presupuesto de `docs/18_presets_graficos.md` para el preset
   máximo en que aparece.
3. Tiene LOD o está justificado que no lo necesita.
4. Está acreditado en `docs/creditos_assets.md` y pasa `tools/validate_assets.gd`.
5. Hay captura comparativa antes y después con el comando que la generó.
6. No reduce el contraste medido del HUD ni la separación entre bandos.
7. No introduce coste en la simulación ni altera su hash.

## 12. Relación con los demás documentos

- `docs/08_graficos_arte_audio.md`: sigue vigente para audio y ergonomía de interfaz.
- `docs/18_presets_graficos.md`: presets, parámetros aplicados y presupuestos de memoria.
- `docs/16_direccion_grafica_fotorrealista.md`: propuesta histórica, no normativa.
- `docs/29_prompt_fase_grafica.md`: la fase que ejecuta esta norma, paso a paso.
