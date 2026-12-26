# CRONOS: Ecos de la Civilización — Documentación, código y prompt maestro

Repositorio de un juego de estrategia en tiempo real (RTS) inspirado en **Age of Empires II**, desarrollado en **Godot 4.x**, con **15 eras** que van desde los cavernícolas hasta la actualidad, **más de 20 civilizaciones** con tropas y edificios propios, y **multijugador LAN y online**.

Contiene la especificación completa y el proyecto jugable en [`game/`](game/), además del **prompt maestro** que se le entrega a un agente de IA (o a un equipo humano) para continuar el desarrollo **paso a paso**.

## Qué hay aquí

| Archivo | Contenido |
|---|---|
| [`PROMPT_MAESTRO.md`](PROMPT_MAESTRO.md) | El prompt completo. Es el documento que se pega en el agente de IA. Contiene visión, alcance, eras, civilizaciones, mecánicas, arquitectura, multijugador, arte, plan por fases y criterios de aceptación. |
| [`docs/00_como_usar_este_repo.md`](docs/00_como_usar_este_repo.md) | Cómo usar el prompt, en qué orden leer, cómo iterar con el agente. |
| [`docs/01_vision_y_pilares.md`](docs/01_vision_y_pilares.md) | Visión de producto ampliada, pilares de diseño, referencias y anti-referencias. |
| [`docs/02_las_15_eras.md`](docs/02_las_15_eras.md) | Anexo A: las 15 eras con sus edificios, unidades, tecnologías y recursos desbloqueados. |
| [`docs/03_civilizaciones.md`](docs/03_civilizaciones.md) | Anexo B: las 24 civilizaciones con bonificaciones, unidades únicas, edificios únicos, árbol de tecnologías y regla de extinción. |
| [`docs/04_mecanicas_nucleo.md`](docs/04_mecanicas_nucleo.md) | Anexo C: economía, combate, contra-sistema, asedios, niebla de guerra, formaciones. |
| [`docs/05_arquitectura_godot.md`](docs/05_arquitectura_godot.md) | Anexo D: arquitectura técnica, estructura de carpetas, sistemas, datos, rendimiento. |
| [`docs/06_multijugador.md`](docs/06_multijugador.md) | Anexo E: LAN, online, servidor dedicado, relé, NAT, sincronización, anti-desincronización. |
| [`docs/07_plan_de_implementacion.md`](docs/07_plan_de_implementacion.md) | Anexo F: plan por fases con tareas, entregables y criterios de aceptación. |
| [`docs/08_graficos_arte_audio.md`](docs/08_graficos_arte_audio.md) | Anexo G: pipeline gráfico, estilo visual, LOD, audio, interfaz. |
| [`docs/09_ia_y_balance.md`](docs/09_ia_y_balance.md) | Anexo H: IA de jugador, dificultades, balance, simulación de partidas. |
| [`docs/10_pruebas_y_calidad.md`](docs/10_pruebas_y_calidad.md) | Anexo I: pruebas, rendimiento, CI, criterios de terminado. |
| [`docs/11_apendices_tablas.md`](docs/11_apendices_tablas.md) | Anexo J: tablas de referencia rápida, glosario, decisiones abiertas. |
| [`docs/12_red_y_conectividad.md`](docs/12_red_y_conectividad.md) | Red y conectividad. |
| [`docs/13_manual_jugador_red_modding.md`](docs/13_manual_jugador_red_modding.md) | Manual de jugador, red y modding: cómo jugar, montar una partida en red y cambiar los datos del juego. |
| [`docs/17_direccion_visual_realista.md`](docs/17_direccion_visual_realista.md) | Norma visual vigente: referencia, materiales PBR, pipeline, licencias y criterios de aceptación. |
| [`docs/18_presets_graficos.md`](docs/18_presets_graficos.md) | Presets Bajo/Medio/Alto/Ultra, parámetros aplicados y presupuesto de memoria y texturas. |
| [`docs/decisiones/`](docs/decisiones/) | Registros de decisiones de arquitectura (ADR): motor, pruebas, y las que vengan. |
| [`docs/29_prompt_fase_grafica.md`](docs/29_prompt_fase_grafica.md) | Prompt de fase única para ejecutar el cierre gráfico completo (fase 14) de forma autónoma. |
| [`docs/35_pipeline_sprites_horneados.md`](docs/35_pipeline_sprites_horneados.md) | Pipeline de sprites horneados: cómo convertir un modelo en sprites direccionales y activarlos en el juego. |
| [`docs/36_especificacion_modelado_unidad_01.md`](docs/36_especificacion_modelado_unidad_01.md) | Especificación de modelado de la primera unidad completa: proporciones, materiales, animaciones y criterios de aceptación. |
| [`docs/37_prompt_arte_completo.md`](docs/37_prompt_arte_completo.md) | Prompt maestro para producir con arte horneado todas las unidades y edificios del juego, una pieza por sesión. |
| [`docs/arte/registro_sprites.md`](docs/arte/registro_sprites.md) | Registro de las 105 piezas de arte, con su orden, estado y evidencia. |
| [`game/`](game/) | Proyecto de Godot 4.8 con el código del juego. Ver [`game/README.md`](game/README.md) para comandos. |

## Cómo empezar

1. Lee [`docs/00_como_usar_este_repo.md`](docs/00_como_usar_este_repo.md).
2. Pega el contenido completo de [`PROMPT_MAESTRO.md`](PROMPT_MAESTRO.md) en el agente de IA que vaya a programar el juego, adjuntando los anexos de `docs/`.
3. Trabaja fase por fase. No se pasa a la siguiente fase hasta que la anterior cumpla sus criterios de aceptación.

## Estado

Especificación v1.0 completa, **fases 0 a 12 cerradas** y **fase 14 cerrada** (cierre gráfico realista): el proyecto de Godot 4.8 vive en `game/` con el
núcleo determinista, el mapa jugable, la economía, el combate con niebla de guerra, las quince eras y
tecnologías, las veinticuatro civilizaciones con extinción y legado, el multijugador ENet con reconexión,
la IA determinista con cinco dificultades, la capa online con servidor dedicado y relay, la interfaz
accesible y localizada, la campaña con tutorial y editor de mapas, y el arte generado por código.

La **fase 13 sigue abierta** y su detalle está en [`docs/progreso/fase_13.md`](docs/progreso/fase_13.md).
El banco de 8 partidas a 20000 ticks sobre mapa 48 (semillas desde 700000) ya registra 4 victorias por eliminación (primera en el tick 8417) y 4 tablas por bajas (ver docs/mediciones/banco_bloque_a/);
falta equilibrar el balance (el jugador 2 ganó 6 de 8 partidas), medir el tiempo de cuadro en una GPU real y cerrar el salto gráfico y el empaquetado final.
El 24 de diciembre se corrigieron dos defectos críticos que congelaban la IA: los aldeanos que agotaban
un nodo con carga encima quedaban parados para siempre, y el ejército se quedaba en dos unidades porque
la IA insistía en una unidad de legado que no podía pagar. Ambos están corregidos, con prueba de
regresión y medidos; la IA ya combate y el banco ya resuelve la mitad de las partidas por eliminación.

El cierre gráfico de la fase 14 está documentado en [`docs/progreso/fase_14.md`](docs/progreso/fase_14.md)
—recorrido paso a paso con sus medidas— y en
[`docs/progreso/fase_14_entregado.md`](docs/progreso/fase_14_entregado.md). Deja dos límites declarados: la
niebla volumétrica y el SDFGI de Alto y Ultra no se pueden ver sin GPU, y no hay parrilla de capturas por bioma,
preset y era.

La suite suma 2443 comprobaciones sin fallos (108,1 s medidos el 25 de diciembre de 2026 con Godot 4.8
stable) y la comprobación de arquitectura cubre 16 archivos de la simulación. El estado completo, los comandos de verificación y lo que queda están en
[`docs/estado_y_continuacion.md`](docs/estado_y_continuacion.md). La instrucción vigente para cerrar el
proyecto es el [prompt de continuación hasta terminar](docs/28_prompt_continuacion_hasta_terminar.md); el
[prompt de fase única del cierre gráfico](docs/29_prompt_fase_grafica.md) aísla la fase 14 para ejecutarla
de principio a fin sin depender de las demás.

## Licencia

El código y la documentación se distribuyen bajo la licencia MIT. Consulta [`LICENSE`](LICENSE).

## Verificar el código

```bash
cd game
godot --headless --import
godot --headless --script res://tests/run_tests.gd
```
