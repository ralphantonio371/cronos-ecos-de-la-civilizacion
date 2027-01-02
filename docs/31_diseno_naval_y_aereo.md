# 31. Diseño de estadísticas navales, aéreas y de edificios

Este documento fija cómo se calculan las estadísticas de las unidades navales y
aéreas, de los edificios que las entrenan y de los edificios únicos, y cómo
funcionan el combustible, el transporte y el fuego naval. Para cada valor dice si
sale del diseño (docs/02, docs/03, docs/04) o si es una decisión tomada para que
el juego funcione, que debe confirmarse. Los valores de catálogo salen de
`tools/generar_catalogo_edificios.py`; no se editan a mano en los catálogos.

## 1. Dominios de movimiento

Cada unidad pertenece a un dominio (`Domains`, `UnitDef.domain`):

| Dominio | Dónde se mueve | Quién lo ataca | Origen en el diseño |
|---|---|---|---|
| Tierra | Celdas transitables (sin agua, sin edificios) | Cualquiera que lo alcance | docs/04 §4.1 |
| Naval | Solo celdas de agua | Naval, aéreo, antiaéreo | docs/04 §4.1 y §2.1 regla 1 |
| Aéreo | Todo el mapa; vuela sobre agua y edificios | Solo quien declara antiaéreo | docs/04 §2.1 regla 2 |

Reglas de combate (`CombatRules`):

1. Un objetivo aéreo o naval solo lo ataca quien declara su categoría en su tabla
   de bonus. Las unidades terrestres no declaran nada: no golpean aviones ni barcos.
2. Una tabla con -100 o menos contra una categoría bloquea el ataque.
3. Un naval solo golpea desde el agua o la costa adyacente. Un edificio cuenta
   como costa si toca el agua a una celda de distancia.

## 2. Edificios que requieren agua

Todo edificio que entrena al menos una unidad naval exige agua: el agua debe
estar en su huella o a dos celdas de ella (`Domains.WATER_REACH`). Sin eso no hay
dónde botar el barco. Un naval nace en el agua más cercana al edificio, a cuatro
celdas como máximo (`Domains.WATER_SPAWN_RADIUS`).

Edificios afectados: puerto primitivo, puerto, carena, academia naval, puerto
moderno y los que entrenan navales en el generador.

## 3. Requisito de era al entrenar

Cada unidad tiene `era`, tomada del diseño (docs/02). Aunque el edificio exista,
la unidad no sale antes de su era (`TrainUnitCommand.validate`). Sin esta regla un
puerto de era 3 entrenaba un ironclad de era 10.

## 4. Estadísticas de las unidades

Se calculan con el arquetipo de su categoría y la escala por era
(`era_scaled`): costo +20 % por era desde la 2, vida +10 % por era, ataque +1
cada tres eras.

| Arquetipo | Costo base | Vida | Velocidad | Ataque | Armadura | Alcance | Cadencia | Visión |
|---|---|---|---|---|---|---|---|---|
| Naval | 120 M, 40 O | 260 | 2000 | 12 | 3 | 4000 | 45 | 8000 |
| Aéreo | 100 M, 60 O | 150 | 4000 | 14 | 0 | 1500 | 35 | 9000 |

- **Sin ataque** (transporte o reconocimiento, según la columna «Notas» del diseño):
  canoa, globo de observación y dron de reconocimiento tienen ataque 0. Conservan
  cuerpo y visión.
- **Antiaéreo** (nombre o notas con «antiaéreo»): el sistema antiaéreo usa la fila
  de artillería antiaérea de docs/04 (ventaja +200 % contra aéreos, castigos contra
  tierra). La fragata moderna conserva su fila naval y suma la ventaja aérea.
- **Velocidad** y **alcance** en unidades crudas (1000 = una celda).

## 5. Matriz de daño naval y aérea

Extracto de docs/04 §2.1, convertido a porcentaje (0,6 = -40; 1,6 = +60). Un
naval se trata como objetivo de la columna «Vehículo» de docs/04, porque la tabla
no tiene columna naval.

| Atacante \ Objetivo | Infantería | Arquero | Caballería | Asedio | Edificio | Naval | Aéreo |
|---|---|---|---|---|---|---|---|
| Naval | bloqueado | bloqueado | bloqueado | bloqueado | -40 | 0 (decisión) | bloqueado |
| Aéreo | +60 | +40 | +50 | +80 | +50 | +60 (docs/04: Vehículo 1,6) | 0 (docs/04: 1,0) |
| Antiaéreo | -40 | -50 | -60 | -50 | -20 | -30 (docs/04: Vehículo 0,7) | +200 (docs/04: 3,0) |

- Todo el extracto sale de docs/04 salvo una celda: **naval contra naval** (1,0).
  La fila naval de docs/04 da 0,0 en la columna Vehículo, y con ese valor las
  flotas no podrían pelear entre sí. Se deja sin modificador para que el combate
  naval exista. Debe confirmarse.

## 6. Edificios que entrenan navales y aéreas

Asignación de unidad a edificio en el generador (`UNIT_BUILDING`). Las eras son
las de la tabla de unidades de docs/02.

| Unidades | Edificio | Era del edificio | Agua | Fuente |
|---|---|---|---|---|
| Canoa | Puerto primitivo | 2 | Sí | docs/02 («entrena canoas») |
| Galera, carraca, galeón, fragata, ironclad | Puerto | 3 | Sí | docs/02 («entrena galeras») |
| Trirreme, dromón | Carena | 5 | Sí | docs/02 («entrena trirremes») |
| Acorazado | Academia naval | 11 | Sí | docs/02 («entrena acorazados») |
| Submarino (era 12) | Puerto moderno | 13 | Sí | Decisión: docs/02 dice «entrena buques modernos» |
| Submarino nuclear (era 13) | Puerto moderno | 13 | Sí | Igual que el anterior |
| Fragata moderna (era 14) | Puerto moderno | 13 | Sí | Igual que el anterior |
| Caza, bombardero, helicóptero, caza a reacción, globo | Aeródromo | 12 | No | docs/02 («entrena aviones») |
| Aviación avanzada (bombardero estratégico, caza furtivo) | Base aérea moderna | 15 | No | docs/02 («entrena aviación avanzada»), era 15 |

- El submarino sale de era 12 en docs/02, pero su edificio es de era 13. En la
  práctica se entrena en era 13.
- Con la regla de era del punto 3, una unidad de era posterior al edificio espera a
  llegar a su era.

## 7. Edificios únicos (valores por fórmula)

El diseño de civilizaciones (docs/03) no da costo, vida ni tiempo de los edificios
únicos. Se derivan con una fórmula fija y se marcan `PROVISIONAL` en el catálogo
hasta que el diseño dé sus valores:

- **Vida**: 150 × huella² (huella 3 → 1350).
- **Tiempo de obra**: 200 × huella.
- **Costo**: promedio del costo de los edificios de era de la misma huella y era
  igual o anterior, redondeado a 5.
- **Defensa** (solo edificios defensivos): ataque 3 + era, alcance (5 + era/3)
  celdas, cadencia 40 ticks.

Cambiar estos valores exige cambiar la fórmula en el generador, no el catálogo.

## 8. Unidades navales de civilización (docs/03)

Se construyen sobre una unidad genérica de `game_data.gd` (`_add_civ_variant`). Cada
una figura en la lista de su civilización y se entrena en el edificio indicado.

| Unidad | Base | Era | Edificio | Efecto propio |
|---|---|---|---|---|
| Trirreme ateniense (griegos) | Galera | 4 | Carena | Velocidad +20, alcance +1 celda |
| Quinquerreme (cartagineses) | Galera | 4 | Carena | Alcance +2 celdas, capacidad 8 |
| Dromón de fuego griego (bizantinos) | Dromón | 6 | Carena | Quema 4 por periodo, solo contra navales |
| Drakar (vikingos) | Carraca | 6 | Carena | Velocidad +30, capacidad 12 |
| Dhow incendiario (árabes) | Dromón | 6 | Carena | Quema 4 por periodo, contra cualquier objetivo |
| Tortuga (coreanos) | Carraca | 8 | Puerto | Vida +50, sin capacidad |
| Galeón de Manila (españoles) | Galeón | 9 | Puerto | Capacidad +30 % (10) |
| Acorazado dreadnought (británicos) | Acorazado | 11 | Academia naval | Ataque +30, costo +50 % (decisión) |
| B-17 (estadounidenses) | Bombardero | 12 | Base aérea moderna | Bonus contra edificios +30 |
| Portaaviones (estadounidenses) | Acorazado | 13 | Puerto moderno | Sin ataque; transporta 6 aéreos (4 base +50 %, decisión) |
| Caza furtivo (estadounidenses) | Caza furtivo | 14 | Base aérea moderna | Vida +30 |

Pendiente de este bloque:

- **Fuego griego refinado** (tecnología de era 7, +30 % de quemadura): no implementada.
- **Drakares** (tecnología: +30 % velocidad y capacidad de transportes navales):
  marcada `pending` en `game_data.gd`; no implementada.
- **Astillero vikingo** (edificio único): no implementado. El drakar sale de la carena.
- **B-17 y caza furtivo**: sus edificios (base aérea moderna) son de era 15 en docs/02,
  mientras que las unidades son de era 12 y 14. En la práctica salen en era 15. Es
  una contradicción del diseño y debe decidirse: subir la era de las unidades o bajar
  la del edificio.

## 9. Combustible (docs/02)

- Cada base recibe un nodo de carbón y uno de petróleo (`match_builder.gd`, 1200
  unidades cada uno).
- La central de carbón (era 9) convierte carbón en energía. La refinería (era 12)
  convierte petróleo en combustible.
- El depósito de combustible (era 10) suma 500 de capacidad. La capacidad base es
  de 500 (decisión: docs/02 no la da).
- Cada 200 ticks (`FuelRules.PERIOD_TICKS`) se cobra el consumo de los vivos: aviones
  2 y vehículos 1 por periodo (decisión). El cobro es todo o nada. Si el bando no
  tiene para todo, no descuenta nada y sus aviones y vehículos quedan inoperativos
  hasta que un periodo se pueda pagar.
- Producción: aviones 12 de combustible, vehículos 6 (decisión).
- Un avión embarcado no consume: sale de la lista de entidades mientras va a bordo.
- Los valores de consumo y capacidad son ajustables. Deben medirse en los bancos.
- **IA**: levanta la central en era 9 y la refinería en era 12 (con 200 de energía).
  Cuando existe cada edificio, una parte fija del 10 % de sus aldeanos va al recurso
  correspondiente. Sin el edificio no recolecta carbón ni petróleo.
- El aldeano extrae carbón y petróleo, igual que el jugador (docs/02 los llama
  «del mapa»).

## 10. Transporte

Capacidades (`TRANSPORT_CAPACITY` en el generador y valores de `game_data.gd`):
canoa 4, carraca 6, galeón 8, helicóptero 4, quinquerreme 8, drakar 12, galeón de
Manila 10 y portaaviones 6.

- **Cargar**: clic derecho sobre el transporte propio con unidades seleccionadas.
  Exige adyacencia (una celda como máximo), mismo bando y capacidad libre.
- **Descargar**: tecla U. Las unidades se dejan en celdas libres a radio 1 o 2, en
  un orden fijo.
- Cada transporte declara qué dominio lleva: tierra por defecto, aéreo para el
  portaaviones.
- Si muere el transporte, muere la carga (decisión).
- Una unidad cargada no combate, no consume combustible y no cuenta como entidad en
  el mapa.

### 10.1 IA y transporte (decisión)

- La IA usa un transporte solo cuando su ejército tiene un objetivo rival que no
  alcanza por tierra, pero sí tiene agua con costa a 12 celdas o menos.
- Recoge tropas terrestres a 6 celdas o menos, sube las que están pegadas y navega
  hasta el atracadero de costa más cercano al objetivo. Allí descarga.
- Si no tiene transporte, encola el naval de transporte más barato que pueda
  producir.
- Mientras hay una misión, las tropas implicadas no atacan por su cuenta y no se
  envían exploradores. La misión se aborta a los 2400 ticks.
- Decisiones sin medir: el alcance de 12 celdas y el plazo de 2400 ticks.

## 11. Fuego (quemadura naval)

- Una quemadura dura 100 ticks y hace daño cada 20 ticks (5 periodos).
- Refresca la duración y no se acumula.
- El dromón de fuego griego quema solo a navales. El dhow árabe quema a cualquier
  objetivo (interpretación del diseño).

## 12. Pendiente

### 12.1 Saqueo costero y comercio marítimo (decisión)

- **Saqueo costero** (vikingos): destruir un edificio enemigo a 3 celdas o menos del
  agua da 20 de oro al atacante. Lo aplica `GameState.kill_entity`.
- **Comercio marítimo** (cartagineses): cada unidad desembarcada desde un transporte
  naval da 10 de oro. Lo aplica `UnloadUnitCommand`. docs/03 hablaba de un 25 % sobre
  «rutas navales», pero el juego no tiene rutas comerciales. Esta versión es una
  sustitución, y el oro depende del desembarco, no de una ruta.
- Cifras propuestas, sin medir en partidas.

- **Tecnologías y edificio único** del punto 8: implementados en `game_data.gd` y
  con prueba (fuego griego, fuego griego refinado, drakares, astillero vikingo con
  entrenamiento más rápido), saqueo costero y comercio marítimo (punto 12.1). Siguen
  sin implementar: fuego eterno, repara buques (astillero y carena) y los bonos
  genéricos de civilización de docs/03 marcados como pendientes.
- **Energía**: docs/02 dice que sin energía la industria se detiene. No se simula.
- **Unidades terrestres «supuesto»**: 39 líneas del generador marcadas «supuesto»
  asignan edificio a unidades de tierra que docs/02 no nombra. Su revisión excede
  este documento.
- **Valores a confirmar**: naval contra naval (punto 5), valores de edificios
  únicos (punto 7) y capacidad y consumo de combustible (punto 9).

### 12.2 Estado de calibración de los valores (revisión de la sesión de fase 13)

Lo que está medido y lo que sigue sin confirmar. «Medido» significa que hay un
banco o una prueba que lo ejercita; no significa que el valor sea el definitivo.

| Valor | Dónde | Estado |
|---|---|---|
| Naval contra naval = 1,0 | punto 5 | Sin confirmar. Se ejercita en el banco de islas. |
| Vida, tiempo de obra, costo y defensa de edificios únicos | punto 7 | Fórmula fija, `PROVISIONAL` en el catálogo. Sin calibrar. |
| Oro y piedra neutrales de base (600 y 800, ×2 por base) | `MatchBuilder.NEUTRAL_PER_BASE` | Provisional. No calibrado en partidas. |
| Oro y piedra neutrales del centro (600 y 800, ×2) | `MatchBuilder.NEUTRAL_CENTER` | Provisional. No calibrado en partidas. |
| Oro y piedra neutrales en partida local (200 y 300) | `LocalMatchBuilder` | Provisional. |
| Saqueo costero (20 de oro) y comercio marítimo (10 de oro por desembarco) | punto 12.1 | Cifras propuestas, sin medir. |
| Capacidad y consumo de combustible | punto 9 | Sin confirmar. |
| Reparto de recursos por paquetes (`RESOURCE_PLAN`) | `ResourceLayout` | Revisado contra el AoE II en la fase de distribución. Las cifras del reparto son del diseño, no de un banco. |

Pendiente de medir en bancos de islas: el reparto de aldeanos ociosos en la fase
tardía (ver `docs/decisiones.md`, entradas de la salida de producción y de los
nodos), que no está resuelto en todas las semillas.
