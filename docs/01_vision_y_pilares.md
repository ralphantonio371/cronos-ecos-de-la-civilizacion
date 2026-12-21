# Anexo 0 — Visión y pilares ampliados

## La promesa del juego

Un jugador que empieza en el Paleolítico con cuatro chozas debe terminar, cuarenta minutos después, comandando una metrópolis con aviación y satélites, y debe poder contar en qué momento cambió cada cosa. Esa continuidad visible es la promesa. Si al final de una partida el jugador no recuerda haber atravesado el bronce, el hierro y el vapor, el juego falló en su objetivo principal.

## Los tres arcos de experiencia

### Arco 1 — Supervivencia (eras 1 a 4)

El jugador tiene pocos aldeanos, poca visión y decisiones duras. La comida escasea, la madera es el límite, y cada unidad militar es una inversión que duele. Aquí se aprende el juego: recolectar, construir, explorar, defenderse de incursiones. La sensación debe ser de fragilidad y de progreso lento pero seguro.

Mecánicas dominantes: recolección manual, primeras casas, primeras murallas de empalizada, infantería básica, arqueros primitivos, primeras tecnologías de agricultura y domesticación.

### Arco 2 — Expansión (eras 5 a 9)

El jugador ya tiene un asentamiento funcional y debe decidir hacia dónde crecer. Aparecen el comercio, la diplomacia, las maravillas, la artillería y la ciencia. La partida se vuelve un juego de asignación de atención: ¿defiendo, expando, investigo o ataco? Las civilizaciones empiezan a diferenciarse de forma agresiva, y las que se extinguen en este arco alcanzan su pico y deben aprovecharlo.

Mecánicas dominantes: mercado, rutas comerciales, asedios, castillos, pólvora, ejércitos profesionales, primeras industrias.

### Arco 3 — Escala (eras 10 a 15)

La economía se industrializa, los ejércitos se mecanizan y el mapa se llena. La partida se decide por logística: quién produce más rápido, quién sostiene mejores líneas de suministro, quién controla los recursos estratégicos. Las civilizaciones que llegaron al final tienen ventaja de futuro; las extinguidas deben haber cerrado la partida antes.

Mecánicas dominantes: ferrocarril, energía, aviación, misiles, drones, ciberguerra, producción en masa.

## Pilares, con criterios medibles

### Pilar 1 — Legibilidad

Criterio medible: en una captura de una batalla de 200 unidades, un jugador nuevo identifica correctamente el bando de al menos el 90 % de las unidades en menos de 5 segundos. Se prueba con usuarios y se documenta en `docs/qa/legibilidad.md`.

### Pilar 2 — La economía manda

Criterio medible: en partidas entre jugadores de habilidad similar, la diferencia de ingresos por minuto al minuto 15 predice el resultado con al menos un 70 % de acierto. Si el combate importa más que la economía, el balance está mal.

### Pilar 3 — Contra-sistema transparente

Criterio medible: un jugador puede explicar por qué perdió una batalla concreta usando solo la información de la interfaz, sin consultar foros.

### Pilar 4 — La extinción es una mecánica

Criterio medible: en simulaciones, las civilizaciones extinguidas ganan entre el 42 % y el 58 % de sus partidas en su rango de eras válido. Ni están rotas ni son inviables.

### Pilar 5 — Determinismo

Criterio medible: 100 ejecuciones de la misma simulación de 10 000 ticks producen un único hash. Cualquier divergencia es un error bloqueante.

### Pilar 6 — Todo se puede explicar

Criterio medible: auditoría de interfaz donde cada número mostrado tiene un tooltip con desglose. Se revisa en la Fase 10.

## Lo que el juego no quiere ser

- No quiere ser un juego de apuestas de velocidad (APM). El techo de habilidad debe estar en la decisión, no en la cantidad de clics. Los atajos existen para ahorrar tiempo, no para medirlo.
- No quiere ser un juego de una sola estrategia óptima. Si en las simulaciones una composición de ejército gana el 80 % de las veces, el contra-sistema está roto.
- No quiere ser un juego de nostalgia. La inspiración en Age of Empires II es estructural, no estética ni de contenido copiado.
- No quiere ser un juego de escenarios históricos rígidos. La historia informa las bonificaciones y los límites, no dicta la partida.

## Tono y presentación

- **Narración sobria.** Textos de campaña en tercera persona, con voz de crónica histórica, sin grandilocuencia. Sin exclamaciones.
- **Sin caricaturas culturales.** Cada civilización se representa por sus logros materiales y militares, con respeto. Nada de estereotipos cómicos, acentos burlescos ni símbolos sagrados usados como decoración gratuita.
- **La violencia es abstracta.** Unidades caen, no se desmembran. El objetivo es estratégico, no gore.
- **Accesibilidad como norma.** Contraste, daltonismo, subtítulos, remapeo y escalado desde el primer prototipo de interfaz, no como parche final.

## Decisiones de producto ya tomadas

| Decisión | Valor | Motivo |
|---|---|---|
| Motor | Godot 4.x | Requisito del proyecto |
| Cámara | 3D con vista elevada tipo RTS | Mejor legibilidad y aprovechamiento de arte 3D |
| Número de eras | 15 | Requisito del proyecto |
| Número de civilizaciones | 24 | Requisito de «al menos 20», con margen para contenido |
| Recursos | 7 (4 base + 3 progresivos) | Profundidad sin complejidad excesiva |
| Red | Lockstep determinista | Escala y coherencia con simulación determinista |
| Plataformas | Windows y Linux | Mayor base y facilidad de exportación |
| Precio y modelo | Juego completo, sin monetización | Anti-objetivo declarado |
