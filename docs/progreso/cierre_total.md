# Registro de cierre total

Tabla de seguimiento del cierre del proyecto, según `docs/28_prompt_continuacion_hasta_terminar.md`. Se
actualiza en el mismo commit que el cambio que justifica cada estado. Estados: pendiente, en curso,
cerrado, bloqueado.

| Bloque | Estado | Evidencia | Commit |
|---|---|---|---|
| A — Partidas que se resuelven y balance | en curso | Tres defectos corregidos: aldeanos, ejército y tope de ejército al ahorrar era. Banco de 8 partidas a 20000 ticks: 4 victorias por eliminación y 4 tablas; primera victoria en el tick 8417. La supuesta incomunicación de mapas quedó descartada como error de medición. Ver `fase_13.md` y `docs/mediciones/banco_bloque_a/` | `81a6fe4` |
| B — Rendimiento medido y presupuestos | pendiente | Sin GPU en el entorno; procedimiento por documentar | — |
| C — Resolución, ventana y presets | pendiente | No existe ningún control hoy: viewport fijo 1920×1080 | — |
| D — Dirección visual realista y pipeline | cerrado | `docs/17` es la norma visual vigente y los presets viven en `docs/18`; validador de assets con prueba positiva y negativa, manifiesto de 28 entradas y `docs/creditos_assets.md` con receta y semilla de cada pieza. Ver `fase_14.md` S1 y S2 | `f9b0671`, `647f8a6` |
| E — Terreno, agua y vegetación | cerrado | Terreno de cuatro capas con splatmapping y normales suaves, agua con shader propio y oleaje por tick, vegetación con viento determinista; capturas `s4_terreno*`, `s5_agua`, `s5_vegetacion`. Ver `fase_14.md` S4 y S5 | `b14a099`, `5874a7a` |
| F — Unidades y edificios realistas | cerrado | Figura humana en los cinco roles, cuerpo articulado con paso y golpe, caballo y jinete, máquina de asedio, banderín ondeando; silueta distinta por rol medida, peor solape 0,537 con límite 0,80. Ver `fase_14.md` S6, S7 y S8 | `4f00b0b`, `b9a08c0`, `e102c4c` |
| G — Iluminación y postproceso | cerrado | Ciclo de día atado al tick con cielo según hora y clima, atmósfera de la era aplicada, sombra suave y postproceso por preset; cinco capturas de iluminación con brillo medido. La niebla volumétrica de Alto y Ultra queda declarada como no verificable sin GPU. Ver `fase_14.md` S9 | `844ee96` |
| H — Efectos y persistencia visual | cerrado | Fuego y humo por partículas, polvo, impactos, proyectiles visuales, cráteres de derrumbe y huellas persistentes con límite y reciclado determinista; 33 comprobaciones en `test_effects.gd` y hash de simulación intacto. Ver `fase_14.md` S10 y S12 | `6443e8b` |
| I — Legibilidad y accesibilidad sobre el arte nuevo | cerrado | Contraste de todo el HUD medido contra el arte real: 60 mediciones y peor caso 8,26:1; la ayuda que medía 2,01:1 se corrigió con panel oscuro; accesibilidad sin regresiones en 16 pantallas y 187 textos. Ver `fase_14.md` S11 | `a199c9e` |
| J — Jugabilidad pendiente | pendiente | Verificar en código antes de implementar | — |
| K — Empaquetado y entrega | pendiente | No existe ningún zip de entrega | — |
| L — Auditoría final y cierre documental | pendiente | — | — |

## Notas

- El 24 de diciembre se corrigieron el bloqueo de aldeanos y el bloqueo del ejército de la IA, ambos con
  prueba de regresión que falla en el código anterior. Suite: 1978 comprobaciones, 0 fallos.
- El tamaño del proyecto debe venir de assets reales; no se rellena para alcanzar 1 GB.
- El cierre gráfico (bloques D a I) se ejecutó como fase 14 con instrucción propia y definición de terminado en
  `docs/29_prompt_fase_grafica.md`. Se cerró el 25 de diciembre de 2026: los seis bloques están en cerrado y el
  detalle medido de cada uno vive en `docs/progreso/fase_14.md`. Quedan abiertos los bloques B, C, J, K y L, que
  no son gráficos.
