# 25 — Prompt maestro de jugabilidad (pendiente de ejecución)

Este documento registra el encargo de jugabilidad recibido y su estado. Es la
referencia que se irá ejecutando después de completar las fases base del plan
de `07_plan_de_implementacion.md`; no sustituye a ese plan, lo amplía.

## Objetivo

Mejorar la jugabilidad del RTS con foco en partidas flexibles de 1v1 a 8v8 y
formatos mixtos, IA integrable en cualquier slot con cinco dificultades sin
trampas, más de veinte mapas jugables, recalibración completa de costes y
balance, y mejoras de control propias del género RTS clásico.

## Restricciones permanentes

- No romper el sistema de eras ni la regla de extinción: una civilización
  extinta sigue truncada en su `max_era`.
- No romper el multijugador autoritativo ya definido.
- Ninguna trampa de IA en ninguna dificultad: las diferencias salen de
  decisión, planificación, eficiencia y micro/macro, nunca de recursos
  infinitos, visión total ni producción instantánea.
- Todo data-driven y validado por pruebas.
- No avanzar de fase sin entregar archivos, pruebas y lista de comprobación.
- Trabajo dividido en fases.

## Fase 0 — Auditoría de jugabilidad y plan

- Auditar el estado actual y listar qué existe y qué falta para este encargo.
- Definir `MatchConfig`: número de jugadores, equipos, slots humanos, IA o
  vacíos, civilización por slot, era inicial, mapa, semilla, reglas, velocidad,
  límite de población, recursos iniciales, condiciones de victoria y
  desactivación de trucos.
- Definir `AIConfig`: dificultad, personalidad, agresividad, equilibrio
  economía/militar, civilización y bonus de comportamiento permitido (solo
  decisional).
- Definir `MapDef` extendido: tamaño recomendado por jugadores, puntos de
  aparición, recursos por jugador, recursos neutrales, rasgos especiales y
  validaciones.
- Definir el marco de balance: fórmulas de coste, curvas por era, presupuestos
  de poder, ratios de counters, economía por minuto y tiempos objetivo de era.
- Documentar en `20_playability_plan.md`, `21_match_config.md`,
  `22_ai_difficulty.md`, `23_maps.md` y `24_balance_framework.md`.
- Riesgos: rendimiento con dieciséis jugadores con IA, sincronización de mapas
  dinámicos, balance entre veinticuatro civilizaciones, escalado de recursos y
  micromanejo de la IA en 8v8.

## Fase 1 — Configuración de partida y lobby flexible

Modos: duelo 1v1; equipos de 2v2 a 8v8; FFA de 2 a 16; equipos irregulares
hasta 16 slots; cooperativo contra IA; y slots de espectador.

Gestión de slots: hasta 16 slots totales, cada uno con tipo (humano, IA,
cerrado o espectador), equipo de 0 a 7, color, civilización, era inicial
permitida y estado de listo. Reasignación en tiempo real, auto-balance
opcional y validaciones (equipos vacíos, civilizaciones extintas antes de la
era inicial, colores duplicados, dos humanos en el mismo slot).

Configuración: mapa, semilla, era inicial, velocidad de juego (0.5x, 1x, 1.5x,
2x afectando solo al tick de simulación), límite de población (50, 100, 150,
200, 250, 500 o sin límite), recursos iniciales, reglas de victoria (conquista,
reliquias, maravilla, dominación, rey de la colina, supervivencia, último en
pie, aniquilación) y reglas opcionales (niebla, tregua inicial, bloqueo de
rush, trucos desactivados, repeticiones, guardado).

Flujo: menú rápido con presets y configuración avanzada en un jugador; lobby
sincronizado por el servidor autoritativo en multijugador, con validación y
bloqueo de cambios tras el inicio; reconexión que recupera slot, civilización,
equipo y estado.

Interfaz: pantalla de configuración con slots visuales, arrastrar y soltar,
tooltips, vista previa del mapa, contadores de equipo e indicador de dificultad
por slot; resumen previo a la partida con advertencias.

Criterio de aceptación: configurar y arrancar 1v1, 4v4, 8v8 y FFA de 8 sin
errores, con IA en cualquier slot y reglas opcionales activas.

## Fase 2 — IA jugable en cualquier slot

IA como entidad de slot con `AIConfig`. Personalidades mínimas: equilibrada,
económica, agresiva, defensiva, expansionista, naval y de soporte.
Comportamiento por equipo: foco de ataque, defensa compartida, exploración
compartida y peticiones de información, nunca transferencias mágicas.
Interacción humano-IA mediante chat táctico interpretado con pesos, sin
obediencia ciega. La IA corre en el servidor autoritativo y usa el mismo RNG
sembrado que la simulación, sin depender del framerate.

Criterio: una IA en cualquier slot juega una partida completa, respeta la regla
de extinción y coopera en equipo sin trampas.

## Fase 3 — Cinco dificultades sin trampas

1. Muy Fácil: economía simple sin planificación, hasta 60% de eficiencia,
   sin counters, latencia decisional de 2 a 4 segundos.
2. Fácil: hasta 75% de eficiencia, planes cortos, counters básicos, latencia
   de 1 a 2 segundos.
3. Normal: hasta 90–95% de eficiencia, planes por era, counters correctos,
   ataques coordinados, latencia cercana a 500 ms.
4. Difícil: 98–100% de eficiencia, órdenes de construcción aprendidas por
   civilización y era, counters precisos, micro situacional, latencia cercana
   a 250 ms.
5. Legendaria: eficiencia total, planes óptimos, ataques múltiples, micro
   perfecto, latencia simulada de 50 a 100 ms, sin ninguna trampa.

Implementación data-driven en perfiles con `efficiency_gather`,
`efficiency_build`, `efficiency_production`, `decision_latency_ms`,
`reaction_ms`, `plan_horizon_eras`, `plan_depth`, `counter_accuracy`,
`micro_skill`, `focus_fire_skill`, `kite_skill`, `team_coordination`,
`exploration_priority`, `risk_aversion` y objetivos de tecnología por era. Un
validador rechaza cualquier perfil que declare recursos, visión o tiempos
ventajosos. Suite de benchmarks con cien partidas por par de dificultades en al
menos tres mapas y tres civilizaciones, reportando winrate y duración.

Criterio: las cinco dificultades se distinguen en benchmarks, la Legendaria no
usa trampas y el documento de balance de IA se publica con datos.

## Fase 4 — Sistema de mapas

Al menos veinticuatro mapas, idealmente treinta, con identificador, nombre,
descripción, bioma, tamaño base, jugadores recomendados y máximos, simetría,
spawns, recursos por jugador, recursos neutrales, rasgos, reglas especiales,
era inicial mínima, versión y semilla base.

Familias previstas: pradera abierta, bosque frondoso, ribera del río,
archipiélago, estepa dorada, desierto de dunas, tierras altas, valle de
montaña, costa abierta, pantano brumoso, sabana, tundra helada, selva tropical,
cañón rojo, llanura de ceniza, oasis, meseta, río doble, estrecho, islas
gemelas, mar interior, colinas verdes, desfiladero, ciudad antigua, ruinas,
frontera salvaje y arenas de duelo, equipos, mega arena y FFA de caos.

Escalado obligatorio por número de jugadores: el lado del mapa crece entre 1.4
y 1.6 veces por cada duplicación de jugadores; los recursos totales equivalen a
jugadores por presupuesto por jugador más un diez a veinticinco por ciento de
recursos neutrales; cada jugador mantiene un mínimo seguro de comida, madera,
oro y piedra según era. Validaciones automáticas de recursos, distancias entre
spawns, simetría declarada y accesibilidad por pathfinding. Generación
determinista con semilla base más semilla de partida, difundida por el
servidor.

Criterio: veinticuatro mapas válidos, escalado correcto y jugables en sus
configuraciones recomendadas.

## Fase 5 — Marco de balance matemático

Definir poder de unidad, de edificio y de tecnología como funciones de sus
atributos; presupuesto de poder por era; curva de costes monótona por era;
eficiencia económica en recursos por minuto por trabajador y era; objetivos de
tiempo de edad y población por minuto; matriz de counters con multiplicadores
de al menos 1.25 contra su objetivo y 0.8 como máximo contra su contraparte; y
presupuesto de bonus de civilización acotado para evitar ventajas acumulativas.

Regla de oro: ninguna unidad debe dominar más del 25% de las composiciones
viables de su era y ninguna civilización debe superar el 55% de victorias en
autojuego con la misma dificultad.

Recalibrar unidades, edificios, tecnologías, eras, recolección, población,
combate y condiciones de victoria, guardando todo en `data/balance/*.json` con
versión y registro de cambios, y con una herramienta de autojuego headless para
miles de partidas por configuración.

Criterio: los winrates de autojuego caen dentro de los rangos objetivo y no
queda ninguna unidad o civilización dominante fuera de umbral.

## Fase 6 — Valoración de slots y auto-balance

Valoración de slot en función de civilización, era inicial, dificultad de IA,
mapa y reglas. Auto-balance opcional que reordena equipos para minimizar la
diferencia de valoración sin cambiar civilizaciones ni dificultades elegidas,
con indicador de balance estimado en el lobby y decisión del servidor en
multijugador.

Criterio: el lobby muestra el balance estimado y el auto-balance funciona en
1v1, 4v4, 8v8 y FFA.

## Fase 7 — Mejoras de jugabilidad RTS clásico

Control de grupos del 1 al 9 con asignación, selección y centrado; selección
por clic, doble clic, caja, con modificadores y por tipo desde el HUD; órdenes
de mover, atacar, atacar-mover, patrullar, guardar, seguir, mantener posición,
explorar, recolectar, construir, reparar, curar, convertir, embarcar y
desembarcar; colas de producción y de puntos de ruta; formaciones en línea,
cuña, escudo, dispersa y flanco con bonus documentados; auto-económico
opcional; auto-exploración; minimapa con pings y señales tácticas; chat táctico
con mensajes rápidos y comandos a IA aliadas; HUD con colas, indicadores de era,
contadores de población y alertas.

> Nota de registro: el encargo recibido se interrumpe durante el detalle de la
> Fase 7. Este documento recoge lo que llegó de forma literal en su intención.
> Antes de ejecutar esa fase se pedirá el resto del texto si sigue haciendo
> falta.

## Estado

Registrado el 21 de diciembre de 2026 como encargo pendiente. La ejecución se
hará por fases después de cerrar las fases base del plan principal, empezando
por la Fase 0 de auditoría de este documento.
