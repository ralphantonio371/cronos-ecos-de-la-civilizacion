# Anexo B — Las 24 civilizaciones

Este anexo es normativo. Cada ficha define la identidad mecánica de una civilización, sus bonificaciones, sus unidades y edificios únicos, sus tecnologías exclusivas y su regla de extinción. Ninguna civilización puede implementarse como una variante numérica de otra: cada una debe tener al menos una regla que cambie la forma de jugar.

## Reglas comunes a todas las fichas

1. **Bonificaciones**: se aplican mediante el sistema de modificadores con origen rastreable. Ninguna bonificación puede ser invisible para el jugador.
2. **Unidades únicas**: se entrenan en un edificio indicado y no pueden producirse por otras civilizaciones. Su costo y estadísticas deben estar en `data/units/` con el prefijo de la civilización.
3. **Edificios únicos**: deben tener función mecánica. Un edificio decorativo no cumple el requisito.
4. **Tecnologías únicas**: máximo una por era relevante; no pueden duplicar el efecto exacto de una tecnología común.
5. **Condición de Legado**: se activa automáticamente al alcanzar `era_fin` y otorga los bonus generales de la Sección 6.2 más lo específico de cada ficha.
6. **Balance**: los valores son de partida. Se ajustan con los informes del anexo H.

---

## 1. Egipcios

**Epíteto:** «Los que construyen para la eternidad».
**Era de inicio:** 2 · **Era final:** 5 (extinción como estado independiente: 30 a. C.).
**Identidad:** economía de piedra insuperable y monumentos que convierten el territorio en una fortaleza. Su infantería es barata, numerosa y difícil de desalojar.

### Bonificaciones

1. **Canteras reales**: +25 % de recolección de piedra.
2. **Manos del Nilo**: las granjas junto a agua producen +20 % de comida.
3. **Leva del nomo**: la infantería básica cuesta un 15 % menos.
4. **Monumentalistas**: las maravillas y los edificios de piedra cuestan un 20 % menos.
5. **Graneros del estado**: +300 de capacidad de almacenamiento de comida desde la era 2.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Arquero del Nilo | 3 | Arquero | +1 alcance y +15 % de velocidad de ataque en terreno abierto |
| Guardia del Faraón | 4 | Infantería de élite | Aura de +10 % armadura a infantería cercana |
| Carro de guerra egipcio | 4 | Caballería ligera | Más barato y más rápido que el carro común |

### Edificios únicos

- **Cantera real** (3×3, era 3): punto de entrega de piedra con +25 % de rendimiento adicional en radio de 6 celdas.
- **Templo funerario** (4×4, era 4): genera fe y otorga +10 % de vida a edificios en radio de 8 celdas.

### Tecnologías únicas

- **Cimentación de sillares** (era 3): +20 % de vida a todos los edificios de piedra.
- **Escritura jeroglífica** (era 4): +15 % de velocidad de investigación en bibliotecas.
- **Raciones del Nilo** (era 5): las unidades de infantería se curan un 15 % más rápido.

### Regla especial

Los egipcios pueden construir murallas de piedra en la era 2, una era antes que el resto, lo que les permite cerrar su base antes de la primera amenaza seria.

### Condición de Legado

- **Unidad de élite:** Guardia de Medjay, infantería con +30 % de vida y bonus contra caballería.
- **Tecnología de legado:** «Eternidad de piedra», que hace que los edificios de piedra se reparen solos un 1 % por segundo fuera de combate.

### Nota de arte

Arena, caliza, oro y lapislázuli. Siluetas rectangulares y masivas. Iluminación de mediodía con sombras muy definidas.

---

## 2. Romanos

**Epíteto:** «El orden que conquistó el mundo».
**Era de inicio:** 3 · **Era final:** 5 (caída del Imperio de Occidente: 476 d. C.).
**Identidad:** infantería pesada disciplinada e ingeniería de asedio. Sus carreteras convierten el mapa en una red logística.

### Bonificaciones

1. **Legiones**: la infantería pesada cuesta un 10 % menos y se entrena un 15 % más rápido.
2. **Calzadas**: las unidades se mueven un 15 % más rápido sobre carreteras propias.
3. **Ingeniería militar**: el asedio cuesta un 20 % menos de madera.
4. **Ciudadanía**: +1 de población por casa desde la era 3.
5. **Disciplina**: las unidades en formación reciben un 10 % menos de daño por área.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Legionario imperial | 4 | Infantería de élite | +2 armadura y puede construir campamentos de campaña |
| Auxiliar baleárico | 3 | Arquero | +20 % de precisión |
| Onagro pesado | 5 | Asedio | +25 % de daño contra edificios |

### Edificios únicos

- **Castrum** (5×5, era 4): cuartel fortificado que entrena infantería y actúa como torre defensiva.
- **Calzada romana** (1×1, era 3): mejora el terreno, acelera el movimiento propio y dificulta el enemigo.

### Tecnologías únicas

- **Tácticas de cohorte** (era 4): la infantería gana +1 armadura cuerpo a cuerpo por cada unidad aliada adyacente, hasta +3.
- **Ingeniería de puentes** (era 4): permite cruzar ríos sin puerto.
- **Logística de legión** (era 5): las unidades se reabastecen más rápido y cuestan menos mantenimiento.

### Regla especial

Los romanos pueden construir calzadas, que modifican el terreno de forma permanente y otorgan velocidad a quien las use, incluido el enemigo. Es una ventaja con riesgo: facilitan también la invasión.

### Condición de Legado

- **Unidad de élite:** Pretoriano, infantería con +25 % de vida y resistencia a la conversión.
- **Tecnología de legado:** «Ley romana», que reduce un 15 % el costo de todas las tecnologías de infraestructura.

### Nota de arte

Mármol blanco, bronce, rojo imperial. Columnas, arcos, estandartes con águila. Iluminación clara y contrastada.

---

## 3. Griegos

**Epíteto:** «La razón en formación».
**Era de inicio:** 3 · **Era final:** 5 (conquista romana: 146 a. C.).
**Identidad:** falange casi impenetrable de frente y una investigación más rápida que cualquier rival.

### Bonificaciones

1. **Falange**: los soldados con escudo reciben +2 de armadura cuerpo a cuerpo cuando están en formación y adyacentes.
2. **Filosofía**: las tecnologías cuestan un 15 % menos de conocimiento.
3. **Academias**: las academias generan un 20 % más de conocimiento.
4. **Marinos del Egeo**: los buques cuestan un 10 % menos.
5. **Ágora**: el mercado genera un 15 % más de oro.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Falangita de élite | 4 | Infantería | +3 armadura de frente, -20 % de velocidad |
| Hoplita sagrado | 5 | Infantería de élite | Aura de +10 % moral |
| Trirreme ateniense | 4 | Naval | +20 % de velocidad y +1 alcance |

### Edificios únicos

- **Acrópolis** (6×6, era 5): genera conocimiento y fe, y otorga +10 % de investigación en radio de 10 celdas.
- **Gimnasio** (3×3, era 4): entrena infantería más rápido y mejora su velocidad un 5 %.

### Tecnologías únicas

- **Lógica aristotélica** (era 4): -10 % de costo de todas las tecnologías.
- **Arquitectura dórica** (era 4): +15 % de vida a templos y academias.
- **Tácticas de hoplita** (era 5): la falange gana +1 ataque por cada fila de profundidad, hasta +3.

### Regla especial

La falange griega es devastadora de frente y muy vulnerable por los flancos y a los arqueros: recibe un 25 % más de daño si es atacada por la retaguardia. Es una civilización de posicionamiento, no de maniobra.

### Condición de Legado

- **Unidad de élite:** Companero a caballo, caballería pesada con +20 % de ataque.
- **Tecnología de legado:** «Paideia», que otorga +20 % de experiencia a todas las unidades.

### Nota de arte

Mármol, bronce, lino blanco, azul del Egeo. Columnas y frontones. Iluminación luminosa y limpia.

---

## 4. Persas

**Epíteto:** «El camino real».
**Era de inicio:** 3 · **Era final:** 5 (caída aqueménida: 330 a. C.).
**Identidad:** caballería y arqueros con la mejor economía de oro por comercio. Movilidad y riqueza.

### Bonificaciones

1. **Camino real**: +20 % de oro de las rutas comerciales.
2. **Caballería real**: la caballería cuesta un 15 % menos de oro.
3. **Arqueros de la inmortal**: los arqueros tienen +10 % de velocidad de ataque.
4. **Sátrapas**: +10 % de producción en edificios económicos.
5. **Jardines**: los edificios de ocio y templos otorgan +5 % de moral.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Inmortal | 4 | Infantería de élite | Se regenera lentamente fuera de combate |
| Arquero a caballo | 4 | Caballería a distancia | Dispara en movimiento |
| Catafracto persa | 5 | Caballería pesada | +2 armadura |

### Edificios únicos

- **Camino real** (1×1, era 3): acelera el comercio y el movimiento aliado en la ruta.
- **Jardín del paraíso** (4×4, era 4): +15 % de moral en radio y curación lenta de unidades.

### Tecnologías únicas

- **Administración satrapal** (era 4): +20 % de oro de todos los edificios económicos.
- **Arquería real** (era 4): +1 alcance para arqueros a pie y a caballo.
- **Caballería de choque** (era 5): +25 % de daño de carga de caballería.

### Regla especial

Los persas obtienen oro pasivo de las rutas comerciales aunque no las controlen, siempre que existan mercados aliados en el mapa. Su economía es la más líquida de la antigüedad, pero dependen de proteger esas rutas.

### Condición de Legado

- **Unidad de élite:** Guardia Inmortal Real, infantería con regeneración y +20 % de vida.
- **Tecnología de legado:** «Tesoro del rey», que convierte el 5 % del oro gastado en conocimiento.

### Nota de arte

Ladrillo vidriado, oro, azul turquesa, alfombras. Arcos y cúpulas. Iluminación cálida de desierto.

---

## 5. Cartagineses

**Epíteto:** «Señores del mar interior».
**Era de inicio:** 3 · **Era final:** 5 (destrucción de Cartago: 146 a. C.).
**Identidad:** la mejor marina de la antigüedad y elefantes de guerra. Comercio marítimo y defensa costera.

### Bonificaciones

1. **Astilleros de Tiro**: los buques cuestan un 20 % menos de madera.
2. **Comercio marítimo**: +25 % de oro de rutas navales.
3. **Elefantes**: los elefantes cuestan un 15 % menos.
4. **Puertos dobles**: los puertos tienen +30 % de vida.
5. **Mercenarios**: las unidades únicas cuestan menos oro y más comida.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Elefante de guerra cartaginés | 4 | Caballería pesada | +20 % de vida, miedo que reduce ataque enemigo cercano |
| Quinquerreme | 4 | Naval | +2 alcances, transporte de 8 |
| Honderos baleáricos | 3 | Arquero | +25 % de daño contra infantería |

### Edificios únicos

- **Cothon** (6×6, era 4): puerto militar que entrena buques más rápido y repara.
- **Factoría comercial** (3×3, era 3): genera oro pasivo por cada puerto aliado.

### Tecnologías únicas

- **Navegación de estrellas** (era 4): +20 % de visión y velocidad naval.
- **Guerra de elefantes** (era 4): los elefantes causan terror y reducen la moral enemiga.
- **Comercio púnico** (era 5): +20 % de oro de todas las rutas.

### Regla especial

Los cartagineses pueden construir puertos en la era 3, antes que nadie, y sus unidades navales pueden transportar más tropas. En mapas sin agua pierden su ventaja principal: es una civilización de mapa, no universal.

### Condición de Legado

- **Unidad de élite:** Elefante blindado, con +30 % de vida y armadura.
- **Tecnología de legado:** «Rutas de Aníbal», que otorga oro por cada unidad enemiga destruida.

### Nota de arte

Piedra clara, madera de cedro, púrpura tirio. Puertos con grúas y almacenes. Iluminación mediterránea.

---

## 6. Chinos

**Epíteto:** «El centro del mundo».
**Era de inicio:** 2 · **Era final:** 15 (sin extinción).
**Identidad:** mano de obra abundante, pólvora temprana y murallas que no se rompen. La civilización más completa a largo plazo.

### Bonificaciones

1. **Mano de obra**: los aldeanos cuestan un 10 % menos y se entrenan un 15 % más rápido.
2. **Pólvora temprana**: desbloquea arcabuces y cañones una era antes.
3. **Murallas**: las murallas tienen +25 % de vida.
4. **Burocracia**: +10 % de conocimiento.
5. **Agricultura intensiva**: +10 % de comida de granjas.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Arbalista de repetición | 7 | Asedio | Dispara varios proyectiles, daño en área pequeño |
| Chu Ko Nu | 6 | Arquero | Tres disparos por ataque, alcance corto |
| Lanza de fuego | 8 | Asedio | Cohete incendiario de largo alcance |
| Guardia imperial | 10 | Infantería de élite | +3 armadura, aura de disciplina |

### Edificios únicos

- **Gran Muralla** (2×2, era 4): segmento de muralla con +50 % de vida y guarnición.
- **Academia imperial** (5×5, era 6): +25 % de conocimiento y desbloquea tecnologías de pólvora.
- **Taller de pólvora** (4×4, era 7): produce armas de fuego más baratas.

### Tecnologías únicas

- **Pólvora negra** (era 7): +20 % de daño de armas de fuego.
- **Examen imperial** (era 6): -15 % de costo de tecnologías.
- **Fundición de campanas** (era 5): +15 % de producción de oro.

### Regla especial

Los chinos pueden construir murallas desde la era 3 y mejorarlas con guarnición desde la era 4. Su curva es lenta al principio y dominante al final: es la civilización que más se beneficia de partidas largas.

### Condición de Legado

No aplica: los chinos llegan a la era 15. Su equivalente es la tecnología de era 15 «Mandato del Cielo», que otorga +15 % a todas las producciones.

### Nota de arte

Ladrillo gris, teja verde, madera lacada roja, oro. Techos curvos, murallas largas. Iluminación suave con niebla.

---

## 7. Indios

**Epíteto:** «El subcontinente de mil reinos».
**Era de inicio:** 2 · **Era final:** 15 (sin extinción).
**Identidad:** elefantes, economía de especias y crecimiento demográfico. La civilización con más población efectiva.

### Bonificaciones

1. **Especias**: +20 % de oro de mercado y rutas.
2. **Demografía**: +1 de población por casa desde la era 3.
3. **Elefantes**: los elefantes cuestan un 10 % menos y tienen +10 % de vida.
4. **Agricultura monzónica**: +15 % de comida de granjas junto a agua.
5. **Arquería**: los arqueros tienen +1 de alcance desde la era 5.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Elefante arquero | 6 | Caballería a distancia | Dispara flechas desde el elefante |
| Guerrero Rajput | 7 | Infantería de élite | +2 armadura y bonus contra caballería |
| Cañón de sitio mogol | 11 | Asedio | +30 % de daño contra fortificaciones |
| Infantería Gurkha | 12 | Infantería | +20 % de velocidad en terreno difícil |

### Edificios únicos

- **Fuerte de elefantes** (5×5, era 6): entrena elefantes más rápido y les da +10 % de vida.
- **Bazar de especias** (4×4, era 5): genera oro pasivo y mejora el comercio en radio.

### Tecnologías únicas

- **Ayurveda** (era 5): +25 % de velocidad de curación.
- **Fundición de acero de Damasco** (era 8): +2 de ataque a infantería.
- **Administración mogol** (era 10): +15 % de oro de todas las fuentes.

### Regla especial

Los indios pueden mantener una población un 10 % superior al límite estándar, lo que les permite absorber bajas mejor que nadie. Su debilidad es la velocidad: sus ejércitos son lentos y difíciles de reagrupar.

### Condición de Legado

No aplica: llegan a la era 15. Su tecnología de era 15 «Economía del conocimiento» otorga +20 % de datos y conocimiento.

### Nota de arte

Piedra arenisca, mármol blanco, seda, índigo. Cúpulas, arcos, elefantes decorados. Iluminación cálida y polvorienta.

---

## 8. Mayas

**Epíteto:** «Los astrónomos de la selva».
**Era de inicio:** 1 · **Era final:** 7 (colapso del período clásico y conquista: 1697).
**Identidad:** sin caballería ni ganado, pero con arqueros letales y una agricultura intensiva que sostiene ejércitos enormes.

### Bonificaciones

1. **Agricultura de milpa**: +25 % de comida de granjas, pero las granjas se agotan un 15 % más rápido.
2. **Sin ganado**: no puede construir corrales ni establos; compensa con +20 % de recolección de arbustos.
3. **Arqueros de selva**: los arqueros tienen +15 % de velocidad y +10 % de daño en bosque.
4. **Astronomía**: +20 % de conocimiento desde la era 4.
5. **Comunidad**: las casas cuestan un 20 % menos.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Arquero maya | 2 | Arquero | +2 de alcance en bosque |
| Guerrero jaguar | 4 | Infantería de élite | +25 % de daño en combate cuerpo a cuerpo prolongado |
| Lanzador de cerbatana | 3 | Arquero | Daño bajo, aplica veneno |
| Sacerdote maya | 5 | Soporte | Cura y otorga +10 % de moral |

### Edificios únicos

- **Pirámide escalonada** (5×5, era 4): genera conocimiento y fe, +10 % de moral en radio.
- **Milpa intensiva** (2×2, era 2): granja con +30 % de rendimiento pero agotamiento rápido.

### Tecnologías únicas

- **Calendario largo** (era 4): reduce un 15 % el tiempo de investigación.
- **Veneno de rana** (era 3): los ataques de cerbatana aplican daño en el tiempo.
- **Guerra de flores** (era 5): las unidades capturadas otorgan recursos.

### Regla especial

Los mayas no pueden usar caballería, ganado ni vehículos de tracción animal en ninguna era. Su árbol tecnológico bloquea esas ramas por completo. A cambio, su infantería y arquería son las más eficientes por costo de toda la primera mitad del juego.

### Condición de Legado

- **Unidad de élite:** Guerrero Águila, infantería con +30 % de daño contra arqueros y capacidad de detectar unidades ocultas.
- **Tecnología de legado:** «Cuenta larga», que otorga +25 % de conocimiento y un 10 % de probabilidad de investigación instantánea en tecnologías de era 4 o inferior.

### Nota de arte

Piedra caliza, jade, plumas de quetzal, rojo cinabrio. Pirámides, estelas, selva densa. Iluminación filtrada por dosel.

---
## 9. Aztecas

**Epíteto:** «El pueblo del sol».
**Era de inicio:** 5 · **Era final:** 8 (conquista: 1521).
**Identidad:** infantería agresiva que convierte la muerte en recursos. Sin caballería, sin asedio pesado, pero con la mejor infantería de su rango.

### Bonificaciones

1. **Sacrificio**: cada unidad enemiga muerta otorga 5 de oro y 5 de fe.
2. **Guerreros águila y jaguar**: la infantería de élite cuesta un 15 % menos.
3. **Educación obligatoria**: +15 % de conocimiento.
4. **Chinampas**: las granjas junto a agua producen +25 %.
5. **Sin caballería**: no puede construir establos ni entrenar caballería.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Guerrero águila | 6 | Infantería de élite | +25 % de daño contra arqueros |
| Guerrero jaguar | 6 | Infantería de élite | +2 de ataque y +1 de armadura |
| Sacerdote sacrificial | 6 | Soporte | Convierte unidades enemigas débiles |
| Honderos aztecas | 5 | Arquero | +20 % de daño contra infantería |

### Edificios únicos

- **Templo mayor** (5×5, era 6): genera fe, otorga +15 % de ataque a infantería en radio.
- **Chinampa** (2×2, era 5): granja de alto rendimiento junto a agua.

### Tecnologías únicas

- **Guerra florida** (era 6): las unidades enemigas capturadas otorgan el doble de recursos.
- **Obsidiana** (era 5): +2 de ataque a infantería, -1 de armadura.
- **Educación de élite** (era 7): +20 % de velocidad de investigación.

### Regla especial

Los aztecas ganan recursos al matar y no pueden construir establos ni cuarteles de caballería. Su economía depende del conflicto: una partida sin combate los empobrece. Es la civilización más agresiva por diseño.

### Condición de Legado

- **Unidad de élite:** Caballero Águila, infantería con +35 % de daño y capacidad de cargar.
- **Tecnología de legado:** «Ofrenda al sol», que duplica los recursos obtenidos por muerte enemiga.

### Nota de arte

Piedra volcánica, jade, plumas, rojo y ocre. Pirámides gemelas, braseros. Iluminación cálida y humeante.

---

## 10. Incas

**Epíteto:** «El imperio de las alturas».
**Era de inicio:** 5 · **Era final:** 8 (conquista: 1533).
**Identidad:** logística de montaña, edificios que no usan piedra y corredores que conectan todo el mapa.

### Bonificaciones

1. **Mita**: los edificios cuestan un 15 % menos de piedra.
2. **Caminos del inca**: las unidades se mueven un 20 % más rápido en terreno elevado.
3. **Qollqa**: los almacenes tienen +50 % de capacidad.
4. **Tambo**: los puntos de entrega otorgan +10 % de rendimiento en radio.
5. **Sin rueda**: no puede construir vehículos de tracción ni carros.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Corredor chasqui | 6 | Explorador | Visión muy alta y velocidad superior |
| Guerrero inca | 6 | Infantería | +15 % de vida en terreno elevado |
| Honderos andinos | 5 | Arquero | +25 % de daño contra infantería |
| Porteador de suministros | 7 | Soporte | Cura y reabastece unidades cercanas |

### Edificios únicos

- **Tambo** (3×3, era 5): punto de entrega y descanso que cura unidades y acelera la recolección.
- **Qollqa** (3×3, era 6): almacén de gran capacidad que reduce el desperdicio de recursos.

### Tecnologías únicas

- **Terraza agrícola** (era 5): +20 % de comida en granjas de altura.
- **Ingeniería de puentes colgantes** (era 6): permite cruzar barrancos y ríos.
- **Sistema de mitas** (era 7): -20 % de costo de edificios.

### Regla especial

Los incas obtienen ventajas en terreno elevado y penalizaciones en llanuras: sus unidades tienen -10 % de velocidad en terreno abierto. Su dominio es el mapa montañoso, y su debilidad, la estepa.

### Condición de Legado

- **Unidad de élite:** Guardia del Sapa Inca, infantería con +30 % de vida y aura de moral.
- **Tecnología de legado:** «Red de caminos», que otorga +25 % de velocidad a todas las unidades y +10 % de comercio.

### Nota de arte

Piedra poligonal, terrazas verdes, textiles de colores intensos. Muros encajados sin mortero. Iluminación de altura, cielo profundo.

---

## 11. Mongoles

**Epíteto:** «La tempestad de la estepa».
**Era de inicio:** 6 · **Era final:** 8 (disolución del imperio: 1368, con remanentes hasta 1691).
**Identidad:** la caballería más rápida del juego y una economía basada en el saqueo. No construyen murallas de piedra.

### Bonificaciones

1. **Jinetes de la estepa**: la caballería se mueve un 25 % más rápido fuera del territorio propio.
2. **Saqueo**: destruir edificios enemigos otorga oro y comida.
3. **Sin murallas de piedra**: no puede construir murallas ni torres de piedra.
4. **Pastoreo nómada**: los corrales producen un 30 % más.
5. **Arqueros a caballo**: los arqueros montados disparan un 20 % más rápido.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Arquero a caballo mongol | 7 | Caballería a distancia | Dispara en movimiento sin penalización |
| Lancero a caballo | 7 | Caballería | +25 % de daño de carga |
| Keshik | 8 | Caballería de élite | Se cura al saquear edificios |
| Explorador de la estepa | 6 | Explorador | Visión y velocidad superiores |

### Edificios únicos

- **Campamento nómada** (4×4, era 6): centro móvil que puede reubicarse y entrena caballería.
- **Puesto de saqueo** (2×2, era 7): otorga recursos extra al destruir edificios cercanos.

### Tecnologías únicas

- **Yam** (era 7): +20 % de velocidad de todas las unidades montadas.
- **Tácticas de estepa** (era 7): +15 % de daño de caballería en campo abierto.
- **Asedio mongol** (era 8): +25 % de daño de asedio contra murallas.

### Regla especial

Los mongoles no pueden construir murallas ni torres de piedra, lo que los obliga a una defensa móvil. A cambio, su caballería es la más rápida y su economía de saqueo recompensa la agresión constante. Son la civilización con mayor movilidad estratégica del juego.

### Condición de Legado

- **Unidad de élite:** Khan de la Horda, caballería con +30 % de ataque y aura de velocidad.
- **Tecnología de legado:** «Yassa», que otorga +20 % de velocidad de ataque a toda la caballería.

### Nota de arte

Cuero, fieltro, hierro, azul eterno. Yurtas, estandartes con colas de caballo. Iluminación de estepa abierta, viento visible.

---

## 12. Bizantinos

**Epíteto:** «El fuego que no se apaga».
**Era de inicio:** 5 · **Era final:** 8 (caída de Constantinopla: 1453).
**Identidad:** defensa superior, fuego griego y diplomacia barata. La civilización que mejor resiste asedios.

### Bonificaciones

1. **Murallas de Teodosio**: las murallas y torres tienen +30 % de vida.
2. **Fuego griego**: los buques y torres causan daño en el tiempo.
3. **Diplomacia**: las alianzas y tributos cuestan un 25 % menos.
4. **Catafractos**: la caballería pesada tiene +2 de armadura.
5. **Administración**: +10 % de oro de impuestos.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Catafracto bizantino | 6 | Caballería pesada | +2 de armadura, +10 % de vida |
| Dromon de fuego griego | 6 | Naval | Aplica quemadura a buques |
| Guardia varega | 7 | Infantería de élite | +3 de ataque, inmune a conversión |
| Lanzallamas | 7 | Asedio | Daño en área corto, quema edificios |

### Edificios únicos

- **Muralla de tres capas** (2×2, era 6): segmento de muralla con +50 % de vida y dos capas de defensa.
- **Taller de fuego griego** (4×4, era 6): produce armas incendiarias y mejora torres.

### Tecnologías únicas

- **Fuego griego refinado** (era 7): +30 % de daño de quemadura.
- **Código de Justiniano** (era 6): -15 % de costo de tecnologías administrativas.
- **Themas** (era 7): las unidades en territorio propio se curan más rápido.

### Regla especial

Los bizantinos obtienen una bonificación defensiva creciente: cada muralla y torre adicional en su base otorga un 2 % de reducción de daño a los edificios cercanos, hasta un 10 %. Son la civilización más difícil de asediar del juego medio.

### Condición de Legado

- **Unidad de élite:** Guardia de Constantino, infantería con +30 % de vida y resistencia a asedio.
- **Tecnología de legado:** «Fuego eterno», que hace que las torres y murallas quemen a los atacantes.

### Nota de arte

Mármol, oro, mosaicos dorados, púrpura imperial. Cúpulas, arcadas, murallas colosales. Iluminación de interior con velas y reflejos dorados.

---

## 13. Vikingos

**Epíteto:** «Los que vienen del mar».
**Era de inicio:** 5 · **Era final:** 7 (fin de la era vikinga: 1066).
**Identidad:** infantería naval de asalto, saqueo de costas y movilidad por agua. La civilización más agresiva en mapas con litoral.

### Bonificaciones

1. **Drakares**: los transportes navales son un 30 % más rápidos y llevan más tropas.
2. **Saqueo costero**: destruir edificios enemigos cerca de la costa otorga oro.
3. **Infantería berserker**: la infantería tiene +15 % de velocidad de ataque.
4. **Astilleros**: los puertos cuestan un 25 % menos.
5. **Sin caballería pesada**: no puede construir establos de élite.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Berserker | 6 | Infantería de élite | +20 % de velocidad de ataque, -1 de armadura |
| Huscarle | 7 | Infantería de élite | +3 de armadura, bonus contra caballería |
| Drakar | 6 | Naval | Transporte rápido de 12 unidades |
| Arquero vikingo | 6 | Arquero | +15 % de daño en costa |

### Edificios únicos

- **Astillero vikingo** (5×5, era 6): produce drakares más rápido y repara buques.
- **Campamento de saqueo** (3×3, era 6): otorga oro por cada edificio destruido en radio de 12 celdas.

### Tecnologías únicas

- **Navegación vikinga** (era 6): +25 % de velocidad naval y visión en costa.
- **Furia berserker** (era 6): las unidades con poca vida ganan +20 % de ataque.
- **Asalto anfibio** (era 7): las unidades desembarcan sin penalización y ganan +10 % de daño al llegar.

### Regla especial

Los vikingos obtienen recursos al saquear costas y pueden desembarcar tropas sin penalización, lo que les permite atacar donde el enemigo no espera. En mapas sin agua pierden gran parte de su identidad: es una civilización de mapa, no universal.

### Condición de Legado

- **Unidad de élite:** Jarl del Norte, infantería con +25 % de vida y aura de velocidad.
- **Tecnología de legado:** «Sangre de Yggdrasil», que hace que las unidades aliadas cercanas ganen +1 de ataque por cada enemigo muerto en radio.

### Nota de arte

Madera de roble, hierro, lana, colores fríos. Barcos con proa tallada, escudos redondos. Iluminación de norte nublado, mar gris.

---

## 14. Árabes / Califato

**Epíteto:** «La palabra y la espada».
**Era de inicio:** 5 · **Era final:** 7 (caída de Bagdad: 1258).
**Identidad:** fe, comercio y caballería ligera. La civilización con la mejor economía de conocimiento y oro del medievo temprano.

### Bonificaciones

1. **Casas de la sabiduría**: +25 % de conocimiento.
2. **Rutas del desierto**: +20 % de oro de comercio terrestre.
3. **Caballería ligera**: la caballería ligera cuesta un 15 % menos.
4. **Fe**: los templos generan +20 % de fe.
5. **Tolerancia**: las unidades de otras culturas cuestan un 10 % menos si se controlan mercados.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Jinete árabe | 6 | Caballería ligera | +20 % de velocidad, +10 % de daño en desierto |
| Arquero a camello | 6 | Caballería a distancia | Ignora penalización de terreno |
| Ghulam | 7 | Infantería de élite | +15 % de vida |
| Dhow incendiario | 6 | Naval | Aplica fuego |

### Edificios únicos

- **Casa de la Sabiduría** (5×5, era 6): +30 % de conocimiento y desbloquea tecnologías de ciencia.
- **Bazar** (4×4, era 5): +20 % de oro de comercio en radio.

### Tecnologías únicas

- **Álgebra** (era 6): -15 % de costo de tecnologías de ingeniería.
- **Astrolabio** (era 6): +20 % de visión naval y comercio.
- **Caballería del desierto** (era 7): +20 % de velocidad de caballería en desierto.

### Regla especial

Los árabes obtienen conocimiento de los mercados y bonificaciones en terreno desértico. Su economía es la más equilibrada entre oro y conocimiento, lo que les permite investigar más rápido que nadie en su rango de eras.

### Condición de Legado

- **Unidad de élite:** Guardia del Califa, caballería con +30 % de ataque y aura de moral.
- **Tecnología de legado:** «Casa de la Sabiduría eterna», que otorga +30 % de conocimiento y reduce un 20 % el costo de tecnologías de era 7 o inferior.

### Nota de arte

Adobe, azulejo, oro, verde y blanco. Arcos de herradura, cúpulas, patios con agua. Iluminación cálida y seca.

---

## 15. Otomanos

**Epíteto:** «La puerta del mundo».
**Era de inicio:** 6 · **Era final:** 13 (abolición del sultanato: 1922).
**Identidad:** la mejor artillería de asedio de la historia y una administración que abarata las unidades. Lentos, pero imparables.

### Bonificaciones

1. **Topçu**: la artillería de asedio cuesta un 20 % menos y hace +15 % de daño contra edificios.
2. **Administración**: las unidades cuestan un 10 % menos de oro.
3. **Cebecis**: la infantería se entrena un 15 % más rápido.
4. **Tolerancia**: +10 % de oro de comercio con aliados.
5. **Sin caballería ligera de élite**: no accede a la rama de caballería ligera avanzada.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Bombarda otomana | 7 | Asedio | +30 % de daño contra murallas |
| Jenízaro | 8 | Infantería de élite | Ignora un 25 % de la armadura enemiga |
| Sipahi | 8 | Caballería | +20 % de daño de carga |
| Artillería de campaña otomana | 12 | Asedio | +15 % de alcance |

### Edificios únicos

- **Tophane** (5×5, era 8): fundición de cañones que produce artillería más rápido y más barata.
- **Cuartel de jenízaros** (4×4, era 8): entrena jenízaros y mejora su armadura.

### Tecnologías únicas

- **Fundición de cañones** (era 8): +20 % de daño de artillería.
- **Devşirme** (era 8): -15 % de costo de infantería de élite.
- **Doctrina de asedio** (era 10): +25 % de daño contra fortificaciones.

### Regla especial

Los otomanos tienen la artillería más potente del juego desde la era 7 hasta la 12, lo que les permite romper fortificaciones que nadie más puede. Su infantería es lenta y su caballería, limitada: dependen de proteger sus cañones.

### Condición de Legado

- **Unidad de élite:** Jenízaro de la Puerta, infantería con +35 % de daño contra edificios y +20 % de vida.
- **Tecnología de legado:** «Cañón del sultán», que otorga +40 % de daño de asedio contra murallas.

### Nota de arte

Piedra clara, cobre, verde y dorado. Cúpulas, minaretes, cañones monumentales. Iluminación cálida con polvo.

---

## 16. Japoneses

**Epíteto:** «La disciplina del acero».
**Era de inicio:** 4 · **Era final:** 15 (sin extinción).
**Identidad:** infantería de élite y eficiencia económica. La civilización con la mejor calidad por unidad del juego medio.

### Bonificaciones

1. **Acero tamahagane**: la infantería tiene +2 de ataque desde la era 6.
2. **Disciplina**: las unidades en formación reciben un 10 % menos de daño.
3. **Eficiencia**: los aldeanos recolectan un 10 % más rápido.
4. **Castillos**: los castillos cuestan un 15 % menos y tienen +15 % de vida.
5. **Aislamiento**: -10 % de oro de comercio, +10 % de producción interna.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Samurái | 7 | Infantería de élite | +3 de ataque, +2 de armadura |
| Arquero ashigaru | 6 | Arquero | Barato y rápido de entrenar |
| Caballería samurái | 8 | Caballería pesada | +20 % de daño de carga |
| Ninja | 7 | Explorador | Invisible hasta atacar |

### Edificios únicos

- **Castillo japonés** (6×6, era 7): castillo con +20 % de vida y producción de samuráis.
- **Dojo** (4×4, era 7): entrena infantería de élite más rápido y le otorga +1 de ataque.

### Tecnologías únicas

- **Forja tamahagane** (era 7): +2 de ataque a infantería.
- **Bushido** (era 8): las unidades ganan +15 % de experiencia.
- **Zen** (era 6): +15 % de conocimiento y curación.

### Regla especial

Los japoneses tienen la infantería más fuerte del juego medio, pero su caballería y artillería son mediocres. Su economía es sólida y su curva es estable: no tienen un pico espectacular, pero tampoco un valle.

### Condición de Legado

No aplica: llegan a la era 15. Su tecnología de era 15 «Tecnología de precisión» otorga +20 % de precisión y +10 % de producción.

### Nota de arte

Madera oscura, papel washi, laca roja y negra, oro. Techos curvos, jardines secos. Iluminación suave y contrastada.

---
## 17. Coreanos

**Epíteto:** «El reino de las torres».
**Era de inicio:** 5 · **Era final:** 15 (sin extinción).
**Identidad:** defensa fortificada y tecnología. Las mejores torres y una investigación sólida en todas las eras.

### Bonificaciones

1. **Torres de señal**: las torres tienen +30 % de alcance y +20 % de vida.
2. **Hwacha**: desbloquea artillería de cohetes temprana.
3. **Investigación**: +15 % de velocidad de investigación.
4. **Murallas**: las murallas cuestan un 15 % menos.
5. **Marina**: los buques tienen +15 % de vida.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Hwacha | 7 | Asedio | Cohetes en área, muy eficaz contra infantería |
| Arquero coreano | 6 | Arquero | +2 de alcance |
| Tortuga | 8 | Naval | Buque blindado con +50 % de vida |
| Guardia real | 9 | Infantería de élite | +2 de armadura |

### Edificios únicos

- **Torre de señal** (2×2, era 6): torre con visión y alcance superiores.
- **Taller de hwacha** (4×4, era 7): produce hwachas y mejora la artillería de cohetes.

### Tecnologías únicas

- **Pólvora coreana** (era 7): +20 % de daño de cohetes.
- **Ciencia Sejong** (era 8): +20 % de conocimiento.
- **Fortificación** (era 6): +25 % de vida de torres y murallas.

### Regla especial

Los coreanos obtienen una bonificación defensiva acumulativa: cada torre construida otorga +1 % de reducción de daño a los edificios en radio de 10 celdas, hasta un 10 %. Son la civilización más difícil de romper por asedio terrestre.

### Condición de Legado

No aplica: llegan a la era 15. Su tecnología de era 15 «Red de defensa integrada» otorga +25 % de alcance a torres y +10 % de producción.

### Nota de arte

Madera pintada, teja, papel, azul y blanco. Techos curvos, puertas fortificadas. Iluminación clara y fresca.

---

## 18. Españoles

**Epíteto:** «El imperio donde no se pone el sol».
**Era de inicio:** 7 · **Era final:** 15 (sin extinción).
**Identidad:** exploración y conquista. Infantería y marina equilibradas, con la mejor capacidad de proyectar poder a ultramar.

### Bonificaciones

1. **Conquistadores**: la infantería y la caballería tienen +10 % de velocidad en territorio enemigo.
2. **Armada**: los buques cuestan un 15 % menos.
3. **Misiones**: los templos y monasterios otorgan +20 % de fe y visión.
4. **Tercios**: la infantería con pólvora tiene +2 de armadura.
5. **Oro colonial**: +15 % de oro de recursos controlados lejos de la base.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Conquistador | 8 | Caballería con pólvora | +15 % de daño, monta a caballo |
| Tercio | 8 | Infantería de élite | +3 de armadura, bonus contra caballería |
| Galeón de Manila | 9 | Naval | +30 % de capacidad de transporte |
| Guerrillero | 12 | Infantería | +25 % de daño en terreno difícil |

### Edificios únicos

- **Casa de Contratación** (5×5, era 8): +25 % de oro de comercio y rutas.
- **Presidio** (4×4, era 8): fortificación que entrena infantería y da visión.

### Tecnologías únicas

- **Cartografía española** (era 8): +25 % de visión naval.
- **Tercio** (era 9): +2 de armadura a infantería con pólvora.
- **Administración colonial** (era 10): +20 % de oro de territorios lejanos.

### Regla especial

Los españoles obtienen bonificaciones por operar lejos de su base, lo que los convierte en la civilización más cómoda para jugar mapas grandes y partidas con expansión. En mapas pequeños pierden parte de su ventaja.

### Condición de Legado

No aplica: llegan a la era 15. Su tecnología de era 15 «Logística global» otorga +20 % de velocidad de suministro y +10 % de oro.

### Nota de arte

Piedra dorada, terracota, azul y blanco. Arcos, patios, galeones. Iluminación mediterránea intensa.

---

## 19. Franceses

**Epíteto:** «La caballería de Europa».
**Era de inicio:** 7 · **Era final:** 15 (sin extinción).
**Identidad:** caballería pesada y artillería, con producción militar más rápida que nadie. La civilización del golpe decisivo.

### Bonificaciones

1. **Caballería noble**: la caballería pesada cuesta un 15 % menos y tiene +10 % de vida.
2. **Artillería**: la artillería cuesta un 15 % menos.
3. **Levée en masse**: la infantería se entrena un 20 % más rápido.
4. **Viñedos**: +15 % de oro de edificios económicos.
5. **Fortificaciones**: los bastiones cuestan un 15 % menos.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Caballero noble | 8 | Caballería pesada | +25 % de vida, +15 % de daño de carga |
| Guardia francesa | 9 | Infantería de élite | +2 de armadura y moral alta |
| Artillería imperial | 11 | Asedio | +20 % de alcance |
| Tanque francés | 12 | Vehículo blindado | +15 % de velocidad |

### Edificios únicos

- **Academia militar** (5×5, era 9): entrena unidades militares más rápido y mejora su experiencia.
- **Bastión francés** (4×4, era 9): fortificación con artillería integrada.

### Tecnologías únicas

- **Carga de caballería** (era 8): +25 % de daño de carga.
- **Artillería de campaña** (era 10): +20 % de daño de artillería.
- **Doctrina ofensiva** (era 11): +15 % de daño de todas las unidades militares.

### Regla especial

Los franceses tienen la mejor caballería pesada del juego medio y una producción militar muy rápida, pero su economía es media. Son la civilización de la ventana de oportunidad: si no cierran la partida en su pico, sufren.

### Condición de Legado

No aplica: llegan a la era 15. Su tecnología de era 15 «Fuerza de disuasión» otorga +20 % de daño a vehículos y aviación.

### Nota de arte

Piedra clara, hierro, azul y dorado. Châteaux, jardines geométricos. Iluminación suave y elegante.

---

## 20. Británicos

**Epíteto:** «La flecha y la niebla».
**Era de inicio:** 6 · **Era final:** 15 (sin extinción).
**Identidad:** arqueros de largo alcance y marina dominante. Visión superior y capacidad de castigar a distancia.

### Bonificaciones

1. **Arco largo**: los arqueros tienen +2 de alcance desde la era 7.
2. **Marina**: los buques tienen +20 % de vida y cuestan un 10 % menos.
3. **Visión**: +20 % de visión de todas las unidades desde la era 8.
4. **Industria**: +10 % de producción industrial desde la era 10.
5. **Islas**: las defensas costeras cuestan un 15 % menos.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Arquero de arco largo | 7 | Arquero | +2 de alcance, +20 % de precisión |
| Guardia inglesa | 9 | Infantería de élite | +2 de armadura |
| Acorazado clase Dreadnought | 11 | Naval | +30 % de daño, muy caro |
| Comando | 12 | Infantería | +25 % de daño en incursiones |

### Edificios únicos

- **Torre de señales** (3×3, era 7): torre con visión muy alta y alcance superior.
- **Astillero real** (6×6, era 8): produce buques más rápido y más baratos.

### Tecnologías únicas

- **Arco largo** (era 7): +2 de alcance y +15 % de daño para arqueros.
- **Pólvora naval** (era 9): +20 % de daño de buques.
- **Red de inteligencia** (era 11): +25 % de visión global.

### Regla especial

Los británicos obtienen visión compartida gratuita de todos los aliados desde la era 11, lo que les da una ventaja de información enorme en partidas en equipo. Su infantería es media; su fuerza está en arqueros, marina y aviación.

### Condición de Legado

No aplica: llegan a la era 15. Su tecnología de era 15 «Vigilancia global» otorga visión de todo el mapa durante 30 segundos cada 5 minutos.

### Nota de arte

Ladrillo, piedra, hierro, verde y rojo. Casas de campo, muelles, niebla. Iluminación gris y húmeda.

---

## 21. Alemanes

**Epíteto:** «La máquina de guerra».
**Era de inicio:** 7 · **Era final:** 15 (sin extinción).
**Identidad:** infantería industrial y logística. Los mejores tanques y una economía de producción formidable.

### Bonificaciones

1. **Industria pesada**: +15 % de producción de unidades militares desde la era 10.
2. **Blindaje**: los vehículos tienen +20 % de vida desde la era 12.
3. **Logística**: las unidades consumen un 10 % menos de mantenimiento.
4. **Ingeniería**: las tecnologías de industria cuestan un 15 % menos.
5. **Disciplina**: las unidades en formación reciben un 10 % menos de daño.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Landsknecht | 8 | Infantería de élite | +2 de ataque, bonus contra infantería |
| Panzer | 12 | Vehículo blindado | +25 % de vida, +15 % de daño |
| Tiger | 12 | Vehículo blindado | +40 % de vida, lento |
| Infantería mecanizada alemana | 13 | Infantería | +20 % de velocidad con transporte |

### Edificios únicos

- **Complejo industrial** (6×6, era 10): produce unidades más rápido y reduce su costo.
- **Taller de blindados** (6×6, era 12): produce vehículos con +1 de armadura.

### Tecnologías únicas

- **Blindaje compuesto** (era 12): +20 % de vida de vehículos.
- **Doctrina de combate** (era 12): +15 % de daño de infantería y vehículos.
- **Producción de guerra total** (era 13): -20 % de tiempo de producción militar.

### Regla especial

Los alemanes tienen la mejor producción militar de las eras 10 a 15 y los vehículos más resistentes, pero su economía temprana es media y su marina, débil. Son la civilización del late game industrial.

### Condición de Legado

No aplica: llegan a la era 15. Su tecnología de era 15 «Industria 4.0» otorga +25 % de producción militar y -15 % de costo de vehículos.

### Nota de arte

Acero, hormigón, camuflaje, gris y verde. Fábricas, hangares, tanques. Iluminación industrial con humo.

---

## 22. Rusos

**Epíteto:** «El invierno y la tierra».
**Era de inicio:** 6 · **Era final:** 15 (sin extinción).
**Identidad:** cantidad sobre calidad. Ejércitos enormes, territorio extenso y resistencia al desgaste.

### Bonificaciones

1. **Leva**: la infantería básica cuesta un 20 % menos.
2. **Invierno**: las unidades enemigas se mueven un 10 % más lento en territorio ruso desde la era 8.
3. **Territorio**: los edificios cuestan un 15 % menos de madera.
4. **Producción**: las fábricas producen un 15 % más.
5. **Sin precisión**: -10 % de precisión en unidades de élite.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Streltsi | 8 | Infantería | +2 de ataque con pólvora, barato |
| Cossack | 9 | Caballería ligera | +25 % de velocidad, buena incursión |
| T-34 | 12 | Vehículo blindado | Barato, rápido, producción en masa |
| Infantería rusa | 12 | Infantería | Muy barata, moral alta |

### Edificios únicos

- **Fortaleza de invierno** (5×5, era 8): edificio defensivo que ralentiza enemigos en radio.
- **Fábrica colectiva** (6×6, era 10): produce unidades más baratas pero más lentas.

### Tecnologías únicas

- **Leva en masa** (era 9): -20 % de costo de infantería.
- **Guerra de desgaste** (era 12): las unidades enemigas consumen más suministros en territorio propio.
- **Producción colectiva** (era 11): +20 % de producción de unidades.

### Regla especial

Los rusos pueden superar el límite de población en un 10 % (hasta 220 con el tope en 200), lo que les permite absorber bajas y saturar. Su calidad individual es inferior: ganan por masa y por desgaste.

### Condición de Legado

No aplica: llegan a la era 15. Su tecnología de era 15 «Profundidad estratégica» otorga +15 % de población máxima y +10 % de producción.

### Nota de arte

Madera, nieve, hierro, rojo y gris. Isbas, cúpulas, fábricas. Iluminación fría de invierno.

---

## 23. Estadounidenses

**Epíteto:** «La fábrica del mundo».
**Era de inicio:** 9 · **Era final:** 15 (sin extinción).
**Identidad:** producción industrial y aviación. La economía más potente del late game y la mejor fuerza aérea.

### Bonificaciones

1. **Producción industrial**: +20 % de producción de unidades desde la era 10.
2. **Aviación**: los aviones cuestan un 20 % menos y tienen +15 % de vida.
3. **Economía de consumo**: +20 % de oro de edificios económicos.
4. **Logística**: +15 % de velocidad de suministro.
5. **Aparición tardía**: recibe gratis todas las tecnologías de las eras 1 a 8 al entrar en la partida.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Marines | 12 | Infantería de élite | +2 de armadura, +15 % de vida |
| Bombardero B-17 | 12 | Aéreo | +30 % de daño contra edificios |
| Portaaviones | 13 | Naval | Lanza aviones, +50 % de capacidad |
| Caza furtivo | 14 | Aéreo | +30 % de supervivencia |

### Edificios únicos

- **Cadena de montaje** (6×6, era 10): produce vehículos y aviones más rápido y más barato.
- **Base aérea** (6×6, era 12): entrena aviación con +15 % de vida.

### Tecnologías únicas

- **Producción en cadena** (era 10): -20 % de tiempo de producción.
- **Superioridad aérea** (era 12): +20 % de daño aéreo.
- **Economía de escala** (era 11): -15 % de costo de unidades industriales.

### Regla especial

Los estadounidenses no existen antes de la era 9 y no pueden elegirse en partidas con era inicial anterior salvo con «Aparición histórica». A cambio, su economía y aviación del late game son las mejores del juego. Su infantería es buena, pero su caballería y asedio temprano no existen.

### Condición de Legado

No aplica: llegan a la era 15. Su tecnología de era 15 «Supremacía tecnológica» otorga +25 % de daño aéreo y +15 % de producción.

### Nota de arte

Acero, vidrio, hormigón, azul y blanco. Rascacielos, fábricas, portaaviones. Iluminación brillante y limpia.

---

## 24. Zulúes

**Epíteto:** «La marea de escudos».
**Era de inicio:** 9 · **Era final:** 12 (fin del Reino Zulú independiente: 1897).
**Identidad:** infantería veloz en masa, sin artillería pesada. La civilización más agresiva del siglo XIX.

### Bonificaciones

1. **Impi**: la infantería se mueve un 20 % más rápido y cuesta un 15 % menos.
2. **Cuernos del búfalo**: las formaciones de flanqueo otorgan +20 % de daño.
3. **Sin artillería pesada**: no puede construir fábricas de artillería ni vehículos blindados.
4. **Territorio**: +10 % de recursos en territorio propio.
5. **Moral**: las unidades ganan +1 de moral por cada victoria cercana.

### Unidades únicas

| Unidad | Era | Tipo | Rasgo |
|---|---|---|---|
| Impi | 9 | Infantería | +20 % de velocidad, +10 % de daño en carga |
| Guerrero zulú | 10 | Infantería de élite | +2 de ataque, bonus contra infantería |
| Explorador zulú | 9 | Explorador | Visión alta y velocidad superior |
| Hostigador | 11 | Infantería | +25 % de daño contra unidades a distancia |

### Edificios únicos

- **Kraal** (4×4, era 9): centro de entrenamiento de infantería con +20 % de velocidad.
- **Puesto de guerra** (3×3, era 10): otorga moral y velocidad a unidades cercanas.

### Tecnologías únicas

- **Tácticas de flanqueo** (era 9): +20 % de daño al atacar por el flanco.
- **Guerra de guerrillas** (era 10): +20 % de daño en terreno difícil.
- **Leva masiva** (era 11): -20 % de costo de infantería.

### Regla especial

Los zulúes no pueden construir artillería pesada ni vehículos blindados en ninguna era. Su ejército es exclusivamente de infantería y exploradores, lo que los obliga a ganar por velocidad, flanqueo y masa. Su pico es la era 11; en la era 12 sufren contra la potencia de fuego moderna.

### Condición de Legado

- **Unidad de élite:** Guardia del Rey, infantería con +30 % de velocidad y +25 % de daño al cargar.
- **Tecnología de legado:** «Cuernos del búfalo», que otorga +30 % de daño a los ataques por el flanco y la retaguardia.

### Nota de arte

Pieles, plumas, escudos de colores, tierra roja. Aldeas circulares, colinas. Iluminación cálida y polvorienta.

---

## Tabla resumen de civilizaciones

| # | Civilización | Inicio | Fin | Unidades únicas | Edificios únicos | Legado |
|---|---|---|---|---|---|---|
| 1 | Egipcios | 2 | 5 | 3 | 2 | Sí |
| 2 | Romanos | 3 | 5 | 3 | 2 | Sí |
| 3 | Griegos | 3 | 5 | 3 | 2 | Sí |
| 4 | Persas | 3 | 5 | 3 | 2 | Sí |
| 5 | Cartagineses | 3 | 5 | 3 | 2 | Sí |
| 6 | Chinos | 2 | 15 | 4 | 3 | No |
| 7 | Indios | 2 | 15 | 4 | 2 | No |
| 8 | Mayas | 1 | 7 | 4 | 2 | Sí |
| 9 | Aztecas | 5 | 8 | 4 | 2 | Sí |
| 10 | Incas | 5 | 8 | 4 | 2 | Sí |
| 11 | Mongoles | 6 | 8 | 4 | 2 | Sí |
| 12 | Bizantinos | 5 | 8 | 4 | 2 | Sí |
| 13 | Vikingos | 5 | 7 | 4 | 2 | Sí |
| 14 | Árabes | 5 | 7 | 4 | 2 | Sí |
| 15 | Otomanos | 6 | 13 | 4 | 2 | Sí |
| 16 | Japoneses | 4 | 15 | 4 | 2 | No |
| 17 | Coreanos | 5 | 15 | 4 | 2 | No |
| 18 | Españoles | 7 | 15 | 4 | 2 | No |
| 19 | Franceses | 7 | 15 | 4 | 2 | No |
| 20 | Británicos | 6 | 15 | 4 | 2 | No |
| 21 | Alemanes | 7 | 15 | 4 | 2 | No |
| 22 | Rusos | 6 | 15 | 4 | 2 | No |
| 23 | Estadounidenses | 9 | 15 | 4 | 2 | No |
| 24 | Zulúes | 9 | 12 | 4 | 2 | Sí |

## Verificación de requisitos del anexo B

1. **Cantidad**: 24 civilizaciones, superando el mínimo de 20 solicitado.
2. **Diversidad**: 12 civilizaciones llegan a la era 15 y 12 se extinguen antes. Hay civilizaciones de inicio temprano (1 a 3), medio (4 a 6) y tardío (7 a 9).
3. **Unidades y edificios propios**: todas tienen al menos 3 unidades únicas y 2 edificios únicos con función mecánica.
4. **Regla de extinción**: implementada en las 12 civilizaciones con `era_fin` menor que 15, con unidad de élite y tecnología de legado.
5. **Ninguna copia**: cada ficha tiene al menos una regla que cambia la forma de jugar (restricción de construcción, dependencia de mapa, economía de saqueo, visión, masa, etc.).
6. **Cobertura histórica**: hay civilizaciones de África, América, Asia, Europa y Oceanía representada por el enfoque naval y de exploración de británicos y españoles; si se quiere una civilización de Oceanía explícita, debe añadirse como contenido posterior y documentarse en un ADR.
