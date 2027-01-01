# Cierre del hueco del motor: tinte de ciclo de día en sprites direccionales

Estado de la parte gráfica al retomar el proyecto:

- **Fase 14 (cierre gráfico realista): cerrada** el 25 de diciembre de 2026 con los diez pasos
  verificados; detalle y límites declarados en `docs/progreso/fase_14_entregado.md`.
- **Arte completo (`docs/37_prompt_arte_completo.md`): 0 de 105 piezas hechas.** El registro
  `docs/arte/registro_sprites.md` abre con la pieza 1, `unidad_guerrero_era3`, y la
  especificación `docs/36_especificacion_modelado_unidad_01.md` deja un requisito previo de
  motor sin cerrar: el shader de sprites es `unshaded` y no recibe la luz del ciclo de día,
  así que una unidad nueva se vería igual a mediodía que a medianoche mientras el terreno
  se oscurece.

## Qué se cambió

Se cierra ese requisito previo sin tocar la simulación ni la economía:

| Archivo | Cambio |
| --- | --- |
| `game/shaders/sprite_direccional.gdshader` | Uniforme `tinte_luz` (blanco por defecto) multiplicado sobre el color ya teñido por máscara de jugador. |
| `game/scripts/presentation/directional_sprite.gd` | El nodo se apunta al grupo `sprites_direccionales` al entrar en el árbol, conserva el tinte y lo aplica al montar el material; API `fijar_tinte_luz(Color)` y `tinte_luz()`. |
| `game/scripts/presentation/weather_view.gd` | `tinte_sprites(weather)` calcula un tinte multiplicativo puro y determinista a partir de `daylight`, `sun_color`, `cloud_cover` y `precipitation`; `apply(tick)` lo reparte por grupo a los sprites vivos. |
| `game/tests/test_weather.gd` | Determinismo, contraste día/noche, frío nocturno, rango de canales, oscurecimiento por lluvia y presencia del uniforme en el shader. |
| `game/tests/test_sprite_atlas.gd` | Valor neutro inicial, conservación del tinte y llegada al uniforme del `ShaderMaterial`. |

Calibración: a mediodía el tinte queda cerca del blanco para no desplazar el contraste ya
aprobado del HUD sobre el arte; de noche baja a luz de luna fría y con nube o lluvia pierde
intensidad, en la misma dirección que el terreno. El valor está acotado a `[0.25, 1.0]` por
canal para que las siluetas sigan legibles y no se invierta el color de jugador.

## Verificación

En una máquina con Godot 4.8 stable:

```
cd game
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://scripts/tools/check_architecture.gd
```

**Límite de esta sesión:** el equipo donde se hizo este cambio no tiene Godot instalado, así
que la suite y las capturas no se ejecutaron localmente. La CI de GitHub (`.github/workflows/ci.yml`)
ejecuta importación, arquitectura, suite completa y pruebas ENet sobre cada pull request; el
resultado de esa ejecución es la verificación pendiente antes de dar el paso por terminado.
