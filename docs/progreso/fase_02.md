# Fase 2 — Mapa y movimiento

Estado: completada.

## Qué se hizo

- `MapDef`: rejilla de celdas con terreno, transitabilidad y checksum. Sin nodos ni mallas.
- `MapGenerator`: generación procedural determinista con lagos, bosques, roca y oro; cuatro
  zonas de inicio garantizadas y unión automática de islas incomunicadas mediante pasillos.
- `Pathfinder`: A* con costes enteros, sin cortar esquinas, desempate determinista y heurística
  octil ponderada al 105% para reducir expansiones. Rendimiento medido por debajo de 2 ms por
  búsqueda en mapas de 96x96.
- `MovementSystem` reescrito: seguimiento de ruta por waypoints, separación de colisiones por
  empuje con hash espacial y deslizamiento contra obstáculos, todo con aritmética entera.
- `MoveToCommand`: orden serializable que calcula la ruta dentro de la simulación.
- `FixedMath`: raíz cuadrada entera y normalización de vectores sin coma flotante.
- Presentación: terreno 3D por malla con colores planos, cámara de RTS (desplazamiento, zoom,
  giro), selección por clic y por caja, órdenes con clic derecho, HUD con estado y ayuda.
- Modo `--demo` y `--captura=archivo.png` para verificar visualmente el circuito completo.

## Pruebas

- `test_map.gd`: determinismo del mapa, divergencia por semilla, proporción transitable,
  conectividad entre las cuatro zonas de inicio y detección de cambios por checksum.
- `test_pathfinder.gd`: ruta válida y contigua, sin cortar esquinas, destinos bloqueados,
  determinismo y rendimiento.
- `test_movement.gd`: llegada a destino, 200 unidades en un pasillo sin solaparse y
  determinismo del conjunto.

Resultado: 81 comprobaciones, 0 fallos, en torno a 12 s.

## Evidencia visual

La captura está en `docs/capturas/fase_02.png`. Las 16 unidades del jugador aparecen seleccionadas tras una orden de movimiento dada por el
modo de demostración, con el terreno, el agua del borde y los afloramientos de roca visibles.

## Decisiones tomadas

- La heurística del A* se pondera al 105%: acepta rutas hasta un 5% más largas a cambio de
  muchas menos expansiones. El criterio de rendimiento manda y la diferencia no se percibe.
- La colisión es por empuje y no por resolución física completa: es determinista, barata y
  suficiente para unidades de RTS.
- El movimiento visual interpola hacia la posición de simulación; la simulación nunca lee del
  render.

## Pendiente para fases siguientes

- El terreno es plano a efectos de simulación; las alturas solo existen en la malla.
- Falta flow field para grupos grandes; el A* por unidad basta hasta que la economía añada
  más unidades.
