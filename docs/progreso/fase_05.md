# Fase 5 — Eras y tecnologías

Estado: completada.

## Qué se hizo

- `EraDef` con las quince eras del anexo A: nombre, edificio de poder, coste de avance y
  tiempo de avance, todo como datos validados. La era 15 se marca como final y el validador
  exige que no tenga coste ni tiempo.
- `TechDef` con treinta tecnologías repartidas entre las quince eras, cada una con era mínima,
  coste, tiempo de investigación, prerrequisitos y efectos declarativos. El validador rechaza
  tecnologías con efectos vacíos, negativos, de tipo desconocido o con prerrequisitos
  inexistentes.
- `ModifierSet`: agregado inmutable de modificadores por jugador construido a partir de las
  tecnologías aprendidas. Cada punto conserva la lista de tecnologías que lo aportaron, así que
  cualquier desbalance se puede rastrear hasta su origen. Suma planos y porcentajes por
  categoría y por recurso, y resuelve el comodín `any` junto con el valor específico.
- `GameState.modifiers_for`: caché por jugador invalidada con una versión que sube al aprender
  tecnología. La caché es derivada, nunca se hashea, así que no puede provocar
  desincronizaciones.
- `AdvanceEraCommand`, `CancelEraCommand` y `ResearchTechCommand`, los tres con validación dentro
  de la simulación: edificio de poder terminado y propio, recursos suficientes, una sola
  investigación a la vez y prerrequisitos aprendidos.
- `EraSystem` y `ResearchSystem`: descuentan ticks en orden de id y aplican el resultado al
  llegar a cero. El avance de era paga al empezar y la cancelación devuelve la mitad con
  división entera hacia abajo, sin crear recursos de la nada.
- `ModifierSet` conectado a la simulación: `CombatSystem` aplica los bonus de ataque y armadura
  de las tecnologías, y `GatherSystem` acorta el ciclo de recolección en lugar de inventar
  recursos extra, para que los valores entregados sigan siendo enteros.
- Interfaz: `EraPanel` muestra la era actual, el botón de avance con su coste, la cuenta atrás,
  el botón de cancelación y las tecnologías de la era con su coste y sus requisitos. No decide
  nada: emite señales y el nivel principal las convierte en comandos. `EraBanner` anuncia el
  cambio de era con un texto que aparece y se desvanece.
- El hash de estado incluye ahora el avance de era en curso, lo pagado, las tecnologías
  aprendidas y la investigación activa.

## Pruebas

- `test_eras.gd`: validación de los datos de eras y tecnologías y rechazo de datos incorrectos;
  avance bloqueado sin edificio de poder y sin recursos; pago al iniciar, subida de era al
  terminar y limpieza del estado; cancelación con reembolso exacto de la mitad; partida completa
  de la era 1 a la 15; dependencias tecnológicas, una investigación a la vez, imposibilidad de
  repetir una tecnología; suma de modificadores sin acumulaciones dobles con trazabilidad de
  origen; daño de combate que sube exactamente un punto con el sílex; recolección que mejora con
  el fuego controlado; y determinismo del estado con investigación en curso.
- El conjunto completo suma 192 comprobaciones sin fallos, incluidas la prueba de determinismo
  de 10 000 ticks y la batalla de 400 unidades.
- La comprobación de arquitectura sigue en verde: `scripts/sim/` no usa nodos, presentación,
  aleatoriedad global ni relojes del sistema.

## Decisiones tomadas

- Los costes de avance siguen la tabla resumen del anexo A, que es la que se declara normativa
  para la progresión. La ficha individual de la era 1 da otra cifra para el mismo avance; se
  resuelve a favor de la tabla y se anota aquí para que el desajuste del documento no se
  propague al código.
- Mientras no existan los edificios únicos de cada era (Fase 6), el edificio de poder requerido
  es el centro urbano para las quince eras. El nombre temático de cada era se conserva en los
  datos y en la interfaz, así que al añadir los edificios solo hay que cambiar el campo
  `required_building`.
- El coste de una tecnología se paga al iniciar la investigación y no se devuelve, igual que en
  los juegos de referencia. Solo el avance de era admite cancelación, porque es una inversión
  mucho mayor y el anexo A lo especifica.
- Los porcentajes de recolección se aplican reduciendo el tiempo del ciclo y no aumentando la
  cantidad entregada: así la carga de un aldeano sigue siendo un entero pequeño y el hash no
  acumula redondeos.
- La transición de era es visual (aviso que aparece y se desvanece). El audio queda para la
  Fase 12, cuando existan recursos de sonido reales; no se simula sonido con tonos generados en
  tiempo de ejecución.

## Pendiente para fases siguientes

- Civilizaciones con unidades y edificios únicos, incluidos los edificios de poder por era.
- Colocación de edificios por el jugador y obras de construcción.
- Recalibración de costes y tiempos con el marco de balance del prompt de jugabilidad.
