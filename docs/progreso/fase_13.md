# Fase 13 — Balance y lanzamiento (abierta)

Estado: abierta. De las tres condiciones de aceptación del plan, dos están
demostradas con medidas y una no. El detalle está al final, en «Estado de las
condiciones de aceptación».

Todo lo que sigue se midió en esta máquina el 24 de diciembre de 2026, con Godot
4.8 stable en `/home/user/workspace/godot/Godot_v4.8-stable_linux.x86_64`, sobre
el proyecto de `game/`.

## Punto de partida medido

Antes de tocar nada se ejecutó la suite completa, la comprobación de arquitectura
y los bancos de prueba.

- Suite: 1951 comprobaciones, 0 fallos, 85104 ms.
- Arquitectura: `OK — sin violaciones arquitectónicas`, 16 archivos en `res://scripts/sim`.
- Banco de balance, 2 partidas de 9000 ticks: todas «tablas», era 1 en los dos
  bandos, sin ataques, sin edificio militar, 12 aldeanos por bando y recursos
  finales de 260 y 468. La economía rendía mucho menos de lo que permite la
  mecánica de recolección.

## Ajustes justificados, con medida antes y después

### Unidades que se llevaban su edificio

El banco nuevo midió que el centro urbano del jugador 1 se movía de (14,10) a
(43,2) entre los ticks 200 y 300, a 3 y 4 celdas por tick, sin ninguna orden y
con velocidad 0. La causa: `GameState.spawn_entity` guardaba la referencia
`FixedVec2` que recibía, y `production_system.gd` le pasaba `building.position`.
Como `FixedVec2` es `RefCounted`, la unidad nueva y su centro urbano compartían
el mismo vector: cada unidad entrenada arrastraba el edificio al caminar.

Corrección: `spawn_entity` copia posición y velocidad.

### Unidades que nacían dentro del edificio

Al corregir lo anterior apareció un segundo defecto, que estaba tapado por el
primero: la unidad nacía en el centro del edificio, cuyas celdas están ocupadas,
así que no podía trazar ninguna ruta para salir. Corrección: `spawner.gd` busca
en anillos deterministas la celda transitable más cercana y coloca allí la unidad.

Efecto medido, con las mismas semillas y 9000 ticks:

| Medida | Antes | Después |
|---|---|---|
| Recursos del jugador 1 (semilla 700000) | 260 | 1364 |
| Recursos del jugador 2 (semilla 700000) | 468 | 1806 |
| Comida del jugador 2 (semilla 707919) | 48 | 1428 |

La prueba `game/tests/test_spawn_ownership.gd` entrena un aldeano de verdad, lo
aleja y comprueba que el centro urbano no se movió y que la unidad tiene su
propio vector de posición.

### Reparto de recolección por era

`_era_gather_plan` hace que, mientras la IA ahorra para la era, el reparto de
aldeanos apunte a lo que falta. La prueba de economía de `test_ai.gd` se reescribió
para medir recolección por nodos agotados en vez de por el saldo del jugador: un
jugador que invierte puede tener menos saldo aunque esté recolectando.

También se midió, y se descartó, una hipótesis de trabajo: el oro se quedaba
clavado en los 50 iniciales. Un sondeo aislado con un aldeano por recurso
demostró que recolectar oro funciona (24 unidades cada 500 ticks), y la lectura
de los datos aclaró que la era 1 solo cuesta comida y madera
(`era_1.advance_cost = {food 800, wood 250}`), así que el reparto no asigna oro y
el saldo quieto es correcto, no un fallo. Los dos cambios de reparto que se
probaron para «arreglarlo» se revirtieron al medir que no mejoraban nada.

## Simulaciones masivas de balance

Banco: `game/scripts/tools/balance_sim.gd`, que ejecuta `BalanceMatch` —la misma
ruta de código que usa la suite—. 6 partidas, semillas 700000 a 739595, 9000
ticks, mapa 48, dificultad normal para los dos bandos, 243499 ms en total. Los
datos completos están en `docs/progreso/fase_13_balance.csv`.

| semilla | civ 1 | civ 2 | resultado | era 1 | era 2 | tick era 2 (j1) | tick era 2 (j2) | 1er ataque (j2) | aldeanos | ociosos máx | recursos 1 | recursos 2 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 700000 | egipcios | romanos | tablas | 1 | 1 | 0 | 0 | 0 | 12 / 12 | 1 / 9 | 1364 | 1806 |
| 707919 | romanos | griegos | tablas | 1 | 1 | 0 | 0 | 0 | 12 / 12 | 1 / 1 | 1674 | 468 |
| 715838 | griegos | chinos | tablas | 1 | 2 | 0 | 4431 | 0 | 12 / 12 | 1 / 10 | 468 | 1740 |
| 723757 | chinos | mayas | tablas | 2 | 2 | 6351 | 6351 | 0 | 12 / 12 | 1 / 10 | 888 | 2462 |
| 731676 | mayas | mongoles | tablas | 2 | 2 | 6531 | 5131 | 0 | 12 / 12 | 9 / 6 | 2558 | 1446 |
| 739595 | mongoles | japoneses | tablas | 2 | 2 | 4151 | 7931 | 7641 | 12 / 12 | 8 / 11 | 2474 | 1032 |

Lo que estos números dicen:

- **Ninguna partida se resuelve** en 9000 ticks: 6 de 6 «tablas». La duración
  medida es el tope del banco, no una duración natural. El porcentaje de victoria
  por civilización y por emparejamiento no se puede calcular con 0 victorias; con
  6 partidas y 0 resoluciones, el dato es «sin ganador en el 100 % de la muestra».
- **La era 2 se alcanza en 4 de 6 partidas**, entre los ticks 4151 y 7931, lo que
  demuestra que el avance de era funciona y depende de la semilla.
- **Hubo un primer ataque**, en la semilla 739595, en el tick 7641. Es el único.
- **El primer edificio militar es 0 en las 6 partidas y siempre valdrá 0** con
  los datos actuales: el único edificio con `trains` no vacío es `centro_urbano`,
  y `casa` no entrena nada. La prueba `test_balance.gd` fija esta comprobación
  para que el dato no se lea como un fallo de medición.
- **Los aldeanos ociosos** oscilan entre 1 y 11 por bando. Es el indicador que
  destapó el defecto descrito más abajo.

## Perfilado final

Herramienta nueva: `game/scripts/tools/profile_sim.gd`, que mide memoria, tiempos
de carga, coste por tick y coste de cada sistema por separado sobre una partida
real de 8 jugadores con IA en mapa 96.

Comando y resultados (4000 ticks, 195 entidades al final):

```
godot --headless --path game --script res://scripts/tools/profile_sim.gd -- --jugadores=8 --mapa=96 --ticks=4000
```

- Memoria en reposo: 50153252 bytes. En partida: 51461440 bytes (delta 1308188).
- Carga de datos: 0.68 ms (24 civilizaciones, 53 unidades, 26 edificios).
- Construcción de la partida: 31.80 ms.
- Coste total: 12029 µs/tick, es decir **12.03 ms/tick** frente al presupuesto de
  **50 ms/tick** de 20 Hz. Margen: 4.1 veces.
- Reparto por sistema: recolección 4331.5 µs/tick (36.0 %), movimiento 3528.9
  (29.3 %), visión 600.5 (5.0 %), combate 110.2 (0.9 %), producción 8.6 (0.1 %),
  eras 5.2 (0.0 %), investigación 4.8 (0.0 %). Comandos y cola: 275 µs/tick. La
  suma de sistemas es el 71.4 % del total; el resto es el despacho del bucle, el
  reloj y el hash.

### Tiempo de cuadro con renderizado por software

- Banco de render, 400 objetos, caso `unidades`, LOD 0, 1280x720 bajo Xvfb con
  llvmpipe: **210.42 ms por cuadro (4.8 cuadros por segundo)**. Este número
  sustituye a una medida anterior de 23.09 ms que era falsa: la cámara del banco
  lanzaba un error (`Node not inside tree`) y quedaba sin orientar, así que
  dibujaba el horizonte y no la escena. El error está corregido y la medida
  buena es la de 210.42 ms.
- Partida real, `scenes/main/main.tscn` con `--print-fps`, 1280x720 bajo Xvfb:
  **3 a 4 cuadros por segundo (250 a 333 ms por cuadro)**.

Estos dos números son de **renderizado por software** (Mesa llvmpipe sobre CPU).
No se midió el rendimiento en una GPU real porque esta máquina no tiene: el
tiempo de cuadro con hardware queda, por tanto, sin medir, y no se puede afirmar
que se cumpla ningún objetivo de cuadros por segundo en un equipo de jugador.

## Pruebas de regresión y de larga duración

Herramienta nueva: `game/scripts/tools/soak_test.gd`. Dos ejecuciones idénticas de
40000 ticks (2000 segundos de juego), 4 jugadores con IA, mapa 64, muestreo cada
2000 ticks. Comando:

```
godot --headless --path game --script res://scripts/tools/soak_test.gd -- --ticks=40000 --jugadores=4 --mapa=64 --repeticiones=2
```

- **Hash estable:** las dos ejecuciones terminan con el mismo hash. Reproducible.
- **Memoria plana:** 125158 ms y 125592 ms de duración (3.13 y 3.14 ms/tick); la
  memoria pasa de 48.8 a 48.6 MB, con un delta de −21692 y −21716 bytes. No hay
  crecimiento: no hay fuga.
- **Combate real a largo plazo:** las entidades bajan de 96 a 40 entre los ticks
  28000 y 40000, lo que significa que hay unidades muriendo en combate. A 9000
  ticks no se ve porque la partida aún no ha llegado ahí.
- **Defecto abierto, medido y reproducible:** en tramos de 2000 ticks la IA deja
  entre 23 y 39 aldeanos parados sin emitir ni una orden, en los tramos 4, 8, 10,
  11 y 12 de las dos ejecuciones. Es el hallazgo más serio de la fase y la causa
  más probable de que las partidas del banco no se resuelvan.

Qué se descartó con medidas, para no dejarlo como una suposición:

- **No es falta de recursos conocidos, al menos al principio.** Un sondeo sobre la
  misma semilla y configuración, detenido en el tick 9000, encontró 8 aldeanos
  ociosos, los 8 con un objetivo de recolección válido y con 19 nodos de recurso
  conocidos y con existencias. El bloqueo aparece más tarde: entre los ticks 14000
  y 20000 ya hay 39 aldeanos parados.
- **No se arregla mandándolos a explorar.** Se implementó que un aldeano sin
  recurso conocido caminase a la celda sin explorar más cercana, reutilizando el
  ayudante determinista que ya usa el explorador. Medido con la prueba de larga
  duración: los mismos 23 y 39 aldeanos ociosos y los mismos tramos sin órdenes.
  El cambio se revirtió al no mejorar nada.

La causa queda, por tanto, sin determinar. Lo medido es el síntoma: aldeanos
parados y cero órdenes emitidas durante miles de ticks.

### Clasificación de los avisos de consola

- `ERROR: Parse JSON failed. Error at line 0: Expected key` (2 veces en la suite):
  **no crítico y deliberado**. Lo producen las pruebas negativas de campaña y de
  editor de mapas, que dan a propósito un JSON malformado para comprobar que el
  juego lo diagnostica en vez de caerse.
- `WARNING: N ObjectDB instances were leaked at exit`: **no crítico**. Aparece al
  cerrar procesos que crean nodos sueltos en pruebas y herramientas; no afecta a
  la partida, que no filtra memoria (ver la prueba de larga duración, con delta
  negativo).
- `Comando rechazado en tick N: tipo T, jugador J`: **no crítico, sin causa
  investigada**. Es un aviso, no un error: el comando programado dejó de ser
  válido antes de su tick y se descarta. Se observó de forma esporádica en el
  banco de simulación. No se investigó más allá de comprobar que la partida sigue
  y el hash se mantiene reproducible.
- Avisos de audio (`ALSA`, `ERR_CANT_OPEN`, `wasapi`) bajo Xvfb y Wine: **no
  críticos y del entorno**, no del juego. No hay tarjeta de sonido en la máquina;
  Godot cae al driver mudo.
- `WARNING: Failed to get SDR white level` bajo Wine: **no crítico y del
  entorno**; afecta solo al brillo HDR en un escritorio Windows emulado.

## Empaquetado Windows y Linux

Detalle completo, con hashes y comandos, en
[`docs/progreso/fase_13_empaquetado.md`](fase_13_empaquetado.md). Resumen medido:

- Plantillas de exportación de Godot 4.8 descargadas y verificadas por SHA512
  contra el `SHA512-SUMS.txt` oficial antes de instalarlas.
- `build/CRONOS-linux.zip` (30994721 bytes) y `build/CRONOS-windows.zip`
  (38087067 bytes) generados con los presets existentes. `build/` no se versiona.
- El paquete excluye las pruebas: 291 archivos empaquetados, 0 de `res://tests/`.
- El binario de Linux arranca bajo Xvfb y dibuja el menú:
  `docs/capturas/fase13_binario_linux.png`.
- El binario de Windows arranca bajo Wine (compilación portable verificada por
  SHA256) y dibuja el menú:
  `docs/capturas/fase13_binario_windows_wine.png`. No se probó en Windows real.

## Documentación de jugador, red y modding

Documento nuevo: `docs/13_manual_jugador_red_modding.md`, enlazado desde
`README.md` y desde `docs/00_como_usar_este_repo.md`.

La prueba `game/tests/test_docs_guia.gd` audita el documento contra el código en
cada ejecución de la suite: comprueba que existen las rutas `res://` citadas, que
cada opción de línea de comandos documentada aparece en los scripts, que los
símbolos citados (`validate_all`, `_define_units`, `_define_buildings`,
`_define_eras`, `_define_techs`, `_define_civilizations`, `DEFAULT_PORT`) existen,
y que el documento está enlazado desde los dos índices.

## Estado final de la suite y la arquitectura

- Suite completa: **1965 comprobaciones, 0 fallos, 85253 ms** (1951 antes de esta
  fase; las 14 nuevas son la auditoría de la guía).
- Arquitectura: `OK — sin violaciones arquitectónicas` sobre 16 archivos.

## Estado de las condiciones de aceptación

1. **Todas las pruebas pasan: cumplida.** 1965 comprobaciones, 0 fallos, y la
   comprobación de arquitectura sin violaciones.
2. **Sin errores críticos conocidos: no cumplida.** Queda un defecto crítico
   medido y reproducible: la IA deja entre 23 y 39 aldeanos sin trabajar y no
   emite órdenes durante miles de ticks, lo que probablemente explica que 6 de 6
   partidas del banco terminen en tablas. Un juego cuya IA se detiene no está
   listo para lanzarse.
3. **Rendimiento objetivo cumplido: no demostrada.** La simulación sí cumple de
   sobra (12.03 ms/tick frente a 50 ms/tick), pero el tiempo de cuadro solo se
   midió con renderizado por software (3 a 4 cuadros por segundo en partida real,
   210.42 ms por cuadro en el banco de 400 objetos). Sin GPU en esta máquina, el
   objetivo de cuadros por segundo en hardware no se puede medir, y por tanto no
   se puede dar por cumplido.

Por eso la fase queda **abierta**. Lo que falta para cerrarla:

- Corregir el bloqueo de la IA con aldeanos ociosos (exploración o reasignación
  cuando se agotan los nodos conocidos) y volver a medir el banco completo.
- Repetir las simulaciones masivas hasta que haya partidas con ganador, para poder
  dar porcentajes de victoria por civilización, dificultad y emparejamiento, y
  duración media con desviación.
- Medir el tiempo de cuadro en una GPU real.
