class_name ConnectivityTest
extends RefCounted

## Diagnóstico de conectividad para partidas por internet. Reúne lo que el
## sistema puede saber sin depender de servicios externos: direcciones locales,
## si la dirección externa es privada o compartida, y si UPnP pudo abrir el
## puerto. No toca la simulación ni la sesión de red; solo informa al jugador y
## le dice qué hacer cuando el puerto no queda accesible.

const STATE_UNTESTED: StringName = &"sin_probar"
const STATE_OPEN: StringName = &"abierto"
const STATE_NO_UPNP: StringName = &"sin_upnp"
const STATE_CGNAT: StringName = &"cgnat"
const STATE_NO_PUBLIC: StringName = &"sin_direccion_publica"
const STATE_INVALID_PORT: StringName = &"puerto_invalido"

const CGNAT_FIRST: int = 100
const CGNAT_LAST: int = 127

var port: int = 0
var local_addresses: PackedStringArray = PackedStringArray()
var external_ip: String = ""
var upnp_available: bool = false
var upnp_mapped: bool = false
var state: StringName = STATE_UNTESTED


static func parse_ipv4(address: String) -> PackedInt32Array:
	## Devuelve los cuatro octetos o un arreglo vacío si la dirección no es un
	## IPv4 válido. Se usa para clasificar direcciones sin expresiones regulares
	## ni dependencias del sistema.
	var text := address.strip_edges()
	var pieces := text.split(".", true, false)
	if pieces.size() != 4:
		return PackedInt32Array()
	var octets := PackedInt32Array()
	for piece: String in pieces:
		if piece.is_empty() or piece.length() > 3 or not piece.is_valid_int():
			return PackedInt32Array()
		var value := int(piece)
		if value < 0 or value > 255 or str(value) != piece:
			return PackedInt32Array()
		octets.append(value)
	return octets


static func is_loopback(address: String) -> bool:
	var octets := parse_ipv4(address)
	return octets.size() == 4 and octets[0] == 127


static func is_cgnat(address: String) -> bool:
	## El rango 100.64.0.0/10 lo usan los operadores para compartir direcciones:
	## desde dentro no se puede abrir un puerto hacia internet.
	var octets := parse_ipv4(address)
	if octets.size() != 4:
		return false
	return octets[0] == CGNAT_FIRST and octets[1] >= 64 and octets[1] <= CGNAT_LAST


static func is_private(address: String) -> bool:
	## Direcciones que solo existen dentro de una red local, incluido el rango
	## compartido de los operadores.
	var octets := parse_ipv4(address)
	if octets.size() != 4:
		return false
	if octets[0] == 10:
		return true
	if octets[0] == 172 and octets[1] >= 16 and octets[1] <= 31:
		return true
	if octets[0] == 192 and octets[1] == 168:
		return true
	if is_cgnat(address):
		return true
	return false


static func is_public(address: String) -> bool:
	var octets := parse_ipv4(address)
	if octets.size() != 4:
		return false
	if is_private(address) or is_loopback(address):
		return false
	if octets[0] == 0 or octets[0] >= 224:
		return false
	return true


func test(p_port: int) -> StringName:
	## Ejecuta el diagnóstico completo. UPnP es opcional y su fallo no lanza
	## errores: solo cambia el estado y el consejo que se muestra.
	port = p_port
	state = STATE_UNTESTED
	local_addresses = PackedStringArray()
	for address: String in IP.get_local_addresses():
		if parse_ipv4(address).size() == 4 and not is_loopback(address):
			local_addresses.append(address)
	if port < 1 or port > 65535:
		state = STATE_INVALID_PORT
		return state
	var mapper := UpnpPortMapper.new()
	upnp_mapped = mapper.map_port(port)
	upnp_available = mapper.available
	external_ip = mapper.external_ip
	mapper.unmap()
	if upnp_mapped:
		state = STATE_OPEN
	elif not external_ip.is_empty() and is_cgnat(external_ip):
		state = STATE_CGNAT
	elif not external_ip.is_empty() and not is_public(external_ip):
		state = STATE_NO_PUBLIC
	else:
		state = STATE_NO_UPNP
	return state


func summary() -> String:
	match state:
		STATE_OPEN:
			return "Puerto %d abierto con UPnP en %s" % [port, external_ip]
		STATE_CGNAT:
			return "La conexión usa direcciones compartidas del operador (CGNAT)"
		STATE_NO_PUBLIC:
			return "La dirección externa %s no es pública" % external_ip
		STATE_NO_UPNP:
			return "UPnP no abrió el puerto %d" % port
		STATE_INVALID_PORT:
			return "Puerto inválido: %d" % port
	return "Sin probar"


func guidance() -> PackedStringArray:
	## Consejos ordenados de menos a más esfuerzo. Siempre hay al menos uno para
	## que la interfaz pueda mostrarse sin casos vacíos.
	var steps := PackedStringArray()
	match state:
		STATE_OPEN:
			steps.append("Comparte tu dirección externa y el puerto con los demás jugadores.")
			steps.append("Si cambias de red, vuelve a probar: el router puede asignar otro puerto.")
		STATE_CGNAT:
			steps.append("Pide a tu operador una dirección pública o usa otra red.")
			steps.append("También puedes jugar en LAN o alojar la partida en un servidor con dirección pública.")
		STATE_NO_PUBLIC:
			steps.append("Abre el puerto %d en el router hacia este equipo." % port)
			steps.append("Comprueba que la dirección externa que muestra el router coincide con la del diagnóstico.")
		STATE_NO_UPNP:
			steps.append("Activa UPnP en el router o abre el puerto %d a mano." % port)
			steps.append("Si estás en una red compartida, aloja la partida en otro equipo.")
		STATE_INVALID_PORT:
			steps.append("Usa un puerto entre 1 y 65535.")
		_:
			steps.append("Ejecuta el diagnóstico para conocer el estado de la conexión.")
	if local_addresses.size() > 0:
		steps.append("En la misma red local puedes usar %s." % String(local_addresses[0]))
	return steps


func to_dictionary() -> Dictionary:
	return {
		&"port": port,
		&"state": String(state),
		&"summary": summary(),
		&"local_addresses": Array(local_addresses),
		&"external_ip": external_ip,
		&"upnp_available": upnp_available,
		&"upnp_mapped": upnp_mapped,
		&"guidance": Array(guidance()),
	}
