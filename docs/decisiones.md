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
