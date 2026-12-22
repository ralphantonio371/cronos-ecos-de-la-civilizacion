class_name UpnpPortMapper
extends RefCounted

## Apertura automática del puerto de la sala con UPnP. Es opcional: si el router
## no soporta UPnP, está desactivado o la red usa CGNAT, la sala sigue
## creándose y el jugador recibe un motivo claro para abrir el puerto a mano o
## usar el relay. Nunca se bloquea la partida por este resultado.

const DISCOVER_TIMEOUT_MS: int = 1500
const DISCOVER_TTL: int = 2
const DESCRIPTION: String = "CRONOS"

var available: bool = false
var mapped: bool = false
var external_ip: String = ""
var local_ip: String = ""
var last_error: String = ""

var _upnp: UPNP = null
var _port: int = 0


func map_port(port: int) -> bool:
	## Intenta descubrir la pasarela y abrir el puerto UDP. Devuelve verdadero
	## solo si el mapeo quedó registrado.
	unmap()
	_port = port
	last_error = ""
	external_ip = ""
	local_ip = ""
	_upnp = UPNP.new()
	var discovery := _upnp.discover(DISCOVER_TIMEOUT_MS, DISCOVER_TTL)
	if discovery != UPNP.UPNP_RESULT_SUCCESS:
		last_error = "UPnP no disponible en la red (%s)" % result_text(discovery)
		_upnp = null
		return false
	var gateway := _upnp.get_gateway()
	if gateway == null or not gateway.is_valid_gateway():
		last_error = "No se encontró una pasarela UPnP válida"
		_upnp = null
		return false
	available = true
	local_ip = _upnp.query_external_address()
	var result := _upnp.add_port_mapping(port, port, DESCRIPTION, "UDP", 0)
	if result != UPNP.UPNP_RESULT_SUCCESS:
		last_error = "El router rechazó la apertura del puerto (%s)" % result_text(result)
		_upnp = null
		return false
	mapped = true
	external_ip = local_ip
	return true


func unmap() -> void:
	if _upnp != null and mapped and _port > 0:
		_upnp.delete_port_mapping(_port, "UDP")
	mapped = false
	_port = 0
	_upnp = null


func status_text() -> String:
	if mapped:
		return "Puerto abierto con UPnP. Dirección externa: %s" % external_ip
	if last_error.is_empty():
		return "UPnP sin intentar"
	return "%s. Abre el puerto UDP a mano o usa el relay." % last_error


static func result_text(code: int) -> String:
	## Traduce el código de error de UPNP a un motivo legible. Solo se nombran
	## constantes que existen en la clase UPNP de Godot; el resto cae en el
	## mensaje genérico con el número.
	match code:
		UPNP.UPNP_RESULT_SUCCESS:
			return "correcto"
		UPNP.UPNP_RESULT_NOT_AUTHORIZED:
			return "no autorizado"
		UPNP.UPNP_RESULT_PORT_MAPPING_NOT_FOUND:
			return "mapeo no encontrado"
		UPNP.UPNP_RESULT_INCONSISTENT_PARAMETERS:
			return "parámetros inconsistentes"
		UPNP.UPNP_RESULT_NO_SUCH_ENTRY_IN_ARRAY:
			return "entrada inexistente"
		UPNP.UPNP_RESULT_ACTION_FAILED:
			return "acción fallida"
		UPNP.UPNP_RESULT_SRC_IP_WILDCARD_NOT_PERMITTED:
			return "IP comodín no permitida"
		UPNP.UPNP_RESULT_NO_PORT_MAPS_AVAILABLE:
			return "sin mapeos disponibles"
		UPNP.UPNP_RESULT_CONFLICT_WITH_OTHER_MECHANISM:
			return "conflicto con otro mecanismo"
		UPNP.UPNP_RESULT_CONFLICT_WITH_OTHER_MAPPING:
			return "conflicto con otro mapeo"
		UPNP.UPNP_RESULT_ONLY_PERMANENT_LEASE_SUPPORTED:
			return "solo admite concesión permanente"
		UPNP.UPNP_RESULT_INVALID_GATEWAY:
			return "pasarela inválida"
		UPNP.UPNP_RESULT_INVALID_PORT:
			return "puerto inválido"
		UPNP.UPNP_RESULT_INVALID_PROTOCOL:
			return "protocolo inválido"
		UPNP.UPNP_RESULT_INVALID_DURATION:
			return "duración inválida"
		UPNP.UPNP_RESULT_INVALID_ARGS:
			return "argumentos inválidos"
		UPNP.UPNP_RESULT_INVALID_RESPONSE:
			return "respuesta inválida"
		UPNP.UPNP_RESULT_INVALID_PARAM:
			return "parámetro inválido"
		UPNP.UPNP_RESULT_HTTP_ERROR:
			return "error HTTP"
		UPNP.UPNP_RESULT_SOCKET_ERROR:
			return "error de socket"
		UPNP.UPNP_RESULT_MEM_ALLOC_ERROR:
			return "sin memoria"
		UPNP.UPNP_RESULT_NO_GATEWAY:
			return "sin pasarela"
		UPNP.UPNP_RESULT_NO_DEVICES:
			return "sin dispositivos"
		UPNP.UPNP_RESULT_UNKNOWN_ERROR:
			return "error desconocido"
	return "código %d" % code
