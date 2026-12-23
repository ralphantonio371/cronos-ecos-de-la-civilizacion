class_name ReplayPlayer
extends RefCounted

## Reproductor de repeticiones locales. Reconstruye el mundo desde la
## configuración guardada, reejecuta los comandos en sus ticks y compara el hash
## final con el de la partida original. No interviene en la red ni en la escena.

const SETUP_MATCH: StringName = &"match"
const SETUP_LOCAL: StringName = &"local"

var document: ReplayDocument
var config: MatchConfig
var local_config: Dictionary = {}
var map: MapDef
var state: GameState
var loop: GameLoop
var last_error: StringName = &""
var hash_verified: bool = false


func setup(p_document: ReplayDocument) -> bool:
	dispose()
	document = p_document
	last_error = &""
	hash_verified = false
	if document == null:
		last_error = &"replay.error.load"
		return false
	if document.last_error != &"":
		last_error = document.last_error
		return false
	var built: Dictionary = {}
	if document.setup_kind == SETUP_MATCH:
		config = MatchConfig.decode(document.setup_bytes)
		if config == null or not config.validate().is_empty():
			last_error = &"replay.error.config"
			return false
		built = MatchBuilder.build(config)
	elif document.setup_kind == SETUP_LOCAL:
		local_config = LocalMatchBuilder.decode_config(document.setup_bytes)
		if local_config.is_empty():
			last_error = &"replay.error.config"
			return false
		built = LocalMatchBuilder.build(local_config)
	else:
		last_error = &"replay.error.setup_kind"
		return false
	if built.is_empty():
		last_error = &"replay.error.build"
		return false
	map = built[&"map"] as MapDef
	state = built[&"state"] as GameState
	if map == null or state == null or map.checksum != document.map_checksum:
		last_error = &"replay.error.map"
		return false
	if document.tick_rate != GameLoop.TICK_RATE:
		last_error = &"replay.error.tick_rate"
		return false
	_create_loop()
	for command: GameCommand in document.commands:
		loop.command_queue.schedule(command, command.tick)
	return true


func advance_to(target_tick: int) -> bool:
	if document == null or state == null or loop == null:
		last_error = &"replay.error.load"
		return false
	if target_tick < 0 or target_tick > document.final_tick:
		last_error = &"replay.error.tick_target"
		return false
	if target_tick < state.tick:
		last_error = &"replay.error.rewind"
		return false
	last_error = &""
	if target_tick > state.tick:
		loop.advance_ticks(target_tick - state.tick)
	if target_tick == document.final_tick:
		return _verify_final_hash()
	return true


func seek_to(target_tick: int) -> bool:
	if document == null:
		last_error = &"replay.error.load"
		return false
	if target_tick < 0 or target_tick > document.final_tick:
		last_error = &"replay.error.tick_target"
		return false
	if state != null and target_tick >= state.tick:
		return advance_to(target_tick)
	var saved_document := document
	if not setup(saved_document):
		return false
	return advance_to(target_tick)


func at_end() -> bool:
	return document != null and state != null and state.tick == document.final_tick


func dispose() -> void:
	if loop != null and is_instance_valid(loop):
		loop.free()
	loop = null
	state = null
	map = null
	config = null
	local_config = {}


func _create_loop() -> void:
	loop = GameLoop.new()
	loop.setup(state)
	loop.add_system(MovementSystem.new())
	loop.add_system(GatherSystem.new())
	loop.add_system(ProductionSystem.new())
	loop.add_system(CombatSystem.new())
	loop.add_system(VisionSystem.new())
	loop.add_system(EraSystem.new())
	loop.add_system(ResearchSystem.new())


func _verify_final_hash() -> bool:
	if state.compute_hash() != document.final_hash:
		last_error = &"replay.error.hash"
		return false
	hash_verified = true
	return true
