# Juego CRONOS — Proyecto Godot

Proyecto del juego correspondiente a la especificación de la raíz del repositorio. Actualmente cubre la **Fase 0** (proyecto y esqueleto), la **Fase 1** (núcleo de simulación determinista), la **Fase 2** (mapa, pathfinding, movimiento con colisión y la primera capa jugable) y la **Fase 3** (economía: recursos, recolección, población y producción de unidades).

## Requisitos

- Godot 4.8 estable (el proyecto declara la versión en `project.godot`).

## Ejecutar

```bash
godot --path game
```

## Jugar

Al arrancar se genera un mapa determinista de 96x96, se colocan dos compañías de 16 aldeanos y
la cámara queda sobre el bando azul.

- Clic izquierdo: seleccionar una unidad.
- Arrastrar con el botón izquierdo: caja de selección.
- Clic derecho: mover las unidades seleccionadas a esa zona.
- WASD o flechas: desplazar la cámara.
- Rueda del ratón: zoom. Botón central: girar la vista.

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

## Estructura

| Ruta | Contenido |
|---|---|
| `scripts/core/` | Punto fijo, RNG determinista, estado, comandos, bucle |
| `scripts/sim/` | Sistemas de simulación puros (sin nodos) |
| `scripts/main/` | Escena principal jugable |
| `scripts/presentation/` | Terreno, unidades, cámara y HUD |
| `scripts/tools/` | Herramientas de desarrollo y CI |
| `tests/` | Pruebas headless con ejecutor propio |
| `scenes/main/` | Escena principal |

## Decisiones registradas

- ADR-001: Godot 4.8 estable.
- ADR-002: ejecutor de pruebas propio en lugar de GUT o GdUnit4, para que la CI dependa solo de Godot. Se revisará si la suite crece.
