# Fase 8 — Inteligencia artificial (completada)

Estado: completada. La IA decide de forma determinista, paga los mismos costes que un jugador,
respeta la visión y funciona en partidas locales y en red sin introducir trampas ni romper el
bloqueo determinista.

## Qué se hizo

- `AIPlayer`: cerebro por jugador con decisión periódica. No usa azar, reloj del sistema ni coma
  flotante; solo enteros, identificadores ordenados y el estado visible del jugador. Devuelve
  comandos serializables normales (`GatherCommand`, `TrainUnitCommand`, `AttackCommand`,
  `ResearchTechCommand`, `AdvanceEraCommand`, `MoveToCommand`), así que la simulación los valida y
  los aplica como los de cualquier humano.
- Economía: asigna aldeanos ociosos al recurso con mayor déficit entre comida, madera, oro y
  piedra. Solo considera nodos de recursos en celdas exploradas y con un tipo que el aldeano pueda
  recolectar. Respeta a quien está volviendo con la carga para no interrumpir el viaje, y reasigna
  cuando el nodo se agota. La mejora de recolección por tecnologías sigue aplicándose por la
  simulación, no por la IA.
- Producción: entrena aldeanos hasta el objetivo de la dificultad y después ejército, usando los
  edificios que realmente entrenan cada unidad y respetando civilización, coste y población. La
  cola se limita según dificultad para no acumular producciones imposibles.
- Tecnología y eras: investiga cuando hay reserva económica y la tecnología es válida; intenta
  avanzar de era solo si existe el edificio de poder requerido y el coste está disponible. Si la
  civilización está extinta en su era final, la validación de la simulación lo impide, igual que a
  un humano.
- Militar: cuenta el ejército propio y, al alcanzar el umbral de ataque, ataca la entidad enemiga
  visible más cercana. Si no ve enemigos, envía exploradores hacia celdas no exploradas. Nunca usa
  información del mapa oculto para elegir objetivos.
- Cinco dificultades sin trampas: Muy Fácil, Fácil, Normal, Difícil y Legendaria. Cambian la
  cadencia de decisión, los objetivos de aldeanos y ejército, el umbral de ataque, el tamaño de
  cola y si investigan, avanzan de era o exploran. No cambian costes, velocidades, recursos
  iniciales ni recolección.
- `MatchConfig`: cada jugador lleva ahora un indicador de IA y su dificultad, serializados en el
  paquete de partida. Una dificultad desconocida invalida la configuración. Los jugadores humanos
  siguen siendo el caso por defecto, así que las partidas existentes no cambian.
- `NetworkMatch`: el anfitrión crea un cerebro por cada hueco de IA cuando se le pide. Los
  cerebros solo se ejecutan en el anfitrión; los clientes no duplican la IA. Cada tick, la IA
  confirma su lote aunque no tenga órdenes y sus comandos viajan por el mismo bloqueo determinista
  que los humanos. `LockstepSession` separa las secuencias por jugador y evita ejecutar dos veces
  las órdenes de IA que el anfitrión produce localmente.
- `NetworkSession`: arranca la IA en el anfitrión, archiva sus lotes para la reconexión y permite
  que un cliente acepte un lote de un jugador de IA declarado en la configuración. La validación
  sigue rechazando lotes de jugadores que no están en la partida.

## Pruebas

- `test_ai.gd` comprueba que existen exactamente cinco dificultades, que sus nombres son los
  acordados, que la configuración no contiene bonificaciones ni recursos gratis, que deciden más
  rápido y producen más ejército en orden, y que una dificultad desconocida se rechaza.
- Economía real: una IA Normal juega 900 ticks, todos sus comandos son legales al emitirse, emite
  órdenes de forma continua, conserva aldeanos y obtiene recursos por recolección. La prueba
  encontró y corrigió un fallo real: al reassignar aldeanos que volvían con carga se perdía el
  viaje y la economía no entregaba nada.
- Determinismo: dos ejecuciones con la misma semilla emiten el mismo número de órdenes y terminan
  con el mismo hash de estado.
- Ocho cerebros en la misma partida durante 260 ticks: ninguno emite comandos inválidos, todos
  siguen activos y la simulación avanza exactamente los ticks pedidos.
- Configuración: un hueco de IA con dificultad Legendaria sobrevive al viaje binario y se distingue
  de un humano; una dificultad imposible se rechaza.
- Red con IA: un anfitrión con dos humanos y una IA Difícil juega 160 ticks contra un cliente. Los
  lotes humanos y de IA se entregan sin rechazos, la IA confirma todos los ticks, no hay
  desincronizaciones y ambos terminan con el mismo hash. La prueba detectó y corrigió una doble
  ejecución de las órdenes de IA en el anfitrión.

## Límites conocidos y siguiente paso

- La sala (`LobbyScreen`) todavía no ofrece añadir huecos de IA ni elegir su dificultad; la
  configuración y la red ya lo soportan, falta el control de interfaz. Es el primer punto de la
  fase de interfaz.
- La IA no construye edificios porque la simulación aún no tiene un comando de construcción. Su
  gestión económica se limita a recolectar y producir con lo que ya posee. Cuando exista
  `BuildCommand`, el gestor de construcción debe añadirse aquí respetando las mismas reglas.
- No hay comportamientos específicos por civilización más allá de entrenar solo sus unidades
  únicas y respetar su era de extinción; las reglas especiales de civilización siguen pendientes
  en el sistema de civilizaciones.
