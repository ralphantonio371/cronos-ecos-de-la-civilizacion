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
| [`docs/13_manual_jugador_red_modding.md`](docs/13_manual_jugador_red_modding.md) | Manual de jugador, red y modding: cómo jugar, montar una partida en red y cambiar los datos del juego. |
| [`docs/decisiones/`](docs/decisiones/) | Registros de decisiones de arquitectura (ADR): motor, pruebas, y las que vengan. |
| [`game/`](game/) | Proyecto de Godot 4.8 con el código del juego. Ver [`game/README.md`](game/README.md) para comandos. |

## Cómo empezar

1. Lee [`docs/00_como_usar_este_repo.md`](docs/00_como_usar_este_repo.md).
2. Pega el contenido completo de [`PROMPT_MAESTRO.md`](PROMPT_MAESTRO.md) en el agente de IA que vaya a programar el juego, adjuntando los anexos de `docs/`.
3. Trabaja fase por fase. No se pasa a la siguiente fase hasta que la anterior cumpla sus criterios de aceptación.

## Estado

Especificación v1.0 completa y Fases 0, 1, 2, 3, 4, 5 y 6 ejecutadas: el proyecto de Godot 4.8 existe en `game/`, con el
núcleo determinista, el mapa jugable (terreno procedural, pathfinding A*, movimiento con colisión, cámara de
RTS, selección y órdenes), la economía (recolección, entrega, población y producción de unidades), el combate
(daño con bonificadores y veterania, muerte, niebla de guerra, minimapa y órdenes de ataque), las eras y
tecnologías (quince eras, avance con requisito y cancelación, árbol tecnológico con dependencias y efectos
rastreables) y las civilizaciones (veinticuatro culturas con bonificaciones, unidades y edificios únicos, regla
de extinción y Condición de Legado) cubiertos por pruebas que corren en CI. Las fases 7 a 9 están completadas:
el núcleo de red (paquetes binarios, bloqueo determinista, detección de desincronización, sala de espera,
descubrimiento en red local, partida sobre ENet entre procesos y reconexión), la IA determinista con cinco
dificultades sin trampas, y la capa online (contraseña de sala, apertura de puerto UPnP, diagnóstico de
conectividad, servidor dedicado sin ventana y relay con límite de ancho de banda). El detalle de cada fase queda
en [`docs/progreso/`](docs/progreso/) y la guía de red en
[`docs/12_red_y_conectividad.md`](docs/12_red_y_conectividad.md).

También está registrado el [prompt maestro de jugabilidad](docs/25_prompt_maestro_jugabilidad.md), que amplía el
alcance con partidas de 1v1 a 8v8, IA por dificultades, mapas y recalibración de balance, y se ejecutará después
de cerrar las fases base.

## Licencia

El código y la documentación se distribuyen bajo la licencia MIT. Consulta [`LICENSE`](LICENSE).

## Verificar el código

```bash
cd game
godot --headless --import
godot --headless --script res://tests/run_tests.gd
```
