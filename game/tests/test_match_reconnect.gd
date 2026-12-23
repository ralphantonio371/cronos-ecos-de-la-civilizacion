extends RefCounted

## Pruebas de la reconexión desde la interfaz. No se abre ningún socket: se
## comprueba la decisión de si se puede volver a entrar y que la sesión nueva
## herede el token y los datos de conexión que el anfitrión necesita para
## devolver el hueco.


static func _client_session() -> NetworkSession:
	var session := NetworkSession.new()
	session.last_address = "192.168.1.40"
	session.last_port = 27015
	session.local_civ = &"romanos"
	session.reconnect_token = "token-de-prueba"
	return session


static func run(t: TestContext) -> void:
	t.begin("Reconexión: sin sesión no hay nada que reintentar")
	t.ok(not MatchReconnect.can_reconnect(null), "una sesión nula no se reconecta")
	t.ok(MatchReconnect.prepare(null) == null, "no se prepara una sesión desde la nada")
	t.eq(MatchReconnect.target(null).size(), 0, "los datos de una sesión nula están vacíos")

	t.begin("Reconexión: hacen falta dirección, puerto y token")
	var empty := NetworkSession.new()
	t.ok(not MatchReconnect.can_reconnect(empty), "una sesión sin datos no se reconecta")
	empty.last_address = "127.0.0.1"
	empty.last_port = 27015
	t.ok(not MatchReconnect.can_reconnect(empty), "sin token no se puede recuperar el hueco")
	empty.reconnect_token = "abc"
	t.ok(MatchReconnect.can_reconnect(empty), "con dirección, puerto y token sí se reconecta")
	empty.last_address = ""
	t.ok(not MatchReconnect.can_reconnect(empty), "sin dirección no hay destino")
	empty.free()

	t.begin("Reconexión: el anfitrión no se reconecta a sí mismo")
	var host_session := NetworkSession.new()
	host_session.is_host = true
	host_session.last_address = "127.0.0.1"
	host_session.last_port = 27015
	host_session.reconnect_token = "abc"
	t.ok(not MatchReconnect.can_reconnect(host_session), "el anfitrión no se reconecta")
	t.ok(MatchReconnect.prepare(host_session) == null, "no se prepara sesión para el anfitrión")
	host_session.free()

	t.begin("Reconexión: los datos de destino se copian tal cual")
	var client := _client_session()
	var target := MatchReconnect.target(client)
	t.eq(String(target.get(&"address", "")), "192.168.1.40", "la dirección se conserva")
	t.eq(int(target.get(&"port", 0)), 27015, "el puerto se conserva")
	t.eq(StringName(target.get(&"civ", &"")), &"romanos", "la civilización se conserva")
	t.eq(String(target.get(&"token", "")), "token-de-prueba", "el token se conserva")

	t.begin("Reconexión: la sesión nueva hereda el token y llega vacía")
	var fresh := MatchReconnect.prepare(client)
	t.ok(fresh != null, "se prepara una sesión nueva")
	if fresh != null:
		t.ok(fresh != client, "la sesión nueva es otra instancia")
		t.eq(fresh.reconnect_token, "token-de-prueba", "el token se hereda")
		t.eq(fresh.local_player_id, 0, "la sesión nueva no tiene jugador hasta conectar")
		t.ok(not fresh.started, "la sesión nueva no arranca la partida por su cuenta")
		fresh.free()
	client.free()
