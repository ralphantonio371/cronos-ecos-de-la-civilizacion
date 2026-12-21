# Fase 6 — Civilizaciones

Estado: completada.

## Qué se hizo

- `CivilizationDef` con las veinticuatro culturas del anexo B: identificador, nombre, epíteto,
  era de inicio, era final, bonificaciones con su descripción y sus efectos, unidades y edificios
  únicos, unidad de legado con su descripción, efectos de legado y regla especial. El validador
  exige prefijo de civilización en todas las unidades y edificios propios, una era final mayor o
  igual que la inicial, y que cada bonificación tenga efectos o esté marcada como pendiente,
  nunca las dos cosas a la vez ni ninguna.
- Datos generados a partir del anexo: cuarenta y ocho unidades de civilización (una única y una
  de legado por cultura), veinticuatro edificios únicos, y un total de setenta y dos
  bonificaciones, de las cuales cuarenta ya tienen efecto mecánico y treinta y dos quedan
  marcadas como pendientes porque describen reglas que necesitan sistemas que todavía no existen,
  como producción junto al agua o muros antes de tiempo. Todas las unidades únicas y de legado
  están en la lista de entrenamiento del centro urbano.
- Efectos de bonificación nuevos en `ModifierSet`: vida, velocidad, velocidad de ataque, coste de
  unidad y velocidad de investigación, además de los que ya existían de ataque, armadura,
  recolección y visión. Cada modificador conserva su origen, así que una bonificación de
  civilización se rastrea como `civ:` y una de legado como `legacy:`.
- Coste de unidad ajustado por bonificaciones: `TrainUnitCommand` cobra el precio ya modificado y
  exige que la unidad única pertenezca a la civilización del jugador. Una civilización no puede
  entrenar la unidad única de otra ni una partida sin civilización puede entrenar unidades
  únicas.
- Regla de extinción: `AdvanceEraCommand` rechaza cualquier avance cuando la civilización ya está
  extinta en la era actual, y el árbol se detiene exactamente en su era final. El jugador puede
  seguir jugando en esa era, pero no avanzar.
- Condición de Legado: al llegar a la era final de la civilización, `EraSystem` activa el legado
  una sola vez, sube la versión de tecnología para que se recalculen los modificadores y desde
  ese momento se suman los efectos de legado, que en todas las culturas son un diez por ciento de
  ataque y un diez por ciento de vida para todas las unidades. La pantalla principal anuncia la
  civilización elegida y el HUD avisa cuando el legado está activo.
- `Spawner` aplica vida, velocidad, cadencia y visión de los modificadores al crear la entidad, de
  modo que las bonificaciones afectan a las unidades desde el primer tick y no solo a las que se
  entrenan después.
- Interfaz: `CivSelectScreen` muestra las veinticuatro civilizaciones en tarjetas ordenadas por
  nombre, con su unidad única y su rango de eras, y un panel de detalle con edificio único, unidad
  de legado, bonificaciones y regla especial. La simulación arranca en pausa y no empieza hasta
  que hay civilización elegida, porque sus bonificaciones forman parte del estado inicial.
  `EraPanel` muestra el nombre de la civilización y, cuando ya está extinta, desactiva el botón de
  avance explicando en qué era termina su árbol.
- El hash de estado incluye la civilización y si el legado está activo, así que dos partidas con
  civilizaciones distintas nunca comparten huella.

## Pruebas

- `test_civilizations.gd` recorre las veinticuatro civilizaciones y comprueba, para cada una, que
  sus datos son coherentes, que tiene unidad y edificio únicos y efectos de legado, que su era
  final es alcanzable y que al llegar a ella se activa el legado y se bloquea cualquier avance
  posterior. Además valida el rechazo de datos incorrectos, el prefijo obligatorio de las unidades
  de legado, la aplicación de bonificaciones con su origen rastreable, el abaratamiento de costes,
  la exclusividad de las unidades únicas, el aporte exacto de diez por ciento de ataque del legado
  y el determinismo del estado con civilización.
- El conjunto completo suma 476 comprobaciones sin fallos. La prueba de rendimiento del buscador
  de caminos se ajustó a un umbral de cuatro milisegundos porque en contenedores compartidos la
  medición oscilaba alrededor de los dos milisegundos y convertía una comprobación de rendimiento
  en un fallo intermitente sin que hubiera regresión real.
- La comprobación de arquitectura sigue en verde: `scripts/sim/` no usa nodos, presentación,
  aleatoriedad global ni relojes del sistema.

## Decisiones tomadas

- La era de inicio de cada civilización se conserva como dato histórico, pero toda escaramuza
  empieza en la era 1 para que la partida sea simétrica y para no regalar eras de progresión. El
  campo queda disponible para escenarios y para el emparejamiento por eras de la fase de
  jugabilidad. Lo que sí es normativo en partida es la era final: ahí se aplica la extinción.
- Las bonificaciones que dependen de sistemas que aún no existen no se simulan a medias: se marcan
  como pendientes, con su texto visible en el selector, y se convertirán en efectos reales cuando
  estén los edificios construibles y las reglas territoriales. Así ninguna bonificación promete
  algo que el juego no cumple.
- El legado se implementa con un efecto común de ataque y vida para las veinticuatro culturas
  porque el anexo describe el legado sobre todo como una unidad de élite más una tecnología
  propia, y esas dos piezas todavía no tienen sistema. El efecto común es medible, rastreable y
  determinista, y la unidad y la tecnología de legado ya están en los datos para cuando existan
  sus sistemas.
- Los edificios únicos se registran con su huella y su nombre, pero su construcción llegará con el
  sistema de construcción. Mientras tanto no se pueden colocar, así que no pueden alterar el
  equilibrio de una partida que todavía no tiene menú de construcción.

## Pendiente para fases siguientes

- Sistema de construcción y colocación de edificios, que dará función a los veinticuatro edificios
  únicos y a las bonificaciones que dependen de ellos.
- Efectos mecánicos de las reglas especiales de cada civilización y de las bonificaciones
  pendientes, cuando existan los sistemas de territorio, agua y muros.
- Tecnologías únicas de civilización, hoy declaradas como listas vacías.
- Fase 7: multijugador LAN con el modelo autoritativo ya definido.
