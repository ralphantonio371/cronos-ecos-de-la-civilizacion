# Fase 14 — Estado verificado de lo entregado

Qué es este documento: la revisión de cierre de **todo lo entregado hasta ahora** de la fase 14, paso por paso,
con su evidencia medida y con lo que falta dicho sin adornos. El detalle de cómo se hizo cada paso está en
`docs/progreso/fase_14.md`. La instrucción de trabajo es `docs/29_prompt_fase_grafica.md`.

Todo lo que sigue se midió en esta máquina con Godot 4.8 stable
(`4.8.stable.official.6b1d9928d`) sobre el proyecto de `game/`, **sin GPU**: el render se ejecuta con
`--rendering-driver opengl3` sobre `xvfb-run`, con Mesa llvmpipe. Es renderizado por software y así se declara; en
este documento no hay ni un número que sea un FPS de GPU real.

## Alcance: los diez pasos del prompt

El prompt de la fase tiene diez pasos (S1 a S10) y **están entregados y verificados los diez**. La fase quedó
cerrada el 25 de diciembre de 2026; los límites que quedan —niebla volumétrica sin GPU y la parrilla de capturas
por bioma, preset y era— están declarados al final, en «Lo que la fase deja declarado». Los pasos del prompt S6 se partieron
en tres entregas en el diario (`S6`, `S7` y `S8` de `docs/progreso/fase_14.md`) porque el trabajo daba para tres
commits; la iluminación es el paso S7 del prompt y va como `S9` en el diario.

| Paso del prompt | Entrega en el diario | Qué quedó hecho | Evidencia | Medida | Estado |
| --- | --- | --- | --- | --- | --- |
| S1 | S1 | Norma visual escrita y conflicto documental resuelto: una sola definición de la dirección visual | `docs/17_direccion_visual_realista.md` | — | Cerrado |
| S2 | S2 | Validador de assets, manifiesto del arte y herramienta de línea de comandos; cada pieza con receta, semilla y licencia | `game/scripts/presentation/asset_validator.gd`, `asset_manifest.gd`, `game/scripts/tools/validate_assets.gd`, `docs/creditos_assets.md` | 28 entradas, `RESULTADO: OK — todo el arte cumple la norma`, 149,3 MB estimados en preset alto | Cerrado |
| S3 | S3 | Materiales PBR generados por código: albedo, normal, rugosidad y oclusión por material | `docs/capturas/fase_14/s3_materiales.png` | brillo 0,3849, desviación 0,1671 | Cerrado |
| S4 | S4 | Terreno con splatmapping, con antes y después sobre el mismo mapa | `s4_terreno.png`, `s4_terreno_antes.png`, `s4_terreno_despues.png`, `s4_terreno_cerca.png`, `s4_materiales.png` | brillo 0,3273, desviación 0,1251 | Cerrado |
| S5 | S5 | Agua con oleaje por tick y vegetación con viento | `s5_agua.png`, `s5_vegetacion.png` | agua 0,3815 / 0,1041 · vegetación 0,3998 / 0,0992 | Cerrado |
| S6 | S6, S7 y S8 | Figura humana en los cinco roles, cuerpo articulado con paso y golpe, caballo y jinete, máquina de asedio con ruedas y brazo, costa que sube a la playa y banderín ondeando en los edificios | `s6_unidades.png`, `s6_agua.png`, `s6_vegetacion.png`, `s6_decoracion.png`, `s7_animacion.png`, `s7_agua.png`, `s7_vegetacion.png`, `s8_animacion_roles.png`, `s8_banderin.png` | unidades 0,5053 · agua 0,5671 · vegetación 0,3944 · decoración 0,4965 · animación 0,5014 · roles 0,4912 · banderín 0,4793 | Cerrado |
| S7 | S9 | Iluminación, atmósfera y postproceso: ciclo de día atado al tick, cielo según hora y tiempo, sombra suave y postproceso suave por preset, atmósfera de la era aplicada de verdad | `s9_amanecer.png`, `s9_mediodia.png`, `s9_atardecer.png`, `s9_noche.png`, `s9_lluvia.png` | 0,3418 · 0,5717 · 0,2961 · 0,1023 · 0,5392 | Cerrado |
| S8 | S10 | Efectos de batalla: huellas persistentes con límite y reciclaje determinista, polvo, impactos, fuego y humo por partículas, proyectiles visuales de arquero y cráteres de derrumbe; todo reducible en Bajo sin perder información de juego y sin tocar la simulación | `game/scripts/presentation/effects_ledger.gd`, `battle_effects.gd`, `game/tests/test_effects.gd`, `s8_batalla_antes.png`, `s8_batalla_despues.png` | antes 0,5670 / 0,0875 · después 0,5646 / 0,0918 · 5 huellas de 40 · 116 golpes y 5 bajas en 700 ticks | Cerrado |
| S9 | S11 | Legibilidad, accesibilidad y HUD sobre el arte nuevo: contraste de todo el HUD medido contra el arte real, panel oscuro tras la ayuda que fallaba, captura del HUD montado y solape de siluetas por rol medido a tres distancias de cámara | `game/scripts/tools/audit_hud_over_art.gd`, `audit_zoom_roles.gd`, `game_hud.gd`, `model_library.gd`, `s9_hud.png`, `s9_siluetas_zoom.png` | 15 textos y 60 mediciones de contraste, peor 8,26:1 · ayuda de 2,01:1 a 8,26:1 · solape por rol 0,776 a distancia 44 y 0,775 a 12 · siluetas de la era 12 de 0,661 a 0,537 | Cerrado |
| S10 | S12 | Cierre documental y verificación final: cráteres de derrumbe que faltaban en la lista de terminado, recorrido completo de la fase, bloques D a I del registro en su estado real, estado del proyecto y README actualizados | `battle_effects.gd`, `test_effects.gd`, `docs/progreso/fase_14.md`, `docs/progreso/cierre_total.md`, `docs/estado_y_continuacion.md`, `README.md` | 33 comprobaciones en la prueba de efectos · suite 2443 · 11 puntos de la definición de terminado comprobados uno a uno, 10 cumplidos y 1 parcial declarado | Cerrado |

Las 26 capturas viven en `docs/capturas/fase_14/`, todas generadas por el propio juego con
`game/scripts/tools/capture_graphics.gd`. Ninguna está retocada a mano.

## Verificación de la revisión de cierre

Medido el 25 de diciembre de 2026 con los comandos de la última sección:

- Suite completa: **2443 comprobaciones, 0 fallos, 108113 ms**.
- Arquitectura: **OK — sin violaciones arquitectónicas** sobre los 16 archivos de `res://scripts/sim`.
- Auditoría de siluetas: **OK**. Unidades con geometría real: 15 de 15. Peor solape de roles en la era 12: 0,537
  entre civil e infantería, con límite 0,80; en la era 5, 0,573.
- Auditoría de HUD sobre arte: **15 textos y 60 mediciones de contraste**, peor 8,26:1, `OK`.
- Auditoría de siluetas por rol sobre capturas: **OK**, 0,776 de solape a distancia 44 y 0,775 a distancia 12.
- Validador de assets: **28 entradas, `RESULTADO: OK — todo el arte cumple la norma`**.
- Banco de render por software, caso `unidades` sin LOD con 400 objetos: **472,30 ms por cuadro**.

## Qué se corrigió en esta revisión

Se revisaron las capturas de la fase una por una buscando defectos, no impresiones. Resultado: un defecto real, y estaba
en el encuadre de una toma, no en el motor. La captura de agua de S7 metía una roca de decoración pegada al
objetivo y se veía como un manchón gris borroso en la esquina, que impedía juzgar la orla de espuma y la playa.
La cámara se reencuadró —más cerca y más baja, con el agua en el primer plano— y la toma se volvió a medir: su
brillo medio pasa de 0,3822 a 0,5671 por el encuadre nuevo, no por un cambio en el agua. Está anotado en
`docs/progreso/fase_14.md` junto a la tabla de esa entrega.

El borde azul claro que se ve en el contorno de la isla en las tomas amplias no es un defecto: es la orla de
espuma del agua en el borde del mapa vista en escorzo, la misma que rodea el lago, y ya estaba en las capturas
que diste por buenas.

## Lo que esta máquina no puede cerrar

No es trabajo a medias: es lo que no se puede medir ni ver sin hardware que aquí no hay, o decisiones de diseño
ya tomadas y documentadas. Se dice para que nadie confunda «no verificado» con «hecho».

- **Sin GPU no hay FPS real.** Los 472,30 ms por cuadro del banco son llvmpipe dibujando por software. Ningún
  número de este proyecto afirma qué rendimiento tendrá en una tarjeta gráfica de verdad.
- **Niebla volumétrica y SDFGI/SSIL no se pueden ver aquí.** El renderizador de compatibilidad no los tiene. Están
  configurados en los presets Alto y Ultra y no hay captura que los enseñe.
- **El coste en GPU de la sombra suave no se puede medir aquí.** Está configurada por preset con sus valores; su
  precio en una GPU real queda por medir en una máquina que tenga una.
- **No hay partículas de lluvia.** La precipitación es un número que mueve la niebla y apaga el sol, y en la toma de
  lluvia se ve cielo cubierto y luz plana, no gotas. Los efectos de la fase —fuego, humo, polvo, impactos,
  proyectiles, cráteres y huellas— son de batalla y de derrumbe, no de clima: la lluvia como partículas no entró en
  el alcance de ningún paso del prompt.
- **La noche y la duración del día son estilizadas.** El ambiente sube de noche más de lo que subiría en la
  realidad, porque la prioridad era que el mapa se pudiera jugar, y el día dura doce minutos de partida porque no
  depende de ninguna fecha del juego.
- **La fidelidad artística tiene el techo del proyecto.** No hay ni una malla importada ni una textura de artista:
  todo sale de primitivas y de texturas generadas por código, que es la norma del proyecto. La figura humana se lee
  como figura humana articulada, no como un modelo escaneado.

## Lo que la fase deja declarado

No queda ningún paso de la fase 14 sin hacer. Lo que queda son límites declarados, y son estos:

- **Niebla volumétrica y SDFGI de Alto y Ultra.** Configurados, sin poder verse ni medirse en esta máquina: el
  renderizador de compatibilidad no los tiene. Necesita una GPU con Forward+ para cerrarse.
- **Parrilla de capturas por bioma, preset y era.** La fase tiene 26 capturas comparativas —por hora del día, por
  clima, por rol, de terreno, agua y vegetación, de edificios, del HUD y antes y después de una batalla—, pero no
  una por cada bioma, ni una comparación de presets en imagen, ni una por cada era. Punto 9 de la definición de
  terminado, en parcial y así declarado en `docs/progreso/fase_14.md`.
- **FPS real.** Todo el render de la fase se midió por software con llvmpipe. Ningún número de este documento es
  un FPS de GPU real.

## Cómo comprobarlo

```bash
cd game
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://scripts/tools/check_architecture.gd
godot --headless --path . --script res://scripts/tools/audit_silhouette.gd
godot --headless --path . --script res://scripts/tools/validate_assets.gd
xvfb-run -a godot --path . --rendering-driver opengl3 \
  --script res://scripts/tools/capture_graphics.gd -- --caso=iluminacion --tick=7200 --nombre=s9_mediodia
```

La suite imprime `Comprobaciones: N | Fallos: N | Tiempo: X ms` y después `RESULTADO: OK`. Las capturas se escriben
en `docs/capturas/fase_14/` y cada una imprime su brillo medio y su desviación.
