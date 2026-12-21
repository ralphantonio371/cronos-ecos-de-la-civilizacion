# Anexo I — Pruebas y calidad

## 1. Pirámide de pruebas

| Nivel | Qué cubre | Herramienta | Frecuencia |
|---|---|---|---|
| Unitarias | Funciones puras, matemática, validadores | GUT o GdUnit4 | Cada push |
| Integración | Sistemas completos: economía, combate, producción | GUT o GdUnit4 | Cada push |
| Simulación | Escenarios deterministas por hash | Scripts headless | Cada PR |
| Red | Clientes headless, sincronización, reconexión | Scripts headless | Cada PR y nocturno |
| Rendimiento | Escenarios con umbrales | Scripts de perfilado | Nocturno |
| Manuales | Flujos de jugador y accesibilidad | Listas de verificación | Por fase |

## 2. Pruebas unitarias mínimas

1. `Fixed`: suma, resta, multiplicación, división, comparación, redondeo, desbordamiento.
2. Fórmula de daño: daño mínimo, armadura mayor que ataque, bonus múltiple, varias etiquetas.
3. Validadores de datos: campos obligatorios, rangos, referencias, ciclos.
4. Serialización de comandos: ida y vuelta para cada tipo.
5. RNG determinista: misma semilla, misma secuencia; flujos independientes.
6. Hash de estado: mismo estado, mismo hash; orden de entidades irrelevante.
7. Cálculo de rendimiento económico: fórmula de distancia y saturación.

## 3. Pruebas de simulación

1. 10 000 ticks con 8 jugadores simulados, doble ejecución, hash idéntico.
2. Partida de era 1 a 15 con comandos pregrabados, hash final estable.
3. Guardado y carga: hash antes y después idéntico.
4. Repetición: reproducir una partida produce el mismo hash final.
5. Extinción: civilización con `era_fin` no avanza y activa Legado exactamente una vez.

## 4. Pruebas de red

1. 8 clientes headless durante 30 minutos simulados sin desincronización.
2. Latencia de 150 ms y 2 % de pérdida sin desincronización.
3. Desconexión y reconexión con hash coincidente.
4. Expulsión y cierre ordenado.
5. Validación de versión: cliente incompatible rechazado con mensaje claro.

## 5. Pruebas de rendimiento

Escenario de referencia y umbrales según la Sección 14.2 del prompt maestro. Cada prueba genera un informe en `reports/performance/` con:

- Versión de Godot y del proyecto.
- Hardware.
- Escenario y número de entidades.
- FPS medio, mínimo y percentil 1.
- Tiempo de tick medio y percentil 99.
- Uso de memoria.

Una regresión de más del 10 % en cualquier métrica bloquea el merge.

## 6. Pruebas manuales por fase

Cada fase tiene una lista en `docs/qa/fase_XX.md` con:

- Flujos felices.
- Casos límite.
- Comprobaciones visuales.
- Comprobaciones de accesibilidad cuando aplique.

## 7. Gestión de errores

1. Todo error tiene plantilla: pasos, esperado, obtenido, versión, semilla, captura.
2. Clasificación: bloqueante, crítico, mayor, menor, cosmético.
3. Un error bloqueante o crítico impide release.
4. Todo arreglo incluye prueba de regresión.

## 8. CI

| Etapa | Acciones | Tiempo objetivo |
|---|---|---|
| Push | Lint, formato, unitarias | Menos de 5 min |
| PR | Todo lo anterior más integración y simulación | Menos de 20 min |
| Nocturno | Balance, rendimiento, red de larga duración | Menos de 4 h |
| Etiqueta | Exportaciones Windows y Linux | Menos de 30 min |

## 9. Criterios de terminado de calidad

1. Todas las pruebas pasan.
2. Sin errores bloqueantes ni críticos abiertos.
3. Rendimiento dentro de objetivos.
4. Sin advertencias de analizador.
5. Documentación actualizada.
