# P2 Fase 0 arte — Auditoría automática de atlas

Estado: implementada sobre `main` (`282fdd8`), pendiente de fusión de la rama
`feature/p2-auditoria-atlas`. Cierra el paso P2 de `docs/37_prompt_arte_completo.md`.

## Qué añade

| Archivo | Función |
| --- | --- |
| `game/scripts/presentation/atlas_audit.gd` | `class_name AtlasAudit`; `auditar(atlas, opciones)` puro sobre `SpriteAtlas`, devuelve `{ok, errores, avisos, medidas}` |
| `game/scripts/tools/audit_atlas.gd` | Herramienta headless para auditar un atlas y mostrar sus medidas reales |
| `game/tests/test_sprite_atlas.gd` | `_test_auditoria_atlas`: audita el atlas de ejemplo y seis defectos inyectados a propósito |

## Comprobaciones

- Celdas declaradas presentes en `rects`.
- Recortes con tamaño positivo y dentro de la textura.
- Ancla de pies: desplazamiento máximo entre fotogramas ≤ 2 px y distancia al borde inferior ≤ 2 px.
- Centro horizontal del ciclo `walk`: temblor ≤ 3 px.
- Máscara de jugador (`player_mask.png`): mismas dimensiones que el atlas y cobertura entre el 8 % y el 20 % de los píxeles opacos.
- Ritmo declarado (`fps`): duración `fotogramas / fps` igual a la esperada (reposo 0.750 s, paso 0.600 s, ataque 1.500 s, muerte 1.200 s) con tolerancia de 0.05 s.

## Medidas reales del atlas de ejemplo

Comando: `godot --headless --path game --script res://scripts/tools/audit_atlas.gd`

- Dimensiones: 1120 × 3488, 16 rumbos.
- Desplazamiento máximo del ancla de pies: 6 px; distancia máxima al borde: 22 px.
- Temblor máximo del centro horizontal en `walk`: 0.22 px.
- Avisos: sin `fps` declarado, sin `player_mask.png` y deuda del ancla de pies del horneador anterior.

El atlas de ejemplo es legacy: el horneador actual balancea el modelo arriba y
abajo (deuda que cierra P3) y no declara ritmo ni máscara. Por eso la auditoría
informa esas medidas como avisos en lugar de fallar la suite; en cuanto un atlas
declara `fps` (o se pasa `exigir_estabilidad: true`), los mismos límites son
errores. Los defectos estructurales (celdas ausentes, recortes fuera de rango,
máscara incorrecta o ritmo declarado desajustado) siempre son errores.

## Verificación

- `godot --headless --path game --script res://scripts/tools/audit_atlas.gd` → `RESULTADO: OK` con las medidas anteriores.
- Suite de sprites (`test_sprite_atlas.gd`) → 92 comprobaciones, 0 fallos en Godot 4.7.2 local. La referencia de CI es Godot 4.8-stable Linux headless.
