extends RefCounted

## Pruebas de la fase online sin depender de un router ni de internet:
## configuración del servidor dedicado, registro con rotación y mensajes de
## UPnP. Las pruebas de red reales siguen en los guiones ENet.

const TEST_DIR := "user://test_online"


static func run(t: TestContext) -> void:
	t.begin("Online: el servidor dedicado valida sus opciones")
	var parsed := DedicatedServerConfig.parse(PackedStringArray([
		"--port", "28000", "--max-players=4", "--map", "valle_del_nilo",
		"--password", "secreta", "--log-level", "debug", "--headless",
	]))
	var config: DedicatedServerConfig = parsed[&"config"]
	t.eq((parsed[&"errors"] as PackedStringArray).size(), 0, "las opciones válidas no generan errores")
	t.eq(config.port, 28000, "el puerto se lee")
	t.eq(config.max_players, 4, "el máximo de jugadores se lee con signo igual")
	t.eq(config.map_id, "valle_del_nilo", "el mapa se conserva")
	t.eq(config.password, "secreta", "la contraseña se conserva")
	t.eq(config.log_level, &"debug", "el nivel de registro se lee")
	t.eq(config.validate().size(), 0, "la configuración es válida")
	t.eq(config.to_dictionary()[&"has_password"], true, "el resumen no expone la contraseña")

	var bad := DedicatedServerConfig.parse(PackedStringArray([
		"--port", "0", "--max-players", "99", "--log-level", "ruido", "--desconocido",
	]))
	t.ok((bad[&"errors"] as PackedStringArray).size() >= 1, "las opciones desconocidas se rechazan")
	var bad_config: DedicatedServerConfig = bad[&"config"]
	var bad_checks := bad_config.validate()
	t.ok(bad_checks.size() >= 3, "puerto, jugadores y nivel se validan juntos")
	var missing := DedicatedServerConfig.parse(PackedStringArray(["--port"]))
	t.ok((missing[&"errors"] as PackedStringArray).size() >= 1, "una opción sin valor se rechaza")

	var help := DedicatedServerConfig.parse(PackedStringArray(["--help"]))
	t.ok((help[&"config"] as DedicatedServerConfig).show_help, "la ayuda se reconoce")
	var version := DedicatedServerConfig.parse(PackedStringArray(["--version"]))
	t.ok((version[&"config"] as DedicatedServerConfig).show_version, "la versión se reconoce")
	var usage := DedicatedServerConfig.usage()
	t.ok(usage.contains("--max-players") and usage.contains("--config"), "la ayuda documenta las opciones")

	t.begin("Online: el archivo de configuración se mezcla con la línea de comandos")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEST_DIR))
	var config_path := TEST_DIR.path_join("server.cfg")
	var file := FileAccess.open(config_path, FileAccess.WRITE)
	t.ok(file != null, "se puede crear el archivo de configuración")
	if file != null:
		file.store_line("[network]")
		file.store_line("port = 29000")
		file.store_line("max_players = 6")
		file.store_line("password = desde_archivo")
		file.store_line("# comentario")
		file.close()
	var from_file := DedicatedServerConfig.parse(PackedStringArray([
		"--config", config_path, "--port", "29001",
	]))
	t.eq((from_file[&"errors"] as PackedStringArray).size(), 0, "el archivo y la línea de comandos conviven")
	var file_config: DedicatedServerConfig = from_file[&"config"]
	t.eq(file_config.port, 29001, "la línea de comandos sobrescribe el archivo")
	t.eq(file_config.max_players, 6, "el archivo aporta valores no repetidos")
	t.eq(file_config.password, "desde_archivo", "la contraseña del archivo se lee")
	var absent := DedicatedServerConfig.parse(PackedStringArray(["--config", "user://no_existe.cfg"]))
	t.ok((absent[&"errors"] as PackedStringArray).size() >= 1, "un archivo inexistente se rechaza")

	t.begin("Online: el registro rota y filtra por nivel")
	var log_dir := ProjectSettings.globalize_path(TEST_DIR.path_join("logs"))
	_clean_logs(log_dir)
	var server_log := ServerLog.new()
	server_log.setup(log_dir, "server.log", &"info")
	server_log.debug("no debe aparecer")
	server_log.info("arranque de prueba")
	var log_path := log_dir.path_join("server.log")
	t.ok(FileAccess.file_exists(log_path), "el archivo de registro se crea")
	var content := _read_text(log_path)
	t.ok(content.contains("arranque de prueba"), "el mensaje informativo se escribe")
	t.ok(not content.contains("no debe aparecer"), "el nivel info filtra los mensajes de depuración")
	server_log.level = &"debug"
	server_log.debug("ahora sí aparece")
	t.ok(_read_text(log_path).contains("ahora sí aparece"), "el nivel debug deja pasar la depuración")
	var big := FileAccess.open(log_path, FileAccess.READ_WRITE)
	if big != null:
		big.resize(ServerLog.MAX_BYTES + 10)
		big.close()
	server_log.info("después de rotar")
	t.ok(FileAccess.file_exists(log_path + ".1"), "el registro lleno se rota a .1")
	t.ok(_read_text(log_path).contains("después de rotar"), "el registro nuevo sigue escribiendo")

	t.begin("Online: UPnP informa sin bloquear la sala")
	var mapper := UpnpPortMapper.new()
	t.ok(not mapper.mapped, "un mapeador nuevo no está abierto")
	t.ok(mapper.status_text().contains("sin intentar"), "el estado inicial es claro")
	t.eq(mapper.result_text(UPNP.UPNP_RESULT_SUCCESS), "correcto", "el éxito de UPnP se traduce")
	t.ok(
		not mapper.result_text(UPNP.UPNP_RESULT_NO_GATEWAY).is_empty(),
		"un fallo de UPnP tiene explicación"
	)
	_clean_logs(log_dir)
	DirAccess.remove_absolute(config_path)


static func _read_text(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var text := file.get_as_text()
	file.close()
	return text


static func _clean_logs(directory: String) -> void:
	var dir := DirAccess.open(directory)
	if dir == null:
		return
	for file_name: String in dir.get_files():
		DirAccess.remove_absolute(directory.path_join(file_name))
