extends Node3D

## Escena principal jugable. Construye el mundo a partir del mapa determinista,
## arranca la simulación y conecta la entrada del jugador con comandos.

const MAP_SIZE: int = 96
const MAP_SEED: int = 20261221
const PLAYER_HUMAN: int = 1
const PLAYER_RIVAL: int = 2
const UNITS_PER_PLAYER: int = 16
const UNIT_SPEED_RAW: int = 2600
const UNIT_RADIUS_RAW: int = 300
const COMMAND_DELAY_TICKS: int = 2

var map: MapDef
var state: GameState
var game_loop: GameLoop
var terrain_view: TerrainView
var units_view: UnitsView
var rts_camera: RtsCamera
var hud: GameHud

var _selected: Array = []
var _dragging: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _drag_current: Vector2 = Vector2.ZERO
var _sequence: int = 0
var _capture_path: String = ""
var _elapsed: float = 0.0
var _demo: bool = false
var _demo_done: bool = false


func _ready() -> void:
	_parse_capture_argument()
	_build_world()
	_build_simulation()
	_build_views()
	_build_camera()
	hud = GameHud.new()
	add_child(hud)
	hud.update_info(_info_text())


func _parse_capture_argument() -> void:
	for argument: String in OS.get_cmdline_args():
		if argument.begins_with("--captura="):
			_capture_path = argument.substr("--captura=".length())
		elif argument == "--demo":
			_demo = true


func _build_world() -> void:
	map = MapGenerator.generate(MAP_SIZE, MAP_SIZE, MAP_SEED)


func _build_simulation() -> void:
	state = GameState.new()
	state.reset(MAP_SEED)
	state.set_map(map)
	state.add_player(PLAYER_HUMAN, "Jugador")
	state.add_player(PLAYER_RIVAL, "Rival")
	var starts := MapGenerator.start_cells(map)
	_spawn_company(PLAYER_HUMAN, starts[0])
	_spawn_company(PLAYER_RIVAL, starts[starts.size() - 1])
	game_loop = GameLoop.new()
	add_child(game_loop)
	game_loop.setup(state)
	game_loop.add_system(MovementSystem.new())


func _spawn_company(owner_id: int, origin_cell: int) -> void:
	var cells := _nearby_walkable_cells(origin_cell, UNITS_PER_PLAYER)
	for cell: int in cells:
		var center := map.world_center_raw(cell)
		var entity := state.spawn_entity(
			owner_id,
			&"aldeano",
			FixedVec2.from_raw(center.x, center.y),
			FixedVec2.new(),
			100
		)
		entity.speed_raw = UNIT_SPEED_RAW
		entity.radius_raw = UNIT_RADIUS_RAW


func _nearby_walkable_cells(center_cell: int, count: int) -> Array:
	var cells: Array = []
	if map.is_walkable_index(center_cell):
		cells.append(center_cell)
	var center_x := map.cell_x(center_cell)
	var center_y := map.cell_y(center_cell)
	var radius := 1
	while cells.size() < count and radius <= 14:
		for offset_y: int in range(-radius, radius + 1):
			for offset_x: int in range(-radius, radius + 1):
				if maxi(absi(offset_x), absi(offset_y)) != radius:
					continue
				var x := center_x + offset_x
				var y := center_y + offset_y
				if not map.is_walkable_xy(x, y):
					continue
				cells.append(map.index(x, y))
				if cells.size() >= count:
					return cells
		radius += 1
	return cells


func _build_views() -> void:
	var environment := WorldEnvironment.new()
	var world_environment := Environment.new()
	# Cielo procedural: fuera del mapa se ve horizonte, no un vacío negro.
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.18, 0.32, 0.55)
	sky_material.sky_horizon_color = Color(0.62, 0.72, 0.82)
	sky_material.ground_bottom_color = Color(0.16, 0.20, 0.24)
	sky_material.ground_horizon_color = Color(0.55, 0.62, 0.68)
	var sky := Sky.new()
	sky.sky_material = sky_material
	world_environment.background_mode = Environment.BG_SKY
	world_environment.sky = sky
	world_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world_environment.ambient_light_color = Color(0.62, 0.66, 0.74)
	world_environment.ambient_light_energy = 1.1
	world_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.environment = world_environment
	add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -35, 0)
	sun.light_energy = 1.15
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	add_child(sun)

	terrain_view = TerrainView.new()
	add_child(terrain_view)
	terrain_view.build(map)

	units_view = UnitsView.new()
	add_child(units_view)


func _build_camera() -> void:
	rts_camera = RtsCamera.new()
	rts_camera.map_bounds = float(MAP_SIZE)
	var starts := MapGenerator.start_cells(map)
	var focus_cell := starts[0]
	rts_camera.focus = Vector3(
		float(map.cell_x(focus_cell)) + 6.0,
		0.0,
		float(map.cell_y(focus_cell)) + 6.0
	)
	add_child(rts_camera)
	rts_camera.current = true


func _process(delta: float) -> void:
	if state == null:
		return
	units_view.sync(state, delta)
	if hud != null:
		hud.update_info(_info_text())
	_elapsed += delta
	if _demo and not _demo_done and _elapsed >= 0.5:
		_demo_done = true
		_run_demo()
	if _capture_path != "" and _elapsed >= (6.0 if _demo else 3.0):
		_capture_screenshot()


func _run_demo() -> void:
	## Modo de verificación: selecciona todas las unidades propias y les da una
	## orden de movimiento, para poder comprobar el circuito completo sin manos.
	_selected.clear()
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id == PLAYER_HUMAN:
			_selected.append(entity_id)
	_selected.sort()
	units_view.set_selection(_selected)
	var origin := map.cell_at_raw(
		state.entities[_selected[0]].position.x.raw,
		state.entities[_selected[0]].position.y.raw
	)
	var target := _nearest_walkable_cell(map.index(
		clampi(map.cell_x(origin) + 14, 0, map.width - 1),
		clampi(map.cell_y(origin) + 6, 0, map.height - 1)
	))
	if target < 0:
		return
	var targets := _nearby_walkable_cells(target, _selected.size())
	for index: int in range(_selected.size()):
		var command := MoveToCommand.new()
		command.player_id = PLAYER_HUMAN
		command.entity_id = _selected[index]
		command.target_cell = targets[index % targets.size()]
		command.sequence = _sequence
		_sequence += 1
		command.tick = state.tick + COMMAND_DELAY_TICKS
		game_loop.command_queue.schedule(command, command.tick)


func _capture_screenshot() -> void:
	var path := _capture_path
	_capture_path = ""
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var error := image.save_png(path)
	if error == OK:
		print("Captura guardada en ", path)
	else:
		print("No se pudo guardar la captura: ", error)
	get_tree().quit()


func _info_text() -> String:
	return "CRONOS v%s — Fase 2: mapa y movimiento\ntick %d  |  entidades %d  |  seleccionadas %d\nsemilla %d  |  %d x %d celdas" % [
		AppConfig.VERSION,
		state.tick,
		state.alive_entity_count(),
		_selected.size(),
		MAP_SEED,
		MAP_SIZE,
		MAP_SIZE,
	]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_handle_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion and _dragging:
		var motion := event as InputEventMouseMotion
		_drag_current = motion.position
		hud.set_selection_rect(_drag_start, _drag_current, true)


func _handle_mouse_button(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = true
			_drag_start = event.position
			_drag_current = event.position
			hud.set_selection_rect(_drag_start, _drag_current, true)
		elif _dragging:
			_dragging = false
			hud.set_selection_rect(_drag_start, _drag_current, false)
			var distance := event.position.distance_to(_drag_start)
			if distance < 8.0:
				_select_at(event.position, event.shift_pressed)
			else:
				_select_in_box(Rect2(_drag_start, event.position - _drag_start).abs(), event.shift_pressed)
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		_issue_move_order(event.position)


func _select_at(screen_position: Vector2, additive: bool) -> void:
	if not additive:
		_selected.clear()
	var best_id := -1
	var best_distance := 26.0
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_alive() or entity.owner_id != PLAYER_HUMAN:
			continue
		var screen := rts_camera.unproject_position(_entity_world(entity))
		var distance := screen.distance_to(screen_position)
		if distance < best_distance:
			best_distance = distance
			best_id = entity_id
	if best_id >= 0 and not _selected.has(best_id):
		_selected.append(best_id)
	_selected.sort()
	units_view.set_selection(_selected)


func _select_in_box(rectangle: Rect2, additive: bool) -> void:
	if not additive:
		_selected.clear()
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_alive() or entity.owner_id != PLAYER_HUMAN:
			continue
		var screen := rts_camera.unproject_position(_entity_world(entity))
		if rectangle.has_point(screen) and not _selected.has(entity_id):
			_selected.append(entity_id)
	_selected.sort()
	units_view.set_selection(_selected)


func _issue_move_order(screen_position: Vector2) -> void:
	if _selected.is_empty():
		return
	var ground := _ground_point(screen_position)
	if ground.x < 0.0:
		return
	var cell := terrain_view.world_to_cell(map, ground)
	if cell < 0:
		return
	if not map.is_walkable_index(cell):
		cell = _nearest_walkable_cell(cell)
		if cell < 0:
			return
	var targets := _nearby_walkable_cells(cell, _selected.size())
	if targets.is_empty():
		return
	for index: int in range(_selected.size()):
		var entity_id: int = _selected[index]
		var command := MoveToCommand.new()
		command.player_id = PLAYER_HUMAN
		command.entity_id = entity_id
		command.target_cell = targets[index % targets.size()]
		command.sequence = _sequence
		_sequence += 1
		command.tick = state.tick + COMMAND_DELAY_TICKS
		game_loop.command_queue.schedule(command, command.tick)


func _nearest_walkable_cell(origin_cell: int) -> int:
	var origin_x := map.cell_x(origin_cell)
	var origin_y := map.cell_y(origin_cell)
	for radius: int in range(1, 12):
		for offset_y: int in range(-radius, radius + 1):
			for offset_x: int in range(-radius, radius + 1):
				if maxi(absi(offset_x), absi(offset_y)) != radius:
					continue
				var x := origin_x + offset_x
				var y := origin_y + offset_y
				if map.is_walkable_xy(x, y):
					return map.index(x, y)
	return -1


func _entity_world(entity: SimEntity) -> Vector3:
	return Vector3(
		float(entity.position.x.raw) / 1000.0,
		0.0,
		float(entity.position.y.raw) / 1000.0
	)


func _ground_point(screen_position: Vector2) -> Vector3:
	var origin := rts_camera.project_ray_origin(screen_position)
	var direction := rts_camera.project_ray_normal(screen_position)
	if absf(direction.y) < 0.0001:
		return Vector3(-1, -1, -1)
	var distance := -origin.y / direction.y
	if distance < 0.0:
		return Vector3(-1, -1, -1)
	return origin + direction * distance
