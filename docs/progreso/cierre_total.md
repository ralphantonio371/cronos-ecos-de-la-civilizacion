# Registro de cierre total

Tabla de seguimiento del cierre del proyecto, según `docs/28_prompt_continuacion_hasta_terminar.md`. Se
actualiza en el mismo commit que el cambio que justifica cada estado. Estados: pendiente, en curso,
cerrado, bloqueado.

| Bloque | Estado | Evidencia | Commit |
|---|---|---|---|
| A — Partidas que se resuelven y balance | en curso | Tres defectos corregidos: aldeanos, ejército y tope de ejército al ahorrar era. Banco de 8 partidas a 20000 ticks: 4 victorias por eliminación y 4 tablas; primera victoria en el tick 8417. La supuesta incomunicación de mapas quedó descartada como error de medición. Ver `fase_13.md` y `docs/mediciones/banco_bloque_a/` | `81a6fe4` |
| B — Rendimiento medido y presupuestos | pendiente | Sin GPU en el entorno; procedimiento por documentar | — |
| C — Resolución, ventana y presets | pendiente | No existe ningún control hoy: viewport fijo 1920×1080 | — |
| D — Dirección visual realista y pipeline | pendiente | Arte generado por código, sin assets externos | — |
| E — Terreno, agua y vegetación | pendiente | — | — |
| F — Unidades y edificios realistas | pendiente | — | — |
| G — Iluminación y postproceso | pendiente | — | — |
| H — Efectos y persistencia visual | pendiente | — | — |
| I — Legibilidad y accesibilidad sobre el arte nuevo | pendiente | — | — |
| J — Jugabilidad pendiente | pendiente | Verificar en código antes de implementar | — |
| K — Empaquetado y entrega | pendiente | No existe ningún zip de entrega | — |
| L — Auditoría final y cierre documental | pendiente | — | — |

## Notas

- El 24 de diciembre se corrigieron el bloqueo de aldeanos y el bloqueo del ejército de la IA, ambos con
  prueba de regresión que falla en el código anterior. Suite: 1978 comprobaciones, 0 fallos.
- El tamaño del proyecto debe venir de assets reales; no se rellena para alcanzar 1 GB.
- El cierre gráfico (bloques D a I) se ejecuta como fase 14 con instrucción propia y definición de terminado
  cerrada en `docs/29_prompt_fase_grafica.md`. Incluye resolver la contradicción de `docs/17`, que hoy es un
  documento de presets y no la norma de dirección visual que exige el bloque 5.
