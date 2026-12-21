# Anexo A — Las 15 eras en detalle

Este anexo es normativo. Define, para cada era, su fantasía jugable, el Edificio de Poder que permite avanzar, el costo de avance, los edificios y unidades que desbloquea, las tecnologías nuevas y la mecánica económica que introduce. Los nombres son los definitivos salvo cambio documentado en un ADR.

## Cómo leer las fichas

- **Costo de avance**: se paga al iniciar el avance, no al terminar. Si se cancela, se devuelve el 50 %.
- **Tiempo de avance**: base en segundos, modificado por tecnologías y por el número de edificios de poder construidos.
- **Edificios nuevos**: solo los que se desbloquean en esa era. Los de eras anteriores siguen disponibles y, en algunos casos, mejoran.
- **Unidades nuevas**: solo las entrenables desde esa era. Las mejoras de unidades existentes van en tecnologías.
- **Mecánica nueva**: al menos una por era, y debe ser relevante, no cosmética.
- **Nota de arte**: guía para la Fase 12; no se implementa antes.

Convención de recursos: **C** comida, **M** madera, **P** piedra, **O** oro, **K** conocimiento, **Fe** fe, **E** energía, **Co** combustible, **D** datos.

---

## Era 1 — Paleolítico / Cavernícola

**Periodo de referencia:** 2 500 000 – 10 000 a. C.
**Fantasía:** un grupo nómada que acaba de dominar el fuego. Todo es escaso, todo se camina, todo se arriesga.

**Edificio de Poder:** Hogar Comunal (un círculo de piedras con fuego).
**Costo de avance:** 500 C. **Tiempo:** 45 s.

### Edificios nuevos

| Edificio | Huella | Función | Costo |
|---|---|---|---|
| Hogar Comunal | 3×3 | Centro de la aldea, entrega de comida, entrena Recolectores | 200 M |
| Refugio de pieles | 2×2 | Casa, +5 de población | 30 M |
| Montículo de recolección | 2×2 | Punto de entrega de madera y piedra | 40 M |
| Taller de sílex | 3×3 | Investiga tecnologías de la era | 80 M, 20 P |
| Empalizada de estacas | 1×1 | Muro de madera, 300 de vida | 5 M |
| Puesto de caza | 2×2 | Punto de entrega de comida, mejora la caza en radio | 50 M |

### Unidades nuevas

| Unidad | Tipo | Notas |
|---|---|---|
| Recolector | Aldeano | Recolecta y construye, sin agricultura |
| Cazador | Infantería ligera | Bonus contra animales, recolecta carne más rápido |
| Guerrero de lanza de sílex | Infantería | Barato, bonus contra caballería inexistente aún |
| Hendedor | Infantería | Más daño, más lento, sin armadura |
| Explorador | Explorador | Visión amplia, sin ataque |

### Tecnologías

Fuego controlado (mejora recolección de comida +10 %), Sílex tallado (+1 ataque infantería), Cestería (+50 de capacidad de carga), Pieles curtidas (+1 armadura infantería), Lanza arrojadiza (desbloquea ataque a distancia débil para Guerrero), Ritual de caza (+15 % de comida de caza).

### Mecánica nueva

**Economía nómada.** No hay agricultura ni ganado. La comida viene de arbustos y animales, que se agotan. El jugador debe expandirse o quedarse sin comida. Los edificios son baratos pero frágiles, y el Hogar Comunal puede reubicarse una vez por era pagando un costo.

### Nota de arte

Tonos tierra, pieles, hueso, sílex. Iluminación de amanecer frío. Humo constante. Los edificios son orgánicos, irregulares, sin ángulos rectos.

---

## Era 2 — Neolítico

**Periodo de referencia:** 10 000 – 3 300 a. C.
**Fantasía:** la aldea se vuelve permanente. Aparecen la agricultura, el ganado y la primera arquitectura de barro.

**Edificio de Poder:** Casa Comunal de Adobe.
**Costo de avance:** 800 C, 250 M. **Tiempo:** 60 s.

### Edificios nuevos

| Edificio | Huella | Función | Costo |
|---|---|---|---|
| Centro de aldea | 4×4 | Reemplaza al Hogar Comunal; entrena aldeanos, investiga era 2 | 250 M, 50 P |
| Casa de adobe | 2×2 | +8 de población | 45 M |
| Granero | 3×3 | Almacena comida, +500 de capacidad | 70 M |
| Corral | 3×3 | Produce comida pasivamente con ganado | 80 M, 20 C |
| Molino de mano | 2×2 | Punto de entrega de comida, +10 % de recolección de grano | 60 M |
| Pozo | 1×1 | +2 de visión alrededor, necesario para algunas tecnologías | 40 P |
| Empalizada de madera | 1×1 | Muro de 500 de vida | 8 M |
| Puerto primitivo | 4×4 | Entrena canoas, punto de entrega de pesca | 120 M |

### Unidades nuevas

| Unidad | Tipo | Notas |
|---|---|---|
| Aldeano | Aldeano | Reemplaza al Recolector; puede agricultura y ganado |
| Pastor | Aldeano especializado | +20 % de rendimiento en corrales |
| Hondero | Arquero | Alcance corto, barato, bonus contra infantería sin escudo |
| Guerrero de maza | Infantería | Fuerte contra edificios ligeros |
| Lancero tribal | Infantería | Bonus contra caballería futura, barato |
| Canoa | Naval | Transporte de 4 unidades, sin ataque |

### Tecnologías

Agricultura (+25 % de comida de granjas), Domesticación (desbloquea corral y pastor), Cerámica (+10 % de capacidad de almacenamiento), Tejido (+1 armadura a distancia), Arado de palo (+15 % de rendimiento de granja), Silo (+300 de capacidad de comida), Pesca con red (+20 % de pesca).

### Mecánica nueva

**Agricultura y ganado.** Las granjas son edificios que se agotan y deben resembrarse. El corral produce comida sin aldeanos pero requiere inversión inicial. Es la primera decisión económica real: granjas intensivas frente a ganado pasivo.

### Nota de arte

Barro, paja, madera sin tratar. Iluminación de mañana cálida. Colores ocres y verdes apagados. Primeros trazados geométricos en el suelo.

---

## Era 3 — Edad del Cobre y Bronce

**Periodo de referencia:** 3 300 – 1 200 a. C.
**Fantasía:** los primeros estados. Aparecen el metal, la muralla de piedra, el carro y el comercio con oro.

**Edificio de Poder:** Palacio de Adobe y Piedra.
**Costo de avance:** 1 200 C, 400 M, 200 O. **Tiempo:** 90 s.

### Edificios nuevos

| Edificio | Huella | Función | Costo |
|---|---|---|---|
| Centro urbano | 5×5 | Centro principal; entrena aldeanos, investiga, dispara flechas | 400 M, 200 P, 100 O |
| Casa de ladrillo | 2×2 | +10 de población | 60 M, 20 P |
| Almacén | 3×3 | Almacena todos los recursos, +800 de capacidad total | 100 M |
| Cuartel | 3×3 | Entrena infantería | 120 M, 40 P |
| Herrería | 3×3 | Investiga mejoras de armas y armaduras | 150 M, 50 O |
| Muralla de piedra | 1×1 | Muro de 1 200 de vida | 12 P |
| Torre de vigilancia | 2×2 | Ataque a distancia, +8 de visión | 80 P, 40 M |
| Mercado | 4×4 | Compra y venta de recursos, primer punto de comercio | 150 M, 80 O |
| Puerto | 4×4 | Entrena galeras, entrega de pesca | 150 M, 60 O |

### Unidades nuevas

| Unidad | Tipo | Notas |
|---|---|---|
| Lancero de bronce | Infantería | Bonus contra caballería |
| Espadachín | Infantería | Daño alto, sin bonus |
| Arquero | Arquero | Alcance medio, vulnerable a caballería |
| Carro de guerra | Caballería ligera | Rápido, frágil, bonus contra arqueros |
| Galera | Naval | Ataque a distancia naval |
| Mercader | Economía | Crea rutas comerciales terrestres |

### Tecnologías

Fundición de cobre (+1 ataque), Aleación de bronce (+2 ataque, +1 armadura infantería), Rueda (desbloquea carro y acelera transporte), Arquitectura en piedra (-15 % costo de murallas y torres), Arco compuesto (+1 alcance, +1 ataque arqueros), Arado de bronce (+20 % granjas), Contabilidad (+10 % oro de comercio).

### Mecánica nueva

**Oro y comercio.** Aparecen las minas de oro y el mercado. El jugador puede comprar y vender, y el precio se mueve con cada transacción. Primer recurso que obliga a controlar territorio fuera de la base.

### Nota de arte

Piedra tallada, adobe, bronce pulido. Iluminación de mediodía. Primeros motivos geométricos y estandartes.

---

## Era 4 — Edad del Hierro

**Periodo de referencia:** 1 200 – 550 a. C.
**Fantasía:** guerra organizada, escritura y los primeros imperios que administran territorios lejanos.

**Edificio de Poder:** Fortaleza de Piedra.
**Costo de avance:** 1 800 C, 600 M, 400 O, 200 K. **Tiempo:** 120 s.

### Edificios nuevos

| Edificio | Huella | Función | Costo |
|---|---|---|---|
| Biblioteca | 3×3 | Genera conocimiento, desbloquea tecnologías avanzadas | 180 M, 100 O |
| Establo | 3×3 | Entrena caballería | 150 M, 60 O |
| Herrería grande | 3×3 | Mejora de hierro, armaduras pesadas | 220 M, 120 O |
| Taller de asedio | 4×4 | Entrena arietes y torres de asedio | 200 M, 100 O |
| Muralla de piedra gruesa | 1×1 | Muro de 2 000 de vida | 20 P |
| Torre de arqueros | 2×2 | Ataque a distancia mejorado, guarnición | 120 P, 60 M |

### Unidades nuevas

| Unidad | Tipo | Notas |
|---|---|---|
| Espadachín de hierro | Infantería | Mejora del espadachín de bronce |
| Lancero pesado | Infantería | Bonus fuerte contra caballería |
| Arquero compuesto | Arquero | Más alcance y daño |
| Caballería ligera | Caballería | Exploración y hostigamiento |
| Ariete | Asedio | Bonus enorme contra edificios |
| Jefe de guerra | Infantería de élite | Aura de +10 % ataque a infantería cercana |

### Tecnologías

Metalurgia del hierro (+2 ataque, +1 armadura infantería), Escritura (+15 % velocidad de investigación), Táctica de falange (infantería con escudo +2 armadura cuerpo a cuerpo), Silla de montar (+15 % velocidad de caballería), Carro de asedio (+20 % daño de asedio), Contabilidad avanzada (+15 % oro de comercio), Medicina herbal (unidades se curan lentamente fuera de combate).

### Mecánica nueva

**Conocimiento.** La Biblioteca genera K, necesario para tecnologías de era 4 en adelante. Sin bibliotecas, el árbol tecnológico se estanca. Es el primer recurso que no se recolecta del mapa sino que se produce con infraestructura.

### Nota de arte

Hierro forjado, piedra seca, telas gruesas. Iluminación de tarde. Estandartes con motivos tribales.

---

## Era 5 — Antigüedad Clásica

**Periodo de referencia:** 550 a. C. – 476 d. C.
**Fantasía:** imperios, ingeniería monumental, asedios a gran escala y las primeras maravillas.

**Edificio de Poder:** Foro o Acrópolis (según civilización).
**Costo de avance:** 2 400 C, 800 M, 600 O, 400 K. **Tiempo:** 150 s.

### Edificios nuevos

| Edificio | Huella | Función | Costo |
|---|---|---|---|
| Academia | 4×4 | Genera conocimiento mejorado, investiga tecnología militar | 300 M, 200 O |
| Templo | 3×3 | Genera fe, cura unidades cercanas lentamente | 200 M, 100 P |
| Foro | 5×5 | Mercado mejorado, +20 % oro de comercio | 250 M, 150 O |
| Anfiteatro | 4×4 | +15 % de moral de unidades en radio, +50 de población | 300 M, 200 P |
| Muralla con torres | 1×1 | Muro de 2 500 de vida, torres integradas | 25 P, 5 O |
| Maravilla | 7×7 | Condición de victoria; enorme costo | 1 000 M, 1 000 P, 1 000 O |
| Carena | 5×5 | Entrena trirremes y reparación naval | 250 M, 150 O |

### Unidades nuevas

| Unidad | Tipo | Notas |
|---|---|---|
| Falangista | Infantería | Formación defensiva, bonus contra caballería |
| Legionario | Infantería de élite | Versátil, buen ataque y armadura |
| Arquero de élite | Arquero | Largo alcance, caro |
| Catafracto | Caballería pesada | Muy fuerte, muy caro |
| Onagro | Asedio | Daño en área contra unidades |
| Trirreme | Naval | Buque de guerra con ataque a distancia |
| Elefante de guerra | Caballería pesada | Solo civilizaciones con acceso; enorme vida, lento |

### Tecnologías

Ingeniería (+15 % vida de edificios), Tácticas de asedio (+25 % daño contra edificios), Filosofía (-20 % costo de tecnologías), Medicina (+20 % velocidad de curación), Arquitectura monumental (-15 % costo de maravilla), Navegación (+20 % velocidad naval), Derecho romano (+10 % producción de oro por impuestos).

### Mecánica nueva

**Maravillas y asedios.** Se desbloquea la maravilla como condición de victoria y el asedio real: onagros, arietes mejorados y torres de asedio. Además, el Templo introduce la fe como recurso secundario.

### Nota de arte

Mármol, columnas, bronce, mosaicos. Iluminación de mediodía brillante con sombras duras. Paleta de blancos cálidos, rojos y azules profundos.

---

## Era 6 — Alta Edad Media

**Periodo de referencia:** 476 – 1000.
**Fantasía:** castillos, feudalismo, monjes y la primera caballería pesada de verdad.

**Edificio de Poder:** Castillo.
**Costo de avance:** 3 000 C, 1 000 M, 800 O, 600 K, 300 Fe. **Tiempo:** 180 s.

### Edificios nuevos

| Edificio | Huella | Función | Costo |
|---|---|---|---|
| Castillo | 6×6 | Edificio de poder; entrena unidades de élite, dispara flechas | 600 P, 400 M, 200 O |
| Monasterio | 3×3 | Genera fe, entrena monjes que curan | 200 P, 150 M |
| Molino de agua | 3×3 | +25 % de rendimiento de granjas en radio | 150 M, 80 P |
| Granja grande | 3×3 | Producción de comida superior | 100 M |
| Muralla almenada | 1×1 | Muro de 3 000 de vida, guarnición | 30 P, 8 O |
| Torre del homenaje | 3×3 | Torre defensiva de largo alcance | 200 P, 100 M |

### Unidades nuevas

| Unidad | Tipo | Notas |
|---|---|---|
| Caballero | Caballería pesada | Fuerte contra arqueros, caro |
| Sargento | Infantería | Barato, resistente, sin bonus |
| Arquero largo | Arquero | Alcance superior, lento |
| Ballestero | Arquero | Daño alto, recarga lenta |
| Monje | Soporte | Cura unidades, no combate |
| Ariete pesado | Asedio | Mejora del ariete |
| Dromon | Naval | Buque con fuego griego (según civilización) |

### Tecnologías

Feudalismo (+10 % producción de comida, desbloquea castillo), Heráldica (+1 moral), Arco largo (+1 alcance arqueros), Ballesta (+2 ataque arqueros), Fundición (+1 ataque infantería), Agricultura de tres campos (+20 % granjas), Órdenes monásticas (+25 % fe).

### Mecánica nueva

**Fe.** Recurso producido por templos y monasterios. Se gasta en tecnologías religiosas, unidades de soporte y bonificaciones de moral. Las civilizaciones sin monasterio no pueden acceder a la rama de fe, lo que crea asimetría.

### Nota de arte

Piedra gris, madera oscura, telas heráldicas. Iluminación de atardecer brumoso. Murallas con almenas y estandartes.

---

## Era 7 — Baja Edad Media

**Periodo de referencia:** 1000 – 1450.
**Fantasía:** ciudades amuralladas, gremios, bancos y la pólvora asomando.

**Edificio de Poder:** Ciudadela o Palacio Fortificado.
**Costo de avance:** 3 800 C, 1 200 M, 1 000 O, 800 K, 400 Fe. **Tiempo:** 210 s.

### Edificios nuevos

| Edificio | Huella | Función | Costo |
|---|---|---|---|
| Universidad | 4×4 | Genera conocimiento, tecnologías avanzadas | 350 M, 250 O |
| Gremio de mercaderes | 4×4 | +25 % oro de comercio, entrena mercaderes | 300 M, 200 O |
| Banco | 3×3 | Genera oro pasivo, préstamos con interés | 300 O, 200 M |
| Fundición de cañones | 4×4 | Entrena bombardas y cañones tempranos | 350 M, 250 O |
| Muralla artillada | 1×1 | Muro de 3 500 de vida, resistente a asedio | 35 P, 10 O |
| Casa consistorial | 4×4 | +15 % producción de todas las aldeas en radio | 400 M, 200 P, 150 O |

### Unidades nuevas

| Unidad | Tipo | Notas |
|---|---|---|
| Caballero pesado | Caballería pesada | Mejora del caballero |
| Ballestero de élite | Arquero | Precisión y daño altos |
| Arcabucero temprano | Arquero con pólvora | Ignora parte de la armadura |
| Bombarda | Asedio | Daño enorme contra edificios, lenta |
| Carraca | Naval | Transporte y combate |
| Mercader | Economía | Rutas comerciales de mayor valor |

### Tecnologías

Pólvora (desbloquea arcabuces y bombardas), Banca (+20 % oro pasivo), Brújula (+25 % velocidad naval y visión), Contabilidad de doble entrada (+20 % oro de comercio), Arco de ojiva (+10 % vida de murallas), Sillería (+2 armadura de edificios), Gremios (+10 % velocidad de producción de edificios).

### Mecánica nueva

**Comercio a larga distancia.** Las rutas comerciales entre mercados aliados generan oro y, con la tecnología adecuada, conocimiento. Cortar una ruta es una jugada económica directa. Además, el Banco introduce préstamos: oro inmediato a cambio de deuda que se descuenta de ingresos futuros.

### Nota de arte

Piedra clara, teja roja, vitrales, hierro forjado. Iluminación de día nublado. Colores más saturados en estandartes y ropajes de gremio.

---

## Era 8 — Renacimiento

**Periodo de referencia:** 1450 – 1600.
**Fantasía:** exploración oceánica, imprenta, artillería de campaña y fortificaciones abaluartadas.

**Edificio de Poder:** Palacio Renacentista.
**Costo de avance:** 4 500 C, 1 500 M, 1 200 O, 900 K, 400 Fe. **Tiempo:** 240 s.

### Edificios nuevos

| Edificio | Huella | Función | Costo |
|---|---|---|---|
| Imprenta | 3×3 | -25 % costo de tecnologías en radio global | 300 M, 250 O |
| Observatorio | 3×3 | +20 % generación de conocimiento, revela zona | 250 P, 200 O |
| Arsenal | 5×5 | Entrena artillería y buques grandes más rápido | 400 M, 300 O |
| Bastión | 3×3 | Fortificación con cañones, resistente a asedio | 250 P, 150 O |
| Academia de arte | 4×4 | +10 % moral global, +100 de población | 300 M, 200 O |

### Unidades nuevas

| Unidad | Tipo | Notas |
|---|---|---|
| Mosquetero | Infantería con pólvora | Daño alto, recarga lenta |
| Piquero | Infantería | Bonus fuerte contra caballería |
| Coracero | Caballería | Armadura alta, arma de fuego |
| Artillería de campaña | Asedio | Cañón móvil, daño en área |
| Galeón | Naval | Buque de guerra y transporte pesado |
| Ingeniero | Soporte | Construye fortificaciones de campaña |

### Tecnologías

Imprenta (-25 % costo de tecnología), Balística (+15 % precisión de artillería), Astronomía (+15 % visión naval), Fortificación abaluartada (+30 % vida de bastiones), Navegación oceánica (+30 % velocidad de galeones), Anatomía (+25 % velocidad de curación), Contabilidad mercantil (+15 % oro de comercio).

### Mecánica nueva

**Ciencia incipiente.** La Imprenta reduce el costo de todas las tecnologías y el Observatorio revela zonas del mapa. Es la primera vez que la investigación se acelera de forma estructural, no con una sola mejora.

### Nota de arte

Piedra clara, ladrillo, vidrio, cobre. Iluminación de mañana limpia. Perspectiva y proporción más cuidadas; la arquitectura empieza a verse «diseñada».

---
## Era 9 — Ilustración y Revolución Científica

**Periodo de referencia:** 1600 – 1780.
**Fantasía:** ejércitos profesionales, máquinas de vapor incipientes y la primera industrialización de la energía.

**Edificio de Poder:** Casa de Gobierno o Parlamento.
**Costo de avance:** 5 500 C, 1 800 M, 1 500 O, 1 000 K, 500 Fe, 200 E. **Tiempo:** 270 s.

### Edificios nuevos

| Edificio | Huella | Función | Costo |
|---|---|---|---|
| Central de carbón | 4×4 | Genera energía; requiere carbón del mapa | 400 M, 300 O |
| Fábrica textil | 4×4 | Produce oro pasivo con trabajadores | 350 M, 250 O, 100 E |
| Escuela militar | 4×4 | Entrena oficiales, mejora infantería | 350 M, 250 O |
| Cuartel moderno | 5×5 | Entrena infantería de línea y dragones | 400 M, 200 O |
| Fuerte de tierra | 4×4 | Defensa con artillería, resistente | 300 P, 200 M |
| Academia de ciencias | 4×4 | Genera conocimiento, desbloquea era 9 | 400 M, 300 O |

### Unidades nuevas

| Unidad | Tipo | Notas |
|---|---|---|
| Fusilero de línea | Infantería con pólvora | Formación en línea, daño alto |
| Dragón | Caballería con pólvora | Movilidad y fuego |
| Cañón de campaña | Asedio | Mejor movilidad que la artillería anterior |
| Fragata | Naval | Buque equilibrado |
| Oficial | Soporte | Aura de +15 % ataque a infantería cercana |
| Ingeniero de minas | Soporte | Coloca minas y obstáculos |

### Tecnologías

Máquina de vapor temprana (desbloquea energía y +10 % producción industrial), Ilustración (+10 % conocimiento), Química (+2 ataque a pólvora), Cartografía moderna (+20 % visión), Táctica lineal (formación en línea: +2 armadura a distancia), Economía política (+15 % oro), Sanidad militar (+15 % vida de infantería).

### Mecánica nueva

**Energía.** Se produce en centrales que consumen carbón del mapa y alimenta fábricas, vehículos futuros y edificios avanzados. Sin energía, la industria se detiene. Es el primer recurso con una cadena de producción real: carbón → central → energía → fábrica.

### Nota de arte

Ladrillo industrial temprano, hierro, chimeneas incipientes. Iluminación de tarde industrial, con humo ligero. Paleta de ocres y grises con acentos de latón.

---

## Era 10 — Revolución Industrial

**Periodo de referencia:** 1780 – 1870.
**Fantasía:** vapor, ferrocarril, producción en masa y ejércitos que ya no dependen del caballo.

**Edificio de Poder:** Fábrica.
**Costo de avance:** 6 500 C, 2 200 M, 1 800 O, 1 200 K, 700 Fe, 500 E. **Tiempo:** 300 s.

### Edificios nuevos

| Edificio | Huella | Función | Costo |
|---|---|---|---|
| Fábrica | 5×5 | Producción en masa, reduce tiempo de unidades | 500 M, 400 O, 150 E |
| Estación de ferrocarril | 5×5 | Conecta puntos del mapa, acelera transporte | 450 M, 300 O |
| Alto horno | 4×4 | Produce acero, mejora edificios y unidades | 450 M, 350 O, 200 E |
| Arsenal industrial | 5×5 | Entrena artillería y ametralladoras | 500 M, 400 O, 150 E |
| Cuartel industrial | 4×4 | Entrena infantería moderna | 400 M, 250 O |
| Depósito de combustible | 3×3 | Almacena combustible, +500 de capacidad | 300 M, 200 O |

### Unidades nuevas

| Unidad | Tipo | Notas |
|---|---|---|
| Fusilero | Infantería | Mejora del fusilero de línea |
| Rifleman | Infantería de élite | Precisión alta, alcance medio |
| Cañón de retrocarga | Asedio | Recarga rápida, daño alto |
| Tren blindado | Vehículo blindado | Muy resistente, solo sobre rieles |
| Ironclad | Naval | Buque blindado |
| Ametralladora Gatling | Artillería | Daño continuo contra infantería |

### Tecnologías

Producción en masa (-20 % tiempo de producción de unidades), Ferrocarril (+30 % velocidad de transporte y +10 % comercio), Acero Bessemer (+2 armadura de edificios y unidades), Telégrafo (+15 % visión y coordinación), Artillería estriada (+20 % alcance de asedio), Sanidad pública (+15 % población máxima), Electricidad temprana (+10 % energía).

### Mecánica nueva

**Producción en masa y logística.** Las fábricas reducen tiempos de producción y el ferrocarril acelera el transporte entre puntos conectados. El jugador debe planificar la infraestructura, no solo la economía.

### Nota de arte

Hierro, ladrillo, vapor, carbón. Iluminación grisácea con humo denso. Paleta industrial: grises, ocres, rojos óxido.

---

## Era 11 — Era Imperial y Victoriana

**Periodo de referencia:** 1870 – 1914.
**Fantasía:** imperios globales, acorazados, comunicaciones mundiales y colonialismo.

**Edificio de Poder:** Palacio Imperial o Capitanía General.
**Costo de avance:** 7 500 C, 2 500 M, 2 000 O, 1 500 K, 800 Fe, 700 E. **Tiempo:** 330 s.

### Edificios nuevos

| Edificio | Huella | Función | Costo |
|---|---|---|---|
| Estación central | 6×6 | Gran nodo logístico, +25 % comercio | 600 M, 450 O, 200 E |
| Banco central | 4×4 | Oro pasivo alto, estabilidad económica | 500 O, 300 M |
| Academia naval | 5×5 | Entrena acorazados, mejora marina | 500 M, 400 O, 150 E |
| Fuerte de hormigón | 4×4 | Defensa muy resistente | 400 P, 250 M |
| Oficina de telégrafos | 3×3 | +20 % visión global, coordina ataques | 300 M, 250 O |
| Museo | 4×4 | +10 % moral, +100 de población | 400 M, 300 O |

### Unidades nuevas

| Unidad | Tipo | Notas |
|---|---|---|
| Infantería colonial | Infantería | Barata, buena en terreno difícil |
| Caballería de exploración | Caballería | Visión alta, hostigamiento |
| Artillería de sitio | Asedio | Daño enorme contra fortificaciones |
| Acorazado | Naval | Buque capital, muy caro |
| Ametralladora pesada | Artillería | Supresión de infantería |
| Globo de observación | Aéreo de reconocimiento | Revela zona amplia, sin ataque |

### Tecnologías

Colonialismo (+20 % recursos de territorio controlado), Acero naval (+3 armadura de buques), Comunicaciones globales (+20 % visión y coordinación), Medicina moderna (+20 % velocidad de curación), Rifles de repetición (+2 ataque infantería), Fotografía aérea (+15 % visión de globos), Administración imperial (+15 % oro).

### Mecánica nueva

**Comunicaciones y control territorial.** La oficina de telégrafos y la tecnología de comunicaciones amplían la visión y coordinan ataques en todo el mapa. El colonialismo convierte el control de territorio en ingresos directos, lo que empuja al jugador a expandirse.

### Nota de arte

Hormigón, acero, vidrio, latón. Iluminación de tarde con smog ligero. Paleta de grises y dorados imperiales.

---

## Era 12 — Guerras Mundiales

**Periodo de referencia:** 1914 – 1945.
**Fantasía:** guerra total, trincheras, tanques, aviación y la primera motorización real.

**Edificio de Poder:** Cuartel General de Guerra.
**Costo de avance:** 9 000 C, 3 000 M, 2 500 O, 1 800 K, 1 000 Fe, 900 E, 400 Co. **Tiempo:** 360 s.

### Edificios nuevos

| Edificio | Huella | Función | Costo |
|---|---|---|---|
| Aeródromo | 6×6 | Entrena aviones, requiere combustible | 700 M, 500 O, 250 E |
| Fábrica de tanques | 6×6 | Entrena vehículos blindados | 700 M, 500 O, 300 E |
| Trincheras | 1×1 | Muro bajo con bonus defensivo, guarnición | 20 M, 10 P |
| Búnker | 3×3 | Defensa antiaérea y terrestre | 400 P, 250 M, 150 E |
| Hospital de campaña | 4×4 | Cura unidades en radio, +150 de población | 350 M, 250 O |
| Refinería | 4×4 | Produce combustible a partir de petróleo | 450 M, 350 O, 200 E |

### Unidades nuevas

| Unidad | Tipo | Notas |
|---|---|---|
| Infantería de trinchera | Infantería | Bonus defensivo en trincheras |
| Ametralladora de escuadra | Artillería | Supresión, daño continuo |
| Tanque ligero | Vehículo blindado | Rápido, blindaje bajo |
| Tanque pesado | Vehículo blindado | Lento, blindaje alto |
| Caza | Aéreo | Combate aéreo |
| Bombardero | Aéreo | Daño en área contra edificios |
| Submarino | Naval | Ataque furtivo a buques |
| Artillería de largo alcance | Asedio | Alcance extremo, lenta |

### Tecnologías

Guerra de trincheras (+3 armadura defensiva en trincheras), Blindaje (+2 armadura de vehículos), Aviación (+20 % velocidad aérea), Radio (+20 % coordinación y visión), Logística motorizada (+20 % velocidad de suministro), Artillería antiaérea (+25 % daño contra aéreo), Producción de guerra (-15 % costo de unidades militares).

### Mecánica nueva

**Combustible.** Recurso producido en refinerías a partir de petróleo. Alimenta aviones, tanques y vehículos. Sin combustible, la fuerza mecanizada se detiene: es la primera vez que una parte del ejército puede quedar inoperante por economía.

### Nota de arte

Hormigón, acero oxidado, camuflaje. Iluminación de cielo cubierto, humo y polvo. Paleta de verdes apagados, grises y ocres.

---

## Era 13 — Era Nuclear y Guerra Fría

**Periodo de referencia:** 1945 – 1991.
**Fantasía:** disuasión, misiles, satélites, radares y guerra por proxy.

**Edificio de Poder:** Centro de Comando.
**Costo de avance:** 10 500 C, 3 500 M, 3 000 O, 2 200 K, 1 200 Fe, 1 100 E, 600 Co, 300 D. **Tiempo:** 390 s.

### Edificios nuevos

| Edificio | Huella | Función | Costo |
|---|---|---|---|
| Centro de datos | 5×5 | Genera datos, mejora investigación | 600 M, 500 O, 300 E |
| Base de misiles | 5×5 | Lanza misiles tácticos, requiere datos | 700 M, 600 O, 400 E |
| Radar | 3×3 | Revela zona amplia, detecta aéreo | 350 M, 300 O, 200 E |
| Búnker nuclear | 4×4 | Muy resistente, guarnición | 600 P, 400 M |
| Puerto moderno | 6×6 | Entrena buques modernos | 600 M, 450 O, 200 E |
| Central nuclear | 5×5 | Energía masiva, riesgo de accidente si se destruye | 800 M, 700 O, 400 E |

### Unidades nuevas

| Unidad | Tipo | Notas |
|---|---|---|
| Infantería motorizada | Infantería | Transporte rápido |
| Tanque principal | Vehículo blindado | Equilibrado, estándar de la era |
| Helicóptero | Aéreo | Apoyo cercano, transporte |
| Caza a reacción | Aéreo | Superioridad aérea |
| Bombardero estratégico | Aéreo | Daño masivo, lento |
| Submarino nuclear | Naval | Ataque a distancia |
| Misil táctico | Asedio | Daño en área, requiere datos |

### Tecnologías

Energía nuclear (+30 % energía), Computación (+25 % investigación), Satélites (+25 % visión global), Guerra electrónica (-15 % precisión enemiga), Doctrina de disuasión (+20 % daño de misiles), Drones tempranos (desbloquea reconocimiento aéreo no tripulado), Medicina avanzada (+25 % curación).

### Mecánica nueva

**Datos.** Se generan en centros de datos y habilitan misiles, satélites y guerra electrónica. Además, la central nuclear introduce riesgo: si se destruye, produce una explosión que daña el entorno. Es una decisión de alto riesgo y alta recompensa.

### Nota de arte

Hormigón, acero, luces de radar, pantallas. Iluminación fría, azulada, con destellos rojos. Paleta de grises, azules y verdes militares.

---

## Era 14 — Era de la Información

**Periodo de referencia:** 1991 – 2010.
**Fantasía:** redes, precisión, guerra asimétrica y ejércitos conectados.

**Edificio de Poder:** Campus Tecnológico.
**Costo de avance:** 12 000 C, 4 000 M, 3 500 O, 2 600 K, 1 400 Fe, 1 300 E, 800 Co, 500 D. **Tiempo:** 420 s.

### Edificios nuevos

| Edificio | Huella | Función | Costo |
|---|---|---|---|
| Centro de investigación | 5×5 | Investigación avanzada, +35 % conocimiento | 700 M, 600 O, 350 E |
| Fábrica automatizada | 6×6 | Producción rápida con menos trabajadores | 800 M, 700 O, 500 E |
| Centro de satélites | 4×4 | Visión global, coordina ataques de precisión | 600 M, 500 O, 400 D |
| Hospital moderno | 4×4 | Curación rápida en área, +200 de población | 500 M, 400 O |
| Centro de ciberseguridad | 4×4 | Defensa contra ataques ciber, protege datos | 550 M, 450 O, 300 D |

### Unidades nuevas

| Unidad | Tipo | Notas |
|---|---|---|
| Infantería mecanizada | Infantería | Transporte blindado, versátil |
| Vehículo blindado | Vehículo blindado | Rápido, reconocimiento y apoyo |
| Dron de reconocimiento | Aéreo | Visión amplia, sin ataque |
| Caza furtivo | Aéreo | Alta supervivencia, ataque preciso |
| Misil de crucero | Asedio | Largo alcance, requiere datos |
| Fragata moderna | Naval | Defensa antiaérea y naval |

### Tecnologías

Internet (+30 % datos y conocimiento), GPS (+20 % precisión de ataques), Ciberguerra (+25 % daño a edificios de datos enemigos), Municiones guiadas (+20 % precisión de asedio), Robótica (-20 % costo de producción automatizada), Redes satelitales (+20 % visión), Medicina digital (+20 % curación).

### Mecánica nueva

**Redes.** La conectividad multiplica la investigación y los datos. El Centro de ciberseguridad introduce una dimensión defensiva nueva: un ataque ciber puede robar datos o desactivar edificios temporalmente. Es la primera mecánica de conflicto no cinético.

### Nota de arte

Vidrio, acero, pantallas, luces LED. Iluminación nocturna urbana con reflejos. Paleta de azules, blancos y grises con acentos de color de bando.

---

## Era 15 — Era Contemporánea

**Periodo de referencia:** 2010 – presente.
**Fantasía:** drones, ciberguerra, logística global y ejércitos que operan en red.

**Edificio de Poder:** Centro de Operaciones Integrado.
**Costo de avance:** 14 000 C, 4 500 M, 4 000 O, 3 000 K, 1 600 Fe, 1 500 E, 1 000 Co, 700 D. **Tiempo:** 450 s.

### Edificios nuevos

| Edificio | Huella | Función | Costo |
|---|---|---|---|
| Centro de mando | 6×6 | Coordina todas las unidades, +20 % ataque global en radio | 900 M, 800 O, 500 D |
| Fábrica de drones | 5×5 | Produce drones de bajo costo rápidamente | 700 M, 600 O, 400 E |
| Centro de ciberseguridad avanzado | 5×5 | Defensa y ataque ciber, protege datos | 700 M, 600 O, 450 D |
| Base aérea moderna | 6×6 | Entrena aviación avanzada | 800 M, 700 O, 400 E |
| Centro logístico autónomo | 5×5 | Suministro automático, reduce mantenimiento | 750 M, 650 O, 450 E |

### Unidades nuevas

| Unidad | Tipo | Notas |
|---|---|---|
| Infantería de élite | Infantería | Muy alta calidad, cara |
| Dron armado | Aéreo | Barato, preciso, frágil |
| Caza de sexta generación | Aéreo | Superioridad aérea total |
| Sistema antiaéreo | Artillería | Defensa contra aéreo y misiles |
| Vehículo autónomo | Vehículo blindado | Sin tripulación, requiere datos |
| Operador ciber | Soporte | Ataques a datos y edificios digitales |

### Tecnologías

Inteligencia artificial aplicada (+25 % a todas las producciones), Drones autónomos (-30 % costo de drones), Ciberdefensa (+30 % resistencia a ataques ciber), Logística autónoma (+25 % velocidad de suministro), Energía renovable (+20 % energía sin combustible), Guerra híbrida (+20 % efectividad de operaciones ciber y de información), Materiales compuestos (+2 armadura universal).

### Mecánica nueva

**Guerra híbrida.** Combina ataques ciber, drones y operaciones de información. El jugador puede degradar la economía enemiga sin destruir edificios, y debe defender sus propios centros de datos. Es la culminación de las mecánicas de datos y redes de las eras 13 y 14.

### Nota de arte

Hormigón, vidrio, acero, luces LED, pantallas. Iluminación nocturna con reflejos y destellos. Paleta de grises y azules con acentos de color de bando muy saturados para legibilidad.

---

## Tabla resumen de avance de eras

| Era | Costo total en recursos base | Tiempo | Requisito de edificio |
|---|---|---|---|
| 1 → 2 | 800 C, 250 M | 60 s | Hogar Comunal |
| 2 → 3 | 1 200 C, 400 M, 200 O | 90 s | Casa Comunal de Adobe |
| 3 → 4 | 1 800 C, 600 M, 400 O, 200 K | 120 s | Palacio de Adobe y Piedra |
| 4 → 5 | 2 400 C, 800 M, 600 O, 400 K | 150 s | Fortaleza de Piedra |
| 5 → 6 | 3 000 C, 1 000 M, 800 O, 600 K, 300 Fe | 180 s | Foro o Acrópolis |
| 6 → 7 | 3 800 C, 1 200 M, 1 000 O, 800 K, 400 Fe | 210 s | Castillo |
| 7 → 8 | 4 500 C, 1 500 M, 1 200 O, 900 K, 400 Fe | 240 s | Ciudadela |
| 8 → 9 | 5 500 C, 1 800 M, 1 500 O, 1 000 K, 500 Fe, 200 E | 270 s | Palacio Renacentista |
| 9 → 10 | 6 500 C, 2 200 M, 1 800 O, 1 200 K, 700 Fe, 500 E | 300 s | Casa de Gobierno |
| 10 → 11 | 7 500 C, 2 500 M, 2 000 O, 1 500 K, 800 Fe, 700 E | 330 s | Fábrica |
| 11 → 12 | 9 000 C, 3 000 M, 2 500 O, 1 800 K, 1 000 Fe, 900 E, 400 Co | 360 s | Palacio Imperial |
| 12 → 13 | 10 500 C, 3 500 M, 3 000 O, 2 200 K, 1 200 Fe, 1 100 E, 600 Co, 300 D | 390 s | Cuartel General |
| 13 → 14 | 12 000 C, 4 000 M, 3 500 O, 2 600 K, 1 400 Fe, 1 300 E, 800 Co, 500 D | 420 s | Centro de Comando |
| 14 → 15 | 14 000 C, 4 500 M, 4 000 O, 3 000 K, 1 600 Fe, 1 500 E, 1 000 Co, 700 D | 450 s | Campus Tecnológico |

## Notas de implementación del anexo A

1. Los costos y tiempos son valores de partida, ajustables en `data/balance/eras.tres`. El balance final los modificará con evidencia.
2. Cada era debe tener **al menos una unidad que responda a la dominante de la era anterior**, para que ninguna era quede resuelta por una sola composición.
3. Cada bloque de tres eras debe introducir una respuesta al asedio, para evitar que las fortificaciones dominen el juego medio.
4. La progresión de visión debe ser monótona creciente: ninguna era puede reducir la visión base de una unidad respecto a la anterior de su misma rama.
5. Las eras 1 a 4 no deben durar más de 12 minutos combinadas en una partida estándar; las eras 12 a 15 no deben durar menos de 10 minutos combinadas, o el late game se sentirá precipitado.
