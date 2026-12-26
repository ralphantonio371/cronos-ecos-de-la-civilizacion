# Sprites horneados: pipeline de arte pre-renderizado

## Qué es

CRONOS puede dibujar unidades con sprites direccionales pre-renderizados, igual que Age of Empires II: modelos 3D horneados con cámara ortográfica y luz fija, convertidos a imágenes y mostrados según el rumbo al que mira la unidad. El código convive con el sistema procedural actual: si hay arte para una unidad, se usa; si no, se sigue con la malla de siempre.

## Piezas

| Pieza | Ruta | Función |
|---|---|---|
| Cargador de atlas | `game/scripts/presentation/sprite_atlas.gd` | Lee `atlas.json`, recorta fotogramas, elige rumbo y ritmo |
| Nodo direccional | `game/scripts/presentation/directional_sprite.gd` | Sprite3D con animación por reloj y color de jugador |
| Biblioteca | `game/scripts/presentation/sprite_library.gd` | Descubre atlas por era, civilización y rol |
| Shader | `game/shaders/sprite_direccional.gdshader` | Tiñe las zonas de la máscara de color |
| Horneador | `game/scripts/tools/bake_sprites.gd` | Renderiza un modelo a N rumbos y fotogramas |
| Empaquetador | `game/scripts/tools/quantize_and_atlas.py` | Une los PNG en atlas, recorta, escribe ritmos y genera capas |

## Convención de nombres

Cada pieza de arte tiene un nombre único y estable, y ese nombre es también el de su carpeta de atlas dentro de `game/assets/sprites/`:

- Unidades: `unidad_<id>_era<era>`, por ejemplo `unidad_guerrero_era3`.
- Edificios: `edificio_<id>_era<era>`, por ejemplo `edificio_centro_urbano_era3`.

El `<id>` es el identificador de `game_data.gd` —`guerrero`, `aldeano`, `arquero`, `lancero`, `explorador`, `centro_urbano`, `casa`—, no el nombre visible ni el rol. La `<era>` va del 1 al 15 sin ceros a la izquierda. La lista completa de nombres, en orden de producción, está en `docs/arte/registro_sprites.md`.

Hoy la biblioteca resuelve por rol, así que el atlas de ejemplo se llama `unidad_infanteria_era3`, con el rol en lugar del identificador. La búsqueda por identificador de unidad es el paso P1 del plan `docs/37_prompt_arte_completo.md`; hasta que exista, un atlas nuevo solo se encuentra si su carpeta lleva el nombre del rol.

## Flujo completo

1. Hornear el modelo. Con GPU normal:

```bash
godot --path game --rendering-driver opengl3 --script res://scripts/tools/bake_sprites.gd -- \
    --salida /tmp/frames --era 3 --rol infanteria --rumbos 16 --fotogramas 4 \
    --resolucion 256 --nombre walk
```

En una máquina sin GPU hace falta un servidor X virtual:

```bash
xvfb-run -a godot --path game --rendering-driver opengl3 --script res://scripts/tools/bake_sprites.gd -- ...
```

2. Empaquetar los fotogramas. La carpeta debe contener todas las animaciones juntas, con nombres `<animacion>_<rumbo>_<fotograma>.png`:

```bash
python3 game/scripts/tools/quantize_and_atlas.py /tmp/frames game/assets/sprites/unidad_infanteria_era3 \
    --fps idle=8 --fps walk=13.33
```

El empaquetador vive junto al horneador, dentro del proyecto, y necesita Pillow y numpy (`pip install pillow numpy`). Cada animación declara su propio ritmo con `--fps`, repetible. El dato viaja en `atlas.json` y el nodo lo usa al reproducir, así que el paso puede durar los 0.600 s que espera la simulación sin que nadie tenga que pasarlo por código. Si un atlas no declara ritmo, se usa el valor por defecto de 12 fps: los atlas anteriores siguen funcionando sin tocarlos.

3. Activar el modo sprite en `project.godot`:

```ini
[visual]

sprites_horneados=true
```

La biblioteca busca, de la más específica a la más general:

```
res://assets/sprites/unidad_<rol>_era<era>_<civilizacion>/atlas.json
res://assets/sprites/unidad_<rol>_era<era>/atlas.json
res://assets/sprites/unidad_<rol>/atlas.json
```

## Parámetros del horneado

Los del documento de análisis y `plantillas/render_spec.json`: cámara ortográfica a 30 grados de elevación, 16 rumbos de 22,5 grados, luz fija respecto a la pantalla, fondo transparente y sin sombras proyectadas (la sombra va en la capa del atlas o en la mancha de contacto del motor).

El horneador ancla el modelo por los pies y respira un 1,5 % de la altura para dar vida sin esqueleto. Es una animación de reposo, no un ciclo de paso: para caminar de verdad hacen falta fotogramas capturados de una animación real del modelo.

## Ejemplo incluido

`game/assets/sprites/unidad_infanteria_era3/` trae un soldado de era 3 horneado desde el propio modelo procedural del juego, con 16 rumbos y dos animaciones (`idle` y `walk`). Sirve para validar el formato, el recorte, el shader y la integración. No es arte final: es la prueba de que el pipeline funciona de punta a punta.

## Límites conocidos

- El modo llega apagado. Encenderlo sin arte para todos los roles deja unas unidades con sprite y otras con malla, y la mezcla canta.
- Los edificios siguen con malla procedural: el horneado de edificios necesita huella, escala y estados de daño, y no está en esta entrega.
- El color de jugador solo funciona si el atlas trae `player_mask.png`. El soldado de ejemplo no la trae, así que se ve con su color horneado.
- La animación de paso del ejemplo es un balanceo, no un ciclo de piernas. El pipeline acepta fotogramas reales; el contenido hay que modelarlo.

## Siguiente paso

Producir arte de verdad: modelar en Blender con la especificación de `plantillas/render_aoe2_style.py`, hornear con `bake_sprites.gd`, empaquetar y activar. La calidad final la decide el modelado, no el código.
