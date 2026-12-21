# Juego CRONOS — Proyecto Godot

Proyecto del juego correspondiente a la especificación de la raíz del repositorio. Actualmente cubre la **Fase 0** (proyecto y esqueleto) y la **Fase 1** (núcleo de simulación determinista).

## Requisitos

- Godot 4.8 estable (el proyecto declara la versión en `project.godot`).

## Ejecutar

```bash
godot --path game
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
| `scripts/main/` | Pantalla de arranque |
| `scripts/tools/` | Herramientas de desarrollo y CI |
| `tests/` | Pruebas headless con ejecutor propio |
| `scenes/main/` | Escena principal |

## Decisiones registradas

- ADR-001: Godot 4.8 estable.
- ADR-002: ejecutor de pruebas propio en lugar de GUT o GdUnit4, para que la CI dependa solo de Godot. Se revisará si la suite crece.
