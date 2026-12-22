# Red y conectividad

Este documento explica cómo se juega en red, qué hace cada pieza y qué hacer cuando la conexión no
sale. Está escrito para jugadores y para administradores: la primera mitad sirve para abrir una
partida, la segunda para mantener un servidor.

## Modos de red

- **LAN**: los jugadores están en la misma red local. El anfitrión abre la sala y comparte su
  dirección local, por ejemplo `192.168.1.40`.
- **Internet directa**: el anfitrión abre un puerto UDP en su router y comparte su dirección
  externa. Es el modo más rápido cuando se puede abrir el puerto.
- **Internet con UPnP**: el juego pide al router que abra el puerto por su cuenta. Funciona en
  muchos routers domésticos y no requiere tocar la configuración, pero puede estar desactivado.
- **Servidor dedicado**: un equipo sin ventana aloja la partida de forma permanente. Ideal para
  partidas con muchos jugadores o para un servidor en un proveedor con dirección pública.
- **Relay**: un servidor intermedio reenvía el tráfico cuando el anfitrión no puede recibir
  conexiones directas. Requiere que el relay pueda alcanzar el puerto del anfitrión.

Todos los modos usan el mismo transporte ENet y el mismo bloqueo determinista: la simulación se
comporta igual en LAN, en internet y en el relay.

## Puertos

| Uso | Protocolo | Puerto por defecto |
| --- | --- | --- |
| Sala del juego | UDP | 27015 |
| Servidor dedicado | UDP | 27015 |
| Relay (primera sala) | UDP | 27016 |

Cada sala adicional del relay usa el puerto siguiente: 27017, 27018 y así hasta ocho salas.

## Diagnóstico de conectividad

Antes de abrir una partida por internet conviene saber si el puerto queda accesible:

```
godot --headless --path game --script res://scripts/tools/check_connectivity.gd -- --port 27015
```

El diagnóstico reúne las direcciones locales, intenta abrir el puerto con UPnP, lo cierra y
describe el resultado. Los estados posibles son:

- **abierto**: UPnP abrió el puerto y se conoce la dirección externa. Comparte esa dirección y el
  puerto.
- **sin_upnp**: UPnP no está disponible o el router lo rechazó. Activa UPnP o abre el puerto a mano.
- **sin_direccion_publica**: la dirección externa es privada; el router no está traduciendo bien o
  hay otra capa de red por medio.
- **cgnat**: el operador usa direcciones compartidas. Desde esa red no se puede recibir una
  conexión entrante; hace falta pedir una dirección pública, cambiar de red o alojar la partida en
  otro equipo.
- **puerto_invalido**: el número de puerto no está entre 1 y 65535.

El diagnóstico nunca bloquea el juego: si UPnP falla, la sala se abre igual y el jugador recibe el
motivo y los pasos a seguir.

## Abrir el puerto a mano

1. Reserva una dirección local fija para el equipo del anfitrión en el router.
2. Crea una regla de reenvío del puerto UDP 27015 hacia esa dirección.
3. Comprueba que el cortafuegos del sistema permite el tráfico UDP entrante en ese puerto.
4. Vuelve a ejecutar el diagnóstico y comparte la dirección externa con los demás.

Si el router no permite reglas, prueba UPnP; si tampoco, usa un servidor dedicado en un equipo con
dirección pública o el relay.

## Servidor dedicado

```
godot --headless --path game --script res://scripts/main/dedicated_server.gd -- \
  --port 27015 --max-players 8 --log-level info
```

Opciones:

| Opción | Efecto |
| --- | --- |
| `--config RUTA` | Lee un archivo con `port`, `max-players`, `map`, `password` y `log-level`. |
| `--port N` | Puerto UDP de escucha. |
| `--max-players N` | Jugadores totales, entre 2 y 8. |
| `--map ID` | Identificador de mapa que se registra en el registro. |
| `--password TEXTO` | Exige contraseña a los clientes. |
| `--log-level N` | `debug`, `info`, `warn` o `error`. |
| `--headless` | Sin ventana; obligatorio en servidores sin escritorio. |
| `--version`, `--help` | Muestran información y terminan. |

La línea de comandos sobrescribe el archivo de configuración; las claves del archivo que no se
repiten se conservan. Un ejemplo de archivo:

```
[network]
port = 27015
max-players = 8
password = cambia_esta_clave
log-level = info
```

El servidor escribe en consola y en `user://logs/server.log`, con rotación a `.1`, `.2` y `.3`
cuando el archivo pasa de un mebibyte. Los mensajes de arranque, conexión, desconexión y cierre
quedan ahí para revisarlos después.

El servidor dedicado es el anfitrión de la partida: ejecuta la simulación autoritativa y también
los cerebros de la IA. Los clientes solo envían comandos y reciben el estado, igual que en una
partida normal.

## Relay

El relay reenvía paquetes UDP entre jugadores y anfitrión. Sirve cuando los jugadores no pueden
alcanzar al anfitrión directamente pero sí pueden alcanzar un servidor intermedio.

Cómo funciona:

1. El relay abre una o varias salas, cada una en su propio puerto, y muestra un código de seis
   caracteres por sala.
2. El anfitrión se registra con `relay_register`, que envía el código y el puerto del juego. El
   relay usa la dirección de origen del registro, que es la que el router del anfitrión tiene
   abierta.
3. Cada jugador que escribe al puerto de la sala obtiene una sesión propia: el relay abre un socket
   hacia el anfitrión por jugador, así que el servidor del juego ve una conexión distinta por
   jugador y puede responder a cada uno.
4. El relay aplica un límite de ancho de banda por jugador. Lo que se pasa del límite se descarta
   en lugar de acumular retraso, para no romper el bloqueo determinista con paquetes viejos.

Arranque:

```
godot --headless --path game --script res://scripts/main/relay_server.gd -- \
  --port 27016 --rooms 2 --max-peers 8 --bandwidth 65536
```

Registro del anfitrión:

```
godot --headless --path game --script res://scripts/tools/relay_register.gd -- \
  --relay 203.0.113.9 --relay-port 27016 --codigo ABC234 --puerto-anfitrion 27015
```

El registro se mantiene con un latido cada diez segundos y se retira al cerrar el proceso.

Limitación importante y deliberada: el relay reenvía al puerto del anfitrión, de modo que el relay
debe poder alcanzarlo. Con un anfitrión detrás de NAT cerrado y sin reenvío de puerto, el relay no
puede entrar; en ese caso hay que abrir el puerto, usar UPnP o alojar la partida en un equipo con
dirección pública. Se documenta aquí porque prometer lo contrario sería engañoso: atravesar un NAT
cerrado requeriría un transporte propio en lugar de ENet, y eso cambiaría el diseño de red ya
probado.

En `relay/` hay un ejemplo de unidad de systemd y notas de despliegue para dejarlo corriendo en un
servidor.

## Contraseñas y seguridad

- La contraseña protege la entrada a la sala, no cifra el tráfico. No uses una contraseña que
  reutilices en otros sitios.
- Una contraseña de más de 64 bytes se rechaza al configurar el servidor.
- El servidor dedicado valida las opciones antes de abrir el puerto y devuelve todos los errores
  juntos, para no arreglar uno y descubrir otro.
- El límite de jugadores se comprueba en el servidor: los clientes de más se rechazan.

## Pruebas de red

- `test_online.gd`: configuración del servidor, rotación del registro y mensajes de UPnP.
- `test_connectivity.gd`: clasificación de direcciones, estados del diagnóstico y consejos.
- `test_relay.gd`: protocolo de control, salas, cupo, ancho de banda y reenvío real de paquetes por
  UDP en la interfaz local, con anfitrión y jugador simulados.
- `game/tests/run_enet_e2e.sh` y `game/tests/run_enet_reconnect.sh`: dos procesos reales sobre ENet,
  con comparación de hashes y reconexión.
- `tests/soak_network.gd`: ocho clientes durante treinta minutos simulados.

## Problemas frecuentes

- **Nadie puede entrar y el diagnóstico dice `cgnat`**: la red del anfitrión no admite conexiones
  entrantes. Cambia de red, pide dirección pública o aloja en otro equipo.
- **El diagnóstico dice `abierto` pero no conectan**: comprueba que los jugadores usan la dirección
  externa y el puerto correctos, y que el cortafuegos del sistema no bloquea el juego.
- **Conecta y se corta al empezar**: revisa que todos usan la misma versión del juego; el protocolo
  de paquetes no es compatible entre versiones distintas.
- **El relay no reenvía**: confirma que el registro se envió con el código correcto y que el puerto
  del anfitrión es alcanzable desde la máquina del relay.
- **El servidor dedicado no arranca**: revisa el mensaje de error; valida puerto, jugadores, nivel de
  registro y contraseña, y comprueba que el puerto no esté ocupado.
