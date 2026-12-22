extends SceneTree

## Registra al anfitrión en un relay y mantiene el registro vivo con latidos.
## Se ejecuta junto al juego o al servidor dedicado:
##
##   godot --headless --path game --script res://scripts/tools/relay_register.gd -- \
##     --relay 203.0.113.9 --relay-port 27016 --codigo ABC234 --puerto-anfitrion 27015
##
## Envía un latido cada 10 segundos y una despedida al cerrarse. No participa en
## la partida: solo informa al relay de a qué dirección reenviar.

const HEARTBEAT_MS: int = 10000

var _socket: PacketPeerUDP = null
var _code: String = ""
var _relay_address: String = ""
var _relay_port: int = 0
var _host_port: int = 0
var _last_heartbeat_ms: int = 0


func _initialize() -> void:
	var relay_address := ""
	var relay_port := 27016
	var code := ""
	var host_port := 27015
	var arguments := OS.get_cmdline_user_args()
	var index := 0
	while index < arguments.size():
		var argument := arguments[index]
		index += 1
		match argument:
			"--help", "-h":
				print(_usage())
				quit(0)
				return
			"--relay", "--relay-port", "--codigo", "--puerto-anfitrion":
				if index >= arguments.size():
					printerr("Falta un valor después de %s" % argument)
					quit(1)
					return
				var value := arguments[index]
				index += 1
				match argument:
					"--relay":
						relay_address = value
					"--relay-port":
						if not value.is_valid_int():
							printerr("El puerto del relay no es un número")
							quit(1)
							return
						relay_port = int(value)
					"--codigo":
						code = RelayCore.normalize_code(value)
					"--puerto-anfitrion":
						if not value.is_valid_int():
							printerr("El puerto del anfitrión no es un número")
							quit(1)
							return
						host_port = int(value)
			_:
				printerr("Opción desconocida: %s" % argument)
				printerr("Usa --help para ver las opciones.")
				quit(1)
				return
	if relay_address.is_empty() or not RelayCore.is_valid_code(code):
		printerr("Hacen falta --relay y un --codigo válido de %d caracteres" % RelayCore.CODE_LENGTH)
		quit(1)
		return
	if host_port < 1 or host_port > 65535 or relay_port < 1 or relay_port > 65535:
		printerr("Los puertos deben estar entre 1 y 65535")
		quit(1)
		return
	_socket = PacketPeerUDP.new()
	if _socket.bind(0) != OK:
		printerr("No se pudo abrir un puerto local para el registro")
		quit(1)
		return
	if _socket.set_dest_address(relay_address, relay_port) != OK:
		printerr("No se pudo apuntar al relay %s:%d" % [relay_address, relay_port])
		quit(1)
		return
	_code = code
	_relay_address = relay_address
	_relay_port = relay_port
	_host_port = host_port
	var local_ip := _local_ip_towards(relay_address)
	var message := RelayProtocol.encode_register(_code, local_ip, _host_port)
	_socket.put_packet(message)
	_last_heartbeat_ms = Time.get_ticks_msec()
	print("Registro enviado al relay %s:%d para la sala %s (puerto del anfitrión %d)" % [
		_relay_address, _relay_port, _code, _host_port,
	])
	print("Latido cada %d segundos. Cierra con Ctrl+C para despedirte." % (HEARTBEAT_MS / 1000))


func _process(_delta: float) -> bool:
	if _socket == null:
		return true
	var now := Time.get_ticks_msec()
	if now - _last_heartbeat_ms >= HEARTBEAT_MS:
		_last_heartbeat_ms = now
		_socket.put_packet(RelayProtocol.encode_heartbeat(_code))
	return false


func _finalize() -> void:
	if _socket != null:
		_socket.put_packet(RelayProtocol.encode_bye(_code))
		_socket.close()
		_socket = null


func _local_ip_towards(address: String) -> String:
	## Usa la primera dirección local válida. El relay decide la dirección real
	## con el origen del paquete, así que este valor es solo informativo.
	for candidate: String in IP.get_local_addresses():
		if RelayCore.parse_ipv4(candidate).size() == 4 and candidate != "127.0.0.1":
			return candidate
	return address


func _usage() -> String:
	return """CRONOS — registro del anfitrión en un relay

Uso:
  relay_register --relay DIRECCION --codigo CODIGO --puerto-anfitrion 27015
                 [--relay-port 27016]

Opciones:
  --relay DIRECCION       Dirección del relay.
  --relay-port N          Puerto del relay (por defecto 27016).
  --codigo CODIGO         Código de la sala que muestra el relay (%d caracteres).
  --puerto-anfitrion N    Puerto UDP donde escucha la partida (por defecto 27015).
  --help                  Muestra esta ayuda y termina.
""" % RelayCore.CODE_LENGTH
