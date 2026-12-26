# Especificación de modelado — Unidad 01: Guerrero de bronce

## Qué se va a producir

La primera unidad completa con arte de verdad: el **Guerrero** (`guerrero`, rol `infanteria`) en **era 3, Edad del Cobre y Bronce**, para la civilización **griegos**. Sustituye el soldado de ejemplo que hoy sirve para validar el pipeline, y se convierte en la referencia de calidad contra la que se medirá todo lo demás.

Se elige esta unidad por tres razones. Es infantería a pie, sin caballo ni máquina, así que el modelado y el rig no tienen casos raros. Su silueta es la más reconocible del juego: espada, escudo y casco se leen a distancia. Y ya existe arte provisional para su combinación exacta de rol y era, así que el cambio se puede comparar lado a lado sin tocar nada más.

Lo que esta especificación cubre: un modelo, un juego de texturas, un rig con cuatro animaciones, el horneado a sprites y su validación. No cubre otras unidades, edificios, otras civilizaciones ni cambios de simulación.

## Datos que el juego ya fija

Estos valores no se negocian: el sprite tiene que encajar en ellos o la unidad se verá fuera de escala.

| Dato | Valor | Origen |
|---|---|---|
| Altura total de la unidad en era 3 | 0.910 unidades de mundo | `unit_height(3)` = 0.85 + 0.03 × 2 |
| Multiplicador del rol infantería | 1.00 | `ROLE_HEIGHT` en `model_library.gd` |
| Velocidad | 2.4 unidades/s, 2400 crudos | `speed_raw` del guerrero |
| Ciclo de paso de la simulación | 12 ticks = 0.600 s por zancada | `STEP_TICKS` en `unit_animation.gd` |
| Enfriamiento de ataque | 30 ticks = 1.500 s | `attack_cooldown_ticks` del guerrero |
| Rumbos | 16, cada 22.5° | pipeline de sprites |
| Resolución por fotograma | 256 px de alto | `render_spec.json`, infantería |
| Cámara de horneado | ortográfica, 30° de elevación | `bake_sprites.gd` |
| Estilo de era 3 | primario 0.58/0.44/0.30, secundario 0.62/0.45/0.22, acento 0.85/0.66/0.26, metal 0.55, rugosidad 0.45 | `ArtPalette.ERA_STYLES[3]` |
| Acento de los griegos | 0.30/0.52/0.80 | `ArtPalette.CIV_ACCENTS` |

Con 256 px para 0.910 unidades, el horneado sale a **281 px por unidad de mundo**. Ese es el número que manda: cualquier detalle menor de 2 px en el sprite final no existe y no se modela.

## Proporciones

El modelo actual es de muñeco: la cabeza mide una tercera parte de la altura. Aquí se va a proporción humana real, **7.25 cabezas**, que es lo que separa un bloque de un soldado. La altura total se mantiene clavada en 0.910; lo que cambia es el reparto.

| Punto anatómico | Fracción de la altura | Valor en unidades | Tolerancia |
|---|---|---|---|
| Coronilla | 1.000 | 0.910 | ±0.005 |
| Mentón | 0.862 | 0.784 | ±0.008 |
| Línea de hombros | 0.827 | 0.753 | ±0.008 |
| Pecho | 0.724 | 0.659 | ±0.010 |
| Cintura | 0.586 | 0.533 | ±0.010 |
| Cadera y entrepierna | 0.448 | 0.408 | ±0.010 |
| Rodilla | 0.286 | 0.260 | ±0.008 |
| Tobillo | 0.045 | 0.041 | ±0.005 |

Anchos: hombros 0.245 de la altura (0.223 unidades, contando hombreras), cintura 0.150 (0.137), cadera 0.160 (0.146). Cabeza de 0.1255 de alto, es decir 0.114 unidades, con un radio de 0.057.

El escudo es la excepción deliberada a la proporción: un aspis de bronce de 0.42 unidades de diámetro (46 % de la altura) tapa el torso de frente y es lo que hace legible la unidad a 40 px. En los rumbos laterales se ve de canto y manda la espada; en los traseros manda el casco y la espalda del escudo. Esa alternancia es lo que evita que los 16 rumbos parezcan el mismo dibujo girado.

## Silueta y lectura

La prueba real no es cómo se ve el render grande, sino cómo se lee el sprite de 256 px reducido a 40 px de alto en pantalla. Tres elementos tienen que sobrevivir a esa reducción:

1. **Casco de bronce con carrilleras**, sin cresta. La cresta es de era 7 y aquí confundiría la lectura de era.
2. **Escudo redondo con campo de color de jugador**, que aporta la única mancha saturada del conjunto y por eso identifica al bando de un vistazo.
3. **Espada corta de bronce** apuntando hacia abajo en reposo, para que la diagonal del brazo rompa la simetría del cuerpo.

El resto del equipo es deliberadamente sobrio: coraza de escamas de bronce sobre túnica de lino, grebas de cuero, sandalias. La nota de arte de la era pide piedra tallada, adobe y bronce pulido con luz de mediodía y primeros motivos geométricos; el motivo geométrico va en el escudo, no en la ropa, para no ensuciar la silueta.

Antes de dar el modelo por bueno hay que pasarlo por la auditoría de silueta del propio proyecto (`scripts/tools/audit_silhouette.gd`), que ya mide legibilidad por rol. Si el informe sale peor que el del modelo procedural actual en cualquier rumbo, el modelo se corrige, no se acepta.

## Materiales y texturas

Cuatro materiales, todos con mapas de color, rugosidad y metal separados, y normales. Nada de materiales emisivos.

| Material | Color base | Metal | Rugosidad | Detalle |
|---|---|---|---|---|
| Bronce | 0.62/0.45/0.22 con pátina verdosa en recovecos | 0.55 | 0.45 | Bruñido en bordes, sin rayones largos |
| Lino | 0.58/0.44/0.30 | 0.00 | 0.90 | Trama visible solo de cerca, sin patrón a distancia |
| Cuero | 0.36/0.26/0.18 | 0.00 | 0.75 | Costuras marcadas en el bake, no en el color |
| Piel | 0.60/0.44/0.33 | 0.00 | 0.60 | Sin poro dibujado: a 281 px por unidad no se ve |

Un solo juego de texturas de **2048 × 2048** para toda la unidad, con densidad de unos 48 texels por centímetro sobre la superficie del cuerpo. Es de sobra para 256 px de sprite y deja margen si algún día se hornea a 512.

La iluminación va horneada, no pintada: la luz del horneador es fija y el shader de sprites no recibe luces de escena. Por eso el color base no lleva sombras pintadas, solo color plano con variación sutil; el volumen lo ponen las normales y el horneado. Cualquier sombra pintada a mano se sumaría a la del horneado y ensuciaría el resultado.

## Malla

- **Entre 8 000 y 12 000 triángulos.** El sprite no necesita LOD, así que todo el presupuesto va al primer plano. Menos de 8 000 no sostiene el detalle del escudo y las carrilleras a 256 px; más de 12 000 no se nota y solo encarece el horneado.
- **Mallado por piezas separadas**, no una sola piel: casco, cabeza, torso, falda de escamas, brazos, piernas, sandalias, espada y escudo. Las piezas permiten animar sin deformar el bronce, que es lo que hace un motor de esqueleto con una malla continua.
- **Sin modificadores sin aplicar** al hornear, salvo el de espejo si se trabaja con él. El horneador lee la malla tal cual.
- **Origen en los pies**, entre los dos talones, con el modelo mirando a +Z. Es la convención que espera `bake_sprites.gd`; si el modelo mira a otro lado, los 16 rumbos salen corridos.
- **Sin suelo, sin fondo, sin sombra proyectada.** La sombra de contacto la pone el juego.

## Rig y animaciones

Esqueleto humano estándar de 22 huesos, con nombres en español para que combine con el resto del proyecto: `raiz`, `cadera`, `columna`, `pecho`, `cuello`, `cabeza`, `hombro_izq/der`, `brazo_izq/der`, `antebrazo_izq/der`, `mano_izq/der`, `muslo_izq/der`, `pantorrilla_izq/der`, `pie_izq/der`. El escudo se emparenta a `antebrazo_izq` y la espada a `mano_der`.

Cuatro animaciones, con estos tiempos exactos, porque están atados a la simulación y no al gusto del animador:

| Animación | Fotogramas | Fps | Duración | Bucle | Por qué ese tiempo |
|---|---|---|---|---|---|
| `idle` | 6 | 8.0 | 0.750 s | Sí | Respiración y peso de un soldado en guardia |
| `walk` | 8 | 13.33 | 0.600 s | Sí | Igual al ciclo de paso de la simulación, 12 ticks |
| `attack` | 12 | 8.0 | 1.500 s | No | Igual al enfriamiento de ataque, 30 ticks |
| `death` | 12 | 10.0 | 1.200 s | No | Caída completa sin rebote |

Total: 38 fotogramas por rumbo, **608 fotogramas** en 16 rumbos.

La zancada tiene un problema que hay que resolver con números, no a ojo: a 2.4 unidades/s durante 0.600 s, la unidad avanza **1.44 unidades por ciclo**, o sea 0.72 por paso. Con un cuerpo de 0.910, eso es un paso de 0.79 veces la altura: no es un paseo, es un trote. Si se anima un caminar lento, los pies patinan y se nota mucho a zoom medio. La animación tiene que ser un trote corto y contundente, con contacto claro y sin deslizamiento.

En el ataque, el golpe cae en el fotograma 5 (0.500 s), con anticipación en los fotogramas 1 a 4 y recuperación hasta el 12. Así el daño de la simulación y el impacto visual coinciden.

En la muerte, la caída es hacia atrás respecto a la orientación de la unidad, con el escudo soltándose en los últimos fotogramas si el presupuesto lo permite. Caer siempre hacia el mismo lado del mundo se ve falso cuando el cadáver queda girado.

## Horneado y entrega

1. Hornear cada animación a 512 px de alto por fotograma, con el comando ya existente:

```bash
godot --path game --rendering-driver opengl3 --script res://scripts/tools/bake_sprites.gd -- \
    --salida /tmp/guerrero/walk --era 3 --rol infanteria --civilizacion griegos \
    --rumbos 16 --fotogramas 8 --resolucion 512 --nombre walk
```

2. Reducir a 256 px con filtro Lanczos. Hornear al doble y reducir da bordes limpios que el horneado directo a 256 no consigue, y evita el parpadeo del sprite al moverse.
3. Empaquetar con la máscara de color de jugador activada:

```bash
python3 plantillas/quantize_and_atlas.py /tmp/guerrero game/assets/sprites/unidad_infanteria_era3_griegos \
    --player-color "#0000FF" --tolerancia 24
```

4. Verificar en el juego con `visual/sprites_horneados=true` y comparar contra el modelo actual.

Entrega en `game/assets/sprites/unidad_infanteria_era3_griegos/`: `atlas.png`, `atlas.json`, `player_mask.png` y, si se usa paleta indexada, `atlas_palette.png`. Las fuentes editables van a `art/fuente/guerrero_era3_griegos.blend` con sus texturas, en Git LFS como el resto de binarios. El modelo se acredita en `docs/creditos_assets.md` como producción propia.

## Máscara de color de jugador

Es obligatoria en esta unidad, a diferencia del soldado de ejemplo. Cubre exactamente tres zonas: la túnica visible bajo la coraza, el campo central del escudo y la borla del cinturón. Nunca la piel, el bronce ni el cuero: teñir metal de rojo jugador es el error que delata a un aficionado.

La máscara va en azul puro `#0000FF` con bordes duros, sin antialias, y se dilata un píxel por debajo del color para que no aparezcan halos al teñir. El empaquetador ya hace esa dilatación si se le pasa `--tolerancia`.

## Criterios de aceptación

La unidad está terminada cuando se cumple todo esto, medido y no estimado:

1. La caja envolvente del modelo mide 0.910 ± 0.005 de alto en el blend, con el origen en los pies.
2. La proporción de cabeza está entre 7.1 y 7.4 cabezas.
3. El atlas tiene 608 fotogramas, 16 rumbos y cuatro animaciones, sin celdas vacías ni duplicadas.
4. En todos los fotogramas, el píxel opaco más bajo queda a 2 px o menos del borde inferior de su celda: los pies no flotan ni se hunden entre fotogramas.
5. El centro de masa horizontal del cuerpo no se desplaza más de 3 px entre fotogramas consecutivos de `walk`: sin temblor.
6. `player_mask.png` existe, tiene las mismas dimensiones que el atlas y cubre entre el 8 % y el 20 % de los píxeles opacos.
7. El sprite se ve a 40 px de alto con escudo, casco y espada distinguibles, y la auditoría de silueta no empeora respecto al modelo procedural.
8. En el juego, con el modo sprite activo, la unidad se mueve, ataca y muere sin errores en consola, y la suite de pruebas sigue en 0 fallos.
9. La CI queda en verde con el atlas versionado en Git LFS.

## Requisito previo en el motor

Hay dos huecos que hay que cerrar antes de que este arte luzca como debe, y son de código, no de modelado:

- **Fps por animación.** El formato de atlas no guarda la velocidad; `DirectionalSprite` usa 12 fps por defecto. `walk` necesita 13.33 para clavar los 0.600 s. Hay que añadir `fps` a cada animación en `atlas.json` y que el nodo lo respete, o el trote patinará un 11 %.
- **Luz del ciclo de día.** El shader de sprites es unshaded: el sprite no se entera de la hora del juego y a medianoche se verá tan iluminado como a mediodía, mientras el terreno se oscurece. Hay que multiplicar el color del sprite por el tinte ambiental de la escena. Es un uniforme y unas líneas, pero sin eso la unidad nueva desentona con el mundo.

## Estimación y siguiente paso

Con modelado y texturizado cuidados, esta unidad son **100 a 140 horas** de trabajo: 35 a 50 de modelado, 20 a 30 de texturas, 35 a 45 de rig y animación, y 10 a 15 de horneado, empaquetado y corrección. Es el precio de superar el nivel del juego en lugar de imitarlo.

El orden recomendado es: cerrar los dos huecos del motor, modelar y texturizar sin animar, hornear un fotograma de prueba y mirarlo a 256 y a 40 px antes de invertir en las cuatro animaciones. Ese fotograma de prueba es el que decide si el camino va bien, y cuesta un día, no un mes.
