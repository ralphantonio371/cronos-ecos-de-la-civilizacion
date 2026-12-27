# 31. Diseño de estadísticas navales, aéreas y de edificios

Este documento fija cómo se calculan las estadísticas de las unidades navales y
aéreas, de los edificios que las entrenan y de los edificios únicos, y qué parte
es diseño confirmado y qué parte es provisional. Los valores salen de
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

Extracto de docs/04 §2.1, convertido a porcentaje (0,6 = -40; 1,6 = +60):

| Atacante \ Objetivo | Infantería | Arquero | Caballería | Asedio | Edificio | Naval | Aéreo |
|---|---|---|---|---|---|---|---|
| Naval | bloqueado | bloqueado | bloqueado | bloqueado | -40 | 0 (provisional) | bloqueado |
| Aéreo | +60 | +40 | +50 | +80 | +50 | +60 (provisional) | 0 |
| Antiaéreo | -40 | -50 | -60 | -50 | -20 | -30 | +200 |

Los valores marcados «provisional» no están en el diseño. Están puestos para que
el combate funcione y deben confirmarse.

## 6. Edificios que entrenan navales y aéreas

Asignación de unidad a edificio en el generador (`UNIT_BUILDING`). Los marcados
«supuesto» no vienen del diseño y se eligieron por tipo y era:

| Unidades | Edificio | Era del edificio | Agua |
|---|---|---|---|
| Canoa | Puerto primitivo | 2 | Sí |
| Galera, carraca, galeón, fragata, ironclad | Puerto | 3 | Sí |
| Trirreme, dromon | Carena | 5 | Sí |
| Acorazado | Academia naval | 11 | Sí |
| Submarino (supuesto) | Puerto moderno | 13 | Sí |
| Fragata moderna | Puerto moderno | 13 | Sí |
| Caza, bombardero, helicóptero, caza a reacción | Aeródromo | 12 | No |
| Globo de observación | Aeródromo | 12 | No |

Con la regla de era del punto 3, una unidad de era posterior al edificio espera a
llegar a su era.

## 7. Edificios únicos (provisionales)

El diseño de civilizaciones (docs/03) no da costo, vida ni tiempo de los edificios
únicos. Se derivan con una fórmula fija y se marcan `PROVISIONAL` en el catálogo:

- **Vida**: 150 × huella² (huella 3 → 1350).
- **Tiempo de obra**: 200 × huella.
- **Costo**: promedio del costo de los edificios de era de la misma huella y era
  igual o anterior, redondeado a 5.
- **Defensa** (solo edificios defensivos): ataque 3 + era, alcance (5 + era/3)
  celdas, cadencia 40 ticks.

Cambiar estos valores exige cambiar la fórmula en el generador, no el catálogo.

## 8. Pendiente

- Combustible: el aeródromo requiere combustible en docs/02. No se simula todavía.
- Transporte: canoa, carraca y similares transportan tropas. No se simula todavía.
- Unidades navales de civilización (trirreme ateniense, dromon de fuego griego,
  drakar y otras de docs/03): no están implementadas; solo las genéricas de era.
- Valores provisionales del punto 5 y de la asignación «supuesto» del punto 6.
