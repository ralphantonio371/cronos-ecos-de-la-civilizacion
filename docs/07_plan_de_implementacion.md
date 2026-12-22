# Anexo F — Plan de implementación detallado

Este anexo convierte las fases de la Sección 13 en tareas concretas, con entregables, pruebas y criterios de aceptación. Las duraciones son estimaciones para una persona trabajando a tiempo completo; se ajustan según el equipo.

## Cómo usar este plan

1. Una fase no empieza hasta que la anterior cumple sus criterios.
2. Cada tarea debe producir un commit y, cuando aplique, una prueba.
3. Al final de cada fase se escribe una entrada en `docs/progreso/fase_XX.md` con lo hecho, lo pendiente y las decisiones tomadas.
4. Las estimaciones son orientativas: lo que manda es el criterio de aceptación.

## Fase 0 — Preparación (1 a 2 días)

### Tareas

- [ ] Crear el repositorio y la estructura de carpetas.
- [ ] Configurar `.gitignore` para Godot y `.gitattributes` con Git LFS.
- [ ] Crear el proyecto en Godot con los ajustes de `project.godot` del anexo D.
- [ ] Configurar `input_map` base con los atajos de la Sección 11.4.
- [ ] Crear la escena principal con un mensaje de versión.
- [ ] Configurar `gdformat` y `gdlint` con archivos de configuración.
- [ ] Crear el flujo de CI que abre el proyecto en headless y verifica ausencia de errores.
- [ ] Escribir el `README.md` con instrucciones de arranque.

### Criterios de aceptación

- El proyecto abre sin errores ni advertencias.
- La CI pasa en el primer push.
- `README.md` permite a otra persona ejecutar el proyecto en menos de 10 minutos.

## Fase 1 — Núcleo determinista (1 a 2 semanas)

### Tareas

- [ ] Implementar `Fixed` con pruebas unitarias.
- [ ] Implementar `GameState` con entidades, jugadores y recursos.
- [ ] Implementar `GameLoop` con acumulador y ticks de 20 Hz.
- [ ] Implementar `GameCommand` base y `CommandQueue`.
- [ ] Implementar `EventBus` con señales tipadas y catálogo.
- [ ] Implementar RNG determinista con flujos por sistema.
- [ ] Implementar hash de estado cada 20 ticks.
- [ ] Crear el modo headless de simulación.
- [ ] Escribir la prueba de 10 000 ticks con doble ejecución.
- [ ] Escribir el análisis de dependencias arquitectónicas.

### Criterios de aceptación

- Dos ejecuciones idénticas producen el mismo hash.
- La prueba corre en CI en menos de 60 segundos.
- El análisis de dependencias pasa.

## Fase 2 — Mapa y movimiento (2 a 3 semanas)

### Tareas

- [ ] `MapDef` con tamaño, celdas, alturas y terrenos.
- [ ] Generador procedural con semilla y validador.
- [ ] Malla de terreno por chunks con materiales planos.
- [ ] Pathfinding A* con capas y flow field.
- [ ] `MovementSystem` con colisión propia y empuje.
- [ ] Selección, órdenes y marcadores.
- [ ] Cámara de RTS.
- [ ] Prueba de 200 unidades en pasillo.

### Criterios de aceptación

- Las 200 unidades llegan a destino sin atravesarse.
- Pathfinding por debajo de 2 ms en percentil 99.
- El mapa máximo carga en menos de 8 segundos.

## Fase 3 — Economía (2 a 3 semanas)

### Tareas

- [ ] `UnitDef` y `BuildingDef` con validador.
- [ ] Registro de entidades y ciclo de vida.
- [ ] Nodos de recurso y recolección con capacidad de carga.
- [ ] Puntos de entrega y saturación.
- [ ] Construcción por fases y reparación.
- [ ] Producción con cola, costos y población.
- [ ] Panel de recursos, población y cola.
- [ ] Prueba de economía de 10 minutos.

### Criterios de aceptación

- El ciclo económico funciona sin intervención.
- La prueba de economía es estable entre ejecuciones.
- El validador rechaza datos incorrectos con mensajes claros.

## Fase 4 — Combate y visión (2 a 3 semanas)

### Tareas

- [ ] Atributos de combate y fórmula de daño pura.
- [ ] Matriz de bonificaciones y cálculo de fuertes y débiles.
- [ ] Ataque cuerpo a cuerpo y a distancia con proyectiles.
- [ ] Muerte, veteranía y estados.
- [ ] Niebla de guerra por sectores.
- [ ] Minimapa funcional.
- [ ] Prueba de batalla de 400 unidades.

### Criterios de aceptación

- El desglose de daño coincide con el cálculo.
- La niebla se actualiza correctamente.
- La batalla mantiene el tick a 20 Hz.

## Fase 5 — Eras y tecnologías (2 a 3 semanas)

### Tareas

- [ ] `EraDef` de las 15 eras.
- [ ] Avance de era con requisito y cancelación.
- [ ] Árbol tecnológico con dependencias y efectos.
- [ ] Interfaz de árbol y botón de avance.
- [ ] Transición visual y sonora mínima.
- [ ] Prueba de partida de era 1 a 15.

### Criterios de aceptación

- Se alcanza la era 15 correctamente.
- Las tecnologías aplican sus efectos sin acumulaciones erróneas.

## Fase 6 — Civilizaciones (3 a 4 semanas)

### Tareas

- [ ] `CivilizationDef` con validador.
- [ ] Datos de las 24 civilizaciones según el anexo B.
- [ ] Unidades y edificios únicos.
- [ ] Sistema de modificadores con origen rastreable.
- [ ] Regla de extinción y Condición de Legado.
- [ ] Selector de civilización.
- [ ] Prueba automatizada por civilización.

### Criterios de aceptación

- Ninguna civilización supera su `era_fin`.
- Las 24 se juegan sin errores en su rango.
- La Condición de Legado se activa solo al llegar a `era_fin`.

## Fase 7 — Multijugador LAN (3 a 4 semanas)

### Tareas

- [ ] Capa de red con ENet y canales.
- [ ] Serialización binaria de comandos.
- [ ] Autoridad de comandos y retraso adaptativo.
- [ ] Descubrimiento de salas.
- [ ] Sala de espera.
- [ ] Sincronización inicial y hash periódico.
- [ ] Chat y pings.
- [ ] Pruebas con clientes headless.

### Criterios de aceptación

- 8 clientes completan 30 minutos simulados sin desincronización.
- El descubrimiento funciona sin configuración manual.
- La reconexión restaura el estado con hash coincidente.

## Fase 8 — IA (3 a 4 semanas)

### Tareas

- [ ] Gestores económicos, militares, de construcción, de exploración y de era.
- [ ] Cinco dificultades.
- [ ] Comportamiento por civilización y era.
- [ ] Modo espectador.
- [ ] IA headless para simulaciones.
- [ ] Pruebas de no bloqueo.

### Criterios de aceptación

- La IA completa partidas en las 24 civilizaciones.
- No acumula recursos sin gastar más de 3 minutos.

## Fase 9 — Online y servidor dedicado (2 a 3 semanas)

### Tareas

- [x] Conexión directa por IP con validación.
- [x] UPnP y prueba de conectividad.
- [x] Servidor dedicado headless.
- [x] Relay.
- [x] Reconexión.
- [x] Documentación de red.

### Criterios de aceptación

- Partida online de 4 jugadores con uno detrás de NAT.
- Servidor dedicado arranca y se cierra ordenadamente.
- El relay funciona con límite de ancho de banda.

## Fase 10 — Interfaz y accesibilidad (2 a 3 semanas)

### Tareas

- [ ] Todas las pantallas de menú.
- [ ] Interfaz de partida completa.
- [ ] Tooltips con desglose.
- [ ] Remapeo, escalado, daltonismo, subtítulos.
- [ ] Localización español e inglés.

### Criterios de aceptación

- Recorrido completo sin placeholders.
- Auditoría de accesibilidad aprobada.

## Fase 11 — Campaña, tutorial y editor (3 a 5 semanas)

### Tareas

- [ ] Cinco escenarios de tutorial.
- [ ] Ocho misiones de campaña.
- [ ] Editor de mapas.
- [ ] Repeticiones.

### Criterios de aceptación

- Campaña y tutorial completables.
- Una repetición reproduce la partida.

## Fase 12 — Arte y audio (8 a 16 semanas, según alcance)

### Tareas

- [ ] Modelos y animaciones de unidades y edificios.
- [ ] Texturas y materiales por era y civilización.
- [ ] Efectos, iluminación y clima.
- [ ] Música adaptativa y efectos de sonido.
- [ ] Arte de interfaz.
- [ ] Optimización con LOD y multimesh.

### Criterios de aceptación

- Rendimiento objetivo con arte final.
- Prueba de silueta superada.
- Sin assets huérfanos.

## Fase 13 — Balance y lanzamiento (3 a 5 semanas)

### Tareas

- [ ] Simulaciones masivas de balance.
- [ ] Ajustes justificados.
- [ ] Perfilado final.
- [ ] Pruebas de regresión y de larga duración.
- [ ] Empaquetado Windows y Linux.
- [ ] Documentación de jugador, red y modding.

### Criterios de aceptación

- Todas las pruebas pasan.
- Sin errores críticos conocidos.
- Rendimiento objetivo cumplido.

## Resumen de esfuerzo estimado

| Fase | Duración estimada |
|---|---|
| 0 | 1 a 2 días |
| 1 | 1 a 2 semanas |
| 2 | 2 a 3 semanas |
| 3 | 2 a 3 semanas |
| 4 | 2 a 3 semanas |
| 5 | 2 a 3 semanas |
| 6 | 3 a 4 semanas |
| 7 | 3 a 4 semanas |
| 8 | 3 a 4 semanas |
| 9 | 2 a 3 semanas |
| 10 | 2 a 3 semanas |
| 11 | 3 a 5 semanas |
| 12 | 8 a 16 semanas |
| 13 | 3 a 5 semanas |
| **Total** | **38 a 63 semanas** |

Es un proyecto de entre uno y un año y medio para una persona, o de seis a diez meses para un equipo pequeño con un artista dedicado. El plan está diseñado para que cada fase entregue algo jugable, de modo que se pueda publicar una demo en cualquier momento a partir de la Fase 5.
