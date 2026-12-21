# Anexo C — Mecánicas núcleo ampliadas

Este anexo desarrolla las reglas de la Sección 7 del prompt maestro con fórmulas, tablas y casos concretos. Todo lo aquí descrito es implementable y verificable.

## 1. Economía en detalle

### 1.1 Tasas de recolección base

| Recurso | Tasa base (por aldeano y segundo) | Capacidad de carga | Fuente |
|---|---|---|---|
| Comida (arbusto) | 0,55 | 10 | Arbusto |
| Comida (caza) | 0,60 | 15 | Animal |
| Comida (granja) | 0,50 | 10 | Granja |
| Comida (pesca) | 0,65 | 12 | Banco de peces |
| Madera | 0,60 | 10 | Árbol |
| Piedra | 0,45 | 10 | Cantera |
| Oro | 0,45 | 10 | Mina |
| Conocimiento | 0,30 | — | Biblioteca (generación pasiva) |
| Fe | 0,25 | — | Templo o monasterio |
| Energía | 1,20 | — | Central |
| Combustible | 0,80 | — | Refinería |
| Datos | 0,40 | — | Centro de datos |

Estas tasas son de la era 1. Cada era aplica un multiplicador acumulativo de +4 % por era sobre la recolección manual, y las tecnologías añaden sus propios multiplicadores. La fórmula final es multiplicativa y se documenta en el tooltip del aldeano.

### 1.2 Distancia y puntos de entrega

El rendimiento efectivo de un aldeano depende del tiempo de viaje:

```
rendimiento_efectivo = capacidad_carga / (tiempo_recoleccion + tiempo_viaje_ida_vuelta)
tiempo_recoleccion = capacidad_carga / tasa
tiempo_viaje = 2 * distancia / velocidad_aldeano
```

Consecuencia de diseño: a partir de 8 celdas de distancia, un campamento de recolección bien ubicado mejora el rendimiento más que cualquier tecnología temprana. La interfaz debe mostrar la distancia al punto de entrega al seleccionar un recurso.

### 1.3 Saturación de recursos

Cuando más de 4 aldeanos trabajan el mismo nodo de recurso, cada aldeano adicional aporta un 75 % de su tasa, y a partir de 8, un 50 %. Esto evita la concentración excesiva y premia la expansión. La penalización se muestra en el panel del nodo.

### 1.4 Mantenimiento

Cada unidad militar consume mantenimiento: 0,05 de oro por segundo en la era 1, escalando hasta 0,4 en la era 15, modificado por civilización. Si el oro llega a cero, las unidades no mueren, pero su velocidad de ataque se reduce un 20 % hasta que se restablezca el pago. La interfaz debe avisar con claridad.

## 2. Combate en detalle

### 2.1 Matriz de contra-sistema (extracto normativo)

Los valores son multiplicadores de daño. `1.0` significa sin modificador.

| Atacante \ Objetivo | Infantería | Arquero | Caballería | Asedio | Edificio | Vehículo | Aéreo |
|---|---|---|---|---|---|---|---|
| Infantería con lanza | 1,0 | 1,1 | 1,6 | 0,8 | 0,5 | 0,6 | 0,0 |
| Infantería con espada | 1,0 | 1,3 | 0,9 | 1,0 | 0,7 | 0,7 | 0,0 |
| Arquero | 1,2 | 0,8 | 0,7 | 0,9 | 0,3 | 0,4 | 0,0 |
| Arquero con pólvora | 1,4 | 1,0 | 0,8 | 1,0 | 0,4 | 0,7 | 0,0 |
| Caballería ligera | 1,0 | 1,5 | 1,0 | 1,1 | 0,4 | 0,5 | 0,0 |
| Caballería pesada | 1,3 | 1,6 | 1,0 | 1,2 | 0,5 | 0,6 | 0,0 |
| Asedio | 1,1 | 0,9 | 0,8 | 0,7 | 3,0 | 1,2 | 0,0 |
| Artillería antiaérea | 0,6 | 0,5 | 0,4 | 0,5 | 0,8 | 0,7 | 3,0 |
| Vehículo blindado | 1,5 | 1,4 | 1,2 | 1,3 | 1,0 | 1,0 | 0,0 |
| Aéreo de ataque | 1,6 | 1,4 | 1,5 | 1,8 | 1,5 | 1,6 | 1,0 |
| Naval | 0,0 | 0,0 | 0,0 | 0,0 | 0,6 | 0,0 | 0,0 |

Reglas adicionales:

1. Las unidades navales solo pueden atacar objetivos en agua o en costa adyacente, salvo que tengan capacidad de bombardeo costero declarada.
2. Las unidades aéreas no pueden ser atacadas por unidades sin capacidad antiaérea. La interfaz debe marcar claramente qué unidades pueden atacar a qué.
3. Los edificios sin armadura declarada usan la columna «Edificio» con su tipo de armadura específico.

### 2.2 Ejemplo de cálculo completo

Un Lancero pesado (ataque 8, bonus +12 contra caballería) ataca a un Caballero (armadura cuerpo a cuerpo 3, vida 100), en formación y con moral alta (+10 % de ataque).

1. Daño base: 8.
2. Bonus: +12 contra etiqueta «caballería» = 20.
3. Multiplicadores: formación +10 % = 22.
4. Mitigación: 22 − 3 = 19.
5. Aleatoriedad determinista: factor 1,04 = 19,76.
6. Daño aplicado: 19,76 (redondeado a 20 en presentación, pero conservado con precisión fija en simulación).

Resultado: el caballero baja de 100 a 80,24 de vida. El tooltip muestra exactamente estos pasos.

### 2.3 Ataque a distancia y proyectiles

1. Cada unidad a distancia tiene `projectile_speed` y `projectile_arc`. El proyectil se simula como un objeto con posición y velocidad, no como un efecto visual.
2. La probabilidad de impacto se calcula al lanzar, no al impactar, para mantener el determinismo. Si falla, el proyectil se desvía visualmente.
3. La cobertura parcial (árboles, edificios) reduce la precisión un 20 % por nivel de cobertura, hasta un 60 %.

### 2.4 Moral

| Situación | Efecto |
|---|---|
| Unidad rodeada por 3 o más enemigos | -15 % de ataque |
| Muerte de unidad aliada en radio de 5 celdas | -5 % acumulable hasta -20 % |
| Aura de líder u oficial | +15 % de ataque |
| Formación mantenida | +5 % de moral |
| Victoria reciente | +10 % temporal por 20 s |

La moral nunca desobedece órdenes: solo modifica estadísticas. Es una decisión de diseño para evitar frustración.

## 3. Edificios y construcción

### 3.1 Fases de construcción

| Fase | Porcentaje de vida | Funcionalidad |
|---|---|---|
| Cimientos | 15 % | No funciona |
| Estructura | 50 % | No funciona, se puede reparar |
| Cerramiento | 80 % | Funciona al 50 % de capacidad |
| Terminado | 100 % | Funciona al completo |

Cada fase tiene un modelo o variación visual. El jugador debe poder ver el progreso sin abrir un panel.

### 3.2 Costos de reparación

```
costo_reparacion = costo_total_construccion * (1 - vida_actual / vida_maxima) * 0.5
tiempo_reparacion = tiempo_construccion * (1 - vida_actual / vida_maxima) * 0.75
```

### 3.3 Edificios defensivos

1. Torres y castillos disparan proyectiles con cadencia propia y alcance declarado.
2. La guarnición aumenta la cadencia y el número de proyectiles: cada unidad guarnecida aporta un 10 % adicional hasta un máximo del 100 %.
3. Los edificios defensivos tienen un ángulo muerto mínimo; no deben ser inmunes a todo.

## 4. Movimiento y terreno

### 4.1 Modificadores de terreno

| Terreno | Velocidad | Visión | Notas |
|---|---|---|---|
| Hierba | 100 % | 100 % | Base |
| Bosque | 70 % | 60 % | Bloquea parcialmente proyectiles |
| Arena | 85 % | 110 % | Sin penalización de calor |
| Nieve | 75 % | 90 % | Penalización adicional para caballería |
| Pantano | 50 % | 80 % | Prohibido para asedio pesado |
| Agua dulce | Solo naval | — | — |
| Agua salada | Solo naval | — | — |
| Montaña | Impassable terrestre | — | — |
| Carretera | 130 % | 100 % | Bonus de civilización aplicable |
| Urbano | 90 % | 90 % | Bloquea construcción |
| Cráter | 60 % | 90 % | Generado por explosiones |

### 4.2 Formaciones

| Formación | Efecto | Coste |
|---|---|---|
| Línea | +10 % de daño a distancia si no se mueve | Requiere tecnología de era 9 |
| Cuña | +20 % de daño de carga, -10 % de armadura | Disponible desde era 5 con caballería |
| Cuadrado | +3 de armadura a distancia, -20 % de velocidad | Disponible desde era 4 |
| Dispersión | -30 % de daño por área recibido | Disponible desde era 6 |
| Protección | Las unidades de asedio reciben -25 % de daño | Disponible desde era 5 |

### 4.3 Reglas de pathfinding

1. A* con coste por terreno, sin diagonales atravesando esquinas bloqueadas.
2. Flow field para grupos de más de 40 unidades con el mismo destino.
3. Recalculo máximo cada 0,5 s por unidad, con prioridad para unidades en combate.
4. Si una unidad no encuentra camino en 3 intentos, se detiene y emite un aviso visual al jugador (nunca se queda temblando).
5. Las unidades pueden atravesar unidades aliadas con penalización de velocidad, nunca enemigas.

## 5. Tecnologías y árbol

### 5.1 Estructura de una tecnología

```json
{
  "id": "agricultura",
  "nombre": "Agricultura",
  "era": 2,
  "costo": { "comida": 150, "conocimiento": 50 },
  "tiempo": 30,
  "prerequisitos": ["domesticacion"],
  "edificio": "centro_aldea",
  "efectos": [
    { "tipo": "multiplicador_recoleccion", "objetivo": "granja", "valor": 1.25 }
  ],
  "excluye": ["pastoreo_intensivo"],
  "civilizaciones": "todas"
}
```

### 5.2 Reglas del árbol

1. Una tecnología puede tener hasta 3 prerrequisitos, y no puede haber ciclos (validación en carga).
2. Las tecnologías excluyentes son opcionales y deben estar señalizadas en la interfaz antes de investigar.
3. Las tecnologías de civilización se marcan con `civilizaciones: ["id"]` y no aparecen para otras.
4. Los efectos se aplican como modificadores acumulables con origen, y se recalculan de forma determinista al cargar una partida.
5. Las tecnologías de era superior no pueden investigarse antes de alcanzar esa era, aunque se tengan los recursos.

### 5.3 Cadenas de mejora de unidades

| Cadena | Era 1 | Era 3 | Era 5 | Era 7 | Era 9 | Era 12 | Era 14 |
|---|---|---|---|---|---|---|---|
| Infantería ligera | Hendedor | Espadachín | Legionario | Sargento | Fusilero | Infantería de trinchera | Infantería mecanizada |
| Infantería con lanza | Guerrero de lanza | Lancero de bronce | Falangista | Piquero | — | — | — |
| Arquero | Hondero | Arquero | Arquero de élite | Ballestero | — | — | — |
| Pólvora | — | — | — | Arcabucero | Fusilero de línea | Rifleman | Infantería de élite |
| Caballería | — | Carro de guerra | Catafracto | Caballero | Dragón | Tanque ligero | Vehículo blindado |
| Asedio | — | — | Onagro | Bombarda | Cañón de campaña | Artillería de largo alcance | Misil de crucero |

Cada mejora sustituye a la anterior en la cola de producción y actualiza las unidades existentes si la tecnología lo indica. Las unidades existentes conservan su tipo, pero sus estadísticas se recalculan; el modelo visual cambia solo si la unidad se entrena de nuevo, salvo que se pague una mejora de equipo.

## 6. Visión y exploración

1. Radio de visión base: aldeano 6, infantería 7, arquero 8, caballería 10, explorador 14, edificio 8 a 12.
2. La visión se calcula por sector de 8×8 celdas y se actualiza cada 4 ticks.
3. La niebla se comparte por equipo. Los aliados ven lo mismo.
4. Los edificios revelan un radio permanente; al destruirse, se pierde.
5. Las unidades ocultas (ninja, infantería en bosque con tecnología) no se muestran salvo a distancia de detección de 3 celdas.

## 7. Diplomacia y comercio

1. Estados: neutral, aliado, enemigo. Cambiar de estado requiere confirmación de ambos jugadores salvo en guerra.
2. Tributos: transferencia de recursos con un 10 % de pérdida por impuesto, reducible con tecnologías.
3. Rutas comerciales: se crean seleccionando un mercader y un mercado destino. Generan oro cada ciclo; el valor depende de la distancia y del estado diplomático.
4. El mercado aplica precio dinámico con elasticidad por recurso: comida 0,8, madera 0,9, piedra 1,2, oro 1,0. Cada 100 unidades vendidas mueven el precio un 2 % y se recupera un 0,5 % por minuto.

## 8. Población y límites

1. Tope por defecto 200, configurable de 50 a 500.
2. Casas: +5 en era 1, +8 en era 2, +10 en era 3, +12 desde era 5, +15 desde era 9.
3. Edificios de población adicional: anfiteatro +50, academia de arte +100, museo +100, hospital +150, hospital moderno +200.
4. Si se destruyen casas y la población supera el tope, no se eliminan unidades: se impide entrenar nuevas hasta volver al límite. Esto debe avisarse con claridad.

## 9. Condiciones de victoria en detalle

### 9.1 Conquista

Se gana cuando todos los jugadores enemigos no tienen edificios ni unidades. Los edificios en construcción cuentan. Los cimientos también.

### 9.2 Maravilla

1. Construir una maravilla cuesta 1 000 M, 1 000 P, 1 000 O y 600 s.
2. Al terminarse, comienza una cuenta atrás de 10 minutos visible para todos.
3. Si la maravilla se destruye, la cuenta se cancela. Si se reconstruye, se reinicia.

### 9.3 Artefactos

1. Hay 5 artefactos en el mapa, colocados por el generador.
2. Cada artefacto otorga +1 de oro por segundo a quien lo controle.
3. Gana quien controle 3 artefactos durante 10 minutos continuos.

### 9.4 Puntuación

Fórmula:

```
puntos = 10 * (unidades producidas) + 5 * (edificios construidos) + 2 * (tecnologías) + 1 * (recursos recolectados / 100) + 20 * (unidades enemigas destruidas)
```

### 9.5 Regicidio

Cada jugador empieza con un Rey, unidad única con mucha vida y poca velocidad. Si muere, el jugador queda eliminado. El Rey no puede guarecerse.

### 9.6 Supervivencia

Oleadas de IA con dificultad creciente. El jugador gana al resistir 10 oleadas; pierde si destruyen su centro urbano.

## 10. Casos límite que deben probarse

1. Un aldeano asignado a un recurso que se agota busca otro automáticamente y no se queda quieto.
2. Un edificio destruido durante la construcción no devuelve recursos ni deja escombros funcionales.
3. Dos jugadores avanzan de era en el mismo tick: ambos deben completar correctamente.
4. Una unidad muere por daño en el tiempo mientras se cura: la curación no debe revivirla.
5. Un jugador alcanza su era_fin mientras tiene una investigación en curso de una era superior: la investigación se cancela y se devuelve el costo.
6. Un jugador pierde todas sus casas y queda por encima del tope: no pierde unidades, pero no puede entrenar.
7. Una maravilla se destruye en el último segundo de la cuenta atrás: la partida no debe declarar victoria.
8. Un cliente se desconecta durante el avance de era: al reconectarse, el estado debe ser consistente.
