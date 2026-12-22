class_name RelayProtocol
extends RefCounted

## Protocolo de control del relay. Los paquetes de juego son opacos: el relay
## solo entiende estos mensajes de texto, que el anfitrión usa para registrarse
## y mantenerse visible. Todo es texto ASCII corto para poder depurarlo a mano
## con cualquier herramienta de red.

const MAGIC: String = "CRONOS-RELAY"
const VERSION: int = 1
const MAX_MESSAGE_BYTES: int = 256
const TYPE_REGISTER: StringName = &"register"
const TYPE_HEARTBEAT: StringName = &"heartbeat"
const TYPE_BYE: StringName = &"bye"
const TYPE_UNKNOWN: StringName = &"desconocido"


static func looks_like_control(payload: PackedByteArray) -> bool:
	## Detecta el prefijo sin interpretar el resto. Evita confundir un paquete de
	## juego con un mensaje de control.
	if payload.size() < MAGIC.length() or payload.size() > MAX_MESSAGE_BYTES:
		return false
	return payload.slice(0, MAGIC.length()).get_string_from_ascii() == MAGIC


static func encode_register(code: String, host_address: String, host_port: int) -> PackedByteArray:
	return ("%s %d REGISTER %s %s %d" % [
		MAGIC, VERSION, code, host_address, host_port,
	]).to_ascii_buffer()


static func encode_heartbeat(code: String) -> PackedByteArray:
	return ("%s %d HEARTBEAT %s" % [MAGIC, VERSION, code]).to_ascii_buffer()


static func encode_bye(code: String) -> PackedByteArray:
	return ("%s %d BYE %s" % [MAGIC, VERSION, code]).to_ascii_buffer()


static func parse(payload: PackedByteArray) -> Dictionary:
	## Devuelve {&"valid": bool, &"type": StringName, &"code": String,
	## &"address": String, &"port": int, &"error": String}. Nunca lanza.
	var result := {
		&"valid": false,
		&"type": TYPE_UNKNOWN,
		&"code": "",
		&"address": "",
		&"port": 0,
		&"error": "",
	}
	if payload.size() > MAX_MESSAGE_BYTES:
		result[&"error"] = "mensaje demasiado largo"
		return result
	var text := payload.get_string_from_ascii().strip_edges()
	var parts := text.split(" ", true, false)
	if parts.size() < 3:
		result[&"error"] = "mensaje incompleto"
		return result
	if parts[0] != MAGIC:
		result[&"error"] = "prefijo desconocido"
		return result
	if not parts[1].is_valid_int():
		result[&"error"] = "versión inválida"
		return result
	if int(parts[1]) != VERSION:
		result[&"error"] = "versión no soportada: %s" % parts[1]
		return result
	var kind := parts[2].to_lower()
	result[&"code"] = parts[3] if parts.size() > 3 else ""
	match kind:
		"register":
			if parts.size() != 6:
				result[&"error"] = "registro mal formado"
				return result
			if not parts[5].is_valid_int():
				result[&"error"] = "puerto inválido"
				return result
			var port := int(parts[5])
			if port < 1 or port > 65535:
				result[&"error"] = "puerto fuera de rango"
				return result
			if RelayCore.parse_ipv4(parts[4]).size() != 4:
				result[&"error"] = "dirección inválida"
				return result
			result[&"valid"] = true
			result[&"type"] = TYPE_REGISTER
			result[&"address"] = parts[4]
			result[&"port"] = port
			return result
		"heartbeat":
			if parts.size() != 4 or not RelayCore.is_valid_code(parts[3]):
				result[&"error"] = "latido mal formado"
				return result
			result[&"valid"] = true
			result[&"type"] = TYPE_HEARTBEAT
			return result
		"bye":
			if parts.size() != 4 or not RelayCore.is_valid_code(parts[3]):
				result[&"error"] = "despedida mal formada"
				return result
			result[&"valid"] = true
			result[&"type"] = TYPE_BYE
			return result
	result[&"error"] = "tipo desconocido: %s" % parts[2]
	return result
