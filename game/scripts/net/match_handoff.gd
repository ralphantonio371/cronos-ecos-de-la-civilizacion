class_name MatchHandoff
extends RefCounted

## Entrega la sesión de red ya iniciada a la escena de partida. La sala y la
## partida son escenas distintas y la sesión no puede ser hija de la sala, porque
## cambiar de escena la liberaría con ella. Guardarla aquí permite que la partida
## la recoja, la adopte y siga con la misma conexión y el mismo estado.
##
## Es un traspaso de un solo uso: al recogerla se borra, de modo que una partida
## no pueda quedarse con una sesión ajena por error.

static var _pending: NetworkSession


static func offer(session: NetworkSession) -> void:
	_pending = session


static func take() -> NetworkSession:
	var session := _pending
	_pending = null
	return session


static func has_pending() -> bool:
	return _pending != null
