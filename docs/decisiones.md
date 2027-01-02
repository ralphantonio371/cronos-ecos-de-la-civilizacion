# Decisiones del proyecto

Registro de decisiones tomadas durante el desarrollo autónomo, con su motivo y su alcance.

## Fase 7 — Multijugador LAN

- **Reconexión por repetición de historial, no por instantánea del estado.** El anfitrión archiva
  los lotes ya ejecutados y los envía al cliente que vuelve, que los aplica sin red hasta el mismo
  tick. Se elige así porque el determinismo ya garantiza que los mismos comandos producen el mismo
  estado, y evita escribir un serializador de todo `GameState` que podría divergir del estado real.
  El coste es memoria en el anfitrión y tiempo de reconstrucción proporcional a la duración de la
  partida; para las partidas objetivo es aceptable y se puede sustituir por instantáneas más
  adelante sin cambiar el protocolo de identificación.
- **Token de reconexión por cliente.** Cada cliente recibe un token al entrar y lo conserva. Un
  cliente que vuelve solo puede ocupar el hueco cuyo token coincide; sin coincidencia se le cierra
  la conexión. Evita que un tercero suplante a un jugador desconectado.
- **Nombres fijos para los nodos de red.** `NetworkSession` y `NetworkLink` se llaman siempre igual
  en todos los procesos porque las RPC de Godot resuelven el nodo por ruta. Los nombres automáticos
  hacían que el anfitrión y el cliente usaran rutas distintas y los paquetes se perdieran.
- **El anfitrión reenvía los lotes del tramo no ejecutado al reconectar.** Los lotes de los ticks
  inmediatamente posteriores al corte ya se habían enviado antes de la caída; sin reenviarlos, el
  cliente reconstruido no podía completar su ventana de bloqueo y la partida quedaba detenida.
- **El listo es explícito en la interfaz y automático en las pruebas.** `NetworkSession` puede
  arrancar sola cuando todos están listos (`auto_start`) o esperar al botón del anfitrión, que es lo
  que usa `LobbyScreen`. Así las pruebas headless no dependen de una pulsación y la sala real sí
  permite decidir cuándo empezar.

## Fase 8 — Inteligencia artificial

- **Las dificultades cambian comportamiento, no privilegios.** Muy Fácil, Fácil, Normal, Difícil y
  Legendaria solo modifican la cadencia de decisión, los objetivos económicos y militares, el
  umbral de ataque y si investigan, avanzan de era o exploran. No reciben recursos extra, no
  conocen el mapa oculto y pagan los mismos costes. Se elige así porque el prompt maestro prohíbe
  expresamente las trampas de IA y porque una dificultad tramposa oculta errores de diseño.
- **La IA emite comandos normales, no llamadas privilegiadas.** Toda su acción pasa por
  `GameCommand` y por la validación de la simulación. Esto mantiene una sola fuente de reglas, hace
  que sus órdenes se puedan grabar y reproducir, y permite que un fallo de la IA se manifieste como
  un comando rechazado en lugar de un estado corrupto.
- **La IA solo ejecuta el anfitrión y sus lotes viajan por el bloqueo determinista.** Los clientes
  no tienen cerebros para no duplicar decisiones ni gastar CPU. El anfitrión produce los lotes de
  cada hueco de IA, los entrega a su propia bandeja y los difunde; los clientes los aceptan solo si
  el identificador corresponde a un jugador de IA declarado en la configuración. Se descartó
  ejecutar la IA en cada cliente porque cualquier diferencia de estado la haría divergir y porque
  los comandos de IA deben quedar registrados para la reconexión.
- **Las órdenes locales y las de IA comparten cajón de tick pero no se mezclan al ejecutar.** El
  cajón guarda todo lo que el anfitrión produce; al tomar los comandos se filtran solo los del
  jugador local y los de IA llegan por la bandeja. Sin esta separación el anfitrión ejecutaba dos
  veces las órdenes de IA y el cliente una, lo que producía desincronización desde el primer tick
  con entrenamiento.
- **La IA no interrumpe a un aldeano que vuelve con carga.** Reasignar su recurso a mitad de viaje
  reiniciaba la tarea de recolección y la carga crecía sin entregarse nunca. Se detectó con la
  prueba de economía real y se corrigió comprobando tarea y carga antes de emitir una orden de
  recolección.
- **Sin comando de construcción, la IA no construye.** No se inventa una vía alternativa ni se le
  regalan edificios. La limitación queda documentada y el gestor de construcción se añadirá cuando
  la simulación tenga `BuildCommand`, para que la IA siga jugando con las mismas reglas.

## Fase 9 — Online y servidor dedicado

- **El relay reenvía al puerto del anfitrión y no promete atravesar NAT cerrado.** Con
  `ENetMultiplayerPeer` el socket del servidor lo gestiona el motor, así que no se puede usar para
  abrir el agujero del router hacia el relay; un relay que entrara en un NAT cerrado exigiría un
  `MultiplayerPeer` propio y reescribir la capa de red ya probada. Se prefirió un relay honesto, con
  la limitación documentada, antes que una función que falle en silencio. El diagnóstico de
  conectividad detecta el caso CGNAT y lo explica con pasos concretos.
- **Una sesión de relay por jugador.** El motor abre un socket hacia el anfitrión por cada jugador,
  de modo que el servidor del juego ve conexiones distintas y cada respuesta vuelve a su dueño. Con
  un único socket compartido, ENet no podría distinguir a los jugadores y las respuestas se
  cruzarían.
- **El límite de ancho de banda descarta paquetes en lugar de acumularlos.** Guardar el excedente
  añadiría retraso variable y rompería la puntualidad que exige el bloqueo determinista. Se mide en
  una ventana de un segundo por jugador y en ambos sentidos.
- **La dirección del anfitrión sale del origen del registro de control.** Es la dirección que el
  router tiene abierta en ese momento; la que el proceso cree conocer puede ser una dirección local
  inútil detrás de NAT. El campo de dirección del mensaje queda como información.
- **El diagnóstico no consulta servicios externos.** La dirección externa proviene de UPnP y, si no
  la hay, el estado lo dice. Evita depender de una API ajena y no filtra la dirección del jugador a
  terceros.
- **El registro del servidor rota por tamaño, no por fecha.** Un servidor de partidas largas puede
  pasar días sin reiniciarse y un criterio temporal dejaría archivos enormes entre rotaciones. Con
  un mebibyte y tres copias el consumo queda acotado.
- **UPnP nunca bloquea la sala.** El mapeo es un intento con tiempo límite; si falla, la sesión se
  abre igual y el jugador recibe el motivo. Bloquear el arranque por un router incompatible haría
  inútil el modo LAN.
- **Construir crea el edificio terminado.** El comando de construcción cobra el coste y coloca el
  edificio completo, igual que hace el generador de partidas con los iniciales. La alternativa era
  añadir obra por fases y obreros asignados, que toca el estado de las entidades, el hash
  determinista y la red; se pospone a la fase de mecánicas de economía para no mezclar ese cambio con
  el cierre de la interfaz. El campo `build_ticks` de los datos ya existe y quedará en uso cuando
  llegue esa fase.
- **La base empieza con comida y el reparto de recursos se amplía.** El plan original de recursos
  tenía madera, piedra y oro, pero ninguna comida. Como la comida es la que sostiene aldeanos y
  ejército, la economía se agotaba en los primeros minutos y la partida quedaba sin salida, también
  para un jugador humano. Se añadieron dos nodos de comida junto al centro urbano y se subieron las
  cantidades para que una partida larga tenga sentido.
- **El aldeano recolecta más rápido y carga más.** Con 20 ticks por unidad y 10 de carga, la renta
  era tan baja que ninguna civilización llegaba a la era 2 ni en quince minutos de partida. Se
  ajustó a 12 ticks y 12 de carga, sin tocar costes ni bonificaciones, para que el sistema de eras
  completo sea alcanzable sin regalar recursos a nadie.
- **La IA reparte aldeanos por recurso en lugar de perseguir uno solo.** Elegir siempre el recurso
  más deficitario mandaba a todos los aldeanos al mismo nodo y dejaba la economía sin madera ni oro
  aunque sobrara comida. El reparto es un porcentaje fijo por dificultad, con un plan de emergencia
  cuando la comida baja del aviso, y depende solo del estado de la simulación.
- **Los nodos de recurso y las entidades neutrales no son enemigos para la IA.** El ejército
  golpeaba árboles y nodos porque solo se comprobaba que la entidad no fuera del propio jugador. Un
  enemigo exige ahora otro jugador vivo del estado, así que la IA no se queda atascada atacando algo
  que nunca muere.
- **Los aldeanos no entran en el ejército de la IA.** Tienen ataque, pero sacarlos de la economía
  arruinaba la partida en cuanto aparecía un enemigo a la vista. El ejército se forma con unidades
  que no recolectan.
- **La IA ahorra para la siguiente era antes de gastar en ejército.** Sin esa reserva gastaba todo
  en unidades y nunca alcanzaba la era siguiente. Mientras ahorra mantiene solo una defensa mínima,
  que es lo que haría un jugador que quiere pasar de era sin quedarse indefenso.

## Fase 11 — Campaña (avance parcial)

- **Las misiones se escriben como datos en GDScript, no como escenas por misión.** `CampaignData`
  usa diccionarios como el resto de datos del proyecto y una sola escena de partida reutiliza
  `MainScreen`. Así la segunda misión se añade sin duplicar la escena de arranque ni reescribir el
  controlador, que era una condición expresa de la fase.
- **Una definición inválida se descarta con diagnóstico.** `CampaignMissionDef` valida todos los
  campos antes de que la interfaz use la misión y `CampaignScreen` muestra los errores sin cerrar el
  juego. Se prefiere una campaña incompleta y visible a una pantalla vacía o un cierre por datos
  mal escritos.
- **Los objetivos se evalúan sobre el estado determinista, no sobre la presentación.** El evaluador
  lee recursos, edificios y unidades en cada tick de la simulación. No usa el reloj real, los cuadros
  renderizados ni el idioma, de modo que la misma partida decide igual en cualquier equipo y se
  puede probar sin abrir una ventana.
- **La victoria tiene prioridad si coincide con la derrota.** Se comprueba primero el cumplimiento
  de todos los objetivos obligatorios y después las condiciones de derrota. Sin un orden definido,
  un mismo tick podría cerrar la misión de forma distinta según el orden de evaluación.
- **El progreso solo se guarda al ganar.** Perder o abandonar no completa una misión. El archivo es
  versionado y un contenido dañado se aparta como `.corrupt` para no bloquear la campaña ni borrar
  silenciosamente el original.
- **El traspaso a la partida es de un solo uso.** `CampaignLauncher` entrega la misión una vez, igual
  que `MatchHandoff` en red. Evita que una escena nueva reciba por accidente una selección anterior
  o que dos pantallas compartan estado de campaña.
- **Reintentar reconstruye la escena y el estado inicial.** No se reutiliza el `GameState` de la
  partida terminada: se vuelve a construir desde los datos y se recarga el progreso del disco. Así no
  quedan objetivos cumplidos, eventos ni unidades de la partida anterior.
- **La interfaz de campaña se adapta a la escala disponible.** El menú y los paneles usan
  desplazamiento cuando el alto lógico no alcanza; los objetivos y botones no dependen de una
  resolución fija. Se comprobó a escala normal y al 200 %.
- **La campaña no toca el multijugador.** La escena y el controlador nuevos son locales y la lógica
  de red, escaramuza, LAN y online sigue por el mismo camino. No se detectó ni se introdujo una
  regresión atribuible a este trabajo.
- **El reparto de recursos se hace por yacimientos y en número igual por base, como en Age of Empires II.**
  El reparto anterior tenía dos defectos. Cada base colocaba sus nodos en el primer hueco de un anillo
  cuadrado entre radio 5 y 16, así que la comida, la madera y el oro quedaban esparcidos. Y los bloques
  de oro, roca y bosque del generador eran solo terreno: no creaban nodos, de modo que no había oro ni
  piedra neutrales fuera de las bases. El juego de referencia reparte un paquete fijo y cercano para
  cada jugador (yacimientos, no nodos sueltos), y coloca los minerales neutrales con el mismo número
  para cada base y algunos en el centro. `ResourceLayout` aplica esa idea: los nodos del paquete forman
  grupos a 4–7 celdas del centro urbano, y cada base recibe dos de oro y dos de piedra a 9–14 celdas,
  colocados por turnos, más dos de cada en el centro. Lo usan ambos constructores (`MatchBuilder` para
  red y banco, y `LocalMatchBuilder` para la partida local). Las cantidades por nodo no cambian: oro 600
  y piedra 800 en la partida normal, 200 y 300 en la rápida. Por eso el oro disponible sube, y hay que
  medirlo en el banco antes de darlo por cerrado. Cambia el hash de las partidas con la misma semilla,
  así que las repeticiones guardadas con el reparto anterior dejan de reproducirse.
- **La IA levanta el puerto primitivo cuando necesita un barco de transporte.** El puerto primitivo
  es el único edificio que entrena canoas, y la canoa no ataca, así que no contaba como militar: la
  IA nunca lo construía y nunca tenía barcos de transporte, ni en islas ni en otros mapas con costa.
  Ahora es candidato cuando hay ejército listo y o no hay rival conocido o el rival conocido no se
  alcanza por tierra. Además, la búsqueda de celda de los edificios de agua prueba todas las celdas
  cercanas cuando el muestreo por anillos no encuentra costa libre. Medido en islas (semillas 920001 y
  920002, 16 partidas): antes no había ninguna carga ni descarga; ahora hay 594 cargas, 253 descargas
  y 2.630 de oro naval. Las partidas siguen cerrándose poco: 1 victoria, 2 tablas por bajas y 13 tablas
  por tiempo, así que el siguiente paso es de ataque y no de transporte.
- **Los barcos exploran por mar aunque haya enemigos a la vista, y solo por celdas con ruta real.**
  Tres fallos impedían que la IA encontrara al rival en islas. El bucle de exploración se cortaba
  cuando una unidad de tierra no tenía celda alcanzable, antes de llegar a los barcos. Con un enemigo
  visible a través del canal se dejaba de explorar por completo. Y la orden de exploración solo
  validaba la celda destino: un lago aislado o una masa de agua sin conexión pasaba la validación y el
  barco se quedaba parado para siempre. Ahora los barcos se procesan primero, la vista enemiga solo
  frena a las tropas de tierra, y cada destino exige una ruta de navegación. Medido en islas
  (semillas 920001 y 920002, 16 partidas): la IA de ambos bandos explora (por ejemplo de 286 a 511
  celdas de agua) y localiza el centro rival; hay 542 cargas y 256 descargas. Los combates siguen sin
  decidir la partida: 1 victoria, 3 tablas por bajas y 12 tablas por tiempo. En mapas generados el
  resultado no cambia (8 de 8 victorias, mismas duraciones). El siguiente problema es el ataque tras
  el desembarco, no la exploración.
- **El desembarco funciona: los barcos zarpan solo con una ruta de agua real y no se quedan esperando.**
  Con la exploración corregida, la IA localizaba al rival pero casi nunca combatía. Cuatro causas
  juntas: (a) el modo islas dejaba lagos del generador sin conexión con el canal; un puerto levantado
  junto a uno producía barcos que no podían cruzar, así que ahora el agua que no llega al canal se
  convierte en tierra en ese mapa de prueba; (b) el muelle de atraque podía ser una costa aislada (la
  esquina del mapa), y el barco viajaba con la carga dentro sin moverse, así que el muelle exige ruta de
  agua y, si no hay, la carga baja donde está; (c) la espera de embarque no tenía límite: tras 600
  ticks sin subir nadie el barco zarpa con lo que lleve o suelta el objetivo; (d) el muelle se busca en
  radio 12, no 3, para que el barco se acerque a sus tropas. Medido en islas (semillas 920001 y 920002,
  16 partidas): hay combate real (10 tablas por bajas frente a 0 antes), 271 cargas y 72 descargas, y
  una victoria. Mapas generados sin cambio (8 de 8 victorias, mismas duraciones). El siguiente problema
  es que los dos ejércitos se destruyen entre sí y no queda tropa para rematar el centro urbano.
- **Una unidad sin objetivo visible ya no anula el ataque del resto del ejército.** El bucle de ataque
  hacía `return` en cuanto una unidad no veía ningún enemigo, así que el resto del ejército se quedaba
  sin orden aunque tuviera objetivos a la vista. Ahora esa unidad se salta y el resto sigue. Medido en
  islas (semillas 920001 y 920002, 16 partidas): 1 victoria, 11 tablas por bajas y 4 por tiempo, casi
  igual que antes; el efecto mayor se ve en la partida de diagnóstico, donde el centro rival cae en
  torno al tick 14000. Mapas generados: 8 de 8 victorias, con una diferencia de 31 ticks en una partida.
  El problema dominante sigue siendo que los dos ejércitos se destruyen entre sí y la IA no repone la
  tropa perdida tras el desembarco.
- **Nodos inalcanzables se descartan temporalmente y la colocación de recursos respeta componentes conectados.**
  En el mapa de islas, la IA de una base (J1) no recolectaba comida: sus nodos de comida estaban en una
  bolsa de terreno no conectada con la zona del aldeano, y la IA reintentaba la misma ruta en cada decisión.
  Ahora un nodo sin ruta se marca y se ignora durante 600 ticks (`NODE_BLACKLIST_TICKS`), y la colocación de
  recursos de base solo usa componentes caminables de al menos 40 celdas (`ResourceLayout.component_labels`).
  Medido: la suite pasa (2750 comprobaciones, 0 fallos). Mapas generados (semilla 700001, 8 partidas):
  8 de 8 victorias con las mismas duraciones que antes. Islas (semilla 920001, 8 partidas): 0 victorias,
  4 tablas por bajas y 4 tablas; no es comparable con las 16 partidas anteriores (otras semillas), así que
  no se afirma mejora. Queda abierto: J1 sigue sin comida en algunas semillas de isla porque la huella del
  centro urbano parte la zona de recolección; la causa raíz no está resuelta.
- **Las unidades entrenadas salen a una zona transitable, no al centro del edificio.** La causa de la
  economía parada de la base J1 en islas estaba en la salida de producción: cada aldeano nuevo nacía
  en el centro del centro urbano y la separación de colisiones lo empujaba al primer hueco libre, que
  en ese mapa era un bolsillo de 16 celdas sin salida (medido: cada 240 ticks, siempre en (17,13)). Los
  aldeanos atrapados no recolectaban y la IA no los reasignaba. Ahora la salida es una celda transitable
  junto al edificio que pertenece a una zona de al menos 200 celdas (`ProductionSystem._exit_position`).
  Medido en la semilla 920001: los ociosos máximos de J1 bajan de 6 a 1 en 6000 ticks, y no aparece ningún
  aldeano encerrado. Nueva prueba `test_salida_produccion.gd`. Suite: 2754 comprobaciones, 0 fallos.
  Mapas generados (semilla 700001, 8 partidas): 8 de 8 victorias, duraciones iguales salvo una (8070 →
  7705 ticks).
- **La IA prueba varios nodos antes de dejar parado a un aldeano sin objetivo.** Si el nodo más cercano
  no tenía ruta, el aldeano se quedaba sin orden hasta la siguiente decisión. Ahora busca hasta cuatro
  alternativas; las inalcanzables quedan marcadas con la lista negra existente. Este cambio por sí solo no
  movió la medida de la semilla 920001, así que se conserva como mejora lógica, no como causa del arreglo.
- **Medido en islas, no se afirma una mejora general.** Semilla 920001 (8 partidas): 0 victorias, 6 tablas
  por bajas y 2 tablas, frente a 4 y 4 antes. Los aldeanos ociosos máximos siguen altos en otras semillas
  (hasta 11 en la 920001 y la 927920 tras el tick 6000). En la semilla 927920 no aparece ningún aldeano
  encerrado hasta el tick 6000, así que esa ociosidad tiene otra causa que no está identificada. Queda
  pendiente: la IA sin objetivo de recolección en la fase tardía de las islas.
- **La causa real de la economía parada de J1 era el punto de partida, no la IA.** El centro urbano caía
  en un bolsillo de unas 32 celdas cerrado por el terreno. Su única celda de entrega estaba dentro del
  bolsillo, así que ningún aldeano podía entregar comida: la comida de J1 se quedó en 48 (la inicial)
  durante toda la partida, y los aldeanos se quedaban en estado RETURN con la carga llena (la
  comprobación de ociosos no los contaba). `_start_cell` comprobaba que el corte no dejara fuera a
  parte de la zona, pero no que la zona fuera grande. Ahora el punto de partida exige una zona de al menos
  200 celdas (`MatchBuilder.MIN_START_REGION`). Medido en la semilla 920001: la comida de J1 sube de
  forma continua (150 a 721 entre los ticks 500 y 2500), y al final del banco pasa de 48 a 585. Nueva
  prueba en `test_salida_produccion.gd`. Mapas generados (semilla 700001, 8 partidas): resultados
  idénticos a la medición anterior (8 de 8 victorias). Suite: 2755 comprobaciones, 0 fallos.
- **Un intento que no sirvió, revertido.** Se filtró la búsqueda de celdas de aproximación a la zona de la
  unidad (`PathHelper`). No cambió nada, porque el problema era el punto de partida, y añadía una
  inundación por búsqueda. Se revirtió.
- **Corrección: en islas el problema dominante es el estancamiento, no el colapso.** Con el banco
  posterior al arreglo de punto de partida (8 partidas, semilla 920001): en la mayoría de partidas ninguno
  de los dos bandos cae. Al final, J1 tiene 21 a 36 unidades y entre 1600 y 7000 de recursos sin gastar, sin
  rechazos de entrenamiento y con pocas bajas; las partidas acaban empatadas por tiempo. Es decir, la IA
  acumula recursos y no los convierte en ataques decisivos. Esto es la prioridad real para el balance en
  islas: decidir cuándo atacar y en qué gastar el excedente, no la geografía.
- **Queda abierto: colapso económico tardío en islas (caso puntual).** En la semilla 935839 la economía de J1 funciona
  hasta el tick 3000 (comida 797) y cae a 11 al final del banco, después de perder el ejército. La IA no
  repone tropas tras la primera gran derrota. Es un problema de estrategia de la IA, no de geografía, y no
  está resuelto. Los ociosos altos que muestran los bancos de islas al final de la partida vienen de ahí.
