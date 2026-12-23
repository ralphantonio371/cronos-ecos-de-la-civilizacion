extends RefCounted

## Pruebas del relay: protocolo de control, lógica de salas y cupo, límite de
## ancho de banda y reenvío real de paquetes por UDP en la interfaz local. No
## necesita internet ni un router.


static func run(t: TestContext) -> void:
	t.begin("Relay: el protocolo de control se entiende")
	var register := RelayProtocol.encode_register("ABC234", "203.0.113.9", 27015)
	t.ok(RelayProtocol.looks_like_control(register), "el registro se reconoce como control")
	t.ok(not RelayProtocol.looks_like_control("basura".to_ascii_buffer()), "el texto cualquiera no es control")
	var parsed := RelayProtocol.parse(register)
	t.eq(parsed[&"valid"], true, "el registro es válido")
	t.eq(parsed[&"type"], RelayProtocol.TYPE_REGISTER, "el tipo es registro")
	t.eq(parsed[&"code"], "ABC234", "el código viaja en el registro")
	t.eq(parsed[&"address"], "203.0.113.9", "la dirección viaja en el registro")
	t.eq(parsed[&"port"], 27015, "el puerto viaja en el registro")

	var heartbeat := RelayProtocol.parse(RelayProtocol.encode_heartbeat("ABC234"))
	t.eq(heartbeat[&"valid"], true, "el latido es válido")
	t.eq(heartbeat[&"type"], RelayProtocol.TYPE_HEARTBEAT, "el tipo es latido")
	var bye := RelayProtocol.parse(RelayProtocol.encode_bye("ABC234"))
	t.eq(bye[&"type"], RelayProtocol.TYPE_BYE, "la despedida se reconoce")

	t.eq(RelayProtocol.parse("CRONOS-RELAY".to_ascii_buffer())[&"valid"], false, "un mensaje incompleto se rechaza")
	t.eq(RelayProtocol.parse("OTRA 1 REGISTER A 1.2.3.4 1".to_ascii_buffer())[&"valid"], false, "otro prefijo se rechaza")
	t.eq(RelayProtocol.parse("CRONOS-RELAY 9 REGISTER ABC234 1.2.3.4 1".to_ascii_buffer())[&"valid"], false, "otra versión se rechaza")
	t.eq(RelayProtocol.parse("CRONOS-RELAY 1 REGISTER ABC234 1.2.3.4".to_ascii_buffer())[&"valid"], false, "un registro corto se rechaza")
	t.eq(RelayProtocol.parse("CRONOS-RELAY 1 REGISTER ABC234 no.es.ip 1".to_ascii_buffer())[&"valid"], false, "una dirección inválida se rechaza")
	t.eq(RelayProtocol.parse("CRONOS-RELAY 1 REGISTER ABC234 1.2.3.4 99999".to_ascii_buffer())[&"valid"], false, "un puerto fuera de rango se rechaza")
	t.eq(RelayProtocol.parse("CRONOS-RELAY 1 LATIDO ABC234".to_ascii_buffer())[&"valid"], false, "un tipo desconocido se rechaza")
	t.eq(RelayProtocol.parse("CRONOS-RELAY 1 HEARTBEAT abc".to_ascii_buffer())[&"valid"], false, "un código corto se rechaza")
	var long_message := "CRONOS-RELAY 1 HEARTBEAT ABC234".to_ascii_buffer()
	long_message.resize(RelayProtocol.MAX_MESSAGE_BYTES + 5)
	t.eq(RelayProtocol.parse(long_message)[&"valid"], false, "un mensaje gigante se rechaza")

	t.begin("Relay: los códigos de sala se normalizan")
	t.eq(RelayCore.normalize_code("abc-234"), "ABC234", "minúsculas y guiones se limpian")
	t.eq(RelayCore.normalize_code("ab c 2 3 4"), "ABC234", "los espacios se ignoran")
	t.eq(RelayCore.normalize_code("ABCDEFGH"), "ABCDEF", "se corta en la longitud fija")
	t.eq(RelayCore.normalize_code("O0I1"), "", "las letras ambiguas no entran")
	t.ok(RelayCore.is_valid_code("ABC234"), "un código correcto es válido")
	t.ok(not RelayCore.is_valid_code("ABC23"), "un código corto no es válido")
	t.ok(not RelayCore.is_valid_code("ABC23O"), "una letra ambigua no es válida")
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var generated := RelayCore.generate_code(rng)
	t.ok(RelayCore.is_valid_code(generated), "el código generado es válido")
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 99
	t.eq(RelayCore.generate_code(rng2), generated, "el generador es reproducible con la misma semilla")

	t.begin("Relay: las salas respetan cupo y anfitrión")
	var core := RelayCore.new()
	t.eq(core.open_room("ABC234", 2), RelayCore.OK, "la sala se abre")
	t.eq(core.open_room("ABC234", 2), RelayCore.ERR_DUPLICATE, "una sala repetida se rechaza")
	t.eq(core.open_room("abc", 2), RelayCore.ERR_BAD_CODE, "un código inválido se rechaza")
	t.eq(core.register_host("ZZZ999", "1.2.3.4", 27015), RelayCore.ERR_NO_ROOM, "sin sala no hay registro")
	t.eq(core.register_host("ABC234", "no.es.ip", 27015), RelayCore.ERR_BAD_ADDRESS, "una dirección inválida se rechaza")
	t.eq(core.register_host("ABC234", "203.0.113.9", 0), RelayCore.ERR_BAD_ADDRESS, "un puerto nulo se rechaza")
	t.eq(core.register_host("ABC234", "203.0.113.9", 27015), RelayCore.OK, "el anfitrión se registra")
	var registered := core.host_of("ABC234")
	t.eq(registered[&"address"], "203.0.113.9", "la dirección del anfitrión se guarda")
	t.eq(registered[&"port"], 27015, "el puerto del anfitrión se guarda")
	t.eq(registered[&"ready"], true, "el anfitrión queda listo")

	t.eq(core.join("ABC234", "10.0.0.1:5000"), RelayCore.OK, "el primer jugador entra")
	t.eq(core.join("ABC234", "10.0.0.1:5000"), RelayCore.OK, "el mismo jugador puede reintentar")
	t.eq(core.peer_count("ABC234"), 1, "el reintento no gasta cupo")
	t.eq(core.join("ABC234", "10.0.0.2:5000"), RelayCore.OK, "el segundo jugador entra")
	t.eq(core.join("ABC234", "10.0.0.3:5000"), RelayCore.ERR_FULL, "el tercero no cabe")
	t.eq(core.join("ZZZ999", "10.0.0.9:5000"), RelayCore.ERR_NO_ROOM, "sin sala no se entra")
	t.eq(core.room_of_peer("10.0.0.2:5000"), "ABC234", "el jugador conoce su sala")
	core.leave("10.0.0.2:5000")
	t.eq(core.peer_count("ABC234"), 1, "salir libera cupo")
	t.eq(core.join("ABC234", "10.0.0.3:5000"), RelayCore.OK, "el cupo liberado se reutiliza")
	t.eq(core.room_codes().size(), 1, "hay una sola sala")
	core.close_room("ABC234")
	t.eq(core.room_codes().size(), 0, "cerrar la sala la elimina")
	t.eq(core.peer_count("ABC234"), 0, "cerrar la sala borra sus jugadores")

	t.begin("Relay: el ancho de banda se limita por jugador")
	t.eq(RelayCore.clamp_bandwidth(1), RelayCore.MIN_BANDWIDTH, "el límite mínimo se respeta")
	t.eq(RelayCore.clamp_bandwidth(99999999), RelayCore.MAX_BANDWIDTH, "el límite máximo se respeta")
	t.eq(RelayCore.clamp_bandwidth(40000), 40000, "un valor intermedio se conserva")
	var limit := RelayCore.Bandwidth.new(4096)
	t.eq(limit.allow(2048, 0), true, "el primer paquete entra")
	t.eq(limit.allow(2048, 10), true, "el segundo paquete entra")
	t.eq(limit.allow(1, 20), false, "al agotar la ventana se descarta")
	t.eq(limit.dropped_packets, 1, "el descarte se cuenta")
	t.eq(limit.allow(4096, 1100), true, "la ventana se reinicia al pasar el segundo")
	t.eq(limit.used_bytes(), 4096, "lo usado se acumula en la ventana")
	t.eq(limit.allow(8192, 1200), false, "un paquete mayor que el límite se descarta")
	t.eq(limit.allow(-1, 1300), false, "un tamaño negativo se descarta")

	t.begin("Relay: el reenvío funciona entre jugador y anfitrión")
	var engine := RelayEngine.new()
	var started := {}
	for offset in range(0, 10):
		started = engine.start(28765 + offset, 1, 4, 65536, 4242)
		if bool(started[&"ok"]):
			break
	t.ok(bool(started[&"ok"]), "el motor abre una sala en la interfaz local")
	if bool(started[&"ok"]):
		var codes: PackedStringArray = started[&"codes"]
		var ports: PackedInt32Array = started[&"ports"]
		var code := codes[0]
		var room_port := ports[0]
		t.eq(RelayCore.is_valid_code(code), true, "la sala tiene código válido")
		t.eq(engine.room_port(code), room_port, "el puerto de la sala se consulta")

		var client := PacketPeerUDP.new()
		client.bind(0)
		client.set_dest_address("127.0.0.1", room_port)
		client.put_packet("antes-del-anfitrion".to_ascii_buffer())
		engine.poll(1000)
		t.eq(int(engine.stats[&"packets_forwarded"]), 0, "sin anfitrión no se reenvía")
		t.ok(int(engine.stats[&"packets_dropped"]) >= 1, "el paquete sin anfitrión se descarta")

		var host := PacketPeerUDP.new()
		host.bind(0)
		var controller := PacketPeerUDP.new()
		controller.bind(0)
		controller.set_dest_address("127.0.0.1", room_port)
		controller.put_packet(RelayProtocol.encode_register(code, "127.0.0.1", host.get_local_port()))
		engine.poll(1100)
		t.eq(bool(engine.core.host_of(code)[&"ready"]), true, "el registro deja al anfitrión listo")

		var attacker := PacketPeerUDP.new()
		attacker.bind(0)
		attacker.set_dest_address("127.0.0.1", room_port)
		attacker.put_packet(RelayProtocol.encode_bye(code))
		engine.poll(1150)
		t.eq(bool(engine.core.host_of(code)[&"ready"]), true, "otro socket no puede retirar al anfitrión")
		attacker.put_packet(RelayProtocol.encode_register(code, "198.51.100.7", 29000))
		engine.poll(1175)
		var after_attack: Dictionary = engine.core.host_of(code)
		t.eq(after_attack[&"address"], "127.0.0.1", "otro socket no puede desplazar al anfitrión")
		t.eq(after_attack[&"port"], host.get_local_port(), "el puerto del anfitrión no se sobrescribe")
		attacker.close()

		client.put_packet("hola-anfitrion".to_ascii_buffer())
		engine.poll(1200)
		t.ok(host.get_available_packet_count() > 0, "el anfitrión recibe el paquete del jugador")
		if host.get_available_packet_count() > 0:
			var received := host.get_packet().get_string_from_ascii()
			t.eq(received, "hola-anfitrion", "el contenido llega intacto")
			var session_address := host.get_packet_ip()
			var session_port := host.get_packet_port()
			host.set_dest_address(session_address, session_port)
			host.put_packet("hola-jugador".to_ascii_buffer())
			engine.poll(1300)
			t.ok(client.get_available_packet_count() > 0, "el jugador recibe la respuesta")
			if client.get_available_packet_count() > 0:
				t.eq(client.get_packet().get_string_from_ascii(), "hola-jugador", "la respuesta llega intacta")
		t.eq(int(engine.stats[&"sessions"]), 1, "se abrió una sesión por jugador")

		controller.put_packet(RelayProtocol.encode_bye(code))
		engine.poll(1400)
		t.eq(bool(engine.core.host_of(code)[&"ready"]), false, "la despedida retira al anfitrión")
		client.close()
		host.close()
		controller.close()
	engine.stop()
	t.eq(engine.running, false, "el motor se detiene y cierra sus sockets")
