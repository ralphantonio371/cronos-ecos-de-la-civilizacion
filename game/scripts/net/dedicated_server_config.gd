class_name DedicatedServerConfig
extends RefCounted

## Configuración del servidor dedicado. Se puede pasar por línea de comandos,
## por archivo o mezclando ambas: el archivo se lee primero y los argumentos
## explícitos lo sobrescriben. La validación es estricta y devuelve todos los
## errores juntos para que el administrador no arregle uno y descubra otro.

const DEFAULT_PORT: int = 27015
const DEFAULT_MAX_PLAYERS: int = 8
const MIN_PLAYERS: int = 2
const MAX_PLAYERS: int = 8
const MAX_PASSWORD_BYTES: int = 64
const LOG_LEVELS := [&"debug", &"info", &"warn", &"error"]

var port: int = DEFAULT_PORT
var max_players: int = DEFAULT_MAX_PLAYERS
var map_id: String = ""
var password: String = ""
var log_level: StringName = &"info"
var config_path: String = ""
var show_help: bool = false
var show_version: bool = false


static func parse(arguments: PackedStringArray) -> Dictionary:
	## Devuelve {&"config": DedicatedServerConfig, &"errors": PackedStringArray}.
	## No toca el sistema de archivos salvo para leer `--config`.
	var config := DedicatedServerConfig.new()
	var errors := PackedStringArray()
	var overrides: Dictionary = {}
	var index := 0
	while index < arguments.size():
		var argument := arguments[index]
		index += 1
		if argument == "--help" or argument == "-h":
			config.show_help = true
			continue
		if argument == "--version":
			config.show_version = true
			continue
		if argument == "--headless":
			continue
		if not argument.begins_with("--"):
			errors.append("Argumento desconocido: %s" % argument)
			continue
		var key := argument.trim_prefix("--")
		var value := ""
		if key.contains("="):
			var pieces := key.split("=", true, 1)
			key = pieces[0]
			value = pieces[1]
		elif index < arguments.size() and not arguments[index].begins_with("--"):
			value = arguments[index]
			index += 1
		match key:
			"config":
				config.config_path = value
			"port", "max-players", "map", "password", "log-level":
				overrides[key] = value
			_:
				errors.append("Opción desconocida: --%s" % key)
	if not config.config_path.is_empty():
		var file_values := _read_config_file(config.config_path, errors)
		for key: String in file_values.keys():
			_apply(key, String(file_values[key]), config, errors)
	for key: String in overrides.keys():
		_apply(key, String(overrides[key]), config, errors)
	return {&"config": config, &"errors": errors}


static func _read_config_file(path: String, errors: PackedStringArray) -> Dictionary:
	var values := {}
	if not FileAccess.file_exists(path):
		errors.append("No existe el archivo de configuración: %s" % path)
		return values
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		errors.append("No se pudo abrir el archivo de configuración: %s" % path)
		return values
	while not file.eof_reached():
		var line := file.get_line().strip_edges()
		if line.is_empty() or line.begins_with("#") or line.begins_with(";"):
			continue
		if line.begins_with("["):
			# Las secciones tipo INI se aceptan y se ignoran: el nombre de la
			# sección no cambia el significado de las claves.
			continue
		var separator := line.find("=")
		if separator <= 0:
			errors.append("Línea de configuración inválida: %s" % line)
			continue
		values[line.substr(0, separator).strip_edges()] = line.substr(separator + 1).strip_edges()
	file.close()
	return values


static func _apply(key: String, value: String, config: DedicatedServerConfig, errors: PackedStringArray) -> void:
	match key:
		"port":
			if not value.is_valid_int():
				errors.append("El puerto no es un número entero")
				return
			config.port = int(value)
		"max-players", "max_players":
			if not value.is_valid_int():
				errors.append("max-players no es un número entero")
				return
			config.max_players = int(value)
		"map", "map_id":
			config.map_id = value
		"password":
			config.password = value
		"log-level", "log_level":
			config.log_level = StringName(value.to_lower())
		_:
			errors.append("Clave de configuración desconocida: %s" % key)


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if port < 1 or port > 65535:
		errors.append("El puerto debe estar entre 1 y 65535")
	if max_players < MIN_PLAYERS or max_players > MAX_PLAYERS:
		errors.append("max-players debe estar entre %d y %d" % [MIN_PLAYERS, MAX_PLAYERS])
	if password.to_utf8_buffer().size() > MAX_PASSWORD_BYTES:
		errors.append("La contraseña supera los %d bytes" % MAX_PASSWORD_BYTES)
	if not LOG_LEVELS.has(log_level):
		errors.append("Nivel de registro inválido: %s" % log_level)
	return errors


func to_dictionary() -> Dictionary:
	return {
		&"port": port,
		&"max_players": max_players,
		&"map": map_id,
		&"has_password": not password.is_empty(),
		&"log_level": String(log_level),
	}


static func usage() -> String:
	return """CRONOS — servidor dedicado

Uso:
  cronos_server [--config archivo.cfg] [--port 27015] [--max-players 8]
                [--map identificador] [--password clave] [--log-level info]
                [--headless] [--version] [--help]

Opciones:
  --config RUTA      Lee claves port, max-players, map, password y log-level.
  --port N           Puerto UDP de escucha (1-65535, por defecto 27015).
  --max-players N    Jugadores totales, incluido el anfitrión (2-8).
  --map ID           Identificador de mapa que se registra y se anuncia.
  --password TEXTO   Exige contraseña a los clientes.
  --log-level N      debug, info, warn o error.
  --headless         Sin ventana; obligatorio en servidores sin escritorio.
  --version          Muestra la versión y termina.
  --help             Muestra esta ayuda y termina.

Ejemplo:
  cronos_server --headless --port 27015 --max-players 8 --log-level info
"""
