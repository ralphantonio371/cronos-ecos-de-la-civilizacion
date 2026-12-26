# Prompt maestro — Arte completo de unidades y edificios con sprites horneados

## 0. Cómo se usa este documento

Este documento se ejecuta en sesiones encadenadas, no de una sentada. Cada sesión produce **una sola pieza terminada**. Al terminar una pieza se cierra su rama, se sube, se comprueba la CI y solo entonces se empieza la siguiente. Si una pieza no cumple todos sus criterios, sigue en curso y la siguiente no arranca.

La lista completa de piezas, en orden, está en `docs/arte/registro_sprites.md`. Ese registro es la fuente de verdad del avance: se lee al empezar y se actualiza al terminar, en el mismo commit que la pieza.

## 1. Dónde estás

El pipeline de sprites horneados ya existe y está probado: `SpriteAtlas`, `DirectionalSprite`, `SpriteLibrary`, el shader de color de jugador, el horneador `bake_sprites.gd` y el empaquetador `quantize_and_atlas.py`, este último dentro del repositorio junto al horneador. Hay un atlas de ejemplo, `unidad_infanteria_era3`, horneado desde el modelo procedural, que valida el formato pero no es arte final. El modo sprite llega apagado con `visual/sprites_horneados=false`.

También están escritas la guía del pipeline (`docs/35_pipeline_sprites_horneados.md`) y la especificación de modelado de la primera unidad (`docs/36_especificacion_modelado_unidad_01.md`). Ese es el nivel de exigencia que se aplica a todas las piezas de este plan, no solo a la primera.

Hay huecos de motor conocidos que hay que cerrar antes de producir arte en serie: la clave del atlas no distingue dos unidades del mismo rol, el horneador no sabe hornear edificios ni poses reales, el shader no recibe el tinte del ciclo de día y no existe una auditoría automática del atlas. La fase 0 los cierra.

## 2. Objetivo

Cubrir con arte horneado **todas las unidades y todos los edificios que existen hoy en los datos del juego**, en las quince eras, con calidad verificable y sin piezas a medias.

El alcance son **105 piezas**:

| Tipo | Cuántos | Detalle |
|---|---|---|
| Unidades | 75 | 5 unidades × 15 eras |
| Edificios | 30 | 2 edificios × 15 eras |
| Total | 105 | |

Las cinco unidades son las que define `game_data.gd`: aldeano, explorador, guerrero, arquero y lancero. Los dos edificios son centro urbano y casa. Las veinticuatro civilizaciones no generan atlantes propios: su identidad entra por el acento de civilización y por la máscara de color de jugador, que ya soporta el sistema. Crear arte por civilización multiplicaría el trabajo por veinticuatro sin cambiar la lectura del juego.

Cada pieza se entrega completa: modelo, texturas, animaciones, atlas, máscara, integración, pruebas, evidencia visual y documentación. No hay entregas parciales ni marcadores de posición.

## 3. Lo que no entra

- Unidades o edificios que no existan en los datos. Si el diseño menciona un espadachín y el código no lo tiene, no se modela.
- Variantes por civilización. Solo era y unidad, con el acento aplicado por material.
- Cambios de simulación, balance, economía o red. Este trabajo es de presentación y herramientas.
- Nuevos estados de juego inventados para lucir el arte. Si el juego no muestra daño en un edificio, el sprite no inventa un estado de daño.
- Arte de terceros sin licencia. Nada de recursos de Age of Empires ni capturas del juego.

## 4. Regla de oro

Una pieza por sesión. Terminada significa: cumple todos sus criterios de aceptación, tiene evidencia, está en `main` y la CI está en verde. Hasta que eso ocurra, la siguiente pieza no se toca. Si aparece un fallo en una pieza ya cerrada, se vuelve a ella antes de continuar.

No se admite entregar «casi»: un atlas con quince rumbos, una animación con fotogramas repetidos para rellenar, o una silueta que solo se lee de cerca cuentan como fallo, no como avance.

## 5. Orden de trabajo

**Fase 0 — cimientos.** Seis pasos de código, en este orden, cada uno con su rama, sus pruebas y su subida. Sin esta fase no se hornea nada.

1. P0: registro de las 105 piezas y su convención de nombres.
2. P1: clave de atlas por unidad, con respaldo por rol.
3. P2: auditoría automática de atlas integrada en la suite.
4. P3: horneado de animaciones reales, no balanceo.
5. P4: horneado e integración de edificios.
6. P5: tinte del ciclo de día sobre los sprites.
7. P6: flujo de horneado a doble resolución y reducción.

**Fase 1 — era 3 completa, como referencia.** Siete piezas: guerrero, aldeano, arquero, lancero, explorador, centro urbano y casa. El guerrero va primero porque ya tiene especificación detallada; las demás heredan sus decisiones. Esta fase fija el nivel: si una pieza de aquí sale floja, se rehace antes de seguir.

**Fase 2 — el resto de las eras.** Catorce bloques de siete piezas, en orden 1, 2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14 y 15. Dentro de cada era, el mismo orden que en la fase 1.

Cada bloque de era termina con una revisión de coherencia: las siete piezas de la era se miran juntas y se comparan con la era anterior y la siguiente. Si dos eras se leen iguales, la culpa es del arte nuevo y se corrige antes de pasar de era.

## 6. Fase 0: qué tiene que quedar cerrado

### P0 — Registro y convención

`docs/arte/registro_sprites.md` contiene las 105 piezas en orden, con estado, rama, evidencia y fecha. La convención de nombres es:

- Unidades: `unidad_<id>_era<era>`, por ejemplo `unidad_guerrero_era3`.
- Edificios: `edificio_<id>_era<era>`, por ejemplo `edificio_centro_urbano_era3`.

Terminado cuando el registro lista las 105 filas sin huecos y la convención está escrita en `docs/35`.

### P1 — Clave por unidad

Hoy `SpriteLibrary` busca por rol, así que guerrero y lancero compartirían atlas y se verían iguales. La búsqueda pasa a intentar primero la unidad y después el rol, para no romper el atlas de ejemplo:

```
unidad_<id>_era<era>_<civ>
unidad_<id>_era<era>
unidad_<rol>_era<era>_<civ>
unidad_<rol>_era<era>
unidad_<rol>
```

`UnitView` pasa el identificador de la unidad además del rol. Terminado cuando hay pruebas de que dos unidades del mismo rol cargan atlas distintos, de que el respaldo por rol sigue funcionando y de que el atlas de ejemplo se sigue encontrando.

### P2 — Auditoría de atlas

Un script de herramientas recorre un atlas y comprueba, sin mirar imágenes a ojo: que todas las celdas declaradas existen, que ningún recorte se sale de la textura, que el ancla de pies no se mueve más de dos píxeles entre fotogramas, que el centro horizontal no tiembla más de tres píxeles en el ciclo de paso, que la máscara de jugador tiene las mismas dimensiones y cubre entre el 8 % y el 20 % de los píxeles opacos, y que el ritmo declarado coincide con la duración esperada de cada animación.

Terminado cuando la auditoría corre sobre el atlas de ejemplo, informa números reales y la suite falla si se le entrega un atlas roto a propósito.

### P3 — Animaciones reales

El horneador actual mueve el modelo arriba y abajo; eso no es caminar. Pasa a aceptar una animación y un fotograma, y a posar el modelo de verdad: piernas y brazos en contrafase al caminar, anticipación y golpe al atacar, caída al morir. Los tiempos salen de la simulación: paso de 0.600 s, ataque de 1.500 s, muerte de 1.200 s, reposo de 0.750 s.

El horneado escribe el `fps` de cada animación en el atlas, que el empaquetador ya sabe leer.

Terminado cuando el atlas de una animación de paso, visto fotograma a fotograma, muestra zancada y braceo, y la auditoría confirma que el ancla de pies no se mueve.

### P4 — Edificios

El horneador aprende a hornear edificios: geometría de `ModelLibrary.building_mesh`, huella real en celdas, cámara ortográfica a 30 grados, sin sombra proyectada, con el origen en el centro de la base. Un solo rumbo, porque los edificios del juego no giran.

El runtime aprende a mostrarlos: `SpriteLibrary` busca `edificio_<id>_era<era>`, `UnitView` monta el sprite en la rama de edificio con la escala de su huella, conserva el ancla en el suelo, el anillo de selección y el banderín, y sigue mostrando el daño como lo haga hoy el modelo. Si hoy no hay estados de daño, el sprite no los inventa.

Terminado cuando un centro urbano de era 3 se ve con sprite, ocupa su huella 4×4, no flota y su banderín sigue en la cumbre.

### P5 — Luz del ciclo de día

El shader de sprites es unshaded, así que a medianoche la unidad se ve tan iluminada como a mediodía. Se añade un tinte que multiplica el color del sprite por la luz ambiental de la escena, con el mismo valor que recibe el terreno. Terminado cuando una captura a dos horas distintas del ciclo muestra el sprite oscureciendo en la misma proporción que el mundo.

### P6 — Horneado a doble resolución

Se hornea a 512 px y se reduce a 256 con Lanczos antes de empaquetar, para bordes limpios. El flujo queda automatizado en un solo comando documentado, sin pasos manuales que se puedan olvidar. Terminado cuando el comando produce el atlas completo desde cero y la auditoría lo aprueba.

## 7. Ficha de una pieza

Este es el bucle obligatorio de cada una de las 105 piezas. Los comandos son los del proyecto; se ejecutan desde la raíz del repositorio.

1. **Leer.** Abrir el registro, tomar la primera fila pendiente, leer la especificación de modelado y la nota de arte de su era en `docs/02_las_15_eras.md`. Confirmar que `main` está en verde.
2. **Rama.** Crear `arte/<tipo>-<id>-era<era>`, por ejemplo `arte/unidad-guerrero-era3`.
3. **Modelar.** Proporciones humanas o de edificio según la especificación, geometría por piezas, presupuesto de triángulos, origen correcto según el tipo.
4. **Texturizar.** Materiales con los valores de la era, densidad suficiente para 256 px, sin sombras pintadas: la luz va horneada.
5. **Animar.** Las cuatro animaciones de una unidad con sus tiempos exactos o, en un edificio, ninguna. Nada de balanceos que simulan movimiento.
6. **Hornear.** A 512 px, 16 rumbos en unidades y 1 en edificios, con el nombre de animación correcto.
7. **Reducir y empaquetar.** 256 px, atlas con `--fps` por animación y máscara de jugador cuando la pieza la lleve.
8. **Integrar.** Colocar el atlas en `game/assets/sprites/<nombre>/` y comprobar en el juego con el modo sprite activo que la pieza se ve, se mueve y no deja errores en consola.
9. **Auditar.** Pasar la auditoría de atlas, la de silueta y la de zoom. Comparar con la pieza equivalente de la era anterior: si se confunden, el arte no está listo.
10. **Capturar.** Tres capturas: zoom máximo, zoom de juego y 40 px de alto. Guardarlas en `docs/capturas/arte/` con el nombre de la pieza.
11. **Documentar.** Actualizar el registro con estado, rama, evidencia y fecha; añadir la entrada de progreso que corresponda.
12. **Subir.** Commit en español con el trailer `Co-authored-by: Perplexity <noreply@perplexity.ai>`, push, PR, CI en verde, fusión. Solo después se pasa a la siguiente fila.

Si en cualquier paso algo no cumple, se corrige y se repiten los pasos afectados. No se avanza con un paso en rojo.

## 8. Criterios de aceptación

### Unidades

1. Altura total igual a `ModelLibrary.unit_height(era)` multiplicada por `ROLE_HEIGHT` del rol, con tolerancia de 0.005.
2. Proporción de cabeza entre 7.1 y 7.4 cabezas en todas las unidades de a pie; la caballería mantiene proporción de jinete y caballo, no de humano estirado.
3. 16 rumbos completos, sin celdas vacías ni repetidas.
4. Cuatro animaciones con los tiempos de la simulación y `fps` declarado en el atlas.
5. Ancla de pies estable: el píxel opaco más bajo a 2 px o menos del borde inferior en todos los fotogramas.
6. Máscara de color de jugador presente cuando la unidad lleve tela o escudo, sin teñir piel ni metal.
7. La silueta se distingue a 40 px de alto y no empeora el informe de `audit_silhouette.gd` respecto al modelo procedural.
8. En el juego se mueve, ataca y muere sin errores en consola.

### Edificios

1. Huella visual coherente con la huella lógica en celdas: 4×4 el centro urbano, 2×2 la casa.
2. Origen en el centro de la base, sin flotar ni hundirse.
3. Un solo rumbo, con la orientación que usa el juego.
4. La cubierta y los añadidos caracterizan la era: dos eras no pueden leerse como el mismo edificio con otro color.
5. Anillo de selección y banderín siguen funcionando en su sitio.
6. El daño se ve como lo vea hoy el juego, sin estados inventados.
7. Sin errores en consola al construir, seleccionar y destruir.

### Todas las piezas

1. La suite completa termina con 0 fallos.
2. La auditoría de atlas aprueba la pieza.
3. Las tres capturas existen y están versionadas.
4. El registro está actualizado en el mismo commit.
5. La CI de `main` queda en verde después de fusionar.

## 9. Qué significa «perfecto» aquí

Perfecto no es una impresión: es que la pieza pase todos los criterios medibles y además gane la comparación. Cada pieza se compara contra dos referencias: el modelo procedural que sustituye, del que tiene que ser claramente mejor en proporción, materiales y silueta; y la pieza equivalente de la era vecina, de la que tiene que distinguirse sin leer la etiqueta.

Tres revisiones adversariales antes de cerrar:

- **A 40 px.** Si a tamaño de juego no se distingue el rol, el casco o el arma, el detalle no existe.
- **En gris.** Sin color, la silueta tiene que seguir contando qué es. Si depende del color para leerse, el modelo está mal.
- **De espaldas.** Los rumbos traseros son donde se abandona el detalle. Si el rumbo 8 es un borrón, la pieza no está terminada.

Ninguna de estas revisiones se aprueba con una frase: se aprueba con la captura correspondiente.

## 10. Evidencia obligatoria

Cada pieza deja, en `docs/capturas/arte/`:

- `<pieza>_zoom.png`, a zoom máximo.
- `<pieza>_juego.png`, al zoom con el que se juega.
- `<pieza>_40px.png`, reducida a 40 px de alto.
- `<pieza>_comparacion.png`, junto al modelo procedural de la misma era y rol.

Y en el registro, el resultado de la auditoría con sus números, no un «OK».

## 11. Git, CI y documentación

- Una rama por pieza, con el nombre del paso 2.
- Commits en español, Conventional Commits cuando encaje, y el trailer obligatorio.
- Un PR por pieza, con la evidencia enlazada y el resultado de las pruebas.
- Fusión solo con la CI en verde. Si la CI falla, se arregla en la misma rama.
- El registro y la documentación se actualizan en el mismo PR que la pieza, no después.

## 12. Prohibiciones

- Empezar una pieza con otra a medias.
- Rellenar animaciones repitiendo fotogramas o moviendo el modelo arriba y abajo.
- Entregar un atlas con menos rumbos de los que pide el tipo.
- Teñir de color de jugador la piel, el metal o la piedra.
- Copiar arte, capturas o recursos de Age of Empires o de cualquier otro juego.
- Tocar simulación, balance o red para que el arte luzca.
- Marcar una pieza como terminada sin capturas, sin auditoría o con la CI en rojo.
- Cambiar los criterios de aceptación para que una pieza pase. Si un criterio es imposible, se documenta y se consulta; no se rebaja.

## 13. Si algo se bloquea

Si una pieza no se puede completar porque falta una decisión de arte, un modelo de origen o una capacidad del motor, se documenta el bloqueo en el registro con lo que falta exactamente y no se falsifica el resultado. Se puede seguir con la fase 0 o con otra pieza que no dependa del bloqueo, pero nunca se marca como terminada.

## 14. Presupuesto y realidad

Una unidad completa con este nivel son entre 100 y 140 horas de trabajo especializado; un edificio, entre 60 y 90. El plan completo es un proyecto de años, no de semanas, y decirlo es parte de hacerlo bien. Lo que sí garantiza este documento es que cada sesión termina con una pieza cerrada y verificable, y que ninguna se da por buena sin evidencia.

Si el presupuesto no alcanza para las 105, el orden del registro garantiza que lo hecho sea lo más visible y lo más reutilizable: la era 3 completa primero, y después eras en orden.

## 15. Checklist de sesión

Al empezar:

1. `git switch main && git pull` y comprobar que la CI está en verde.
2. Leer la primera fila pendiente del registro.
3. Confirmar que la fase 0 está cerrada; si no, terminarla antes.
4. Leer la nota de arte de la era y la especificación.

Al cerrar:

1. Suite completa con 0 fallos.
2. Auditorías pasadas y capturas guardadas.
3. Registro actualizado.
4. PR fusionado con CI en verde.
5. Resumen de lo hecho, con enlaces a la pieza y a la evidencia.

## 16. Fin del plan

El plan termina cuando las 105 filas del registro están en «Hecho», con su evidencia, y además:

- `visual/sprites_horneados` pasa a `true` por defecto, porque ya no hay mezcla entre sprite y malla.
- La documentación del pipeline refleja el flujo definitivo, sin pasos manuales.
- Las auditorías de silueta y zoom cubren todas las eras y salen en verde.
- Existe una captura comparativa final del juego completo con el arte nuevo.

Ese día se cierra la fase con una entrada de progreso que enumere las 105 piezas y sus números, no con una impresión de que se ve mejor.
