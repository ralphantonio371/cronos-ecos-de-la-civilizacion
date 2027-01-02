class_name MainScreen
extends Node3D

## Escena principal jugable. Construye el mundo a partir del mapa determinista,
## arranca la simulación y conecta la entrada del jugador con comandos.

const PLAYER_HUMAN: int = 1
const PLAYER_RIVAL: int = 2
const COMMAND_DELAY_TICKS: int = 2

var map: MapDef
## Jugador que controla esta pantalla. En red puede no ser el 1.
var human_player: int = PLAYER_HUMAN
var state: GameState
var game_loop: GameLoop
var scenery: SceneryField
var terrain_view: TerrainView
var water_view: WaterView
var fog_view: FogView
var weather: WeatherView
var audio: AudioDirector
var units_view: UnitsView
var battle_effects: BattleEffects
var rts_camera: RtsCamera
var hud: GameHud
var era_panel: EraPanel
var era_banner: EraBanner
var civ_select: CivSelectScreen
var pause_menu: PauseMenu

var _selected: Array = []
var _dragging: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _drag_current: Vector2 = Vector2.ZERO
var _sequence: int = 0
## Edificio elegido en el menú de construcción mientras se elige dónde ponerlo.
var _pending_build: StringName = &""
var _capture_path: String = ""
var _elapsed: float = 0.0
var _demo: bool = false
## Era con la que arranca la demo, para poder capturar la interfaz en cada era.
var _demo_era: int = 0
var _pause_demo: bool = false
var _demo_done: bool = false
var _last_era: int = 0
var _world_environment: Environment
var _sun: DirectionalLight3D
var _civ_chosen: bool = false
## Configuración y mundo local ya construidos, reutilizados al crear el bucle.
var local_config: Dictionary = {}
var _local_built: Dictionary = {}
## Solo la partida rápida graba sus órdenes para poder guardar una repetición.
var _recording_local: bool = false
var _recorded_commands: Array = []
var last_replay_error: StringName = &""


func _ready() -> void:
	_parse_capture_argument()
	GameSettings.apply_saved()
	_build_world()
	_recording_local = not local_config.is_empty()
	_build_simulation()
	_build_views()
	_build_camera()
	hud = GameHud.new()
	add_child(hud)
	hud.update_info(_info_text())
	hud.setup_minimap(map, state, human_player, rts_camera)
	era_banner = EraBanner.new()
	hud.add_child(era_banner)
	era_panel = EraPanel.new()
	hud.add_child(era_panel)
	era_panel.setup(state, human_player)
	audio = AudioDirector.new()
	add_child(audio)
	audio.setup(_human_era())
	era_panel.advance_requested.connect(_on_advance_era_requested)
	era_panel.cancel_requested.connect(_on_cancel_era_requested)
	era_panel.research_requested.connect(_on_research_requested)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.visible = false
	pause_menu.resume_requested.connect(_on_resume_requested)
	hud.command_card.setup(state, human_player)
	hud.command_card.train_requested.connect(_train_unit)
	hud.build_menu.setup(state, human_player)
	hud.build_menu.build_requested.connect(_on_build_requested)
	pause_menu.menu_requested.connect(_on_menu_requested)
	pause_menu.save_replay_requested.connect(_on_save_replay_requested)
	pause_menu.set_replay_available(_recording_local)
	var human := state.get_player(human_player)
	if human != null:
		_last_era = human.era
	_setup_civilization()


func _setup_civilization() -> void:
	# La simulación no arranca hasta que hay civilización: sus bonificaciones y
	# su límite de eras forman parte del estado inicial. En demo se elige sola
	# para que la captura muestre una partida en marcha.
	if _demo:
		_apply_civilization(&"egipcios")
		return
	game_loop.process_mode = Node.PROCESS_MODE_DISABLED
	civ_select = CivSelectScreen.new()
	add_child(civ_select)
	civ_select.civ_selected.connect(_apply_civilization)


func _apply_civilization(civ_id: StringName) -> void:
	if _civ_chosen:
		return
	var human := state.get_player(human_player)
	if human == null:
		return
	_civ_chosen = true
	human.civilization = civ_id
	human.tech_version += 1
	if not local_config.is_empty():
		local_config[&"human_civ"] = civ_id
		local_config[&"human_tech_version"] = human.tech_version
	game_loop.process_mode = Node.PROCESS_MODE_INHERIT
	if civ_select != null:
		civ_select.queue_free()
		civ_select = null
	if era_panel != null:
		era_panel.set_civilization(civ_id)
	var civ := GameData.civilization(civ_id)
	if civ != null and era_banner != null:
		era_banner.announce(Locale.t(&"main.civ_announce", [civ.localized_name()]))


func _parse_capture_argument() -> void:
	## Los argumentos de usuario van después de `--`; con `get_cmdline_args` no
	## llegan y la captura y la demo nunca se activaban.
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--captura="):
			_capture_path = argument.substr("--captura=".length())
		elif argument == "--demo":
			_demo = true
		elif argument == "--pausa-demo":
			_pause_demo = true
		elif argument.begins_with("--era="):
			_demo_era = int(argument.trim_prefix("--era="))


func _build_world() -> void:
	local_config = LocalMatchBuilder.default_config()
	local_config[&"human_player"] = human_player
	_local_built = LocalMatchBuilder.build(local_config)
	map = _local_built[&"map"]


func _build_simulation() -> void:
	state = _local_built[&"state"]
	_local_built = {}
	game_loop = GameLoop.new()
	add_child(game_loop)
	game_loop.setup(state)
	game_loop.add_system(MovementSystem.new())
	game_loop.add_system(GatherSystem.new())
	game_loop.add_system(ProductionSystem.new())
	game_loop.add_system(CombatSystem.new())
	game_loop.add_system(VisionSystem.new())
	game_loop.add_system(EraSystem.new())
	game_loop.add_system(ResearchSystem.new())


func _nearby_walkable_cells(center_cell: int, count: int) -> Array:
	return LocalMatchBuilder.nearby_walkable_cells(map, center_cell, count)


func _build_views() -> void:
	var environment := WorldEnvironment.new()
	var world_environment := Environment.new()
	_world_environment = world_environment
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
	var gfx_preset := GameSettings.graphics_preset_index()
	GraphicsQuality.apply_to_environment(world_environment, gfx_preset)
	GraphicsQuality.apply_to_viewport(get_viewport(), gfx_preset)
	environment.environment = world_environment
	add_child(environment)

	var sun := DirectionalLight3D.new()
	_sun = sun
	sun.rotation_degrees = Vector3(-58, -35, 0)
	sun.light_energy = 1.15
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	GraphicsQuality.apply_to_light(sun, gfx_preset)
	add_child(sun)

	terrain_view = TerrainView.new()
	add_child(terrain_view)
	terrain_view.build(map, gfx_preset)

	# Lámina de agua sobre las celdas de agua del mapa, con ola y espuma.
	water_view = WaterView.new()
	add_child(water_view)
	water_view.build(map, gfx_preset)

	# Decoración del terreno en MultiMesh: matas y piedras en dos llamadas de
	# dibujo, con posiciones que salen del mapa y no del azar global.
	scenery = SceneryField.new()
	add_child(scenery)
	var vegetation_density := float(GraphicsQuality.preset_spec(gfx_preset)[&"vegetation_density"])
	scenery.apply_graphics_preset(gfx_preset)
	scenery.setup(map, _human_era(), map.width * 31 + map.height, vegetation_density)

	units_view = UnitsView.new()
	units_view.human_player = human_player
	add_child(units_view)

	# Efectos de batalla: leen el estado y dibujan polvo, flechas, fuego, humo y
	# las huellas del suelo. No escriben nada en la simulación (paso S8 de la
	# fase 14); el registro que decide qué se ve va por dentro.
	battle_effects = BattleEffects.new()
	add_child(battle_effects)
	battle_effects.setup(state, gfx_preset)

	fog_view = FogView.new()
	add_child(fog_view)
	fog_view.setup(map, human_player)

	weather = WeatherView.new()
	add_child(weather)
	weather.setup(sun, world_environment, _human_era(), gfx_preset)


func _build_camera() -> void:
	## La cámara se ajusta al mapa que se está jugando, que en red puede no ser el
	## local, y arranca sobre el centro urbano del jugador humano.
	rts_camera = RtsCamera.new()
	rts_camera.map_bounds = float(maxi(map.width, map.height))
	rts_camera.focus = _camera_focus()
	add_child(rts_camera)
	rts_camera.current = true


func _camera_focus() -> Vector3:
	var entity_id := _first_owned_entity(human_player, true)
	if entity_id == 0:
		entity_id = _first_owned_entity(human_player, false)
	if entity_id != 0:
		var entity: SimEntity = state.entities[entity_id]
		return Vector3(
			float(entity.position.x.raw) / 1000.0,
			0.0,
			float(entity.position.y.raw) / 1000.0
		)
	var starts := MapGenerator.start_cells(map)
	if starts.is_empty():
		return Vector3.ZERO
	var focus_cell := starts[0]
	return Vector3(
		float(map.cell_x(focus_cell)) + 6.0,
		0.0,
		float(map.cell_y(focus_cell)) + 6.0
	)


func _first_owned_entity(player_id: int, buildings_only: bool) -> int:
	## Primera entidad viva del jugador, con preferencia por un edificio: es el
	## punto estable donde debe abrirse la vista al empezar.
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id != player_id:
			continue
		if buildings_only and not entity.is_building:
			continue
		return entity_id
	return 0


func _process(delta: float) -> void:
	if state == null:
		return
	units_view.sync(state, delta)
	if battle_effects != null:
		battle_effects.update_from_state(state, delta)
	if fog_view != null:
		fog_view.update_from(state)
	if water_view != null:
		water_view.update_from_tick(state.tick)
	if scenery != null:
		scenery.update_wind_from_tick(state.tick)
	if weather != null:
		weather.set_era(_human_era())
		weather.update_from_tick(state.tick)
	if audio != null:
		audio.set_era(_human_era())
		audio.update_from({&"era": _human_era(), &"population": _human_population(),
			&"in_combat": _human_in_combat(), &"paused": _is_paused()})
	_prune_selection()
	if hud != null:
		hud.update_info(_info_text())
		hud.update_selection(_selected, state)
		hud.update_resources(state.get_player(human_player))
		hud.command_card.update_from(state, _selected)
		hud.build_menu.update_from(state, _selected)
	if era_panel != null:
		era_panel.update_from()
	_announce_era_change()
	_elapsed += delta
	if _pause_demo and not _demo_done and _elapsed >= 0.3:
		_demo_done = true
		_toggle_pause()
	if _demo and not _demo_done and _elapsed >= 0.5:
		_demo_done = true
		_run_demo()
	if _capture_path != "" and _elapsed >= (6.0 if _demo else 3.0):
		_capture_screenshot()


func _human_population() -> int:
	var human := state.get_player(human_player) if state != null else null
	return human.population_used if human != null else 0


func _human_in_combat() -> bool:
	## Se considera combate cuando alguna entidad del jugador tiene un objetivo
	## de ataque asignado. Es una lectura del estado, no un cronómetro.
	if state == null:
		return false
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id == human_player and entity.attack_target_id != 0:
			return true
	return false


func _is_paused() -> bool:
	return game_loop != null and game_loop.process_mode == Node.PROCESS_MODE_DISABLED


func _human_era() -> int:
	## Era del jugador humano, que es la que manda en el clima visible.
	var human := state.get_player(human_player) if state != null else null
	return human.era if human != null else 1


func _announce_era_change() -> void:
	var human := state.get_player(human_player)
	if human == null or era_banner == null:
		return
	if human.era == _last_era:
		return
	_last_era = human.era
	var era_def := GameData.era(human.era)
	var name := era_def.localized_name() if era_def != null else Locale.t(&"main.era_fallback", [human.era])
	era_banner.announce(Locale.t(&"main.era_announce", [human.era, name]), human.era)


func _find_power_building(player_id: int, required: StringName) -> int:
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id != player_id or not entity.is_building or not entity.is_alive():
			continue
		if entity.type_id == required:
			return entity_id
	return 0


func _on_advance_era_requested() -> void:
	var human := state.get_player(human_player)
	if human == null:
		return
	var era_def := GameData.era(human.era)
	if era_def == null:
		return
	var building_id := _find_power_building(human_player, era_def.required_building)
	var command := AdvanceEraCommand.new()
	command.player_id = human_player
	command.building_id = building_id
	command.sequence = _sequence
	_sequence += 1
	command.tick = state.tick + COMMAND_DELAY_TICKS
	_dispatch(command)


func _on_cancel_era_requested() -> void:
	var command := CancelEraCommand.new()
	command.player_id = human_player
	command.sequence = _sequence
	_sequence += 1
	command.tick = state.tick + COMMAND_DELAY_TICKS
	_dispatch(command)


func _on_research_requested(tech_id: StringName) -> void:
	var command := ResearchTechCommand.new()
	command.player_id = human_player
	command.tech_id = tech_id
	command.sequence = _sequence
	_sequence += 1
	command.tick = state.tick + COMMAND_DELAY_TICKS
	_dispatch(command)


func _run_demo() -> void:
	## Modo de verificación: selecciona todas las unidades propias y les da una
	## orden de movimiento, para poder comprobar el circuito completo sin manos.
	_selected.clear()
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id == human_player:
			_selected.append(entity_id)
	_selected.sort()
	units_view.set_selection(_selected)
	if hud != null and hud.minimap != null:
		# Marca de demostración para comprobar el dibujo del ping en la captura.
		hud.minimap.add_ping(human_player, 40, 46, 0, 12000)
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
		command.player_id = human_player
		command.entity_id = _selected[index]
		command.target_cell = targets[index % targets.size()]
		command.sequence = _sequence
		_sequence += 1
		command.tick = state.tick + COMMAND_DELAY_TICKS
		_dispatch(command)
	_demo_start_economy()
	_demo_start_era()


func _demo_start_era() -> void:
	## La demo también ejercita el panel de era: recursos de sobra, una
	## investigación y el avance de era, para que la captura los muestre.
	var human := state.get_player(human_player)
	if human == null:
		return
	for key: StringName in PlayerState.RESOURCE_KEYS:
		human.set_resource(key, 5000)
	if _demo_era > 0:
		## La captura por era fija la era del jugador humano directamente, igual
		## que hace el constructor de campaña, en vez de esperar a que la
		## simulación avance sola. No se pide investigar ni avanzar: esas
		## órdenes serían de otra era y la simulación las rechazaría.
		human.era = clampi(_demo_era, 1, GameData.max_era())
		human.tech_version += 1
		return
	_on_research_requested(&"fuego_controlado")
	_on_advance_era_requested()


func _demo_start_economy() -> void:
	## En la demo también se manda a recolectar, para ver la economía en marcha.
	var wood_node := _first_resource_node(&"wood")
	if wood_node == null:
		return
	var assigned := 0
	for entity_id: int in _selected:
		var entity: SimEntity = state.entities[entity_id]
		if entity.is_building or entity.carry_capacity <= 0:
			continue
		var command := GatherCommand.new()
		command.player_id = human_player
		command.entity_id = entity_id
		command.target_id = wood_node.id
		command.sequence = _sequence
		_sequence += 1
		command.tick = state.tick + COMMAND_DELAY_TICKS
		_dispatch(command)
		assigned += 1
		if assigned >= 3:
			return


func _first_resource_node(kind: StringName) -> SimEntity:
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.resource_kind == kind and entity.resource_amount > 0:
			return entity
	return null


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
	var player := state.get_player(human_player)
	var civ_line := Locale.t(&"main.no_civ")
	if player != null:
		var civ := GameData.civilization(player.civilization)
		if civ != null:
			civ_line = "%s — %s" % [civ.localized_name(), civ.localized_epithet()]
			if player.legacy_active:
				civ_line += Locale.t(&"main.legacy_active")
	return Locale.t(&"main.info_overlay", [
		AppConfig.VERSION,
		civ_line,
		state.tick,
		state.alive_entity_count(),
		_selected.size(),
	])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo:
			if InputMap.has_action(&"pause_menu") and event.is_action_pressed(&"pause_menu"):
				_toggle_pause()
				return
			if InputMap.has_action(&"mark") and event.is_action_pressed(&"mark"):
				_mark_under_mouse()
				return
			match key_event.keycode:
				KEY_A:
					_train_villager()
				KEY_S:
					_train_unit(&"guerrero")
				KEY_D:
					_train_unit(&"arquero")
				KEY_F:
					_train_unit(&"lancero")
				KEY_U:
					_unload_selected()
		return
	if event is InputEventMouseButton:
		_handle_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion and _dragging:
		var motion := event as InputEventMouseMotion
		_drag_current = motion.position
		hud.set_selection_rect(_drag_start, _drag_current, true)


func _on_build_requested(building_id: StringName) -> void:
	## Entra en modo colocación: el edificio se elige en el menú y el sitio, en el
	## mapa. El comando solo se crea cuando el jugador hace clic.
	var definition := GameData.building(building_id)
	if definition == null:
		return
	_pending_build = building_id
	hud.update_info(Locale.t(&"build.place_hint", [definition.localized_name()]))


func _cancel_pending_build() -> void:
	if _pending_build == &"":
		return
	_pending_build = &""
	if hud != null:
		hud.update_info(_info_text())


func _place_pending_build(screen_position: Vector2) -> void:
	if _pending_build == &"":
		return
	var ground := _ground_point(screen_position)
	if ground.x < 0.0:
		_cancel_pending_build()
		return
	var cell := map.cell_at_raw(int(ground.x * 1000.0), int(ground.z * 1000.0))
	if cell < 0:
		_cancel_pending_build()
		return
	var command := BuildCommand.new()
	command.player_id = human_player
	command.building_id = _pending_build
	command.cell_x = map.cell_x(cell)
	command.cell_y = map.cell_y(cell)
	command.sequence = _sequence
	_sequence += 1
	command.tick = state.tick + COMMAND_DELAY_TICKS
	## La comprobación definitiva la hace la simulación al ejecutar el comando;
	## aquí solo se avisa de que la orden salió.
	var definition := GameData.building(_pending_build)
	_dispatch(command)
	if hud != null and definition != null:
		hud.update_info(Locale.t(&"build.started", [definition.localized_name()]))
	_pending_build = &""


func _dispatch(command: GameCommand) -> void:
	## Único punto por el que salen las órdenes del jugador. La partida local las
	## encola en el bucle; la partida en red lo sustituye para enviarlas por la
	## sesión de bloqueo.
	if _recording_local:
		_recorded_commands.append(command)
	game_loop.command_queue.schedule(command, command.tick)


func _on_save_replay_requested() -> void:
	if pause_menu == null:
		return
	var file_path := _new_replay_path()
	if save_local_replay(file_path):
		pause_menu.show_replay_saved(file_path.get_file())
	else:
		pause_menu.show_replay_error(Locale.t(last_replay_error))


func _new_replay_path() -> String:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	return ReplayDocument.DEFAULT_DIRECTORY.path_join("partida_%s.crn" % stamp)


func save_local_replay(file_path: String) -> bool:
	## Guarda el estado alcanzado y todas las órdenes locales. La repetición no
	## contiene posiciones: al abrirla se reconstruye y se reejecuta igual.
	last_replay_error = &""
	if not _recording_local or state == null or map == null:
		last_replay_error = &"replay.error.load"
		return false
	## Las órdenes con tick futuro siguen en la cola y todavía no forman parte
	## del estado guardado. Incluirlas haría que el documento se rechazase o que
	## la repetición intentara ejecutar órdenes que la partida original no aplicó.
	var executed: Array = []
	for command: GameCommand in _recorded_commands:
		if command.tick < state.tick:
			executed.append(command)
	var document := ReplayDocument.create(
		&"local",
		LocalMatchBuilder.encode_config(local_config),
		map.checksum,
		GameLoop.TICK_RATE,
		state.tick,
		state.compute_hash(),
		executed
	)
	if document.last_error != &"":
		last_replay_error = document.last_error
		return false
	if not document.save_to(file_path):
		last_replay_error = document.last_error
		return false
	return true


func _toggle_pause() -> void:
	## La pausa detiene el bucle de simulación sin tocar el estado ni el reloj
	## determinista: al reanudar, la partida continúa exactamente igual.
	if pause_menu == null or game_loop == null:
		return
	if pause_menu.visible:
		_on_resume_requested()
		return
	pause_menu.visible = true
	game_loop.process_mode = Node.PROCESS_MODE_DISABLED


func _on_resume_requested() -> void:
	if pause_menu != null:
		pause_menu.visible = false
	if game_loop != null:
		game_loop.process_mode = Node.PROCESS_MODE_INHERIT


func _on_menu_requested() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _mark_under_mouse() -> void:
	## Marca sobre el mapa para señalar algo al equipo. No crea comandos: solo
	## dibuja un aviso temporal en el minimapa.
	if map == null or hud == null or hud.minimap == null:
		return
	var ground := _ground_point(get_viewport().get_mouse_position())
	if ground.x < 0.0:
		return
	var cell := map.cell_at_raw(int(ground.x * 1000.0), int(ground.z * 1000.0))
	hud.minimap.add_ping(human_player, map.cell_x(cell), map.cell_y(cell), 0)


func _handle_mouse_button(event: InputEventMouseButton) -> void:
	if _pending_build != &"" and event.pressed:
		## Mientras se coloca un edificio, el clic izquierdo construye y el derecho
		## cancela: no se selecciona ni se mueven unidades por accidente.
		if event.button_index == MOUSE_BUTTON_LEFT:
			_place_pending_build(event.position)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_cancel_pending_build()
		return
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
		_issue_right_click(event.position)


func _select_at(screen_position: Vector2, additive: bool) -> void:
	if not additive:
		_selected.clear()
	var best_id := -1
	var best_distance := 26.0
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_alive() or entity.owner_id != human_player:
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
	if audio != null and not _selected.is_empty():
		audio.play_sfx(&"seleccion")
	if hud != null and hud.minimap != null:
		# Marca de demostración para comprobar el dibujo del ping en la captura.
		hud.minimap.add_ping(human_player, 40, 46, 0, 12000)


func _select_in_box(rectangle: Rect2, additive: bool) -> void:
	if not additive:
		_selected.clear()
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_alive() or entity.owner_id != human_player:
			continue
		var screen := rts_camera.unproject_position(_entity_world(entity))
		if rectangle.has_point(screen) and not _selected.has(entity_id):
			_selected.append(entity_id)
	_selected.sort()
	units_view.set_selection(_selected)
	if audio != null and not _selected.is_empty():
		audio.play_sfx(&"seleccion")
	if hud != null and hud.minimap != null:
		# Marca de demostración para comprobar el dibujo del ping en la captura.
		hud.minimap.add_ping(human_player, 40, 46, 0, 12000)


func _issue_right_click(screen_position: Vector2) -> void:
	## Clic derecho sobre un recurso manda recolectar; sobre una nave propia, subir
	## a bordo; sobre el enemigo, atacar; sobre el suelo, mover.
	_prune_selection()
	var ground := _ground_point(screen_position)
	if ground.x >= 0.0:
		var target := _entity_at_world(ground)
		if target != null and target.resource_kind != &"" and target.resource_amount > 0:
			_issue_gather_orders(target)
			return
		if target != null and target.owner_id == human_player and target.transport_capacity > 0:
			if _issue_load_orders(target):
				return
		if target != null and target.owner_id != human_player and target.owner_id != 0:
			_issue_attack_orders(target)
			return
	_issue_move_order(screen_position)


func _entity_at_world(point: Vector3) -> SimEntity:
	## Entidad más cercana al punto del mundo, con un margen según su tamaño.
	var best: SimEntity = null
	var best_distance := 0.0
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_alive():
			continue
		var reach := maxf(float(entity.radius_raw) / 1000.0, 0.9)
		var distance := point.distance_to(_entity_world(entity))
		if distance > reach:
			continue
		if best == null or distance < best_distance:
			best = entity
			best_distance = distance
	return best


func _issue_gather_orders(target: SimEntity) -> void:
	if _selected.is_empty():
		return
	var issued := 0
	for entity_id: int in _selected:
		var entity: SimEntity = state.entities[entity_id]
		if entity.is_building or entity.carry_capacity <= 0:
			continue
		var command := GatherCommand.new()
		command.player_id = human_player
		command.entity_id = entity_id
		command.target_id = target.id
		command.sequence = _sequence
		_sequence += 1
		command.tick = state.tick + COMMAND_DELAY_TICKS
		_dispatch(command)
		issued += 1
	if issued == 0:
		return


func _issue_attack_orders(target: SimEntity) -> void:
	if _selected.is_empty():
		return
	for entity_id: int in _selected:
		var entity: SimEntity = state.entities[entity_id]
		if entity.is_building or entity.attack <= 0:
			continue
		var command := AttackCommand.new()
		command.player_id = human_player
		command.entity_id = entity_id
		command.target_id = target.id
		command.sequence = _sequence
		_sequence += 1
		command.tick = state.tick + COMMAND_DELAY_TICKS
		_dispatch(command)


func _issue_load_orders(transport: SimEntity) -> bool:
	## Clic derecho sobre una nave propia: sube las tropas seleccionadas que estén
	## pegadas a ella y tengan sitio. El resto de la selección no cambia (docs/31 §8).
	var issued := 0
	for entity_id: int in _selected:
		if state.cargo_count(transport.id) + issued >= TransportRules.capacity_of(state, transport):
			break
		var entity: SimEntity = state.entities.get(entity_id, null)
		if entity == null or entity.id == transport.id or entity.owner_id != human_player:
			continue
		if not TransportRules.can_load(state, transport, entity):
			continue
		var command := LoadUnitCommand.new()
		command.player_id = human_player
		command.entity_id = transport.id
		command.target_id = entity.id
		command.sequence = _sequence
		_sequence += 1
		command.tick = state.tick + COMMAND_DELAY_TICKS
		_dispatch(command)
		issued += 1
	return issued > 0


func _unload_selected() -> void:
	## Tecla U: baja toda la carga de las naves propias seleccionadas (docs/31 §8).
	_prune_selection()
	for entity_id: int in _selected:
		var transport: SimEntity = state.entities.get(entity_id, null)
		if transport == null or transport.owner_id != human_player or transport.transport_capacity <= 0:
			continue
		if TransportRules.plan_unload(state, transport, 0).is_empty():
			continue
		var command := UnloadUnitCommand.new()
		command.player_id = human_player
		command.entity_id = transport.id
		command.target_id = 0
		command.sequence = _sequence
		_sequence += 1
		command.tick = state.tick + COMMAND_DELAY_TICKS
		_dispatch(command)


func _prune_selection() -> void:
	## Quita de la selección las unidades que ya no están en el mapa: muertas o
	## embarcadas en una nave. Así ninguna orden toca una entidad que no existe.
	var kept: Array = []
	for entity_id: int in _selected:
		if state.entities.has(entity_id):
			kept.append(entity_id)
	if kept.size() == _selected.size():
		return
	_selected = kept
	units_view.set_selection(_selected)


func _train_villager() -> void:
	_train_unit(&"aldeano")


func _train_unit(unit_id: StringName) -> void:
	## Entrena una unidad en el primer edificio propio seleccionado.
	for entity_id: int in _selected:
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_building or entity.owner_id != human_player:
			continue
		var definition: BuildingDef = GameData.building(entity.type_id)
		if definition == null or not definition.trains.has(unit_id):
			continue
		var command := TrainUnitCommand.new()
		command.player_id = human_player
		command.building_id = entity_id
		command.unit_id = unit_id
		command.sequence = _sequence
		_sequence += 1
		command.tick = state.tick + COMMAND_DELAY_TICKS
		_dispatch(command)
		return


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
		command.player_id = human_player
		command.entity_id = entity_id
		command.target_cell = targets[index % targets.size()]
		command.sequence = _sequence
		_sequence += 1
		command.tick = state.tick + COMMAND_DELAY_TICKS
		_dispatch(command)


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
