class_name MatchReconnect
extends RefCounted

## Reconexión de una partida en curso vista desde la interfaz. No abre sockets:
## decide si se puede volver a entrar y prepara la sesión nueva con el mismo
## token, que es lo que el anfitrión usa para devolver el hueco y reconstruir el
## estado. La pantalla es la que llama a `join` con los datos de `target`.

## Datos mínimos para volver a entrar: dirección, puerto y civilización.
static func can_reconnect(session: NetworkSession) -> bool:
	if session == null:
		return false
	if session.is_host:
		return false
	if session.last_address.is_empty() or session.last_port <= 0:
		return false
	return not session.reconnect_token.is_empty()


static func target(session: NetworkSession) -> Dictionary:
	## Lo que hace falta para repetir la conexión, sin tocar la sesión original.
	if session == null:
		return {}
	return {
		&"address": session.last_address,
		&"port": session.last_port,
		&"civ": session.local_civ,
		&"token": session.reconnect_token,
	}


static func prepare(session: NetworkSession) -> NetworkSession:
	## Sesión nueva y vacía con el token heredado. Se devuelve sin conectar para
	## que quien la use decida cuándo abrir el socket y pueda informar del fallo.
	if not can_reconnect(session):
		return null
	var fresh := NetworkSession.new()
	fresh.name = "NetworkSession"
	fresh.reconnect_token = session.reconnect_token
	return fresh
