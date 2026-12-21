# ADR-002 — Ejecutor de pruebas propio en lugar de GUT o GdUnit4

- Estado: aceptada
- Fecha: 2026-12-21
- Contexto: Fase 1 del plan de implementación

## Contexto

La Fase 1 exige verificar el núcleo determinista: matemática de punto fijo, RNG, hash de estado,
comandos y una prueba de determinismo de 10.000 ticks. Las alternativas habituales son GUT y GdUnit4.

## Decisión

Se implementa un ejecutor mínimo propio (`tests/run_tests.gd` y `tests/test_context.gd`) que corre con
`godot --headless --script res://tests/run_tests.gd` y devuelve código de salida 0 o 1.

## Justificación

1. La CI depende solo del binario de Godot: sin addons, sin descargas extra, sin resolución de versiones.
2. El núcleo bajo prueba no necesita la escena ni el árbol de nodos, así que un `SceneTree` script basta.
3. Menos superficie de fallo: el ejecutor son unas 40 líneas legibles frente a un framework completo.
4. Los tiempos de arranque son mínimos, lo que importa cuando la prueba de determinismo ya tarda segundos.

## Consecuencias

- No hay mocking avanzado, dobles de prueba ni informes en formato JUnit; si la suite crece hasta
  necesitarlos, se reevalúa con un ADR nuevo que sustituya a este.
- Cada archivo de prueba expone `static func run(t: TestContext) -> void`, un contrato simple de mantener.
