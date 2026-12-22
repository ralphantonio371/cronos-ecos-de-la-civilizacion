# Fase 9 — Online y servidor dedicado (completada)

Estado: completada. La partida funciona en LAN como antes, y ahora también admite salas con
contraseña, apertura de puerto UPnP, servidor dedicado sin ventana, diagnóstico de conectividad y
un relay con límite de ancho de banda. El determinismo y el bloqueo de la red no se tocaron.

## Qué se hizo

- **Contraseña de sala.** `NetworkSession` acepta una contraseña opcional al alojar. El saludo del
  cliente la envía y el anfitrión rechaza con despedida a quien no la acierte. Una contraseña de más
  de 64 bytes se rechaza antes de abrir el puerto.
- **UPnP opcional.** `UpnpPortMapper` descubre la pasarela, abre el puerto UDP, informa la dirección
  externa y lo cierra al terminar. Cualquier fallo se traduce a un motivo legible y nunca bloquea la
  sala: si el router no coopera, el jugador recibe el motivo y qué hacer.
- **Servidor dedicado.** `DedicatedServerConfig` analiza línea de comandos y archivo de
  configuración, valida todo junto y documenta sus opciones. `dedicated_server.gd` arranca una sala
  sin ventana con el mismo `NetworkSession` que usa el juego, registra configuración, entradas y
  salidas de jugadores, errores y cierre, y retira el mapeo de UPnP al terminar.
- **Registro del servidor.** `ServerLog` escribe en consola y en archivo, filtra por nivel y rota a
  `.1`, `.2` y `.3` al pasar de un mebibyte, para que un servidor de larga duración no llene el
  disco.
- **Diagnóstico de conectividad.** `ConnectivityTest` clasifica direcciones IPv4 (privadas,
  compartidas por el operador, locales y públicas), prueba UPnP, decide un estado y ofrece consejos
  ordenados. Se ejecuta desde `check_connectivity.gd` y no depende de servicios externos.
- **Relay.** `RelayCore` gestiona códigos de sala, cupo, anfitrión registrado y límite de ancho de
  banda; `RelayProtocol` define el control en texto con versión y longitud máxima;
  `RelayEngine` reenvía paquetes con una sesión propia por jugador, de modo que el servidor del
  juego distingue a cada cliente; `relay_server.gd` lo expone sin interfaz y `relay_register.gd`
  mantiene el registro del anfitrión con latidos y despedida.
- **Documentación de red.** `docs/12_red_y_conectividad.md` reúne modos de juego, puertos, apertura
  manual, servidor dedicado, relay, seguridad, pruebas y problemas frecuentes; `relay/` contiene la
  guía de despliegue, una unidad de systemd y un ejemplo de variables.

## Decisiones de diseño

- **El relay reenvía al puerto del anfitrión y no promete atravesar NAT cerrado.** Con el transporte
  ENet de Godot, el socket del servidor no se puede usar para abrir el agujero del router desde
  fuera del motor, y un relay que entrara en un NAT cerrado exigiría un transporte propio. Se
  prefirió un relay honesto y probado, con la limitación escrita, antes que una función que falle
  en silencio.
- **Una sesión de relay por jugador.** Cada jugador obtiene un socket propio hacia el anfitrión para
  que este vea conexiones distintas y las respuestas vuelvan a su dueño. Sin esa separación todos
  los jugadores compartirían una sola conexión y ENet no podría distinguirlos.
- **El límite de ancho de banda descarta, no acumula.** Guardar los paquetes excedentes añadiría
  retraso y rompería la sensación de juego y la puntualidad del bloqueo determinista.
- **La dirección del anfitrión se toma del origen del registro.** Es la dirección que el router tiene
  abierta en ese momento; la que el proceso crea conocer puede estar equivocada detrás de NAT.
- **El diagnóstico no usa servicios de terceros.** La dirección externa sale de UPnP; si no hay,
  el estado lo dice en lugar de consultar una API ajena que podría fallar o filtrar datos.

## Pruebas

- `test_online.gd`: opciones válidas y erróneas del servidor, ayuda y versión, mezcla de archivo y
  línea de comandos, archivo inexistente, filtrado por nivel, rotación del registro, mensajes de
  UPnP y estado inicial del mapeador.
- `test_connectivity.gd`: cuarenta comprobaciones de clasificación de direcciones, estados, resumen,
  consejos y diccionario de la interfaz.
- `test_relay.gd`: protocolo de control (registro, latido, despedida, versiones, longitudes, tipos y
  direcciones inválidas), normalización y generación reproducible de códigos, salas con cupo y
  anfitrión, límite de ancho de banda y reenvío real: un anfitrión y un jugador simulados
  intercambian paquetes por UDP a través del motor, con respuesta que llega intacta y despedida que
  retira al anfitrión.
- `dedicated_server.gd --help` y `--version` responden sin abrir puertos y con la lista completa de
  opciones.
- `check_connectivity.gd` se ejecuta sin router y explica el resultado.
- `relay_server.gd --help` y el arranque con dos salas muestran códigos, puertos y límite.
- La suite completa sigue sin fallos, la comprobación de arquitectura queda limpia y las pruebas de
  dos procesos sobre ENet y de reconexión siguen pasando con los mismos hashes.

## Criterios de aceptación

- Partida online con jugadores detrás de NAT: cubierta con UPnP, reenvío manual documentado y
  diagnóstico que explica el caso CGNAT; la prueba de dos procesos sobre ENet sigue verde.
- Servidor dedicado que arranca y se cierra ordenadamente: cubierto por configuración validada,
  registro con rotación y retirada del mapeo UPnP al terminar.
- Relay con límite de ancho de banda: cubierto por el motor de reenvío y su prueba de paquetes
  reales, con el límite aplicado por jugador en ambos sentidos.
