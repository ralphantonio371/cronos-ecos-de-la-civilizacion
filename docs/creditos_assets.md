# Créditos y procedencia del arte

Todo el arte de CRONOS se genera por código en este repositorio: no hay texturas, modelos ni sonidos
descargados. Este documento declara la procedencia de cada pieza, su licencia y su receta, y es la
referencia que exige `docs/17_direccion_visual_realista.md`. El validador
`game/scripts/tools/validate_assets.gd` comprueba que el manifiesto de arte (`AssetManifest`) y este
documento no se contradicen.

## 1. Arte generado por código

| Pieza | Dónde se genera | Receta | Semilla | Licencia |
| --- | --- | --- | --- | --- |
| Textura de modelo por era (15 piezas) | `game/scripts/presentation/model_library.gd`, `ModelLibrary.texture(era)` | Grano por hash de coordenadas y era sobre un tinte claro tomado de `ArtPalette.style(era)`; 32×32 px, RGB8, sin mipmaps | La era (1 a 15) | Código propio del repositorio, licencia MIT |
| Paleta de arte por era y civilización | `game/scripts/presentation/art_palette.gd` | Tabla declarativa de colores primario, secundario y de acento por era y civilización | No aplica | Código propio del repositorio, licencia MIT |
| Mallas de unidades y edificios | `game/scripts/presentation/model_library.gd` | Primitivas combinadas (`BoxMesh`, `SphereMesh`, `CylinderMesh`) con proporciones por era y LOD por distancia | La era | Código propio del repositorio, licencia MIT |
| Terreno | `game/scripts/presentation/terrain_view.gd` | Malla de una celda por celda del mapa con color por tipo de terreno y variación de tono por hash de coordenadas | Coordenadas de la celda | Código propio del repositorio, licencia MIT |
| Decoración | `game/scripts/presentation/scenery_field.gd` | Instancias `MultiMesh` de matas y piedras repartidas de forma determinista por hash de celda | Semilla del mapa y era | Código propio del repositorio, licencia MIT |
| Audio | `game/scripts/presentation/audio_library.gd` | Síntesis por código de los efectos y de la música adaptativa | Índice de la pieza | Código propio del repositorio, licencia MIT |

Ninguna de estas piezas incorpora luz horneada en su mapa de color: cuando el validador las revisa, la
comprobación de luz horneada debe dar negativo.

## 2. Estado frente a la norma

El validador existe y se ejecuta, y hoy informa del hueco real del proyecto: las texturas generadas son de
32×32 px, solo tienen canal de color y no llevan mipmaps, mientras que `docs/17` exige al menos 512 px,
cuatro canales PBR, mipmaps y compresión por encima de 1K. Ese hueco es exactamente lo que cierra la fase 14
con materiales PBR generados por código. Hasta que se cierre, la suite no bloquea por ello; cuando los
materiales nuevos entren, la comprobación pasa a ser obligatoria.

## 3. Arte externo

No hay arte externo en el repositorio. Si entra alguno, debe cumplir todo esto antes de aceptarse:

1. Licencia acreditable y compatible (`CC0-1.0`, `CC-BY-4.0` o `MIT`), anotada en la tabla de abajo.
2. Autor, origen y URL completos.
3. Entrada correspondiente en `AssetManifest.external()`, referenciada desde los datos del juego.
4. Aprobación de `tools/validate_assets.gd`: resolución, canales, sin luz horneada y compresión.

| Pieza | Autor | Origen | Licencia | URL |
| --- | --- | --- | --- | --- |
| — | — | — | — | — |
