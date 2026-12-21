# Fase 3 — Economía

Estado: completada.

## Qué se hizo

- Datos de unidades y edificios (`UnitDef`, `BuildingDef`) con validación estricta de
  identificadores, recursos conocidos, costes no negativos y coherencia interna, más un
  registro estático `GameData` que comprueba todas las definiciones al cargar.
- `Spawner`: crea unidades, edificios y nodos de recursos a partir de los datos, aplica
  población y capacidad, y ocupa las celdas de los edificios para que el pathfinding los rodee.
- `MapDef.occupy_square` y `release_square`: los edificios bloquean su huella y liberan las
  celdas al desaparecer.
- `GatherSystem`: máquina de estados ir al nodo, recolectar, volver al punto de entrega y
  regresar. Elige la celda de aproximación con una búsqueda por anillos que descarta las celdas
  fuera del radio de interacción y tolera nodos que se agotan a mitad de iteración.
- `ProductionSystem`: cola de entrenamiento con máximo de cinco órdenes, consumo de recursos y
  comprobación de población antes de aceptar la orden.
- `GatherCommand` y `TrainUnitCommand`: comandos serializables que validan propiedad, tipo,
  recursos y población dentro de la simulación, no en el cliente.
- `MovementSystem`: detección de atasco. Una unidad con ruta que no avanza recibe una ventana
  temporal sin colisión entre unidades, lo que rompe los bloqueos por empujes simétricos sin
  romper el determinismo ni atravesar edificios.
- Presentación: centro urbano y nodos de recursos con formas propias, orden de recolección con
  clic derecho, tecla A para entrenar aldeanos, y HUD con madera, piedra, oro, comida y
  población.
- El mapa jugable ahora arranca con centro urbano, seis aldeanos y siete nodos de recursos por
  jugador.

## Pruebas

- `test_economy.gd`: validación de datos correctos e incorrectos, recolección y entrega de
  madera, agotamiento parcial del nodo, saturación de la cola de producción, rechazo por falta
  de recursos o de población y una simulación económica de diez minutos (12 000 ticks).
- El conjunto completo suma 98 comprobaciones sin fallos, incluidas las de determinismo con
  hash CRC32 cada veinte ticks.

## Decisiones tomadas

- Los edificios ocupan celdas reales del mapa en vez de ser solo obstáculos circulares: así el
  A* los esquiva de forma natural y las unidades no empujan contra ellos.
- El antiatasco es una ventana de paso entre unidades, nunca frente a edificios. Es determinista
  porque solo depende de posiciones enteras y contadores, procesados en orden de identificador.
- La celda de aproximación se filtra por radio de interacción; sin ese filtro el aldeano podía
  llegar a una celda desde la que ni recolectaba ni entregaba y quedaba oscilando.
- La economía vive entera en `scripts/sim` y `scripts/core`: la presentación solo envía comandos
  y lee estado.

## Pendiente para fases siguientes

- Construcción por fases, reparación y colocación de edificios por el jugador.
- Herramientas de asignación automática de aldeanos y avisos de economía en el HUD.
- El terreno sigue siendo plano para la simulación.
