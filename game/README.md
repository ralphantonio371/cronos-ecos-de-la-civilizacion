# Juego CRONOS — Proyecto Godot

Proyecto del juego correspondiente a la especificación de la raíz del repositorio. Actualmente cubre la **Fase 0** (proyecto y esqueleto), la **Fase 1** (núcleo de simulación determinista), la **Fase 2** (mapa, pathfinding, movimiento con colisión y la primera capa jugable), la **Fase 3** (economía: recursos, recolección, población y producción de unidades) la **Fase 4** (combate con bonificadores y veterania, muerte de entidades, niebla de guerra y minimapa) la **Fase 5** (quince eras, avance de era con coste y cancelación, y árbol de tecnologías con modificadores rastreables) la **Fase 6** (veinticuatro civilizaciones con bonificaciones, unidades y edificios únicos, regla de extinción, Condición de Legado y selector de civilización) la **Fase 7** (paquetes binarios, bloqueo determinista con hashes, sala de espera con interfaz, descubrimiento de salas en red local, partida sobre ENet entre procesos y reconexión con reconstrucción por historial) y la **Fase 8** (IA determinista con economía, producción, tecnología, eras, ejército y exploración; cinco dificultades sin trampas y ejecución en red desde el anfitrión). la **Fase 9** (contraseña de sala, apertura de puerto UPnP, diagnóstico de conectividad, servidor dedicado sin ventana con configuración y registro rotado, y relay UDP con límite de ancho de banda).

## Requisitos

- Godot 4.8 estable (el proyecto declara la versión en `project.godot`).

## Ejecutar

```bash
godot --path game
```

## Jugar

Al arrancar se elige civilización entre las veinticuatro disponibles; la partida queda en pausa hasta
que haya elección, porque las bonificaciones de la cultura forman parte del estado inicial. Después se
genera un mapa determinista de 96x96, cada jugador recibe un centro urbano, seis aldeanos y siete nodos de
recursos, y la cámara queda sobre el bando azul.

- Clic izquierdo: seleccionar una unidad o edificio.
- Arrastrar con el botón izquierdo: caja de selección.
- Clic derecho: mover a esa zona, recolectar el recurso apuntado o atacar al enemigo apuntado.
- A, S, D, F: entrenar aldeano, guerrero, arquero o lancero en el centro urbano seleccionado.
- WASD o flechas: desplazar la cámara.
- Rueda del ratón: zoom. Botón central: girar la vista.

La niebla de guerra cubre lo que el jugador no ha explorado y el minimapa de la esquina inferior
derecha resume el mapa, las unidades propias, los rivales visibles y el encuadre de la cámara.
El panel de la derecha muestra la era actual, el avance de era con su coste y su cuenta atrás, y
las tecnologías investigables de la era. Los cambios de era se anuncian con un aviso en pantalla.

Captura automática de una demostración:

```bash
godot --path game --demo --captura=/tmp/cronos.png
```

## Pruebas

```bash
godot --headless --path game --import
godot --headless --path game --script res://tests/run_tests.gd
```

El ejecutor devuelve código 0 si todo pasa y 1 si hay fallos. La suite incluye la prueba bloqueante de determinismo de 10 000 ticks.

## Comprobación de arquitectura

```bash
godot --headless --path game --script res://scripts/tools/check_architecture.gd
```

Falla si `scripts/sim/` usa nodos 3D, presentación, aleatoriedad global o relojes del sistema.

## Herramientas

Las herramientas de arte siguen un orden fijo: primero se hornea el modelo, después se empaqueta el atlas y al final se audita el resultado. Cambiar ese orden deja fotogramas sin metadatos o atlas sin validar.

| Herramienta | Para qué sirve |
|---|---|
| `scripts/tools/bake_sprites.gd` | Hornea un modelo del juego a sprites direccionales con cámara ortográfica y luz fija. Escribe un PNG por rumbo y fotograma. |
| `scripts/tools/quantize_and_atlas.py` | Empaqueta esos PNG en un atlas con metadatos, ritmo por animación y capas de color de jugador. Requiere Python con Pillow y numpy. |
| `scripts/tools/audit_silhouette.gd` | Rasteriza los modelos y mide el solape de silueta entre eras: dos eras que se parezcan se leen igual. |
| `scripts/tools/audit_zoom_roles.gd` | Mide la lectura de los roles a zoom mínimo sobre capturas reales. |
| `scripts/tools/audit_hud_over_art.gd` | Mide el HUD contra el mundo dibujado que tiene detrás, no contra su propio panel. |
| `scripts/tools/capture_graphics.gd` | Capturas comparativas del arte con medidas sobre la imagen. |
| `scripts/tools/bench_render.gd` | Mide el tiempo por cuadro para comparar cambios de arte o de técnica con números. |
| `scripts/tools/validate_assets.gd` | Valida el manifiesto de arte contra la norma visual y sale con código 1 si algo incumple. |
| `scripts/tools/check_architecture.gd` | Verifica que `scripts/sim/` no use nodos, presentación, azar global ni relojes. |
| `scripts/tools/audit_accessibility.gd` | Mide contraste, tamaño de letra y recortes sobre las pantallas construidas de verdad. |
| `scripts/tools/capture_ui.gd` | Captura la interfaz con render real y detecta lo que se sale de pantalla al escalar. |
| `scripts/tools/audit_campaign.gd` | Auditoría de punta a punta de las misiones de la campaña sobre los datos reales. |
| `scripts/tools/audit_campaign_flow.gd` | Recorre la campaña por la interfaz, pulsando los botones de verdad. |
| `scripts/tools/balance_match.gd` | Partida de balance IA contra IA sin presentación, pensada para medirse. |
| `scripts/tools/balance_sim.gd` | Banco de balance con semillas fijas que escribe una fila por partida. |
| `scripts/tools/profile_sim.gd` | Perfila la simulación contra el presupuesto de 50 ms por tick a 20 Hz. |
| `scripts/tools/soak_test.gd` | Partida acelerada de larga duración que vigila lo que rompen las sesiones largas. |
| `scripts/tools/check_connectivity.gd` | Diagnóstico de conectividad antes de abrir una partida por internet. |
| `scripts/tools/relay_register.gd` | Registra al anfitrión en un relay y mantiene el registro vivo con latidos. |
| `scripts/tools/diag_ai_army.gd` | Diagnóstico de la formación de ejército de la IA. |
| `scripts/tools/diag_ai_idle.gd` | Diagnóstico de los bloqueos de la IA. |
| `scripts/tools/diag_map_connectivity.gd` | Comprueba que los mapas generados tengan ruta entre sus puntos clave. |

## Estructura

| Ruta | Contenido |
|---|---|
| `scripts/core/` | Punto fijo, RNG determinista, estado, comandos, bucle |
| `scripts/sim/` | Sistemas de simulación puros (sin nodos) |
| `scripts/main/` | Escena principal jugable |
| `scripts/presentation/` | Terreno, unidades, cámara y HUD |
| `scripts/tools/` | Herramientas de desarrollo y CI, incluidas las de arte |
| `tests/` | Pruebas headless con ejecutor propio |
| `scenes/main/` | Escena principal |

## Decisiones registradas

- ADR-001: Godot 4.8 estable.
- ADR-002: ejecutor de pruebas propio en lugar de GUT o GdUnit4, para que la CI dependa solo de Godot. Se revisará si la suite crece.
