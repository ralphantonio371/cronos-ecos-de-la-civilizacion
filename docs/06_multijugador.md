# Anexo E — Multijugador LAN y online

Este anexo detalla la implementación del multijugador descrito en la Sección 9. Incluye configuración, código de referencia, topología, solución de problemas y plan de pruebas.

## 1. Topología

```
        ┌──────────────┐
        │  Autoridad   │  (anfitrión o servidor dedicado)
        │  de comandos │
        └──────┬───────┘
               │  comandos ordenados por tick
     ┌─────────┼─────────┐
     │         │         │
┌────▼───┐ ┌───▼────┐ ┌──▼─────┐
│Cliente │ │Cliente │ │Cliente │
│simula  │ │simula  │ │simula  │
└────────┘ └────────┘ └────────┘
```

Todos los clientes simulan. La autoridad ordena, valida y retransmite comandos con un tick asignado. No hay estado autoritativo de posiciones.

## 2. Código de referencia

### 2.1 Crear una sala LAN

```gdscript
func host_lan(port: int = 27015, max_players: int = 8) -> Error:
    var peer := ENetMultiplayerPeer.new()
    var error := peer.create_server(port, max_players)
    if error != OK:
        push_error("No se pudo abrir el puerto %d: %s" % [port, error_string(error)])
        return error
    multiplayer.multiplayer_peer = peer
    _start_lan_announcer(port, max_players)
    return OK
```

### 2.2 Unirse por IP

```gdscript
func join_direct(host: String, port: int = 27015) -> Error:
    var peer := ENetMultiplayerPeer.new()
    var error := peer.create_client(host, port)
    if error != OK:
        push_error("No se pudo conectar a %s:%d: %s" % [host, port, error_string(error)])
        return error
    multiplayer.multiplayer_peer = peer
    return OK
```

### 2.3 Anuncio por broadcast

```gdscript
const DISCOVERY_PORT: int = 27016

var _udp := PacketPeerUDP.new()
var _announce_timer: float = 0.0

func _start_lan_announcer(port: int, max_players: int) -> void:
    _udp.set_broadcast_enabled(true)
    _udp.set_dest_address("255.255.255.255", DISCOVERY_PORT)
    _announce_timer = 0.0

func _process(delta: float) -> void:
    _announce_timer += delta
    if _announce_timer >= 2.0:
        _announce_timer = 0.0
        var payload := JSON.stringify({
            "name": _room_name,
            "port": _game_port,
            "players": _players.size(),
            "max": _max_players,
            "version": _protocol_version,
            "map": _map_id
        })
        _udp.put_packet(payload.to_utf8_buffer())
```

En el cliente, un `PacketPeerUDP` escucha en el mismo puerto y mantiene una lista de salas con marca de tiempo; las salas sin anuncio en 6 segundos se eliminan de la lista.

### 2.4 Envío de comandos

```gdscript
@rpc("any_peer", "call_remote", "reliable", 0)
func submit_command(payload: PackedByteArray) -> void:
    if not multiplayer.is_server():
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _is_player_in_match(sender):
        return
    var command := GameCommand.deserialize(payload)
    if command == null or not command.validate(_authoritative_state):
        _log_rejected(sender, "comando inválido")
        return
    _command_queue.schedule(command, _current_tick + _input_delay)
```

La autoridad no ejecuta los comandos: los programa y los difunde. Todos los clientes los reciben y los aplican en el mismo tick.

## 3. Configuración de red

### 3.1 Puertos

| Puerto | Protocolo | Uso | Obligatorio |
|---|---|---|---|
| 27015 | UDP | Juego | Sí |
| 27016 | UDP | Descubrimiento LAN | Solo LAN |
| 27017 | UDP | Consulta de estado | Recomendado |
| 27020 | TCP y UDP | Relay | Solo relay |

### 3.2 Archivo de configuración del servidor

`server.cfg`:

```ini
[server]
name = "Servidor CRONOS"
port = 27015
query_port = 27017
max_players = 8
password =
map = valle_del_nilo
era_start = 1
population_limit = 200
log_level = info
log_rotate_mb = 20
allow_observers = true

[network]
input_delay_min_ticks = 3
input_delay_max_ticks = 8
client_timeout_seconds = 10
reconnect_window_seconds = 120
```

### 3.3 Línea de comandos del servidor dedicado

```
cronos_server --config server.cfg --port 27015 --max-players 8 --map valle_del_nilo --headless --log-level info
```

Parámetros soportados: `--config`, `--port`, `--max-players`, `--map`, `--password`, `--log-level`, `--headless`, `--version`, `--help`. Ninguno debe requerir interfaz gráfica.

### 3.4 Abrir puertos en el router

Guía para el jugador, que debe estar en la documentación del juego:

1. Averigua la IP local del equipo donde ejecutas el juego (el juego la muestra en la pantalla de multijugador).
2. Entra en la configuración del router con la dirección que aparece en su etiqueta (habitualmente `192.168.1.1`).
3. Busca la sección «Reenvío de puertos» o «Port Forwarding».
4. Crea una regla: puerto externo `27015`, puerto interno `27015`, protocolo `UDP`, IP destino la de tu equipo.
5. Repite para `27017` si quieres que tu sala aparezca en consultas.
6. Guarda y reinicia el router si es necesario.
7. Usa el botón «Probar conectividad» del juego. Si falla, tu operador puede estar usando CGNAT: usa el relay.

### 3.5 UPnP

```gdscript
func try_upnp(port: int) -> bool:
    var upnp := UPNP.new()
    var discover_result := upnp.discover()
    if discover_result != UPNP.UPNP_RESULT_SUCCESS:
        return false
    if upnp.get_gateway() == null or not upnp.get_gateway().is_valid_gateway():
        return false
    var result := upnp.add_port_mapping(port, port, "CRONOS", "UDP", 0)
    return result == UPNP.UPNP_RESULT_SUCCESS
```

Si UPnP falla, no se bloquea la creación de la sala: se informa y se ofrecen las alternativas (puerto manual o relay).

## 4. Relay

### 4.1 Cuándo se usa

Cuando el anfitrión está detrás de NAT simétrico o CGNAT y no puede aceptar conexiones entrantes. El relay reenvía paquetes entre el anfitrión y los clientes sin simular.

### 4.2 Requisitos

1. Proyecto separado `relay/` con un servidor headless en Godot o en el lenguaje que se elija, documentado.
2. Registro de salas por identificador, con límite de ancho de banda por sala (por ejemplo, 64 KB/s por cliente).
3. Sin inspección del contenido más allá de lo necesario para enrutar.
4. Registro de métricas: salas activas, ancho de banda, latencia media.
5. Despliegue documentado en Linux con servicio systemd y ejemplo de configuración.

### 4.3 Flujo

1. El anfitrión se conecta al relay y registra una sala; recibe un código.
2. Los clientes se conectan al relay con el código.
3. El relay empareja y reenvía paquetes en ambos sentidos.
4. La latencia añadida debe mostrarse en la interfaz de la sala para que los jugadores sepan a qué atenerse.

## 5. Sincronización

### 5.1 Hash de estado

Cada 20 ticks, cada cliente calcula un CRC32 sobre un buffer canónico:

```
[player_count][for each player: resources x7, era]
[entity_count][for each entity sorted by id: id, x, y, hp, owner, state]
[building_count][same]
```

El orden debe ser determinista (por id ascendente). El hash se envía a la autoridad, que compara y reporta divergencias.

### 5.2 Diagnóstico de desincronización

Al detectar divergencia, se genera un archivo:

```
desync_<timestamp>.log
- tick
- hash local y hash remoto
- últimos 200 comandos con jugador y tick
- estado resumido de los jugadores
- versión de juego y de datos
```

Este archivo debe poder adjuntarse a un informe de error y ser suficiente para reproducir el problema.

### 5.3 Retraso adaptativo

```
latencia_p95 = percentil_95(ultimas_20_mediciones)
retraso_objetivo = clamp(ceil(latencia_p95 / 50) + 2, 3, 8)
```

Con histéresis: solo se cambia si el objetivo difiere en 2 o más ticks del actual durante 5 segundos.

## 6. Sala de espera

1. Lista de jugadores con nombre, civilización, color, equipo, estado de carga y ping.
2. Validación de versión de protocolo y de datos al unirse; si no coincide, se rechaza con mensaje claro.
3. El anfitrión puede expulsar, cambiar equipo, bloquear espacios y establecer contraseña.
4. Todos deben pulsar «Listo». La cuenta atrás empieza cuando todos están listos.
5. Si alguien se desconecta en la sala, se libera su espacio y se avisa.

## 7. Pruebas de red

### 7.1 Pruebas automatizadas

1. **Conexión**: 8 clientes headless se conectan y completan la sincronización inicial.
2. **Determinismo**: 8 clientes simulan 30 minutos con la misma semilla y comparan hash final.
3. **Latencia simulada**: se inyecta latencia de 150 ms y 2 % de pérdida; no debe haber desincronización.
4. **Desconexión**: un cliente se desconecta en el tick 12 000 y se reconecta en el 13 000; el hash debe coincidir.
5. **Expulsión**: la autoridad expulsa a un cliente y el resto continúa sin errores.
6. **Cierre ordenado**: el servidor recibe SIGTERM y cierra todas las conexiones con mensaje.

### 7.2 Pruebas manuales

1. Dos equipos en la misma red doméstica, uno por Wi-Fi y otro por cable.
2. Un equipo con firewall activo y puerto abierto manualmente.
3. Una partida a través de internet con UPnP y otra con relay.
4. Una partida con un jugador en otra región con latencia superior a 150 ms.

## 8. Solución de problemas

| Síntoma | Causa probable | Solución |
|---|---|---|
| No aparece la sala en LAN | Broadcast bloqueado por el router o firewall | Usar conexión directa por IP |
| Conexión rechazada | Versión distinta | Actualizar ambos a la misma versión |
| Desincronización al inicio | Datos de juego distintos | Verificar hash de datos en la sala |
| Desincronización en partida | Uso de `float` o aleatoriedad no determinista | Revisar el diagnóstico y el código del sistema implicado |
| Latencia muy alta | Relay o conexión deficiente | Mostrar advertencia y sugerir cambiar de anfitrión |
| El puerto no es alcanzable | CGNAT o firewall | Usar relay o abrir puertos |

## 9. Criterios de aceptación del anexo E

1. Existe un documento para el jugador con instrucciones de LAN, online, puertos y relay.
2. Las pruebas automatizadas de red pasan en CI con 8 clientes headless.
3. El servidor dedicado funciona sin interfaz y con configuración por archivo y por línea de comandos.
4. El relay se despliega con un solo comando documentado y limita el ancho de banda.
5. Un jugador sin conocimientos técnicos puede crear una sala LAN y jugar siguiendo la guía.
