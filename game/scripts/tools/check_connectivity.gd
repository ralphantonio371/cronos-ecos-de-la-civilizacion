extends SceneTree

## Diagnóstico de conectividad desde la línea de comandos. Útil antes de abrir
## una partida por internet o al preparar un servidor dedicado:
##
##   godot --headless --path game --script res://scripts/tools/check_connectivity.gd -- --port 27015
##
## No modifica nada: prueba UPnP, lo cierra y describe el resultado.


func _initialize() -> void:
	var port := 27015
	var arguments := OS.get_cmdline_user_args()
	for index in range(arguments.size()):
		var argument := arguments[index]
		if argument == "--help" or argument == "-h":
			print("Uso: check_connectivity [--port 27015]")
			quit(0)
			return
		if argument == "--port" and index + 1 < arguments.size():
			var value := arguments[index + 1]
			if value.is_valid_int():
				port = int(value)
	print("CRONOS — diagnóstico de conectividad")
	var test := ConnectivityTest.new()
	var state := test.test(port)
	print("Estado: %s" % String(state))
	print(test.summary())
	if test.local_addresses.size() > 0:
		print("Direcciones locales: %s" % ", ".join(Array(test.local_addresses)))
	if not test.external_ip.is_empty():
		print("Dirección externa: %s" % test.external_ip)
	print("UPnP disponible: %s | puerto abierto: %s" % [
		"sí" if test.upnp_available else "no",
		"sí" if test.upnp_mapped else "no",
	])
	print("")
	print("Qué hacer:")
	for step: String in test.guidance():
		print("  - %s" % step)
	if state == ConnectivityTest.STATE_INVALID_PORT:
		quit(1)
		return
	quit(0)
