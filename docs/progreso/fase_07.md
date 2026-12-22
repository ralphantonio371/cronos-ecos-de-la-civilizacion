# Fase 7 — Multijugador LAN (en curso)

Estado: núcleo de red completado; falta la interfaz de sala y la prueba de ocho clientes.

## Qué se hizo

- `NetPacket`: formato binario versionado para lotes de comandos, hashes, chat, sala y
  mensajes simples. Todo lleva tamaño explícito y se comprueba contra límites antes de leer, así
  que un paquete truncado, corrupto o de otra versión se descarta sin tocar el estado. Un lote
  cuyos comandos vengan firmados por un jugador distinto del que lo envía se rechaza entero.
- `LockstepSession`: bloqueo determinista con retardo de entrada configurable. Cada cliente sella
  sus órdenes con un tick futuro, envía su lote aunque vaya vacío para confirmar que avanza, y
  ningún tick se ejecuta hasta tener el lote de todos. Los comandos se ordenan por jugador y
  secuencia, que es un orden idéntico en todos los clientes. Las colas se liberan al ejecutar el
  tick para que una partida larga no acumule memoria.
- Detección de desincronización: cada veinte ticks se comparan los hashes de estado. Si dos
  clientes no coinciden se emite una alerta con el tick, el hash local y los remotos, y se
  registra el incidente; si después vuelven a coincidir se informa de la recuperación. El hash se
  transporta en sesenta y cuatro bits porque es un CRC32 sin signo y en treinta y dos bits se
  reinterpretaba como negativo, lo que producía falsas desincronizaciones.
- `LobbyState`: sala de espera con anfitrión, hasta ocho jugadores, civilización por jugador y
  estado de listo. La partida solo puede empezar con al menos dos jugadores, todos con
  civilización y todos listos. La sala se replica por paquete y el anfitrión es la autoridad; si
  se va, la sala se cierra en vez de quedar sin árbitro. Los espejos de civilización se permiten
  y se cuentan.
- `LanDiscovery`: anuncio por UDP con nombre de sala, puerto del juego, jugadores y máximo. El
  anfitrión emite cada segundo y los clientes escuchan; una sala que deja de anunciarse caduca
  sola. No hay consulta, así que un cliente que entra tarde descubre la partida en el siguiente
  anuncio, y el anuncio no lleva estado de partida ni nada sensible.
- `MatchConfig`: configuración compartida de la partida con semilla, tamaño de mapa y hasta
  dieciséis jugadores con su civilización. Se serializa en un paquete validado, así que todos los
  clientes construyen el mismo mundo desde los mismos datos en vez de recibir el mapa entero.
- `MatchBuilder`: construcción determinista del mundo inicial a partir de la configuración. Reparte
  puntos de partida en anillo con búsqueda determinista del punto transitable más cercano, coloca
  centro urbano, seis aldeanos y los nodos de recursos de cada jugador, y aplica su civilización
  antes de crear entidades para que las bonificaciones cuenten desde el primer tick.
- `NetworkMatch`: coordinador que une configuración, mundo, bucle de simulación y sesión de
  bloqueo. Entrega y recibe lotes, hashes y chat, prepara cada tick aunque no haya órdenes y solo
  avanza cuando están todos los clientes. Al no depender de sockets, se prueba con clientes
  simulados y se conecta a ENet sin cambiar su lógica.
- `NetworkLink`: transporte sobre ENet que solo mueve bytes, con canales fiables. El cliente habla
  siempre con el anfitrión y el anfitrión puede difundir. Al no interpretar comandos, el mismo
  núcleo de sincronización sirve para LAN, internet y pruebas con clientes simulados.
- Las pruebas ejercitan la simulación de verdad: dos clientes simulados intercambian lotes durante
  trescientos ticks y ejecutan los mismos comandos en dos mundos independientes. Los hashes
  coinciden en todos los cortes, los órdenes de comando son idénticos, no se rechaza ningún lote
  legítimo y los dos mundos terminan con el mismo hash. También se prueba que una desincronización
  provocada se detecta en ambos clientes y que los lotes duplicados, tardíos o de jugadores ajenos
  se rechazan. El descubrimiento se comprueba con un anuncio real por UDP en bucle local.

## Pruebas

- `test_netcode.gd` cubre el viaje binario de comandos, hashes y chat, el rechazo de paquetes
  malformados y suplantados, las reglas de la sala y su réplica, el bloqueo determinista con
  hashes, la detección de desincronización y el descubrimiento de salas por UDP.
- `test_match_setup.gd` comprueba el viaje de la configuración, el rechazo de configuraciones
  imposibles y truncadas, la igualdad de hash entre dos construcciones del mismo mundo, el reparto
  de siete entidades por jugador y una partida de ocho clientes simulados durante cuatrocientos
  ticks con órdenes de los ocho: el orden de comandos coincide, ningún cliente detecta
  desincronización y los ocho mundos terminan con el mismo hash.
- El coordinador se prueba con dos clientes reales simulados durante ochenta ticks: ambos
  construyen el mismo mundo, el chat llega, ninguno avanza sin el lote del otro y terminan con el
  mismo hash sin desincronizaciones.
- `tests/soak_network.gd` ejecuta la prueba de larga duración: ocho clientes simulados durante
  treinta minutos de partida (36 000 ticks a 20 Hz), con un movimiento por jugador cada cierto
  tiempo y comparación de hashes cada veinte ticks. El resultado fue cero desincronizaciones, cero
  cortes con diferencias y un único hash final en los ocho mundos, en unos diez minutos de
  ejecución. No está en la suite rápida porque tarda demasiado; se ejecuta a mano con
  `godot --headless --path game --script res://tests/soak_network.gd`.
- El conjunto completo suma 738 comprobaciones sin fallos en la suite rápida.

## Decisiones tomadas

- Se usa bloqueo determinista con retardo de entrada de tres ticks y no un modelo de servidor que
  simule por todos: encaja con el núcleo determinista que ya existe y evita duplicar la lógica de
  simulación en el anfitrión. El anfitrión sigue siendo la autoridad de la sala y el punto de
  relay, y la comparación de hashes es la red de seguridad.
- Los comandos y los hashes viajan por canal fiable. Un lote perdido bloquearía el tick y un hash
  perdido ocultaría una desincronización; la optimización de canales no fiable queda para cuando
  haya medidas de tráfico real.
- El hash se envía en sesenta y cuatro bits aunque el CRC32 ocupe treinta y dos. Es un byte extra
  por mensaje a cambio de no arrastrar un error de signo que ya provocó falsos positivos.

## Pendiente para completar la fase

- Interfaz de sala: crear partida, unirse por descubrimiento o por IP, elegir civilización y
  marcar listo, con el estado de la sala replicado en pantalla.
- Coordinador de partida que conecte `NetworkLink` con `LockstepSession` y `GameLoop`, incluido el
  reparto de identificadores de jugador y civilizaciones al empezar.
- Prueba de ocho clientes con treinta minutos simulados: completada con transporte simulado en
  proceso. Falta repetirla sobre ENet real entre procesos separados.
- Reconexión de un cliente con restauración del estado por hash.
- Chat y pings en la interfaz.
