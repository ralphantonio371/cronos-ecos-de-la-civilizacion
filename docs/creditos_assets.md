# Créditos y procedencia del arte

Todo el arte de CRONOS se genera por código en este repositorio: no hay texturas, modelos ni sonidos
descargados. Este documento declara la procedencia de cada pieza, su licencia y su receta, y es la
referencia que exige `docs/17_direccion_visual_realista.md`. El validador
`game/scripts/tools/validate_assets.gd` comprueba que el manifiesto de arte (`AssetManifest`) y este
documento no se contradicen.

## 1. Arte generado por código

| Pieza | Dónde se genera | Receta | Semilla | Licencia |
| --- | --- | --- | --- | --- |
| Materiales PBR por tipo (13 piezas) | `game/scripts/presentation/material_library.gd`, `MaterialLibrary.texture_set(kind)` | Ruido `FastNoiseLite` simplex suave con FBM de 4 octavas y desenfoque de caja derivado a albedo, normal, rugosidad y oclusión; 512×512 px, RGB8, con mipmaps | Semilla declarada por material en `MaterialLibrary.MATERIALS` | Código propio del repositorio, licencia MIT |
| Texturas PBR por era (15 piezas) | `game/scripts/presentation/material_library.gd`, `MaterialLibrary.era_texture_set(era)` | El juego PBR del material de la era, teñido con `ArtPalette.style(era)`; 512×512 px, RGB8, con mipmaps | La era (1 a 15) | Código propio del repositorio, licencia MIT |
| Texturas PBR de terreno | `game/scripts/presentation/material_library.gd` | Material de terreno a 1024×1024 px, RGB8, con mipmaps, por ser el único elemento que se ve de cerca | Semilla declarada en `MaterialLibrary` | Código propio del repositorio, licencia MIT |
| Paleta de arte por era y civilización | `game/scripts/presentation/art_palette.gd` | Tabla declarativa de colores primario, secundario y de acento por era y civilización | No aplica | Código propio del repositorio, licencia MIT |
| Mallas de unidades y edificios | `game/scripts/presentation/model_library.gd` | Figuras humanas construidas por extremidades (tronco, brazos, piernas, cabeza) con proporciones por era, equipo propio por rol (civil, infantería, arquero, caballería, asedio) y LOD por distancia | La era y el rol | Código propio del repositorio, licencia MIT |
| Cuerpo articulado | `game/scripts/presentation/model_library.gd`, `game/scripts/presentation/unit_view.gd`, `game/scripts/presentation/unit_animation.gd` | Los cinco roles se montan por piezas pivotadas en su articulación: civil, infantería y arquero en seis —torso, cabeza, dos brazos y dos piernas— con el paso en contrafase y el golpe en tres tramos; la caballería en seis —lomo, cuatro patas y jinete— con el galope por diagonales; y el asedio en cuatro —bastidor, dos grupos de ruedas y brazo con contrapeso— con las ruedas girando y el brazo cargando y descargando | Tick de la partida y enfriamiento de ataque | Código propio del repositorio, licencia MIT |
| Banderín de edificio | `game/scripts/presentation/model_library.gd`, `game/scripts/presentation/unit_view.gd`, `game/shaders/banderin.gdshader` | Paño de doce columnas por cuatro filas que cuelga del asta sobre la cumbre del edificio; el sombreador lo ondoa con dos senos cuya amplitud crece con la distancia al asta, y la fase sale del tick y del identificador del edificio | Tick de la partida e identificador de la entidad | Código propio del repositorio, licencia MIT |
| Desgaste y sombra de contacto de unidades | `game/scripts/presentation/model_library.gd`, `game/scripts/presentation/unit_view.gd` | Cada unidad recibe un grado de suciedad estable sacado de su identificador, que oscurece el albedo y sube la rugosidad; bajo los pies lleva una mancha radial sin sombreado que la asienta en el suelo | Identificador de la entidad | Código propio del repositorio, licencia MIT |
| Terreno | `game/scripts/presentation/terrain_view.gd`, `game/shaders/terrain_splat.gdshader` | Rejilla de vértices compartidos con normales suaves calculadas de las alturas; cuatro capas de material PBR mezcladas por vértice según bioma, pendiente y variación macro, con micro-relieve determinista por preset | Coordenadas de la celda | Código propio del repositorio, licencia MIT |
| Decoración | `game/scripts/presentation/scenery_field.gd`, `game/shaders/foliage.gdshader` | Instancias `MultiMesh` de matas de hierba, piedras y árboles repartidas de forma determinista por hash de celda (los árboles densos en bosque y sueltos en pradera), con mecido por viento en el shader y fase propia por instancia | Semilla del mapa y era | Código propio del repositorio, licencia MIT |
| Agua | `game/scripts/presentation/water_view.gd`, `game/shaders/water.gdshader` | Una lámina de vértices compartidos sobre todo el mapa, plana a la altura del agua; oleaje por suma de tres senos en el vértice con normal analítica, transparencia por profundidad y espuma según la distancia a la orilla. La lámina llega a la franja de tierra junto a la orilla y una onda larga la sube a la playa y la retira, adelgazando contra el suelo | Coordenadas de la celda y tick de la partida | Código propio del repositorio, licencia MIT |
| Audio | `game/scripts/presentation/audio_library.gd` | Síntesis por código de los efectos y de la música adaptativa | Índice de la pieza | Código propio del repositorio, licencia MIT |

Ninguna de estas piezas incorpora luz horneada en su mapa de color: cuando el validador las revisa, la
comprobación de luz horneada debe dar negativo.

## 2. Estado frente a la norma

Todo el arte generado cumple hoy la norma: las texturas son de 512×512 px (1024×1024 en el terreno), con los
cuatro canales PBR, mipmaps, sin luz horneada, con receta, semilla y licencia declaradas, y referenciadas
desde los datos del juego. El validador lo confirma sin excepciones:

```
godot --headless --path game --script res://scripts/tools/validate_assets.gd
== Validación de assets — 28 entradas ==
Preset high: 149.3 MB estimados de texturas
RESULTADO: OK — todo el arte cumple la norma
```

La comprobación del manifiesto real es obligatoria en la suite desde la fase 14: si una pieza deja de cumplir
la norma, las pruebas fallan.

## 3. Arte externo

No hay arte externo en el repositorio. Si entra alguno, debe cumplir todo esto antes de aceptarse:

1. Licencia acreditable y compatible (`CC0-1.0`, `CC-BY-4.0` o `MIT`), anotada en la tabla de abajo.
2. Autor, origen y URL completos.
3. Entrada correspondiente en `AssetManifest.external()`, referenciada desde los datos del juego.
4. Aprobación de `tools/validate_assets.gd`: resolución, canales, sin luz horneada y compresión.

| Pieza | Autor | Origen | Licencia | URL |
| --- | --- | --- | --- | --- |
| — | — | — | — | — |
