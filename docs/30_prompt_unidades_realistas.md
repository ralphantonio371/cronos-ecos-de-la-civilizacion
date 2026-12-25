# Prompt de fase única — Unidades y edificios realistas (Fase 15, paso S6)

Trabaja de forma autónoma y sin pedir permiso, en una sola fase. No cambies de fase ni adelantes trabajo de las
siguientes: la fase termina cuando se cumplen los criterios de aceptación de este documento y todo está subido.

## Dónde estás

Repositorio `cronos-ecos-de-la-civilizacion`, rama `main`. La fase 14 (cierre gráfico) lleva hechos y subidos los
pasos S1 a S5: norma visual, validador de assets, materiales PBR generados por código, terreno con splatmapping de
cuatro capas y agua con oleaje más vegetación con viento. Lo que queda de la fase 14 son los pasos S6 a S10, y este
documento cubre solo el primero: S6.

Antes de tocar nada, lee `docs/progreso/fase_14.md` —en especial las secciones S3, S4 y S5— y
`docs/29_prompt_fase_grafica.md` en su apartado S6. Ahí está el criterio de aceptación de esta fase.

## Objetivo

Sustituir el aspecto de bloques de unidades y edificios por geometría procedural bien construida: proporciones
humanas creíbles, equipo reconocible y silueta distinta por rol (aldeano, infantería, arquero, caballería, asedio).
Materiales PBR por material real y variación de desgaste y suciedad por instancia para evitar el efecto clon.

Además:

- Animaciones coherentes de caminar, recolectar, atacar, morir y construir, sin deslizamiento de pies visible a zoom
  medio. LOD e impostores con transición imperceptible. Colocación correcta sobre el terreno, sin unidades flotando
  ni hundidas, con sombra de contacto.

## Restricciones que no se negocian

- `res://scripts/sim` no menciona ninguna vista ni lee relojes: la presentación observa la simulación, nunca al revés.
  `check_architecture.gd` tiene que seguir en verde.
- Nada de reloj del sistema ni de generador aleatorio global en la presentación: el desgaste, la variación por
  instancia y las animaciones salen de hashes de datos estables y del tick de la partida, para que dos clientes con
  el mismo tick vean lo mismo.
- No reescribas pruebas para que pasen. Si una prueba existente falla, el fallo es del código.
- No toques balance, empaquetado ni release: eso es de la fase 13.
- Todo el arte es generado por código o CC0 acreditado en `docs/creditos_assets.md`. Nada sin licencia ni sin
  referencia desde datos.
- Commits en español con Conventional Commits y el trailer `Co-authored-by: Perplexity <noreply@perplexity.ai>`.
  Sube a `main` y comprueba que la CI queda en verde antes de dar la fase por terminada.

## Cómo se verifica

Desde `game/`, con `GODOT_BIN` apuntando al binario de Godot 4.8:

```bash
$GODOT_BIN --headless --path . --import
$GODOT_BIN --headless --path . --script res://tests/run_tests.gd
$GODOT_BIN --headless --path . --script res://scripts/tools/check_architecture.gd
$GODOT_BIN --headless --path . --script res://scripts/tools/audit_silhouette.gd
xvfb-run -a $GODOT_BIN --path . --rendering-driver opengl3 \
  --script res://scripts/tools/capture_graphics.gd -- --caso=<caso> --salida=../docs/capturas/fase_15 --nombre=<nombre>
```

La máquina no tiene GPU: se renderiza con `xvfb-run` y Mesa llvmpipe. Un `class_name` o un shader nuevos piden
`--import` antes de usarse. Ojo con filtrar la salida de Godot con `grep`: un error de parseo se come el mensaje y el
proceso se queda dormido.

## Criterios de aceptación

1. Capturas de cada era con unidades y edificios en `docs/capturas/fase_15/`, miradas una a una antes de subirlas.
   Cada captura lleva su medida de brillo y desviación, como en los pasos anteriores.
2. `audit_silhouette.gd` en verde y actualizado si hacía falta: ninguna pareja de roles se confunde.
3. Comprobación de que ningún modelo queda sin referencia desde datos ni sin licencia.
4. Pruebas nuevas para lo que se pueda medir sin mirar: proporciones dentro de rangos humanos, silueta distinta por
   rol, desgaste determinista por instancia, animaciones función del tick y no del reloj, colocación sobre el terreno
   sin flotar ni hundirse.
5. Suite completa en verde, arquitectura en verde y CI en verde.
6. `docs/progreso/fase_14.md` con la sección del paso, las medidas tomadas y una lista honesta de lo que queda corto.
   Si algo no se puede hacer en esta máquina —por ejemplo medir el coste real en GPU— se dice y se explica por qué.

## Lo que no vale

Dar por bueno un cambio porque la captura "se ve mejor". Cada paso se mide: brillo, desviación, energía de alta
frecuencia o el número que corresponda. Y si el resultado no llega, se dice en la documentación en vez de adornarlo.
