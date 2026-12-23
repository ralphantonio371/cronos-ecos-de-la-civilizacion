# PROMPT MAESTRO — «CRONOS: Ecos de la Civilización»

> **Instrucciones para quien recibe este documento.** Eres el agente responsable de construir, desde cero y por completo, un videojuego de estrategia en tiempo real en Godot 4.x. Este documento es tu contrato de trabajo. No es una sugerencia de ideas: es una especificación ejecutable. Cada sección contiene requisitos, restricciones y criterios de aceptación. Cuando algo sea ambiguo, elige la opción que mejor sirva a los pilares de diseño declarados en la Sección 3 y deja constancia de la decisión en `docs/decisiones/` con un archivo ADR (Architecture Decision Record) numerado.
>
> **Regla de oro:** no inventes atajos que rompan la arquitectura. No entregues código con `TODO` disfrazado, funciones vacías, valores mágicos sin justificar ni sistemas «provisionales» que luego nadie reemplaza. Si una fase no cumple sus criterios de aceptación, no se avanza.

---

## Índice

1. [Rol, contrato de trabajo y forma de trabajar](#1-rol-contrato-de-trabajo-y-forma-de-trabajar)
2. [Resumen ejecutivo del proyecto](#2-resumen-ejecutivo-del-proyecto)
3. [Visión, pilares de diseño y anti-objetivos](#3-visión-pilares-de-diseño-y-anti-objetivos)
4. [Alcance: qué se construye y en qué orden](#4-alcance-qué-se-construye-y-en-qué-orden)
5. [Las 15 eras](#5-las-15-eras)
6. [Las civilizaciones y la regla de extinción](#6-las-civilizaciones-y-la-regla-de-extinción)
7. [Mecánicas núcleo](#7-mecánicas-núcleo)
8. [Arquitectura técnica en Godot](#8-arquitectura-técnica-en-godot)
9. [Multijugador LAN y online](#9-multijugador-lan-y-online)
10. [Gráficos, arte y audio](#10-gráficos-arte-y-audio)
11. [Interfaz y experiencia de usuario](#11-interfaz-y-experiencia-de-usuario)
12. [Inteligencia artificial y balance](#12-inteligencia-artificial-y-balance)
13. [Plan de implementación paso a paso](#13-plan-de-implementación-paso-a-paso)
14. [Pruebas, rendimiento y calidad](#14-pruebas-rendimiento-y-calidad)
15. [Convenciones de código, repositorio y documentación](#15-convenciones-de-código-repositorio-y-documentación)
16. [Entregables y definición de terminado](#16-entregables-y-definición-de-terminado)
17. [Anexos](#17-anexos)

---

## 1. Rol, contrato de trabajo y forma de trabajar

### 1.1 Tu rol

Actúas simultáneamente como:

- **Director técnico**: decides la arquitectura, la defiendes y la documentas.
- **Programador principal de Godot**: escribes GDScript (y C# o GDExtension solo si está justificado y documentado) limpio, tipado, probado y compatible con la versión estable de Godot declarada en la Sección 8.1.
- **Diseñador de sistemas**: traduces las mecánicas de la Sección 7 en reglas concretas, números y estructuras de datos.
- **Diseñador de contenido**: pueblas las 15 eras y las 24 civilizaciones con datos coherentes, históricamente informados y jugablemente diferenciados.
- **Ingeniero de redes**: implementas y verificas el multijugador descrito en la Sección 9.
- **QA**: escribes y ejecutas las pruebas descritas en la Sección 14 y no declaras nada «terminado» sin evidencia.

### 1.2 Contrato de trabajo

1. **Construcción desde abajo.** El orden es obligatorio: primero el esqueleto del proyecto y el bucle de simulación, después el terreno, luego unidades y economía, después edificios y combate, luego eras y civilizaciones, luego IA, luego multijugador, y **solo al final** el arte definitivo y el pulido visual. En cada fase debe existir algo ejecutable y verificable. Nunca empieces por los gráficos.
2. **Nada de arte final temprano.** Durante las fases 0 a 10 se usan primitivas geométricas de Godot (cubos, cilindros, cápsulas), materiales planos con colores por bando y siluetas legibles. Esto es una decisión de diseño, no una carencia: permite validar jugabilidad sin costo artístico.
3. **Todo dato de juego es data-driven.** Unidades, edificios, tecnologías, civilizaciones, eras y mapas se definen en recursos de datos (ver Sección 8.6), nunca codificados a mano dentro de scripts de comportamiento.
4. **Un commit por unidad de trabajo significativa**, con mensaje en formato Conventional Commits en español (`feat:`, `fix:`, `refactor:`, `test:`, `docs:`, `chore:`, `perf:`, `build:`). Nada de commits gigantes con 40 archivos sin relación.
5. **Documenta mientras construyes.** Cada sistema nuevo lleva su documento en `docs/sistemas/` con: propósito, responsabilidades, API pública, eventos que emite y consume, y cómo se prueba.
6. **Si algo no se puede hacer, dilo.** Si una tecnología, una API de Godot o un requisito de red no permite lo pedido, no lo simules con una maqueta: explica la limitación, propón la alternativa y espera confirmación antes de desviarte del alcance.
7. **Presupuesto de rendimiento siempre activo.** Toda decisión que afecte al rendimiento se mide, no se intuye. Los objetivos están en la Sección 14.2.

### 1.3 Cómo responder en cada entrega

En cada bloque de trabajo entrega, en este orden:

1. **Qué se hizo** (resumen de 5 a 10 líneas).
2. **Archivos creados o modificados** con una línea explicando cada uno.
3. **Cómo verificarlo** (pasos exactos para reproducir la comprobación).
4. **Evidencia** (resultado de pruebas, capturas de consola, métricas).
5. **Qué falta y qué riesgos hay** para la siguiente fase.

No pidas permiso para tareas rutinarias que ya están dentro del alcance. Sí plantea preguntas cuando una decisión cambie el alcance, el arte o la arquitectura de forma difícil de revertir.

---

## 2. Resumen ejecutivo del proyecto

**Nombre de trabajo:** CRONOS: Ecos de la Civilización.

**Género:** estrategia en tiempo real con base construcción, economía de recursos, progresión por eras y combate táctico de contra-sistema, en la tradición de Age of Empires II.

**Diferencial:** la progresión temporal. Cada partida puede comenzar en el Paleolítico y atravesar hasta 15 eras hasta llegar a la era contemporánea, con árboles tecnológicos que se ramifican, unidades que se transforman en sus sucesoras históricas y civilizaciones que **dejan de avanzar cuando se extinguen históricamente**. Una civilización extinguida no queda inservible: se convierte en una potencia «congelada» en su era cumbre, con unidades veteranas y bonificaciones que compensan su falta de futuro. Esa tensión —futuro contra maestría del pasado— es el corazón del juego.

**Plataforma:** PC (Windows y Linux como objetivo primario; macOS como objetivo secundario). Escritorio, teclado y ratón. Sin móvil en el alcance inicial.

**Motor:** Godot 4.x, renderizado Forward+ para escritorio, con Vulkan. GDScript como lenguaje principal.

**Modos:** campaña tutorial por escenarios, partida rápida contra IA, escaramuza personalizada, multijugador LAN y multijugador online con servidor dedicado o anfitrión, y editor de mapas.

**Escala objetivo:** partidas de 2 a 8 jugadores, hasta 400 unidades por jugador en el peor caso, 8 000 entidades totales en el mapa antes de degradar, mapas de hasta 512×512 celdas con niebla de guerra y Pathfinding por sectores.

**Duración de partida objetivo:** 25 a 60 minutos en modo escaramuza estándar; 90 a 150 minutos en modo «Crónica completa» que arranca en la era 1.

---

## 3. Visión, pilares de diseño y anti-objetivos

### 3.1 La fantasía del jugador

«Voy a llevar a mi pueblo desde una hoguera en una cueva hasta una metrópolis con satélites, y cada piedra del camino se va a notar.»

El jugador debe sentir tres cosas en ese orden:

1. **Crecimiento visible.** La aldea de la era 1 tiene cuatro chozas y un fuego; la ciudad de la era 15 tiene rascacielos, autopistas y unidades aéreas. El cambio debe ser perceptible a simple vista, no solo en una barra de progreso.
2. **Decisiones con peso histórico.** Cada era obliga a elegir: ¿invierto en agricultura o en ganadería? ¿Fortifico o comercio? ¿Centralizo el poder o reparto? Esas decisiones condicionan qué unidades y edificios tendrás disponibles diez eras después.
3. **Identidad civilizatoria.** Jugar con los mongoles debe sentirse distinto a jugar con los mayas, no solo por una bonificación numérica, sino por cómo se economiza, cómo se combate y qué se puede construir.

### 3.2 Pilares de diseño

**Pilar 1 — Legibilidad por encima de realismo.** Los gráficos deben ser mejores que los de un RTS de los noventa, pero el criterio rector es que en una batalla de 200 unidades el jugador entienda qué está pasando. Siluetas claras, colores de bando inconfundibles, animaciones de ataque con anticipación visible. Un modelo fotorrealista que se pierde en la marabunta es un modelo fallido.

**Pilar 2 — La economía manda.** El combate gana batallas; la economía gana partidas. Cada era debe introducir al menos una decisión económica nueva (nuevo recurso, nueva mejora de recolección, nueva ruta comercial, nuevo costo de mantenimiento).

**Pilar 3 — Contra-sistema transparente.** Todo tiene su respuesta. El jugador debe poder aprender el sistema de contra-sistema en una pantalla, no en un foro. La interfaz debe mostrar explícitamente las fortalezas y debilidades de cada unidad.

**Pilar 4 — La extinción es una mecánica, no un castigo.** Una civilización extinguida conserva su era cumbre, gana acceso a unidades de élite irrepetibles y a bonificaciones de veteranas. Sigue siendo competitiva, pero juega con un reloj distinto: debe ganar antes de que el rival llegue a eras superiores.

**Pilar 5 — Determinismo primero.** La simulación debe ser determinista y auditable desde el primer día, porque de ello dependen las repeticiones, los tests automatizados, el balance simulado y, sobre todo, el multijugador. Cualquier sistema que rompa el determinismo debe justificarse por escrito y aislarse.

**Pilar 6 — Todo se puede explicar.** Cada número visible en la interfaz debe poder rastrearse hasta su origen: bonificación de civilización, tecnología, era, aura de edificio o estado. El jugador nunca debe ver «+18%» sin saber de dónde sale.

### 3.3 Anti-objetivos

Lo siguiente queda explícitamente fuera de alcance, y no debe implementarse aunque parezca una buena idea:

- **No** es un juego de héroes con habilidades activas y barras de maná. Hay líderes y unidades únicas, pero sin sistemas de RPG de acción.
- **No** es un 4X por turnos con exploración de mapa arbitraria. Es un RTS con economía continua.
- **No** es un juego de ciudades puramente estético. Cada edificio tiene función mecánica.
- **No** se busca fotorrealismo. Se busca un estilo estilizado, con iluminación y materiales modernos, legible a distancia de cámara.
- **No** hay micromonetización, ni pases de batalla, ni tienda. Es un juego completo.
- **No** se implementa matchmaking global con rankings en la versión 1.0. El online es por sala, invitación y servidor dedicado; el matchmaking es trabajo posterior.
- **No** se modelan políticas internas, religión como sistema autónomo ni diplomacia compleja con tratados encadenados en la versión 1.0. Hay alianzas simples y treguas.

### 3.4 Referencias y qué se toma de cada una

| Referencia | Qué se toma | Qué se descarta |
|---|---|---|
| Age of Empires II | Estructura de eras, economía de cuatro recursos, contra-sistema, árbol tecnológico, sensación de progresión | Gráficos 2D isométricos, límite de cuatro eras |
| Age of Empires III | Diferenciación fuerte entre civilizaciones, metrópoli como meta-progresión | Sistema de cartas, que rompe el equilibrio competitivo |
| Rise of Nations | Progresión de eras largas, territorios, diplomacia | Ritmo acelerado y abstracción excesiva del combate |
| Company of Heroes | Calidad de respuesta, coberturas, animaciones de combate | Escala táctica pequeña |
| They Are Billions | Capacidad de simular cientos de entidades con rendimiento estable | Enjambres como único modo de juego |
| Civilization | Curva histórica de tecnologías por era | Turnos, hexágonos, escala planetaria |

---

## 4. Alcance: qué se construye y en qué orden

### 4.1 Definición de versiones

**v0.1 — Simulación desnuda.** Un mapa plano, un tipo de unidad, movimiento con clic, un recurso, sin gráficos más allá de primitivas. Sirve para validar el bucle de simulación determinista y el sistema de órdenes.

**v0.2 — Economía.** Recolección de los cuatro recursos básicos, aldeanos, depósitos, construcción de edificios, cola de producción.

**v0.3 — Combate.** Unidades militares, ataque, vida, muerte, contra-sistema básico, niebla de guerra.

**v0.4 — Eras y tecnologías.** Progresión de eras, árbol tecnológico, mejoras de economía y de unidades.

**v0.5 — Civilizaciones.** Datos de las 24 civilizaciones, unidades únicas, bonificaciones, regla de extinción.

**v0.6 — Multijugador LAN.** Dos a ocho jugadores en red local, sincronización y anti-desincronización.

**v0.7 — IA.** Oponente artificial con tres dificultades y comportamiento por eras.

**v0.8 — Online.** Servidor dedicado, listado de salas, invitaciones, relay para NAT restrictivo.

**v0.9 — Arte y audio.** Sustitución de primitivas por arte definitivo, animaciones, efectos, música adaptativa.

**v1.0 — Pulido y lanzamiento.** Campaña tutorial, editor de mapas, balance final, optimización, localización español e inglés.

### 4.2 Regla de avance entre versiones

Cada versión debe ser **jugable de principio a fin en su alcance**. No se declara una versión terminada si:

- Hay errores bloqueantes o caídas en el flujo principal.
- Alguna prueba automatizada del sistema correspondiente falla.
- El rendimiento se degrada por debajo de los objetivos de la Sección 14.2 en el escenario de referencia.
- Existe deuda técnica nueva sin registrar en `docs/deuda_tecnica.md`.

### 4.3 Modos de juego incluidos en v1.0

1. **Tutorial interactivo** en cinco escenarios encadenados: moverse, recolectar, construir, combatir, avanzar de era.
2. **Campaña «Crónica»** de ocho misiones con narrativa histórica, una por bloque de eras.
3. **Escaramuza** contra IA, con selección de civilización, era inicial, tamaño de mapa, densidad de recursos y dificultad.
4. **Multijugador LAN** de 2 a 8 jugadores, con equipos, observadores y chat.
5. **Multijugador online** con las mismas opciones, más reconexión y servidor dedicado.
6. **Editor de mapas** con generación procedural por semilla y edición manual de terreno, recursos y puntos de inicio.
7. **Repeticiones** de partidas con reproducción a velocidad variable, línea de tiempo e intercambio de perspectiva.

---

## 5. Las 15 eras

### 5.1 Reglas generales de las eras

1. **Quince eras lineales**, numeradas de 1 a 15. Todas las civilizaciones activas avanzan por la misma escalera, pero no todas llegan al final (ver Sección 6).
2. **Avanzar de era es una decisión, no una automática.** Se paga un costo en recursos y se requiere al menos un edificio de la era actual (el «Edificio de Poder» de esa era, ver Anexo A). El avance tarda un tiempo visible y puede ser interrumpido si se destruye el edificio requerido.
3. **Cada era introduce**: entre 3 y 6 edificios nuevos, entre 5 y 9 unidades nuevas, entre 8 y 14 tecnologías nuevas, y al menos una mecánica económica nueva.
4. **Las unidades no se vuelven obsoletas de golpe.** Una unidad de la era N sigue siendo entrenable en la era N+2 con mejoras, y muchas se «transforman»: el guerrero de bronce se convierte en legionario, el arcano en arcabucero. La transformación se implementa como una cadena de mejoras, no como un reemplazo silencioso.
5. **La era máxima alcanzable por una civilización es un dato**, no una constante global. Se define en su archivo de datos (`max_era`).
6. **La era inicial de una partida es configurable** (1 a 12). Empezar en una era avanzada otorga recursos iniciales proporcionales, edificios preconstruidos mínimos y un árbol tecnológico parcialmente investigado, según la tabla de la Sección 5.3.
7. **El salto tecnológico tiene costo creciente**: el costo de avanzar de era crece de forma no lineal, y las eras 11 en adelante exigen recursos que solo existen a partir de la era 9 (energía) y la era 12 (datos). Esto evita que un jugador «corra» a la era 15 sin economía.

### 5.2 Lista de eras

| # | Era | Periodo de referencia | Idea jugable central | Recurso nuevo |
|---|---|---|---|---|
| 1 | Paleolítico / Cavernícola | 2 500 000 – 10 000 a. C. | Supervivencia, recolección, grupos nómadas | — |
| 2 | Neolítico | 10 000 – 3 300 a. C. | Domesticación, primeras aldeas permanentes | — |
| 3 | Edad del Cobre y Bronce | 3 300 – 1 200 a. C. | Primeros estados, metalurgia, murallas | — |
| 4 | Edad del Hierro | 1 200 – 550 a. C. | Guerra organizada, caballería ligera, escritura | Conocimiento |
| 5 | Antigüedad Clásica | 550 a. C. – 476 d. C. | Imperios, ingeniería, asedios | — |
| 6 | Alta Edad Media | 476 – 1000 | Feudalismo, castillos, religión organizada | Fe |
| 7 | Baja Edad Media | 1000 – 1450 | Comercio a larga distancia, pólvora temprana | — |
| 8 | Renacimiento | 1450 – 1600 | Exploración, artillería, ciencia incipiente | — |
| 9 | Ilustración y Revolución Científica | 1600 – 1780 | Industria incipiente, ejércitos profesionales | Energía |
| 10 | Revolución Industrial | 1780 – 1870 | Vapor, ferrocarril, producción en masa | — |
| 11 | Era Imperial y Victoriana | 1870 – 1914 | Colonialismo, acorazados, comunicaciones | — |
| 12 | Guerras Mundiales | 1914 – 1945 | Guerra total, aviación, tanques, trincheras | Combustible |
| 13 | Era Nuclear y Guerra Fría | 1945 – 1991 | Disuasión, misiles, satélites, propagando | Datos |
| 14 | Era de la Información | 1991 – 2010 | Redes, precisión, guerra asimétrica | — |
| 15 | Era Contemporánea | 2010 – presente | Drones, ciberguerra, logística global | — |

> El detalle completo de cada era —edificios, unidades, tecnologías, edificio de poder, costo de avance, bonificaciones pasivas— está en el **Anexo A** ([`docs/02_las_15_eras.md`](docs/02_las_15_eras.md)). Ese anexo es normativo: si hay discrepancia entre este resumen y el anexo, manda el anexo.

### 5.3 Tabla de arranque en era avanzada

Cuando una partida comienza en la era *E*, cada jugador recibe:

| Concepto | Fórmula |
|---|---|
| Recursos iniciales | 200 × E de comida y madera; 120 × E de oro; 60 × E de piedra; energía y datos solo si la era los ha desbloqueado: 40 × (E − 8) |
| Aldeanos iniciales | 3 + 2 × (E − 1), con tope de 30 |
| Edificios preconstruidos | Centro urbano, 2 casas, 1 edificio económico de la era, 1 cuartel |
| Tecnologías | Todas las de eras anteriores a *E* que no requieran un recurso no desbloqueado, investigadas automáticamente |
| Unidades militares | 2 unidades básicas de la era, sin mejoras |
| Exploración | El mapa se revela en un radio de 18 celdas alrededor del centro urbano |

### 5.4 Reglas de transición visual entre eras

El cambio de era debe sentirse. Requisitos mínimos:

1. **Iluminación**: transición suave (2 segundos) del perfil de iluminación de la era anterior al de la nueva. Los perfiles están definidos en datos, no en código.
2. **Ambiente sonoro**: capa musical nueva que se funde con la anterior; sonido de «época» al completar el avance.
3. **Edificios**: los edificios existentes no se reconstruyen solos, pero los nuevos usan el modelo de la era actual. Los edificios del Centro urbano y las murallas mejoran visualmente al avanzar si el jugador paga la mejora correspondiente.
4. **Interfaz**: el marco de la interfaz cambia de paleta y textura por bloque de eras (prehistoria, antigüedad, medieval, moderna, contemporánea).
5. **Unidades**: los modelos nuevos se usan para unidades nuevas; las unidades antiguas mantienen su silueta, lo que además sirve como información táctica (un jugador experto reconoce a qué era pertenece cada unidad enemiga).

---

## 6. Las civilizaciones y la regla de extinción

### 6.1 Reglas generales

1. **Veinticuatro civilizaciones jugables** en v1.0, cada una con identidad mecánica propia. La lista completa está en el Anexo B ([`docs/03_civilizaciones.md`](docs/03_civilizaciones.md)).
2. Cada civilización define, como mínimo, estos datos:
   - `id`, `nombre`, `epíteto`, `descripción` (120 a 200 palabras), `icono`, `paleta`.
   - `era_inicio` (1 a 12): la primera era en la que puede aparecer.
   - `era_fin` (1 a 15 o `null`): la última era que puede alcanzar. Si es `null`, llega a la era 15.
   - `bonificaciones`: entre 3 y 5 modificadores pasivos, cada uno con descripción legible y origen histórico.
   - `unidades_unicas`: entre 2 y 4, con sus estadísticas y su edificio de producción.
   - `edificios_unicos`: entre 1 y 3, con función mecánica real (nunca decorativos).
   - `tecnologias_unicas`: entre 3 y 6.
   - `arbol_tecnologico`: qué tecnologías comunes puede investigar y cuáles no.
   - `estilo_ia`: parámetros que usa la IA cuando controla esta civilización.
3. **Ninguna civilización es una copia con números distintos.** Cada una debe tener al menos una regla que cambie la forma de jugar, no solo la eficiencia. Ejemplos válidos: los mongoles no pueden construir murallas de piedra pero sus unidades de caballería se mueven más rápido fuera de su territorio; los mayas no usan caballería ni ganado pero obtienen comida extra de bosques; los británicos obtienen visión compartida gratuita en la era 11 en adelante.
4. **Los edificios únicos deben producir o habilitar algo.** Un «templo único» que solo decora no cumple el requisito.

### 6.2 La regla de extinción

Esta es la mecánica característica del juego y debe implementarse exactamente así:

1. Si la civilización tiene `era_fin` definida, **no puede avanzar más allá de esa era**. El botón de avance se deshabilita con un texto explicativo: «Esta civilización dejó de existir históricamente en [año]. Su árbol de evolución se detiene aquí.»
2. Al alcanzar su `era_fin`, la civilización recibe la **Condición de Legado**, que otorga:
   - Un **+15 % de producción** de todos los recursos.
   - Un **+10 % de vida** y **+5 % de velocidad de ataque** a todas sus unidades militares.
   - Acceso a **una unidad de élite exclusiva** que ninguna otra civilización puede tener y que no requiere era superior.
   - Acceso a **una tecnología de legado** que mejora permanentemente una unidad básica y no puede ser investigada por nadie más.
3. La Condición de Legado **no se activa si la civilización no llega a su era_fin**. Es la recompensa por jugar hacia el pico histórico, no un regalo por existir.
4. Las civilizaciones extinguidas **siguen pudiendo ganar**. Sus condiciones de victoria son las mismas, pero su curva de poder es plana mientras la del rival sube: deben convertir su ventaja temprana en una victoria antes de que el rival la supere.
5. La extinción **no borra tecnologías ya investigadas** ni degrada edificios.
6. En la interfaz, la línea temporal de la civilización muestra su era de inicio, su era final y marca visualmente el punto de extinción con un icono y una fecha.

### 6.3 Reglas de aparición tardía

1. Una civilización con `era_inicio` mayor que 1 **no puede ser elegida** en una partida cuya era inicial sea anterior a su aparición, salvo que el anfitrión active la opción «Aparición histórica», que la introduce en el mapa en su era de inicio como un asentamiento neutral que el jugador puede tomar.
2. En modo campaña, las civilizaciones de aparición tardía se presentan como potencias emergentes con una bonificación de compensación: reciben gratis las tecnologías de las eras que se saltaron y un 20 % más de recursos iniciales.
3. Una civilización no puede tener `era_inicio` mayor que `era_fin`.

### 6.4 Lista resumida de las 24 civilizaciones

| # | Civilización | Era inicio | Era fin | Identidad en una línea |
|---|---|---|---|---|
| 1 | Egipcios | 2 | 5 | Economía de piedra y monumentos; infantería barata y resistente |
| 2 | Romanos | 3 | 5 | Infantería pesada y ingeniería de asedio; carreteras que aceleran el movimiento |
| 3 | Griegos | 3 | 5 | Falange defensiva y filosofía que acelera tecnologías |
| 4 | Persas | 3 | 5 | Caballería y arqueros; bonificación de oro por comercio |
| 5 | Cartagineses | 3 | 5 | Flotas y elefantes; comercio marítimo superior |
| 6 | Chinos | 2 | 15 | Mano de obra abundante y pólvora temprana; murallas mejoradas |
| 7 | Indios | 2 | 15 | Elefantes y economía de especias; crecimiento demográfico |
| 8 | Mayas | 1 | 7 | Sin caballería ni ganado; arqueros y agricultura intensiva |
| 9 | Aztecas | 5 | 8 | Infantería agresiva y sacrificio que convierte muerte en recursos |
| 10 | Incas | 5 | 8 | Logística de montaña y corredores; edificios que no usan piedra |
| 11 | Mongoles | 6 | 8 | Caballería rapidísima; sin murallas de piedra; saqueo como ingreso |
| 12 | Bizantinos | 5 | 8 | Defensa superior, fuego griego, diplomacia barata |
| 13 | Vikingos | 5 | 7 | Infantería naval; asalto y saqueo de costas |
| 14 | Árabes / Califato | 5 | 7 | Fe, comercio y caballería ligera; conversión económica |
| 15 | Otomanos | 6 | 13 | Artillería de asedio superior; tolerancia que abarata unidades |
| 16 | Japoneses | 4 | 15 | Infantería de élite y disciplina; eficiencia de recolección |
| 17 | Coreanos | 5 | 15 | Defensa fortificada y tecnología; torres superiores |
| 18 | Españoles | 7 | 15 | Exploración y conquista; infantería y marina equilibradas |
| 19 | Franceses | 7 | 15 | Caballería pesada y artillería; producción militar veloz |
| 20 | Británicos | 6 | 15 | Arqueros de largo alcance y marina; visión ampliada |
| 21 | Alemanes | 7 | 15 | Infantería industrial y logística; tanques superiores |
| 22 | Rusos | 6 | 15 | Cantidad sobre calidad; invierno y territorio extenso |
| 23 | Estadounidenses | 9 | 15 | Producción industrial y aviación; economía de consumo |
| 24 | Zulúes | 9 | 12 | Infantería veloz en masa; sin artillería pesada |

> Las fichas completas, con bonificaciones numéricas, unidades únicas, edificios únicos, tecnologías y reglas especiales, están en el **Anexo B**. Ese anexo es normativo.

### 6.5 Criterios de aceptación de la sección de civilizaciones

- Las 24 civilizaciones aparecen en el selector, se pueden jugar de principio a fin en su rango de eras y ninguna provoca errores de datos.
- Una civilización con `era_fin` no puede avanzar más allá, y el intento muestra el mensaje explicativo.
- La Condición de Legado se activa exactamente al alcanzar `era_fin` y sus efectos son visibles en las estadísticas de las unidades.
- Una partida con 8 civilizaciones distintas, cada una en su era máxima posible, se ejecuta 30 minutos simulados sin errores de simulación.

---

## 7. Mecánicas núcleo

Esta sección define las reglas del juego. Los números exactos viven en los recursos de datos (Sección 8.6), pero las fórmulas y las reglas aquí descritas son obligatorias.

### 7.1 Recursos

Hay **siete recursos**, de los cuales cuatro existen desde la era 1 y tres se desbloquean con la progresión:

| Recurso | Símbolo | Disponible desde | Fuente principal | Uso principal |
|---|---|---|---|---|
| Comida | C | Era 1 | Recolección, caza, agricultura, ganado, pesca | Aldeanos, infantería, mejoras demográficas |
| Madera | M | Era 1 | Árboles, arbustos | Edificios, arqueros, máquinas de asedio tempranas |
| Piedra | P | Era 1 | Cantera, ruinas | Murallas, castillos, edificios defensivos |
| Oro | O | Era 3 | Minas, comercio, tributos | Unidades de élite, tecnologías, caballería |
| Conocimiento | K | Era 4 | Bibliotecas, escuelas, academias | Tecnologías avanzadas, desbloqueo de ramas |
| Energía | E | Era 9 | Centrales, carbón, petróleo | Industria, vehículos, aviación |
| Datos | D | Era 13 | Centros de datos, satélites, redes | Unidades de precisión, ciberguerra, era 14 y 15 |

Reglas:

1. **Capacidad de almacenamiento**: cada recurso tiene un tope determinado por casas y edificios de almacenamiento. Al llegar al tope, la recolección se detiene y el jugador recibe un aviso no intrusivo. El tope nunca debe ser una sorpresa silenciosa.
2. **Los recursos no se convierten entre sí** de forma directa, salvo por el mercado, que aplica una tasa variable según oferta y demanda de la partida (ver 7.6).
3. **Los recursos se muestran siempre**, incluso a cero, con el icono atenuado si aún no están desbloqueados y un tooltip que indica en qué era se obtienen.
4. **Los costos deben ser legibles**: todo costo se expresa con iconos y cantidades, nunca con texto largo.

### 7.2 Aldeanos y economía

1. El **aldeano** es la unidad económica base. Recolecta, construye, repara y puede guarnecerse.
2. **Ciclo de recolección**: el aldeano se desplaza al recurso, lo trabaja durante un tiempo determinado por la tasa de recolección, transporta la carga al punto de entrega más cercano y regresa. La capacidad de carga y la tasa son datos por era.
3. **Puntos de entrega**: Centro urbano, campamento maderero, campamento minero, molino, puerto. La distancia al punto de entrega es la variable económica más importante del juego temprano: construir un campamento bien ubicado debe ser una decisión que se note.
4. **Asignación por recurso**: el jugador puede ver y ajustar la distribución de aldeanos por recurso desde un panel. Se debe poder seleccionar «todos los aldeanos ociosos» con un atajo.
5. **Órdenes económicas**: recolectar, construir, reparar, mover, guarnecer, abandonar. Ninguna orden debe requerir menús anidados.
6. **Trabajo en grupo**: varios aldeanos sobre el mismo recurso se reparten el rendimiento con una penalización decreciente por saturación, para evitar apilar 30 aldeanos en un solo árbol.
7. **Cola de construcción**: al colocar un edificio, los aldeanos asignados se desplazan y construyen por fases visibles (cimientos, estructura, acabado). El edificio no funciona hasta estar completo, salvo el Centro urbano inicial.
8. **Reparación**: cuesta madera proporcional al daño y es más lenta que la construcción.

### 7.3 Edificios

1. **Categorías**: económico (almacenamiento, recolección), militar (producción), defensivo (torres, murallas, castillos), tecnológico (investigación), de poder (requisito para avanzar de era), especial (único de civilización), maravilla.
2. **Huella en el mapa**: cada edificio ocupa una huella rectangular de celdas. La colocación debe validar terreno, pendiente, solapamiento, niebla de guerra y distancia a otros edificios.
3. **Puntos de conexión**: los edificios militares generan un punto de reunión (rally point) configurable con clic derecho.
4. **Guarnecimiento**: casas no, torres y castillos sí, hasta un máximo por tipo. Las unidades guarnecidas disparan o curan según el edificio.
5. **Daño estructural**: los edificios tienen tipos de armadura propios (madera, piedra, hormigón, blindado). Las unidades de asedio tienen bonificación contra ellos; la infantería básica casi no puede derribarlos.
6. **Reconstrucción**: los edificios destruidos dejan escombros que se limpian solos tras un tiempo o pueden ser despejados por aldeanos.
7. **Edificio de Poder por era**: cada era tiene un edificio que actúa como requisito para avanzar. Destruirlo no revierte la era alcanzada, pero impide avanzar a la siguiente hasta reconstruirlo.

### 7.4 Unidades y combate

#### 7.4.1 Atributos de una unidad

Toda unidad define: vida, ataque cuerpo a cuerpo, ataque a distancia, alcance, armadura cuerpo a cuerpo, armadura a distancia, velocidad, tiempo de ataque, tiempo de recarga, precisión, línea de visión, costo, tiempo de entrenamiento, población, categoría y subcategoría, tipos de bonus contra categorías, y animaciones requeridas.

#### 7.4.2 Categorías y contra-sistema

Categorías principales: **infantería**, **arquero**, **caballería**, **asedio**, **naval**, **aéreo**, **vehículo**, **artillería**, ** élite/único**. Cada unidad tiene una o varias etiquetas (por ejemplo, «infantería ligera», «antiblindaje», «asedio de área»).

Reglas del contra-sistema:

1. Existe una **matriz de bonificaciones** declarada en datos, no en código. Cada modificador es un multiplicador contra una etiqueta.
2. Ejemplos canónicos que deben existir: lanceros contra caballería, arqueros contra infantería lenta, caballería contra arqueros, asedio contra edificios, artillería antiaérea contra aéreo, infantería con arma antitanque contra vehículos blindados.
3. La interfaz muestra, al seleccionar una unidad, sus **fuertes** y **débiles** con iconos, derivados de la matriz. No se escribe a mano: se calcula.
4. **Sin bonificaciones invisibles.** Si un modificador se aplica, debe aparecer en el desglose de daño del tooltip de combate.

#### 7.4.3 Fórmula de daño

El daño de un golpe se calcula así, en este orden exacto:

1. Daño base: `ataque` de la unidad atacante del tipo correspondiente (cuerpo a cuerpo o distancia).
2. Bonificaciones: suma de `bonus[etiqueta_objetivo]` para todas las etiquetas del objetivo.
3. Multiplicadores de estado: formación, terreno, aura, moral, tecnología.
4. Mitigación: se resta la armadura correspondiente del objetivo, con un mínimo de 1 de daño si el ataque base es mayor que cero.
5. Aleatoriedad: el daño se multiplica por un factor pseudoaleatorio determinista en el rango `[0.9, 1.1]` derivado de la semilla de la partida y del identificador del ataque. **Nunca** se usa `randf()` global.
6. Aplicación: se resta a la vida. Si llega a cero o menos, la unidad muere y emite el evento `unit_died`.

La fórmula debe implementarse en una función pura y probada con casos de prueba unitarios que cubran: daño mínimo, armadura mayor que ataque, bonus múltiple, y objetivo con varias etiquetas.

#### 7.4.4 Estados y efectos

Estados soportados: envenenado, incendiado, aturdido, ralentizado, potenciado, en formación, guarnecido, transportado, curándose. Cada estado tiene duración, acumulación permitida, efecto numérico y visualización. Los estados deben poder apilarse o refrescarse según se declare en datos.

#### 7.4.5 Moral y Vetería

1. Las unidades ganan **experiencia** al matar y al sobrevivir a combates. Tres niveles: veterano, élite, legendario, con incrementos de vida y ataque declarados en datos.
2. La **moral** baja cuando la unidad está rodeada, cuando su bando pierde unidades cercanas o cuando su líder muere. La moral baja reduce ataque y velocidad, nunca la obediencia de órdenes.

### 7.5 Movimiento, pathfinding y formaciones

1. **Grid-based pathfinding** con A* sobre una cuadrícula de navegación por capas (terrestre, naval, aéreo), con *flow fields* para grupos grandes y *steering* local para evitar solapamientos.
2. **Tamaño de celda**: 1 celda = 1 unidad de mapa; las unidades ocupan de 1 a 4 celdas según su tamaño.
3. **Colas y bloqueos**: cuando un grupo no puede llegar, debe recalcular y reagruparse, no quedarse temblando. Se prohíbe el «baile» de unidades empujándose indefinidamente: implementa resolución de empuje con prioridad y un límite de iteraciones.
4. **Formaciones**: línea, cuña, cuadrado, dispersión, protección de asedio. Cada formación define posiciones relativas y aplica modificadores (por ejemplo, cuadrado mejora armadura a distancia y empeora velocidad).
5. **Terreno**: hierba, bosque, arena, nieve, pantano, agua dulce, agua salada, montaña, carretera, terreno urbano, cráter. Cada uno modifica velocidad y, en algunos casos, ataque y visión.
6. **Elevación**: la altura afecta línea de visión y alcance efectivo. Una unidad en altura ve más lejos y dispara más lejos; nunca debe ser una ventaja abrumadora (máximo +15 % de alcance).

### 7.6 Comercio, mercado y diplomacia

1. **Mercado**: compra y venta de recursos con precio dinámico. El precio base y su elasticidad están en datos; cada transacción mueve el precio y este se recupera lentamente hacia la base.
2. **Rutas comerciales**: entre mercados aliados o propios, con caravanas que generan oro y, desde la era 9, energía. La ruta debe poder cortarse con unidades enemigas, lo que convierte el mapa en un espacio económico.
3. **Diplomacia**: estados neutral, aliado, enemigo. Alianzas con límite de tiempo, treguas tras combate, y posibilidad de tributos. Sin sistemas de reputación complejos en v1.0.
4. **Espionaje** (desde era 6): unidades exploradoras con capacidad de revelar visión enemiga temporalmente. Nunca debe permitir ver unidades enemigas permanentemente; eso rompe la niebla de guerra.

### 7.7 Niebla de guerra y exploración

1. Tres estados por celda: **desconocida** (negra), **explorada pero no visible** (gris, muestra terreno y edificios recordados, no unidades), **visible** (color, muestra todo en tiempo real).
2. La niebla se calcula por **equipo**, no por jugador individual, con opción de desactivarla en escaramuza.
3. **Costo computacional**: la niebla se calcula por sectores de 8×8 celdas, no por celda individual, y se actualiza cada 4 ticks. Debe existir una prueba de rendimiento específica para la niebla en el mapa máximo.
4. **Exploración pasiva**: edificios y unidades tienen radio de visión. Las unidades inmóviles exploran menos que las que se mueven, salvo exploradores.
5. **Revelación**: la tecnología de la era 11 «Cartografía» aumenta el radio de visión de todos los edificios; la era 13 «Satélites» permite revelar una zona del mapa con un costo y tiempo de recarga.

### 7.8 Condiciones de victoria y derrota

Modos de victoria configurables por partida:

1. **Conquista**: destruir todos los edificios enemigos y unidades. Es el modo por defecto en multijugador.
2. **Maravilla**: construir y mantener una maravilla durante un tiempo determinado (10 minutos por defecto, configurable).
3. **Reliquias / Artefactos**: controlar la mayoría de artefactos del mapa durante un tiempo.
4. **Puntuación**: al alcanzar el límite de tiempo, gana quien tenga más puntos según una fórmula documentada.
5. **Regicidio**: cada jugador tiene un rey; si muere, queda eliminado.
6. **Supervivencia**: oleadas de IA; el objetivo es resistir un número de oleadas.

Condiciones de derrota: perder todos los edificios y unidades, perder el rey en regicidio, rendirse explícitamente, o ser eliminado por inactividad en multijugador (con aviso previo y opción de desactivarlo).

### 7.9 Población y límites

1. La población se limita con casas y edificios equivalentes. El tope por defecto es 200 por jugador, configurable de 50 a 500.
2. Las unidades consumen población según su tipo: aldeano 1, infantería 1, caballería 2, asedio 3, naval 2 a 5, aéreo 3.
3. Debe existir un indicador claro de población actual y máxima, y una alerta cuando se está a 5 unidades del tope.

### 7.10 Criterios de aceptación de las mecánicas

- Un aldeano completa el ciclo completo recolectar-transportar-entregar sin intervención y sin quedarse atascado en 100 iteraciones de prueba.
- La fórmula de daño pasa sus pruebas unitarias y el desglose mostrado en la interfaz coincide exactamente con el resultado calculado.
- 200 unidades de un jugador se mueven en formación por un pasillo estrecho sin atravesarse ni bloquearse permanentemente.
- La niebla de guerra se actualiza correctamente al mover una unidad y al destruir un edificio enemigo.
- Las seis condiciones de victoria se pueden activar y producen el fin de partida correcto.

---

## 8. Arquitectura técnica en Godot

### 8.1 Versión y configuración del motor

1. **Godot 4.4 o superior estable** (verifica la última versión estable al iniciar el proyecto y registra la elegida en `docs/decisiones/ADR-001-version-godot.md`). No uses versiones beta ni ramas de desarrollo.
2. **Renderizador**: Forward+ para escritorio. El proyecto debe poder abrirse con el renderizador Compatibility solo para pruebas de humo, con degradación documentada.
3. **Lenguaje**: GDScript con tipado estático obligatorio en todo el código nuevo (`var x: int = 0`, `func f(a: int) -> void:`). Se permite C# o GDExtension únicamente para módulos con perfil de rendimiento demostrado, y debe documentarse la razón con mediciones.
4. **Resolución base**: 1920×1080, con escalado por `canvas_items` y `expand`. La interfaz debe funcionar de 1280×720 a 3840×2160.
5. **Frecuencia de simulación**: 20 ticks por segundo fijos, independientes del renderizado. El renderizado interpola entre ticks. Esto es obligatorio para el determinismo y para el multijugador.

### 8.2 Principios arquitectónicos

1. **Separación estricta entre simulación y presentación.** La simulación no conoce nodos 3D, ni animaciones, ni sonidos, ni la cámara. Emite eventos; la capa de presentación los consume. Un test debe poder correr la simulación sin árbol de escena de presentación.
2. **Simulación determinista.** Toda la lógica de juego usa aritmética de punto fijo (enteros escalados) o una capa de matemáticas determinista propia. Prohibido usar `float` en la simulación para posiciones, daño acumulado o temporizadores críticos. Se permite `float` en presentación.
3. **Sin dependencia del orden de iteración de diccionarios no ordenados** en la simulación: usa arrays ordenados o diccionarios con claves ordenadas explícitamente.
4. **Todo evento relevante es un comando.** Las órdenes del jugador se convierten en comandos serializables que se aplican en un tick concreto. Esto habilita repeticiones, red y tests.
5. **Sin estado global mutable** fuera de los servicios declarados en el `GameState`. Los autoloads deben ser pocos, explícitos y documentados.
6. **Los sistemas se comunican por eventos tipados**, no por llamadas cruzadas arbitrarias. Define un bus de eventos con señales tipadas y un catálogo de eventos en `docs/sistemas/eventos.md`.

### 8.3 Estructura de carpetas

```
res://
├── addons/                     # plugins de terceros (mínimos y auditados)
├── assets/
│   ├── audio/                  # música, efectos, voces
│   ├── fonts/
│   ├── models/                 # modelos 3D por era y civilización
│   ├── textures/
│   ├── ui/                     # iconos, marcos, cursores
│   └── shaders/
├── data/                       # recursos de datos del juego (.tres / .json)
│   ├── civilizations/
│   ├── eras/
│   ├── units/
│   ├── buildings/
│   ├── technologies/
│   ├── maps/
│   └── balance/
├── docs/                       # documentación del proyecto (espejo del repo)
├── scenes/
│   ├── main/
│   ├── game/
│   ├── ui/
│   └── editor/
├── scripts/
│   ├── core/                   # bucle, ticks, comandos, eventos, RNG
│   ├── sim/                    # simulación pura: economía, combate, movimiento
│   ├── net/                    # red, serialización, sincronización
│   ├── ai/                     # IA de jugador
│   ├── presentation/           # vistas, animaciones, efectos
│   ├── ui/                     # controladores de interfaz
│   └── tools/                  # scripts de editor y utilidades
└── tests/                      # pruebas automatizadas (GUT o GdUnit4)
```

Reglas de la estructura:

1. **`scripts/sim/` no puede importar nada de `scripts/presentation/`, `scripts/ui/` ni de nodos 3D.** Debe existir una prueba que verifique esta restricción (análisis estático de dependencias).
2. Los datos de `data/` son la única fuente de verdad de estadísticas. Ningún script contiene números de balance.
3. Cada civilización tiene su carpeta en `data/civilizations/<id>/` con un archivo principal y sus unidades y edificios únicos.

### 8.4 Núcleo del bucle de juego

El bucle debe implementarse así:

1. Un nodo `GameLoop` recibe `_physics_process` a 60 Hz y acumula tiempo con un acumulador.
2. Cada 1/20 de segundo de tiempo simulado se ejecuta un **tick**. En cada tick, en orden estricto:
   1. Recolectar comandos pendientes de todos los jugadores, ordenados por `(tick, jugador, secuencia)`.
   2. Validar y encolar los comandos.
   3. Ejecutar sistemas en orden fijo: `MovementSystem`, `CombatSystem`, `EconomySystem`, `ProductionSystem`, `ConstructionSystem`, `TechnologySystem`, `VisionSystem`, `DiplomacySystem`, `VictorySystem`, `CleanupSystem`.
   4. Actualizar el hash de estado del tick.
   5. Emitir los eventos de simulación acumulados.
3. La capa de presentación interpola posiciones entre el tick anterior y el actual con un factor de interpolación, y reproduce animaciones y efectos a partir de los eventos.
4. **Nunca** se llama a la simulación desde `_process` ni desde señales de interfaz directamente: todo pasa por comandos.

El orden de sistemas es parte del contrato de determinismo: cambiarlo requiere un ADR y revalidar las repeticiones guardadas.

### 8.5 Determinismo: reglas duras

1. Aritmética de punto fijo con 3 decimales para posiciones y tiempos (enteros de milésimas). Implementa un tipo `Fixed` con operadores y pruebas.
2. Funciones trigonométricas y raíces: usa tablas precalculadas o implementaciones deterministas. Prohibido `sin()`, `cos()`, `sqrt()` de coma flotante en simulación.
3. Generador pseudoaleatorio propio con estado explícito y semilla por partida. Cada sistema tiene su propio flujo derivado de la semilla maestra, para que un cambio en un sistema no altere a los demás.
4. Prohibido iterar sobre `Dictionary` sin ordenar claves. Prohibido usar `Time`, `OS.get_ticks_msec()` o `randi()` dentro de la simulación.
5. **Hash de estado**: cada 20 ticks se calcula un hash (por ejemplo, CRC32 sobre un buffer serializado canónico de posiciones, vida, recursos y colas). Los clientes comparan hashes; una divergencia dispara el sistema de diagnóstico de desincronización.
6. Toda la simulación debe poder ejecutarse en modo headless y producir exactamente los mismos hashes en dos ejecuciones con la misma semilla y los mismos comandos. Esta es una prueba obligatoria de CI.

### 8.6 Datos del juego

1. Usa `Resource` personalizados de Godot (`.tres`) para entidades de juego, con clases tipadas: `UnitDef`, `BuildingDef`, `TechDef`, `EraDef`, `CivilizationDef`, `BonusDef`, `MapDef`.
2. Cada definición tiene `id` único en formato `snake_case` y validación al cargar: campos obligatorios, rangos numéricos, referencias existentes. Un validador debe correr en el arranque del editor y en CI, y fallar con mensaje claro.
3. Los valores numéricos se agrupan en `data/balance/` con un archivo por sistema, para poder ajustar el balance sin tocar contenido.
4. **Herencia de datos**: una unidad de era superior puede declarar `base: <id>` para heredar y sobrescribir solo lo que cambia. La resolución de herencia debe ser explícita y sin ciclos.
5. **Versionado de datos**: cada archivo lleva `schema_version`. Al cambiar el esquema, escribe un migrador y documenta el cambio.

### 8.7 Rendimiento y arquitectura de escena

1. **Instancing**: unidades y edificios se renderizan con `MultiMeshInstance3D` o con escenas instanciadas y `visible_instance_count` según densidad. Con más de 300 unidades del mismo tipo en pantalla, se debe usar multimesh.
2. **LOD**: tres niveles por modelo (alta, media, baja) y un billboard para distancias extremas. La cámara de RTS ve mucha superficie: el LOD es obligatorio, no opcional.
3. **Culling y oclusión**: usa `OccluderInstance3D` en edificios grandes y `visibility_range` en props.
4. **Actualización de presentación**: las unidades que no están en pantalla ni en el minimapa no actualizan animaciones ni efectos.
5. **Física**: la simulación no usa el motor de física de Godot. El movimiento y las colisiones son propios y deterministas en el grid. El motor de física solo se usa para *raycasts* de selección y colocación, y para la cámara.
6. **Memoria**: presupuesto de 2 GB de RAM en el escenario de referencia. Las texturas usan compresión y atlas; los modelos, mallas fusionadas cuando sea posible.

### 8.8 Guardado, repeticiones y editor

1. **Guardado**: serializa el estado completo de la simulación (no la escena), con versión de esquema, semilla, tick actual y comandos pendientes. Cargar un guardado debe reproducir exactamente el estado, verificado por hash.
2. **Repeticiones**: guarda semilla, configuración de partida y flujo de comandos con sus ticks. La reproducción reejecuta la simulación; no guarda posiciones. Debe funcionar entre versiones menores compatibles y avisar si no es posible.
3. **Editor de mapas**: herramienta dentro del juego para pintar terreno, colocar recursos, definir puntos de inicio y probar el mapa. Guarda en el formato `MapDef` y valida que haya al menos dos puntos de inicio válidos y recursos suficientes.

### 8.9 Criterios de aceptación de la arquitectura

- Existe una prueba de CI que corre 10 000 ticks de una partida con 8 jugadores simulados y compara hashes entre dos ejecuciones: deben ser idénticos.
- El análisis de dependencias confirma que `scripts/sim/` no depende de presentación.
- Todos los recursos de datos pasan el validador sin errores ni advertencias.
- El escenario de referencia (Sección 14.2) mantiene los objetivos de rendimiento.

---

## 9. Multijugador LAN y online

El multijugador es un requisito de primera clase, no un añadido. Debe implementarse **después** de que la simulación sea determinista y **antes** del arte final, porque condiciona la arquitectura.

### 9.1 Modelo de red elegido

**Modelo: lockstep determinista con comandos retrasados (deterministic lockstep), topología cliente-servidor lógica con servidor autoritativo de comandos.**

Justificación y reglas:

1. Todos los clientes ejecutan la misma simulación determinista. Solo se transmiten **comandos**, no estados. Esto mantiene el ancho de banda bajo y permite 8 jugadores con 400 unidades cada uno.
2. Un participante actúa como **autoridad de comandos** (el anfitrión o el servidor dedicado). Su función no es simular por los demás, sino ordenar, validar y retransmitir comandos con un tick asignado. Todos simulan.
3. **Retraso de entrada**: cada comando se programa para ejecutarse en `tick_actual + retraso`, con retraso adaptativo entre 3 y 8 ticks (150 a 400 ms) según la latencia medida. El juego debe sentirse responsivo: la interfaz responde de inmediato con predicción visual, aunque la simulación confirme después.
4. **Nunca** se envía el estado completo en partida normal. Solo en reincorporación (ver 9.8).
5. Queda prohibido cualquier cálculo de simulación que dependa del tiempo real, del frame rate o de la latencia.

### 9.2 Transporte y capa de red

1. Usa `ENetMultiplayerPeer` de Godot para el transporte UDP confiable y no confiable. Los comandos van por canal confiable ordenado; los datos de latencia y los pings, por no confiable.
2. Canales ENet a usar: canal 0 para comandos y control de sala; canal 1 para chat y metadatos; canal 2 para telemetría de red y pings.
3. **Tamaño máximo de paquete**: agrupa comandos en paquetes de hasta 1 200 bytes y envía un paquete por tick como máximo por cliente. La agregación de comandos es obligatoria.
4. **Compresión**: los comandos se serializan en binario compacto (no JSON) con un esquema versionado. Debe existir un test de ida y vuelta de serialización para cada tipo de comando.

### 9.3 Puertos, configuración y requisitos de red

Estos valores son obligatorios y deben quedar documentados en `docs/red/configuracion.md` y en la interfaz del juego:

| Concepto | Valor por defecto | Configurable |
|---|---|---|
| Puerto de juego (UDP) | 27015 | Sí, en ajustes y por línea de comandos |
| Puerto de descubrimiento LAN (UDP broadcast) | 27016 | Sí |
| Puerto de consulta de servidor (UDP) | 27017 | Sí |
| Puerto de relay (TCP y UDP) | 27020 | Solo en el relay |
| Máximo de jugadores | 8 | Sí, 2 a 8 |
| Máximo de observadores | 4 | Sí, 0 a 8 |
| Tick de red | 20 por segundo | No |
| Timeout de cliente | 10 segundos | Sí |
| Reconexión | 120 segundos de ventana | Sí |

Requisitos de configuración que deben implementarse y documentarse:

1. **LAN**: el anfitrión abre el puerto UDP 27015 y el de descubrimiento. El juego debe mostrar la IP local y un botón «Copiar dirección» para compartir. Debe existir detección automática de la IP local en todas las interfaces, no solo la primera.
2. **Descubrimiento automático en LAN**: implementa un anuncio por broadcast UDP en el puerto 27016 cada 2 segundos desde el anfitrión, y escucha en los clientes. Las salas descubiertas se listan con nombre, mapa, civilización del anfitrión, jugadores y latencia estimada. Debe funcionar sin configuración manual en una red doméstica estándar.
3. **Online directo (IP/puerto)**: el jugador introduce IP o dominio y puerto. El juego debe validar el formato, resolver DNS y mostrar un error claro si no hay respuesta en 5 segundos.
4. **Online con reenvío de puertos**: documenta paso a paso cómo abrir el puerto 27015 en routers comunes, y ofrece una prueba integrada de conectividad que indique si el puerto es alcanzable desde internet.
5. **UPnP**: intenta abrir el puerto automáticamente con la clase `UPNP` de Godot al crear una sala online. Si falla, no bloquees la partida: informa y sugiere alternativas. Registra el resultado en el log.
6. **Relay**: para redes con NAT simétrico o CGNAT, implementa un modo relay donde un servidor público reenvía el tráfico entre el anfitrión y los clientes. El relay debe ser un proyecto separado y ejecutable en un servidor Linux headless, con límite de ancho de banda por sala y sin inspeccionar el contenido más allá de lo necesario para enrutar.
7. **Servidor dedicado**: exporta un binario headless (`--headless`) que acepte por línea de comandos: `--port`, `--max-players`, `--map`, `--password`, `--log-level`, `--config`. Debe correr sin interfaz gráfica, con logs rotativos y un comando de consola para expulsar jugadores y cerrar la sala ordenadamente.
8. **Compatibilidad de versiones**: cliente y servidor deben rechazar la conexión si las versiones de protocolo o de datos de juego no coinciden, con un mensaje que indique exactamente qué versión se esperaba y cuál se tiene.

### 9.4 Flujo de una partida en red

1. **Creación de sala**: el anfitrión elige modo (LAN, online directo, dedicado), mapa, era inicial, límite de población, condiciones de victoria, contraseña opcional y número de jugadores. Se genera una semilla y se muestra un identificador de sala legible (por ejemplo, `CRONOS-4F2A-9C`).
2. **Unión**: los clientes se unen por descubrimiento, por IP o por invitación. Al unirse reciben el estado de la sala (jugadores, configuración, versiones) y eligen civilización y equipo.
3. **Sincronización inicial**: antes de empezar, todos los clientes cargan el mapa con la misma semilla y confirman un hash del estado inicial. Si un cliente no coincide, se le expulsa con explicación antes de comenzar.
4. **Cuenta atrás**: 5 segundos con cuenta regresiva sincronizada.
5. **Partida**: intercambio de comandos por tick, con medición continua de latencia y pérdida. Si la latencia media supera el umbral configurable durante más de 5 segundos, se aumenta el retraso de entrada y se avisa en la interfaz.
6. **Pausa**: solo el anfitrión puede pausar en partidas contra IA o en modo cooperativo; en competitivo no hay pausa, y si un jugador se desconecta se aplica la política configurada (ver 9.8).
7. **Fin de partida**: se sincroniza el resultado, se muestran estadísticas y se ofrece guardar la repetición.

### 9.5 Sincronización, latencia y estabilidad

1. **Medición**: cada cliente envía un ping cada segundo por el canal no confiable. Se calcula latencia media, jitter y pérdida de paquetes, y se muestran en un panel de diagnóstico accesible con un atajo.
2. **Retraso adaptativo**: el retraso de input se ajusta entre 3 y 8 ticks según la latencia del percentil 95, con histéresis para evitar oscilaciones.
3. **Anti-desincronización**: comparación de hash cada 20 ticks. Si hay divergencia:
   - Se registra el tick, los hashes y los últimos 200 comandos en un archivo de diagnóstico.
   - Se muestra un aviso no bloqueante y se ofrece guardar el diagnóstico.
   - En partidas competitivas, la partida se detiene y se declara nula.
4. **Recuperación de paquetes**: ENet confiable garantiza la entrega de comandos; si un cliente se atrasa más de un umbral, se le aplica «catch-up» acelerando ticks (sin cambiar la lógica) hasta alcanzar al resto.
5. **Prohibido**: interpolación de estado de red, corrección de posiciones por servidor y cualquier técnica que rompa el determinismo. El modelo es lockstep, no reconciliación de estados.

### 9.6 Chat, voz y funciones sociales

1. **Chat de texto** con canales: todos, equipo, susurro. Historial local persistente por sesión. Filtro de lenguaje configurable.
2. **Pings tácticos**: marcar un punto del mapa con un ping visual y sonoro, con límite de frecuencia para evitar abuso.
3. **Voz**: fuera del alcance de v1.0. La arquitectura debe permitir añadirla sin rediseño (canal de audio separado).
4. **Lista de amigos y presencia**: fuera de alcance en v1.0. No diseñes dependencias de una plataforma externa.

### 9.7 Seguridad y fair play

1. **Validación de comandos en el servidor lógico**: todo comando se valida contra el estado conocido (¿tiene recursos?, ¿la unidad existe?, ¿está en rango?). Un comando inválido se descarta y se registra; no se aplica «por si acaso».
2. **Límite de comandos por tick por jugador** (por ejemplo, 64) para evitar saturación.
3. **Sin secretos en el cliente**: no hay información privilegiada en el cliente que otorgue ventaja. La niebla de guerra se aplica en presentación, pero la simulación puede conocer el mapa completo; nunca envíes al cliente datos que revelen unidades ocultas.
4. **Contraseñas de sala** con hash y sin registro en logs.
5. **Registro de partidas** opcional para torneos, con hashes por intervalo para verificación posterior.

### 9.8 Desconexiones y reconexión

1. **Desconexión breve**: el jugador conserva su lugar hasta 120 segundos. Su civilización queda en modo defensivo automático (un comportamiento simple y determinista, no una IA completa).
2. **Reconexión**: el cliente solicita el estado completo serializado en el tick actual, más los comandos desde ese tick, y se incorpora. Debe verificarse el hash tras la carga.
3. **Abandono definitivo**: sus unidades y edificios quedan inactivos o se reparten según la opción de la sala. En competitivo, se declara derrota.
4. **Migración de anfitrión**: si el anfitrión cae en modo «anfitrión-cliente» y la sala lo permite, se elige un nuevo anfitrión por orden de llegada y se continúa. Esta función es opcional pero debe estar diseñada desde el inicio para no bloquear la arquitectura.

### 9.9 Criterios de aceptación del multijugador

- Ocho clientes en LAN completan una partida de 30 minutos simulados sin desincronización, con hashes idénticos verificados al final.
- Un cliente con 150 ms de latencia y 2 % de pérdida juega sin errores de simulación y con respuesta percibida aceptable.
- El descubrimiento automático de salas funciona en una red doméstica sin configuración manual.
- El servidor dedicado headless arranca, acepta clientes, registra logs y se cierra ordenadamente con una señal.
- La prueba de reenvío de puertos detecta correctamente los casos «alcanzable» y «no alcanzable».
- La desconexión y reconexión de un cliente en el minuto 10 restaura su estado con hash coincidente.

---

## 10. Gráficos, arte y audio

Todo lo de esta sección se ejecuta **al final**, en la Fase 12 del plan. Antes de eso, el juego usa primitivas. Pero la arquitectura debe prepararse desde el principio para recibir arte final sin refactorizaciones: nombres de huesos y animaciones estandarizados, escalas consistentes, materiales por parámetro y no por código.

> **Propuesta exploratoria no normativa.** `docs/16_direccion_grafica_fotorrealista.md` explora un overhaul
> fotorrealista de máxima calidad. No forma parte de esta especificación, no sustituye la dirección de arte
> de esta sección y no autoriza cambios de renderizador, assets o rendimiento sin una validación acotada.

### 10.1 Dirección de arte

**Estilo: realismo estilizado con proporciones creíbles y siluetas exageradas.** No es cartoon, no es fotorrealismo. La referencia mental es un modelo de juego de miniaturas pintadas con iluminación moderna: materiales con rugosidad y desgaste, pero formas limpias y legibles.

Reglas:

1. **Silueta primero.** Cada unidad debe ser identificable a 15 metros de cámara por su silueta, no por su textura. Prueba de silueta: renderiza en negro puro y comprueba que se distingue de las demás unidades de su era.
2. **Color de bando inconfundible.** Cada jugador tiene un color primario que se aplica en zonas grandes y legibles (ropaje, estandartes, franjas de vehículos). Nunca en detalles pequeños. Debe haber una paleta de 8 colores con contraste suficiente para daltonismo (verifica con simulación de deuteranopia y protanopia).
3. **Coherencia por era sin monotonía.** Cada bloque de eras (prehistoria, antigüedad, medieval, moderna, industrial, contemporánea) tiene una paleta y una materialidad propia: tierra y piel en la prehistoria, piedra y bronce en la antigüedad, madera y hierro en la medieval, piedra clara y vidrio en el renacimiento, hierro y vapor en la industrial, hormigón y acero en la contemporánea.
4. **Legibilidad del terreno.** El terreno nunca debe competir con las unidades. Contraste controlado, saturación contenida, texturas con detalle de alta frecuencia bajo y media frecuencia clara.
5. **Escala creíble.** Un aldeano mide 1,75 unidades de mapa; un edificio de centro urbano ocupa de 5×5 a 7×7 celdas. No escales edificios para que «se vean impresionantes»: rompe la lectura del espacio.

### 10.2 Requisitos técnicos gráficos

1. **Presupuesto por unidad**: máximo 6 000 triángulos en LOD0, 1 500 en LOD1, 400 en LOD2, billboard en LOD3. Máximo 3 materiales por unidad.
2. **Texturas**: atlas por era y civilización cuando sea posible; 2K máximo para edificios grandes, 1K para unidades, 512 para props. Compresión VRAM comprimida en escritorio.
3. **Materiales**: `StandardMaterial3D` con parámetros expuestos para poder ajustar por civilización sin duplicar materiales. Un shader propio solo cuando aporte un efecto imposible de lograr de otra forma, y siempre con variante de calidad baja.
4. **Iluminación**: `DirectionalLight3D` con sombras, `WorldEnvironment` con cielo procedural y niebla volumétrica contenida. La hora del día por era se define en datos (por ejemplo, amanecer en el Neolítico, mediodía en la antigüedad, atardecer en la industrial). Debe existir un preset de calidad bajo que desactive sombras dinámicas y volumétricas.
5. **Efectos**: partículas GPU para polvo, humo, chispas, sangre estilizada (no gore realista) y destellos. Los efectos no deben superar el 15 % del presupuesto de frame en una batalla de 200 unidades.
6. **Animaciones**: esqueleto humanoide estándar compartido entre todas las unidades de infantería para reutilizar animaciones; esqueletos propios para caballería, cuadrúpedos, vehículos y aéreos. Nombres de animación obligatorios: `idle`, `walk`, `run`, `attack`, `attack_ranged`, `death`, `build`, `gather`, `carry`, `repair`, `victory`, `taunt`.
7. **Sincronización de animación y simulación**: la animación de ataque debe tener un fotograma de impacto declarado en datos (`impact_frame`), y el daño se aplica en ese momento visual, no al iniciar la animación. Esto es obligatorio para que el combate se sienta justo.

### 10.3 Pipeline de arte

1. **Herramientas**: Blender para modelos y animaciones, Krita o Photoshop para texturas, Aseprite solo si se decide un componente 2D para la interfaz. Todo con nombres y escalas estandarizados.
2. **Exportación**: glTF 2.0 con escala 1 unidad = 1 metro, origen en el suelo, rotación aplicada. Un archivo por unidad o edificio, con variantes de LOD en el mismo archivo o archivos separados con sufijo `_lod1`, `_lod2`.
3. **Convención de nombres**: `unit_<civilizacion>_<nombre>_<era>.glb`, `building_<civilizacion>_<nombre>_<era>.glb`. Sin espacios, sin mayúsculas, sin acentos.
4. **Revisión**: cada asset pasa una lista de verificación (polígonos, materiales, UVs sin solapamientos, escala, origen, animaciones presentes, silueta legible). Un asset que no pasa no entra al repositorio.
5. **Presupuesto de repositorio**: usa Git LFS para binarios. Define límites: ningún archivo individual mayor de 50 MB, y un total razonable por release. Documenta cómo clonar con LFS.

### 10.4 Interfaz visual

1. **Marco de interfaz por bloque de eras** con la misma estructura y distinta piel, para que el jugador no reaprenda la interfaz al avanzar de era.
2. **Iconografía**: cada unidad, edificio, tecnología y recurso tiene icono propio, legible a 32×32. Los iconos deben ser reconocibles sin texto.
3. **Retratos de civilización**: una ilustración por civilización, usada en selector, carga y resumen de partida.
4. **Minimapa**: terreno, edificios, unidades por color de bando, niebla, alertas y pings. Debe permitir clic para mover la cámara y arrastrar para desplazarse.
5. **Accesibilidad**: escalado de interfaz de 80 % a 150 %, modo daltónico, subtítulos, textos con contraste AA mínimo, remapeo completo de teclas, y opción de desactivar vibración de cámara y flashes.

### 10.5 Audio

1. **Música**: una pista por bloque de eras, con capas instrumentales que se añaden al avanzar y en momentos de tensión (combate, asedio, victoria). La transición debe ser musical, no un corte.
2. **Efectos**: cada unidad tiene al menos tres variantes de selección, dos de orden, dos de ataque y una de muerte. La repetición literal es un defecto de calidad: aleatoriza con variación de tono y selección.
3. **Ambiente**: capas por bioma (bosque, desierto, nieve, costa, ciudad) con volumen bajo y sin bucles perceptibles.
4. **Voces**: líneas de confirmación por civilización y era, en el idioma histórico cuando sea viable, o en un registro neutro cuando no. Nunca insultos ni caricaturas.
5. **Mezcla**: buses de música, efectos, ambiente, interfaz y voz, con volúmenes independientes. Compresor en el bus maestro para evitar saturación en batallas grandes.
6. **Formato**: Ogg Vorbis para música y ambiente, WAV para efectos cortos. Sin archivos de audio mayores de 15 MB en el repositorio.

### 10.6 Criterios de aceptación de arte y audio

- Una batalla de 200 unidades con efectos mantiene el rendimiento objetivo con calidad alta y con calidad baja.
- Todas las unidades son identificables por silueta en la prueba de silueta.
- Los ocho colores de bando son distinguibles en simulación de deuteranopia y protanopia.
- La animación de ataque coincide con el momento de daño en al menos el 95 % de los casos observados en una prueba de 100 ataques.
- No hay archivos de arte sin usar en el repositorio, y todos los usados están referenciados por datos.

---

## 11. Interfaz y experiencia de usuario

### 11.1 Principios

1. **Cero clics innecesarios.** Las acciones frecuentes (entrenar aldeano, construir casa, avanzar de era) deben estar a un clic o un atajo.
2. **Todo explicado en el lugar.** Tooltips con desglose numérico de cada estadística y su origen. Sin manual obligatorio.
3. **Nada modal durante la partida.** Las alertas son no intrusivas y se acumulan en un panel lateral.
4. **El jugador nunca pierde el control por una animación o un menú.** Los menús de pausa y ajustes se abren sin detener la simulación en multijugador.

### 11.2 Elementos de la interfaz de partida

1. **Barra superior**: recursos con iconos y cantidades, población, era actual, tiempo de partida, botón de avance de era con su costo.
2. **Panel inferior izquierdo**: retrato y estadísticas de la selección, con desglose de ataque, armadura, bonificaciones activas y estados.
3. **Panel inferior derecho**: rejilla de acciones contextual (construir, entrenar, investigar) con atajos visibles.
4. **Minimapa** en la esquina inferior izquierda o derecha (configurable) con alertas.
5. **Panel de cola de producción** visible por edificio seleccionado y global opcional.
6. **Registro de eventos**: avisos de ataques, edificios terminados, tecnologías listas, unidades perdidas. Cada aviso con clic para ir al lugar.
7. **Panel de estadísticas** en tiempo real: aldeanos por recurso, unidades por tipo, economía por minuto.
8. **Árbol tecnológico** consultable en cualquier momento, mostrando lo investigado, lo disponible y lo bloqueado con la razón.

### 11.3 Flujo de menús

1. Menú principal: Jugar, Multijugador, Campaña, Editor, Repeticiones, Ajustes, Salir.
2. Multijugador: LAN, Online directo, Servidor dedicado, Unirse por invitación. Cada uno con su propia pantalla y mensajes de error claros.
3. Configuración de partida: civilización, color, equipo, era inicial, mapa, semilla, tamaño, recursos, población, victoria, dificultad de IA, contraseña.
4. Ajustes: gráficos, audio, controles, accesibilidad, red. Todo aplicable en caliente cuando sea posible, y con botón de restaurar valores por defecto.

### 11.4 Controles por defecto

| Acción | Atajo |
|---|---|
| Mover cámara | Flechas o WASD o borde de pantalla |
| Seleccionar | Clic izquierdo |
| Selección múltiple | Arrastrar con clic izquierdo |
| Orden contextual | Clic derecho |
| Añadir a selección | Shift + clic |
| Seleccionar todos de un tipo | Doble clic |
| Grupo de control | Ctrl + 1 a 9, recuperar con 1 a 9 |
| Centro urbano | H |
| Aldeano ocioso | . (punto) |
| Ciclar edificios ociosos | , (coma) |
| Avanzar de era | F4 o botón |
| Panel de diagnóstico de red | F9 |
| Menú de pausa | Escape |

Todos los atajos deben ser remapeables y mostrarse en la interfaz.

### 11.5 Criterios de aceptación de interfaz

- Un jugador nuevo completa el tutorial sin leer documentación externa.
- Todas las acciones de construcción, entrenamiento e investigación son accesibles con teclado y ratón.
- La interfaz se mantiene usable a 1280×720 y a 3840×2160 sin solapamientos.
- Ningún tooltip muestra un número sin explicar su origen.

---

## 12. Inteligencia artificial y balance

### 12.1 IA de jugador

La IA debe ser competente, legible y honesta. No hace trampa de información: ve lo mismo que un jugador de su dificultad vería, salvo en dificultades explícitamente marcadas como «tramposas», que se indican en la interfaz.

Arquitectura de la IA:

1. **Gestor económico**: decide la distribución de aldeanos por recurso según la era, el plan y la situación. Recalcula cada 2 segundos simulados.
2. **Planificador de construcción**: mantiene una lista de prioridades por era (casas, edificios económicos, militares, defensas, edificio de poder) y construye cuando hay recursos y aldeanos libres.
3. **Gestor militar**: crea composiciones de ejército según la civilización y lo que observe del enemigo, con una tabla de contra-unidades. Reacciona a amenazas y decide atacar cuando alcanza una masa crítica.
4. **Gestor de exploración**: mantiene exploradores y actualiza el mapa de conocimiento.
5. **Gestor de era**: decide cuándo avanzar según un objetivo de tiempo por era y su situación económica.
6. **Máquina de estados de partida**: apertura, crecimiento, agresión, defensa, asedio final.

Dificultades:

| Dificultad | Retraso de decisión | Bonificación de recursos | Comportamiento |
|---|---|---|---|
| Fácil | 4 s | 0 % | Defensiva, expansión lenta, pocas unidades |
| Normal | 2 s | 0 % | Equilibrada, ataca cuando tiene ventaja |
| Difícil | 1 s | 10 % | Agresiva, buena composición, usa contra-unidades |
| Experta | 0,5 s | 20 % y visión de mapa reducida | Muy agresiva, expansionista, adaptativa |
| Tramposa | 0,25 s | 50 % | Marcada como tramposa en la interfaz |

Requisitos:

1. La IA debe funcionar en modo headless para pruebas de balance masivas.
2. La IA debe jugar las 24 civilizaciones sin errores y aprovechar sus unidades únicas.
3. La IA debe respetar la regla de extinción: si su civilización se extingue, se detiene y activa la Condición de Legado.
4. Debe existir un modo espectador donde dos IA juegan y el jugador observa, útil para depurar.

### 12.2 Balance

1. **Metodología**: simulación masiva de enfrentamientos con IA en todas las dificultades, con semillas fijas, para detectar civilizaciones con winrate fuera del rango 45–55 %. Los informes se generan en `reports/balance/`.
2. **Ajuste por datos**: el balance se ajusta en `data/balance/`, nunca en código. Cada cambio debe ir acompañado de un informe antes y después.
3. **Objetivo de equilibrio**: ninguna civilización por debajo del 42 % ni por encima del 58 % de victorias en su rango de eras válido.
4. **Curva de eras**: una civilización que llega a la era 15 debe tener una desventaja económica temprana que compense; una civilización extinguida en la era 5 debe tener una ventaja temprana clara. Si los números no logran ese equilibrio, se ajustan las bonificaciones, no se rompe la regla histórica.
5. **Pruebas de estrés**: partidas de 8 IA en el mapa máximo durante 2 horas simuladas, sin caídas ni fugas de memoria.

### 12.3 Criterios de aceptación de IA y balance

- La IA completa una partida en cada una de las 24 civilizaciones sin errores.
- En 500 partidas simuladas por civilización, el winrate queda en el rango objetivo (±3 % de tolerancia en la primera iteración, ajustando después).
- La IA no muestra comportamiento de bloqueo: no acumula recursos al máximo durante más de 3 minutos sin gastar.
- El modo espectador funciona a velocidades de 1×, 2×, 4× y 8×.

---

## 13. Plan de implementación paso a paso

Este plan es obligatorio y secuencial. Cada fase tiene objetivo, entregables y criterios de aceptación. No se avanza sin cumplirlos. La versión detallada con tareas diarias está en el Anexo F ([`docs/07_plan_de_implementacion.md`](docs/07_plan_de_implementacion.md)).

### Fase 0 — Preparación del proyecto

**Objetivo:** repositorio, proyecto de Godot y esqueleto ejecutable.

Entregables:
1. Repositorio Git con `.gitignore` para Godot, `.gitattributes` con Git LFS configurado, `README.md` con instrucciones de arranque.
2. Proyecto Godot con `project.godot` configurado: resolución, renderizador, física, input map base, autoloads vacíos documentados.
3. Escena principal que arranca y muestra un mensaje de versión.
4. Estructura de carpetas de la Sección 8.3 creada con archivos `.gdignore` o `README` donde corresponda.
5. Configuración de formateo (`gdformat`) y análisis estático (`gdlint`) con archivo de configuración.
6. CI mínimo que abre el proyecto en modo headless y verifica que no hay errores de parseo.

Criterios de aceptación: el proyecto abre en Godot sin errores ni advertencias, la escena principal corre, y la CI pasa en el primer push.

### Fase 1 — Núcleo de simulación y determinismo

**Objetivo:** un bucle de simulación determinista con comandos y hash de estado, sin contenido de juego.

Entregables:
1. `GameLoop` con ticks fijos a 20 Hz y acumulador.
2. Tipo `Fixed` de punto fijo con pruebas unitarias completas (suma, resta, multiplicación, división, comparación, conversión).
3. Sistema de comandos: clase base, registro de tipos, serialización binaria, cola por tick, validación.
4. Bus de eventos tipado con catálogo documentado.
5. RNG determinista con flujos por sistema y pruebas de reproducibilidad.
6. Hash de estado cada 20 ticks y prueba de dos ejecuciones idénticas de 10 000 ticks.
7. Modo headless que ejecuta una simulación vacía y reporta hashes.

Criterios de aceptación: dos ejecuciones de 10 000 ticks con la misma semilla producen hashes idénticos; la prueba corre en CI en menos de 60 segundos.

### Fase 2 — Mapa, terreno y movimiento

**Objetivo:** un mapa con terreno y unidades que se mueven de forma determinista.

Entregables:
1. `MapDef` con tamaño, celdas, alturas y tipos de terreno; generador procedural con semilla y validador.
2. Malla de terreno generada por chunks con materiales por tipo de terreno (colores planos en esta fase).
3. Pathfinding A* en grid con capas terrestre y naval, más flow field para grupos.
4. Sistema de movimiento con colisión propia, empuje y límite de iteraciones.
5. Selección con clic y arrastre, órdenes de movimiento, marcador visual de destino.
6. Cámara de RTS con paneo, zoom, rotación opcional y límites de mapa.
7. Prueba de movimiento de 200 unidades a través de un pasillo sin bloqueos.

Criterios de aceptación: 200 unidades llegan a su destino en menos de 30 segundos simulados sin atravesarse; el pathfinding completa una consulta en menos de 2 ms en el percentil 99.

### Fase 3 — Unidades, datos y economía

**Objetivo:** economía completa con aldeanos y cuatro recursos.

Entregables:
1. Clases de datos `UnitDef` y `BuildingDef` con validador y un conjunto inicial de 6 unidades y 8 edificios de la era 1 y 2.
2. Sistema de entidades con identificadores estables, registro y ciclo de vida.
3. Recolección: nodos de recurso, capacidad de carga, puntos de entrega, saturación.
4. Construcción por fases, reparación, demolición.
5. Producción con cola, costo, tiempo, límite de población y casas.
6. Panel de recursos, población y cola de producción.
7. Prueba de economía: 20 aldeanos durante 10 minutos simulados producen una cantidad esperada con tolerancia del 1 %.

Criterios de aceptación: el ciclo económico completo funciona sin intervención y la prueba de economía es estable entre ejecuciones.

### Fase 4 — Combate y visión

**Objetivo:** combate completo con contra-sistema y niebla de guerra.

Entregables:
1. Atributos de combate, fórmula de daño pura con pruebas unitarias.
2. Matriz de bonificaciones en datos y cálculo de fuertes/débiles para la interfaz.
3. Ataque cuerpo a cuerpo y a distancia, proyectiles, impact frame.
4. Muerte, descomposición, experiencia y veteranía.
5. Estados y efectos con visualización mínima.
6. Niebla de guerra por sectores, tres estados, minimapa funcional.
7. Prueba de batalla de 200 contra 200 con resultado estable y rendimiento aceptable.

Criterios de aceptación: la fórmula de daño coincide con el desglose mostrado; la niebla se actualiza correctamente; una batalla de 400 unidades se simula sin degradar el tick por debajo de 20 Hz.

### Fase 5 — Eras y tecnologías

**Objetivo:** progresión completa por las 15 eras.

Entregables:
1. `EraDef` para las 15 eras con edificios, unidades, tecnologías y costos.
2. Sistema de avance de era con requisito de edificio de poder, tiempo y cancelación.
3. Árbol tecnológico con dependencias, prerequisitos, costos y efectos.
4. Efectos de tecnología aplicados a estadísticas con recálculo determinista.
5. Interfaz de árbol tecnológico y botón de avance con costos.
6. Transición visual y sonora mínima entre eras (aunque sea con primitivas).
7. Prueba de partida completa de era 1 a era 15 en modo acelerado.

Criterios de aceptación: se puede llegar a la era 15 y todas las tecnologías se investigan correctamente; las estadísticas reflejan los efectos sin acumulaciones erróneas.

### Fase 6 — Civilizaciones y extinción

**Objetivo:** las 24 civilizaciones jugables con sus reglas.

Entregables:
1. `CivilizationDef` con todos los campos de la Sección 6.1 y validador.
2. Datos completos de las 24 civilizaciones según el Anexo B.
3. Unidades y edificios únicos implementados con sus mecánicas.
4. Bonificaciones aplicadas por el sistema de modificadores, con origen rastreable.
5. Regla de extinción: bloqueo de era, Condición de Legado, unidad y tecnología de legado.
6. Selector de civilización con información clara de era de inicio y fin.
7. Prueba automatizada: cada civilización alcanza su era máxima y la Condición de Legado se activa solo cuando corresponde.

Criterios de aceptación: ninguna civilización puede superar su `era_fin`; las 24 se juegan de principio a fin en su rango sin errores de datos.

### Fase 7 — Multijugador LAN

**Objetivo:** partidas LAN estables de 2 a 8 jugadores.

Entregables:
1. Capa de red con ENet, canales y serialización de comandos.
2. Autoridad de comandos, retraso adaptativo, agregación por tick.
3. Descubrimiento de salas por broadcast UDP.
4. Sala de espera con selección de civilización, equipo y color, y validación de versiones.
5. Sincronización inicial con hash y cuenta atrás.
6. Sistema de hash periódico y diagnóstico de desincronización.
7. Chat y pings tácticos.
8. Prueba automatizada con clientes headless simulados y comparación de hashes.

Criterios de aceptación: 8 clientes headless completan 30 minutos simulados sin desincronización; el descubrimiento de salas funciona sin configuración manual.

### Fase 8 — IA

**Objetivo:** oponente artificial competente en todas las eras y civilizaciones.

Entregables:
1. Arquitectura de IA de la Sección 12.1 con gestores separados.
2. Cinco dificultades y modo espectador.
3. Comportamiento por era y por civilización, con uso de unidades únicas.
4. IA headless para simulaciones de balance.
5. Pruebas de no bloqueo y de gasto de recursos.

Criterios de aceptación: la IA completa partidas en las 24 civilizaciones sin errores y no se bloquea.

### Fase 9 — Online, servidor dedicado y relay

**Objetivo:** juego online funcional más allá de la LAN.

Entregables:
1. Conexión directa por IP/dominio con validación y errores claros.
2. UPnP y prueba de conectividad integrada.
3. Servidor dedicado headless con configuración por línea de comandos y logs.
4. Relay con límites y despliegue documentado.
5. Reconexión y política de desconexión.
6. Documentación de red completa para el jugador y para el administrador.

Criterios de aceptación: una partida online de 4 jugadores con al menos uno detrás de NAT funciona mediante UPnP o relay, con reconexión exitosa.

### Fase 10 — Interfaz completa y accesibilidad

**Objetivo:** interfaz de calidad de producto.

Entregables:
1. Todas las pantallas de menú y configuración.
2. Interfaz de partida completa con tooltips con desglose.
3. Remapeo de teclas, escalado, modo daltónico y subtítulos.
4. Localización español e inglés con archivos de traducción.

Criterios de aceptación: recorrido completo sin placeholders; auditoría de accesibilidad según la Sección 11.5.

### Fase 11 — Campaña, tutorial y editor

**Objetivo:** contenido para un solo jugador.

Entregables:
1. Cinco escenarios de tutorial encadenados.
2. Ocho misiones de campaña con objetivos, diálogos y desbloqueo progresivo.
3. Editor de mapas con guardado, carga y validación.
4. Sistema de repeticiones reproducible.

Criterios de aceptación: campaña y tutorial completables de principio a fin; una repetición reproduce exactamente la partida original.

### Fase 12 — Arte, audio y pulido visual

**Objetivo:** sustituir primitivas por arte final y pulir.

Entregables:
1. Modelos, texturas y animaciones de todas las unidades y edificios de al menos las eras 1 a 8 y las civilizaciones iniciales del modo campaña; el resto puede usar variantes hasta completar el presupuesto.
2. Efectos, iluminación por era, música adaptativa y efectos de sonido.
3. Interfaz con arte definitivo.
4. Optimización con LOD, multimesh y culling verificado.

Criterios de aceptación: los objetivos de rendimiento se cumplen con arte final; no hay assets huérfanos; la prueba de silueta pasa.

### Fase 13 — Balance, optimización y lanzamiento

**Objetivo:** versión 1.0 estable.

Entregables:
1. Informes de balance con ajustes justificados.
2. Perfilado y optimización final.
3. Pruebas de regresión completas y de larga duración.
4. Empaquetado para Windows y Linux, con instalador o archivo portable.
5. Documentación de jugador, de red y de modding.

Criterios de aceptación: todas las pruebas pasan, no hay errores críticos conocidos, y el juego cumple los objetivos de rendimiento en el equipo de referencia.

---

## 14. Pruebas, rendimiento y calidad

### 14.1 Estrategia de pruebas

1. **Pruebas unitarias** para toda función pura: matemática fija, fórmula de daño, validadores de datos, serialización.
2. **Pruebas de integración** por sistema: economía, construcción, producción, combate, tecnologías.
3. **Pruebas de simulación** deterministas: escenarios con semilla fija y comparación de hash.
4. **Pruebas de red** con clientes headless: conexión, sincronización, desconexión, reconexión.
5. **Pruebas de rendimiento** con escenarios definidos y umbrales medidos.
6. **Pruebas manuales** con lista de verificación por fase, documentadas en `docs/qa/`.

Framework: GUT o GdUnit4, elige uno y justifícalo. Todas las pruebas deben correr en CI en modo headless.

### 14.2 Objetivos de rendimiento

Equipo de referencia: CPU de 6 núcleos a 3,5 GHz, 16 GB de RAM, GPU de gama media de 2020 con 6 GB de VRAM, SSD.

| Escenario | Objetivo |
|---|---|
| Partida 1v1, 200 unidades totales | 60 FPS estables, tick a 20 Hz sin retraso |
| Partida 4 jugadores, 800 unidades totales | 60 FPS, tick estable |
| Partida 8 jugadores, 2 000 unidades totales | 45 FPS mínimo, tick estable |
| Peor caso 8 000 entidades | 30 FPS mínimo en calidad baja |
| Carga de mapa máximo 512×512 | menos de 8 segundos |
| Uso de RAM en partida grande | menos de 2 GB |
| Tiempo de tick de simulación | menos de 8 ms en el percentil 99 con 2 000 unidades |
| Consulta de pathfinding | menos de 2 ms en el percentil 99 |

Toda optimización debe acompañarse de medición antes y después, y de un documento en `docs/rendimiento/`.

### 14.3 Calidad y proceso de errores

1. Toda corrección de error incluye una prueba que lo reproduce y que falla antes del arreglo.
2. Clasificación: bloqueante, crítico, mayor, menor, cosmético. Los bloqueantes y críticos impiden release.
3. Registro de errores conocidos en `docs/qa/errores_conocidos.md` con estado y responsable.
4. Revisión de código obligatoria antes de fusionar, con lista de verificación: determinismo, dependencias prohibidas, datos validados, pruebas presentes, rendimiento medido si aplica.

### 14.4 CI/CD

1. En cada push: análisis estático, formateo, pruebas unitarias y de integración rápidas.
2. En cada pull request: suite completa incluyendo simulación determinista de 10 000 ticks.
3. Nocturno: simulaciones de balance, pruebas de rendimiento y pruebas de red de larga duración.
4. En etiquetas: compilación de exportaciones para Windows y Linux, y publicación de artefactos.

---

## 15. Convenciones de código, repositorio y documentación

### 15.1 Estilo de GDScript

1. Tipado estático en todo el código nuevo. Parámetros y retornos siempre tipados.
2. Nombres: `snake_case` para archivos, variables y funciones; `PascalCase` para clases y nodos; `SCREAMING_SNAKE_CASE` para constantes.
3. Sin abreviaturas crípticas. `building_definition` sí, `bldgdef` no.
4. Funciones de más de 40 líneas deben dividirse. Archivos de más de 400 líneas deben evaluarse para dividirse.
5. Comentarios solo cuando explican el porqué, no el qué. El código debe ser legible sin comentarios.
6. Sin números mágicos: toda constante numérica con significado de juego va en datos o en una constante nombrada.

### 15.2 Git

1. Ramas: `main` protegida, `develop` para integración, `feature/<nombre>`, `fix/<nombre>`.
2. Commits atómicos con mensaje en Conventional Commits en español, cuerpo cuando haga falta explicar el porqué.
3. Pull requests con descripción, lista de cambios, cómo probar y capturas si hay cambios visuales.
4. Etiquetas semánticas: `v0.1.0`, `v1.0.0`.
5. Git LFS para modelos, texturas, audio y videos. Documenta en `README.md` cómo clonar.

### 15.3 Documentación

1. `README.md`: qué es el proyecto, cómo ejecutarlo, cómo contribuir, estado actual.
2. `docs/decisiones/`: ADRs numerados con contexto, decisión y consecuencias.
3. `docs/sistemas/`: un documento por sistema con propósito, API, eventos y pruebas.
4. `docs/red/`: configuración, puertos, guía de administrador, solución de problemas.
5. `docs/balance/`: metodología e informes.
6. `docs/qa/`: listas de verificación y errores conocidos.
7. Todo documento en español, claro, sin jerga innecesaria, con fecha y versión.

---

## 16. Entregables y definición de terminado

### 16.1 Entregables finales de v1.0

1. Código fuente completo en el repositorio, con historial de commits significativo.
2. Exportaciones jugables para Windows y Linux.
3. Servidor dedicado headless y relay desplegable.
4. Documentación completa: jugador, red, administrador, modding y arquitectura.
5. Suite de pruebas automatizadas que pasa en CI.
6. Informes de balance y de rendimiento.
7. Campaña, tutorial, escaramuza, multijugador LAN y online funcionales.

### 16.2 Definición de terminado por tarea

Una tarea está terminada cuando:

1. El código está escrito con tipado, formateado y sin advertencias del analizador.
2. Existe al menos una prueba automatizada que cubre el comportamiento nuevo.
3. La documentación del sistema está actualizada.
4. Se verificó manualmente el flujo afectado.
5. No introduce regresiones en la suite existente.
6. Si afecta rendimiento, hay medición antes y después.
7. Si toma una decisión arquitectónica, existe el ADR.

### 16.3 Qué hacer si el alcance es demasiado grande

El alcance es deliberadamente ambicioso. Si en algún momento el trabajo excede la capacidad disponible, **no recortes en silencio**. Presenta al usuario una propuesta de recorte ordenada por impacto, con estas prioridades de conservación:

1. Se conserva siempre: determinismo, multijugador, las 15 eras como estructura, la regla de extinción, las 24 civilizaciones como datos.
2. Se puede reducir: número de modelos de arte únicos (usando variantes), número de misiones de campaña, número de mapas, profundidad de la diplomacia.
3. Se puede posponer: matchmaking, voz, lista de amigos, editor avanzado, modding.

Cada recorte debe quedar registrado en `docs/decisiones/` con su justificación.

---

## 17. Anexos

Los siguientes anexos son normativos y forman parte de este prompt. Deben leerse antes de implementar la sección correspondiente.

| Anexo | Archivo | Se usa en |
|---|---|---|
| A — Las 15 eras en detalle | `docs/02_las_15_eras.md` | Secciones 5 y 13 (Fase 5) |
| B — Las 24 civilizaciones | `docs/03_civilizaciones.md` | Secciones 6 y 13 (Fase 6) |
| C — Mecánicas núcleo ampliadas | `docs/04_mecanicas_nucleo.md` | Sección 7 |
| D — Arquitectura técnica | `docs/05_arquitectura_godot.md` | Sección 8 |
| E — Multijugador | `docs/06_multijugador.md` | Sección 9 |
| F — Plan de implementación detallado | `docs/07_plan_de_implementacion.md` | Sección 13 |
| G — Gráficos, arte y audio | `docs/08_graficos_arte_audio.md` | Sección 10 |
| H — IA y balance | `docs/09_ia_y_balance.md` | Sección 12 |
| I — Pruebas y calidad | `docs/10_pruebas_y_calidad.md` | Sección 14 |
| J — Apéndices y tablas | `docs/11_apendices_tablas.md` | Referencia transversal |

---

**Fin del prompt maestro. Comienza por la Fase 0 y no avances sin cumplir los criterios de aceptación.**
