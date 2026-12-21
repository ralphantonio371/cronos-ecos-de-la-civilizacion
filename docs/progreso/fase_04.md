# Fase 4 — Combate y visión

Estado: completada.

## Qué se hizo

- `CombatMath`: toda la aritmética de daño en un solo lugar y con enteros. El daño por golpe
  es `max(1, ataque_efectivo - armadura) * (100 + bonus) / 100`, con truncamiento entero, de
  modo que nunca hay golpes de daño cero. `effective_attack` aplica la mejora por veterania y
  `bonus_percent` resuelve los bonificadores contra clases concretas (`bonus_vs`).
- Veterania derivada del estado: el rango de una unidad es `min(kills / 3, 3)`, y cada rango
  aporta un 10 % de ataque. No hay campos ocultos que puedan desincronizarse entre clientes.
- `PathHelper.approach`: utilidad compartida para acercarse a un objetivo hasta una distancia
  de parada, buscando celdas alternativas por anillos cuando la celda directa está ocupada.
  `GatherSystem` se refactorizó para usarla y `CombatSystem` la reutiliza, así solo existe una
  implementación de "ir hacia una entidad" en toda la simulación.
- `CombatSystem`: cada unidad con `attack_target_id` persigue al objetivo, comprueba alcance,
  respeta el enfriamiento y aplica daño con la fórmula anterior. Los objetivos muertos o
  inválidos se limpian solos, y el sistema no toca entidades sin orden de ataque, por lo que
  puede convivir con recolección y movimiento en el mismo tick.
- `AttackCommand`: comando serializable que valida propiedad, que el atacante pueda combatir y
  que el objetivo esté vivo y sea de otro propietario. La validación ocurre dentro de la
  simulación, igual que en el resto de comandos.
- `GameState.kill_entity`: muerte centralizada. Marca la entidad como no viva, libera la huella
  del edificio si lo era, saca el nodo de recursos de la economía y suma la baja al atacante
  para alimentar la veterania.
- `VisionSystem`: recalcula cada diez ticks la visibilidad por jugador a partir del radio de
  visión de unidades y edificios. Mantiene dos capas por jugador, `visibility` (lo que se ve
  ahora) y `explored` (lo que se vio alguna vez), con una celda por casilla del mapa y
  `PackedByteArray` para que el coste de memoria sea mínimo.
- El hash de estado incluye ahora visibilidad, exploración, objetivo de ataque, enfriamiento y
  bajas de cada entidad, con CRC32 por jugador. El determinismo cubre también el combate.
- Presentación: `FogView` dibuja la niebla de guerra sobre el terreno con tres niveles de alfa
  (visible, explorado, desconocido); `MinimapView` muestra el terreno, las unidades y edificios
  propios, los rivales visibles y el marco de la cámara; `UnitsView` oculta las entidades
  enemigas que el jugador humano no puede ver, y el clic derecho sobre un enemigo emite una
  orden de ataque.
- El centro urbano entrena ya cinco unidades: aldeano, guerrero, arquero y lancero, con teclas
  A, S, D y F respectivamente.

## Pruebas

- `test_combat.gd`: fórmula de daño con armadura, bonificadores y mínimo de un punto; cálculo de
  rango de veterania; validación de `AttackCommand` contra órdenes ilegales; muerte de una
  unidad y liberación de su huella; visibilidad inicial, avance de la exploración y olvido de
  la visión al mover la unidad; y una batalla de 400 unidades (200 por bando) durante 900 ticks
  con presupuesto de tiempo, que comprueba que el combate masivo no degrada el rendimiento.
- El conjunto completo suma 123 comprobaciones sin fallos, incluidas la prueba de determinismo
  de 10 000 ticks y la batalla masiva.
- La comprobación de arquitectura sigue en verde: `scripts/sim/` no usa nodos, presentación,
  aleatoriedad global ni relojes del sistema.

## Decisiones tomadas

- El daño se resuelve por golpe instantáneo y los proyectiles son solo representación visual.
  Se documenta como decisión consciente: modelar proyectiles con tiempo de vuelo habría exigido
  estado adicional por disparo y una fuente extra de desincronización, sin cambiar la sensación
  de juego.
- La visibilidad se recalcula en bloque cada diez ticks en lugar de cada tick. El ahorro es de
  un orden de magnitud y el retardo máximo es de medio segundo, imperceptible en un RTS.
- El jugador humano nunca pierde de vista sus propias entidades: `UnitsView` solo filtra las
  ajenas. Así se evita el caso raro de una unidad propia invisible tras un cambio de era o de
  dueño.
- La niebla es una capa de presentación pura: la simulación conoce la visibilidad, pero no
  dibuja nada. Un cliente sin niebla podría ver más, y por eso el multijugador autoritativo
  filtra los datos antes de enviarlos, no la interfaz.

## Pendiente para fases siguientes

- Colocación de edificios por el jugador y obras de construcción y reparación.
- Barras de vida y feedback de daño en la interfaz.
- Integración del prompt maestro de jugabilidad: configuración de partida, dificultades de IA,
  mapas y recalibración de costes.
