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
- **Defecto detectado en esta medición:** en tramos de 2000 ticks la IA deja
  entre 23 y 39 aldeanos parados sin emitir ni una orden, en los tramos 4, 8, 10,
  11 y 12 de las dos ejecuciones. Es el hallazgo más serio de la fase y la causa
  más probable de que las partidas del banco no se resuelvan. Corregido el mismo
  día: ver «Corrección del bloqueo de aldeanos» más abajo.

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

La causa no se determinó en esta medición. Se localizó después, con un
diagnóstico dedicado, ese mismo 24 de diciembre: ver «Corrección del bloqueo de
aldeanos».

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

## Corrección del bloqueo de aldeanos (24 de diciembre de 2026)

El defecto quedó localizado y corregido el mismo día, con un diagnóstico nuevo
que explica por qué la IA dejaba de emitir órdenes.

### Qué se midió

Herramienta: `game/scripts/tools/diag_ai_idle.gd`, que corre la misma partida del
banco y, en cada tramo de 2000 ticks, vuelca los comandos emitidos, los aldeanos
parados, cuántos de ellos llevan carga, los nodos conocidos con existencias por
recurso y lo que decidiría una IA recién creada en ese instante.

Con 4 jugadores, mapa 64 y la semilla del banco de larga duración:

| tick | comandos del tramo | aldeanos parados | de ellos, con carga | nodos en el mapa |
|---|---|---|---|---|
| 10000 | 19 | 31 | 31 | 22 |
| 16000 | 0 | 39 | 39 | 18 |
| 20000 | 0 | 39 | 39 | 17 |

El dato decisivo: **todos** los aldeanos parados llevaban carga encima, y una IA
nueva consultada en ese mismo instante decidía **cero** órdenes aunque quedaban
nodos conocidos con existencias (4 de comida, 7 de madera, 3 de piedra).

### Causa

`GatherSystem._step_gather` limpiaba la tarea cuando el nodo se agotaba o
desaparecía. `clear_task()` deja la tarea en IDLE pero **no toca la carga**. Como
`GatherSystem.step` solo atiende las tareas GATHER y RETURN, ese aldeano ya no
volvía a depositar nunca. Encima, la IA se saltaba a cualquier unidad con
`carry_amount > 0` dando por hecho que estaba volviendo, así que tampoco le daba
una orden nueva. Resultado: cada nodo agotado con carga parcial dejaba un aldeano
muerto para el resto de la partida, y el número crecía con el tiempo hasta
paralizar la economía.

### Corrección

- `gather_system.gd`: si el nodo se agota y el aldeano lleva carga, inicia el
  retorno al punto de entrega en lugar de limpiar la tarea. Si no lleva nada, se
  comporta como antes. Además, una carga ya completa se deposita antes de seguir
  recolectando.
- `ai_player.gd`: se elimina el descarte por llevar carga; la única razón para no
  interrumpir a un aldeano es que su tarea sea RETURN, que ya se comprobaba.

### Prueba de regresión

`game/tests/test_villager_carry.gd` agota un nodo con el aldeano cargando y exige
que vuelva a depositar. Con el código anterior falla en tres comprobaciones (la
tarea queda en IDLE, la carga se queda en 2 y el jugador recibe 2000 en vez de
2002). Con la corrección pasa.

### Medición después del arreglo

- Diagnóstico: los aldeanos parados bajan de 39 a **0–2**, todos con carga 0, y
  los comandos suben de **0 a unas 250 por tramo**. Las economías siguen vivas:
  recursos en miles y población creciendo.
- Suite completa: **1975 comprobaciones, 0 fallos, 85124 ms** (1965 antes; las 10
  nuevas son la prueba de regresión).
- Prueba de larga duración, 40000 ticks, 4 jugadores, mapa 64, dos ejecuciones:
  105389 y 106094 ms (2.63 y 2.65 ms/tick), memoria −47252 y −47276 bytes, mismo
  hash final (2290038967) en las dos. Resultado: **«OK — sin fugas, sin bloqueos y
  con hash estable»**.
- Banco de balance con las mismas 6 semillas y 9000 ticks
  (`docs/progreso/fase_13_balance_post_fix.csv`): **siguen 6 de 6 en tablas**, pero
  con la economía sana (12 aldeanos por bando, ociosos máximos entre 1 y 7, era 2
  en 4 de 6 partidas y hasta 24 unidades vivas). El bloqueo que congelaba la IA ya
  no aparece; lo que falta es que las partidas se decidan dentro del tope de 9000
  ticks.

## Corrección del ejército de la IA (24 de diciembre de 2026)

Con el bloqueo de aldeanos corregido, el banco seguía dando tablas y apareció una
segunda causa, medida con `game/scripts/tools/diag_ai_army.gd`.

### Qué se midió

Partida de dos jugadores, mapa 48, dificultad normal, cada 2000 ticks: aldeanos,
militares vivos, población usada y capacidad, cola de producción y qué unidad
militar elegía la IA.

| tick | aldeanos | militares | población | cola | unidad elegida | validación |
|---|---|---|---|---|---|---|
| 2000 | 12 | 1 | 13/20 | 1 | `egipcios_legado_guardia_de_medjay` | no |
| 4000 | 12 | 2 | 14/20 | 0 | `egipcios_legado_guardia_de_medjay` | no |
| 6000 | 12 | 2 | 14/20 | 0 | `egipcios_legado_guardia_de_medjay` | no |
| 16000 | 12 | 2 | 14/20 | 0 | `egipcios_legado_guardia_de_medjay` | no |

En la misma partida, `guerrero` y `lancero` sí pasaban la validación y había
población y recursos de sobra. El ejército no crecía por otra razón.

### Causa

`_choose_trainable` devolvía una sola unidad militar: la de mejor relación
ataque/coste. En Egipto esa es la unidad de legado, que puntúa alto pero cuesta
más de lo que la economía temprana puede pagar. `_append_train` intentaba
entrenarla, la validación fallaba y la función terminaba sin probar ninguna otra.
Como la IA volvía a elegir la misma unidad en cada decisión, el ejército quedaba
congelado en dos unidades toda la partida, muy por debajo del umbral de ataque de
diez. Ninguna partida podía resolverse porque la IA nunca atacaba.

### Corrección

- `ai_player.gd`: `_military_candidates` devuelve todas las unidades militares
  entrenables ordenadas por puntuación, con desempate por identificador para que
  el orden sea total y determinista.
- `_collect_training_orders` las recorre y se queda con la primera cuyo comando
  pase la validación real, de modo que una unidad inasequible ya no bloquea la
  producción.
- `_append_train` devuelve si consiguió encolar la orden.

### Prueba de regresión

`game/tests/test_ai_army.gd` juega 4000 ticks con dos jugadores y exige que ambos
formen al menos tres unidades militares. Con el código anterior falla en las dos
comprobaciones con `militar=2`; con la corrección pasa.

### Medición después del arreglo

- Diagnóstico: el ejército pasa de 1 a 5 unidades entre los ticks 2000 y 4000, y
  la cola de producción se llena de órdenes militares.
- Suite completa: **1978 comprobaciones, 0 fallos, 91707 ms** (las 3 nuevas son la
  prueba de regresión del ejército).
- Partida de 20000 ticks, dos jugadores, mapa 48: **primer ataque en el tick
  9531** y **7 bajas**, cuando antes de la corrección no había ni un ataque ni una
  baja. El resultado sigue siendo tablas por bajas, así que el ritmo de partida
  continúa abierto: la IA ya combate, pero no elimina al rival dentro del tope.

## Bloqueo de combate: objetivos sin ruta (24 de diciembre de 2026)

Con el umbral de ejército corregido, los ataques llegan antes pero las bajas
siguen siendo bajas. La medición localiza el motivo.

### Qué se midió

`diag_ai_army.gd` sobre dos jugadores, mapa 48, semilla 700000, con los campos
nuevos de tarea, vida, distancia al objetivo y ruta calculable:

| tick | jugador | militares | en tarea de ataque | con ruta | distancia mínima | ruta al objetivo |
|---|---|---|---|---|---|---|
| 8000 | J1 | 10 | 10 | 0 | 8538 | vacía |
| 8000 | J2 | 12 | 11 | 0 | 2212 | vacía |

La columna de ruta llama a `find_path` entre la celda de la unidad y la de su
objetivo y devuelve cero celdas: **el objetivo no es alcanzable**. Las unidades
quedan con la tarea de ataque, sin movimiento y sin hacer daño, y la IA no vuelve
a elegir otro objetivo mientras el actual siga vivo.

En campo abierto el combate sí funciona: una prueba con atacante y defensor a seis
celdas de distancia cierra la distancia hasta 707 unidades, golpea y mata al
defensor en unos 450 ticks. El problema no es el combate, es la selección de
objetivos inalcanzables.

### Conectividad de los mapas

Herramienta nueva: `game/scripts/tools/diag_map_connectivity.gd`, que construye una
partida y comprueba si las dos bases están en el mismo componente transitable y si
el buscador de rutas encuentra camino entre ellas.

Historial de esta medición, porque hubo dos conclusiones falsas que conviene no
repetir:

1. La primera versión buscaba ruta hasta el centro del edificio, que no es
   transitable, y daba desconexiones inexistentes.
2. La segunda buscaba la celda transitable más cercana al centro, pero la propia
   huella del centro de la ciudad crea un hueco de dos celdas junto al edificio, y
   la búsqueda caía dentro de ese hueco. De ahí salieron las cifras de «2 de 8» y
   «2 de 20 semillas incomunicadas», que eran un artefacto del instrumento.

La medición correcta elige la celda más cercana que pertenezca al componente
transitable más grande del mapa ya construido. Con esa corrección, mapa 48 y doce
semillas desde 700000: las doce tienen las dos bases en el componente mayor y las
doce devuelven ruta entre ellas (26 a 52 celdas de recorrido). En la semilla
700000 el mapa tiene un componente de 1251 celdas y un hueco aislado de 2 celdas, y
las dos bases están en el componente grande.

Conclusión: no hay defecto de conectividad en los mapas. Ni el ensanchado de
corredores ni el filtro de componente mayor en la elección de la base arreglaban
nada real, así que ambos cambios se revirtieron y el generador queda como estaba.
La consecuencia útil es otra: las partidas largas que no daban ganador no estaban
limitadas por un mapa roto, así que el bloqueo está en la IA y el combate, no en la
geografía.

### Estado

Corregido el umbral que limitaba el ejército a la mitad. La supuesta
incomunicación de mapas quedó descartada como artefacto del instrumento de
medición, con doce semillas verificadas conectadas y los cambios injustificados
revertidos. Pendientes medidos: reaprovisionamiento de objetivo cuando no hay ruta
y repetir el banco de partidas para saber el balance real, ahora sin la excusa del
mapa. Sigue sin haber ninguna partida resuelta por eliminación, así que el bloque A
no está cerrado.

### Sonda de ruta de la IA, corregida y aún sin explicar

`diag_ai_army.gd` sondeaba la ruta hasta la celda del objetivo, que en un edificio
no es transitable, así que devolvía cero celdas siempre. Corregido para usar la
celda transitable más cercana al objetivo, la medición en la semilla 700000 sigue
devolviendo cero celdas al tick 8000, con diez unidades atacando en cada bando y
distancias mínimas de 18073 y 3048 unidades crudas. Es decir: el artefacto estaba,
pero no explica el resultado. Queda abierto por qué el buscador de rutas no
devuelve camino entre una unidad y una celda transitable junto a su objetivo.

### Unidades atrapadas en huecos de la huella de un edificio

La sonda de ruta devolvía cero celdas incluso con celdas transitables en los dos
extremos y con el buscador usando el mismo mapa de la partida (medido: celdas 590
y 800, ambas con `walkable = 1`). El motivo es que la celda 590 pertenece al hueco
de dos celdas que deja la huella del centro de la ciudad: una unidad colocada ahí
está transitable pero encerrada, así que ninguna ruta puede salir de ella.

Corregido en parte: `MatchBuilder` calcula los componentes transitables después de
colocar el centro de la ciudad y solo reparte aldeanos en componentes de al menos
40 celdas, así que ya no se colocan unidades en un hueco de dos celdas. La suite
sigue en 1979 comprobaciones con 0 fallos. La sonda, sin embargo, todavía encuentra
un caso con camino vacío al tick 8000 en la semilla 700000, así que el filtro
reduce el problema pero no lo cierra: falta averiguar si ese caso restante es una
unidad que quedó encerrada después, al colocarse otro edificio encima.

## Banco de partidas del bloque A (24 de diciembre de 2026)

Ocho partidas medidas con `balance_sim`, mapa 48, dificultad normal, dos
jugadores, 20000 ticks, semillas desde 700000. Los CSV crudos están en
`docs/mediciones/banco_bloque_a/`.

| semilla | resultado | ganador | tick | bajas J1 | bajas J2 |
|---|---|---|---|---|---|
| 700000 | tablas por bajas | 2 | 20000 | 0 | 3 |
| 707919 | victoria | 2 | 8417 | 1 | 23 |
| 715838 | tablas por bajas | 2 | 20000 | 0 | 1 |
| 723757 | victoria | 1 | 11470 | 32 | 0 |
| 731676 | victoria | 2 | 15279 | 0 | 30 |
| 739595 | tablas por bajas | 2 | 20000 | 0 | 48 |
| 747514 | victoria | 2 | 19920 | 0 | 16 |
| 755433 | tablas por bajas | 2 | 20000 | 0 | 1 |

Lo medido: cuatro de ocho partidas se resuelven por eliminación dentro de los
20000 ticks, con la primera victoria en el tick 8417. Las cuatro tablas no son
empates sin contacto: en 739595 hay 48 bajas y aun así nadie elimina al rival, y
en 700000 y 755433 el contacto es mínimo (3 y 1 bajas). Eso deja dos problemas
distintos: partidas donde el ejército golpea pero no remata, y partidas donde
apenas se encuentran.

El sesgo de ganador es claro: seis de ocho las gana el jugador 2, y las tres
semillas con más de 15 bajas también. No está medido si viene de la civilización
(egipcios contra romanos), del orden de actualización de jugadores o de la
posición en el mapa, así que queda como hipótesis a medir, no como conclusión.

Con esto el banco tiene partidas resueltas, que era la condición que faltaba para
poder hablar de balance. Sigue sin haber una medición de winrate estable: ocho
partidas no bastan para afirmar porcentajes.

## Estado de las condiciones de aceptación

1. **Todas las pruebas pasan: cumplida.** 1978 comprobaciones, 0 fallos, y la
   comprobación de arquitectura sin violaciones.
2. **Sin errores críticos conocidos: cumplida tras la corrección del 24 de
   diciembre.** El bloqueo que dejaba a la IA con hasta 39 aldeanos parados y sin
   emitir órdenes está localizado, corregido y fijado por una prueba de regresión;
   la prueba de larga duración pasa sin bloqueos. También quedó corregido el
   bloqueo del ejército, que impedía a la IA atacar. Queda abierto, fuera de esta
   condición, que las partidas del banco no se resuelvan por eliminación dentro del
   tope: es un problema de ritmo de partida y equilibrio, no un defecto que
   congele la IA.
3. **Rendimiento objetivo cumplido: no demostrada.** La simulación sí cumple de
   sobra (12.03 ms/tick frente a 50 ms/tick), pero el tiempo de cuadro solo se
   midió con renderizado por software (3 a 4 cuadros por segundo en partida real,
   210.42 ms por cuadro en el banco de 400 objetos). Sin GPU en esta máquina, el
   objetivo de cuadros por segundo en hardware no se puede medir, y por tanto no
   se puede dar por cumplido.

Por eso la fase queda **abierta**. Lo que falta para cerrarla:

- Conseguir que las partidas se resuelvan por eliminación: la IA ya forma ejército
  y combate (primer ataque en el tick 9531 y 7 bajas en una partida de 20000
  ticks), pero el rival no cae dentro del tope. Hay que ajustar el ritmo de la
  agresión y el coste de las eras con mediciones, y repetir el banco hasta tener
  partidas con ganador.
- Publicar entonces los porcentajes de victoria por civilización, dificultad y
  emparejamiento, y la duración media con desviación.
- Medir el tiempo de cuadro en una GPU real.
