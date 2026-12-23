class_name CampaignMissionScreen
extends MainScreen

## Partida de campaña. Reutiliza toda la presentación y el controlador local, y
## solo sustituye el mundo, los jugadores y el arranque de la simulación por los
## datos de la misión. Los objetivos se evalúan sobre el estado determinista en
## cada tick; la presentación no decide si se gana o se pierde.

const CAMPAIGN_SCENE: String = "res://scenes/campaign/campaign.tscn"
const TUTORIAL_SCENE: String = "res://scenes/tutorial/tutorial.tscn"
const CAMPAIGN_MISSION_SCENE: String = "res://scenes/campaign/campaign_mission.tscn"

var mission: CampaignMissionDef
var runtime: CampaignRuntime
var progress: CampaignProgress
var objectives_panel: CampaignObjectivesPanel
var result_panel: CampaignResultPanel
var ai_brains: Array = []

var _built: Dictionary = {}
var _finished: bool = false


func _ready() -> void:
	var mission_id := CampaignLauncher.take()
	mission = CampaignData.mission(mission_id) if mission_id != &"" else null
	if mission == null:
		get_tree().change_scene_to_file(CAMPAIGN_SCENE)
		return
	_built = CampaignMatchBuilder.build(mission)
	if _built.is_empty():
		push_warning("Campaña: no se pudo construir la misión %s" % mission.id)
		get_tree().change_scene_to_file(_selection_scene())
		return
	human_player = int(_built[&"human_player"])
	runtime = CampaignRuntime.new(mission, human_player)
	progress = CampaignProgress.load_from(
		CampaignProgress.TUTORIAL_FILE_PATH
		if mission.mode == &"tutorial"
		else CampaignProgress.FILE_PATH
	)
	super._ready()
	objectives_panel = CampaignObjectivesPanel.new()
	## Se cuelga del HUD para compartir su lienzo y quedar por encima del mundo 3D.
	hud.add_child(objectives_panel)
	objectives_panel.setup(mission, runtime)
	objectives_panel.update_from(state)


func _build_world() -> void:
	map = _built[&"map"] as MapDef


func _build_simulation() -> void:
	state = _built[&"state"] as GameState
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
	game_loop.tick_advanced.connect(_on_tick_advanced)
	for player_def: Dictionary in mission.players:
		if not bool(player_def.get(&"ai", false)):
			continue
		var brain := AIPlayer.new()
		if brain.setup(int(player_def.get(&"id", 0)), player_def.get(&"difficulty", &"")):
			ai_brains.append(brain)


func _setup_civilization() -> void:
	## La civilización viene fijada por la misión, igual que en red: no hay
	## selector y la simulación puede arrancar en cuanto la pantalla está lista.
	_civ_chosen = true
	var player := state.get_player(human_player)
	if player != null and era_panel != null:
		era_panel.set_civilization(player.civilization)
	if era_banner != null:
		era_banner.announce(Locale.t(mission.title_key))


func _on_tick_advanced(_tick: int) -> void:
	if _finished or runtime == null:
		return
	runtime.evaluate(state)
	if objectives_panel != null:
		objectives_panel.update_from(state)
	if runtime.result != CampaignRuntime.NONE:
		_finish_mission()
		return
	for brain: AIPlayer in ai_brains:
		for command: GameCommand in brain.think(state):
			game_loop.command_queue.schedule(command, command.tick)


func _finish_mission() -> void:
	if _finished:
		return
	_finished = true
	if game_loop != null:
		game_loop.process_mode = Node.PROCESS_MODE_DISABLED
	var save_failed := false
	if runtime.result == CampaignRuntime.VICTORY:
		progress.mark_completed(mission.id)
		save_failed = not progress.save_to()
	result_panel = CampaignResultPanel.new()
	add_child(result_panel)
	result_panel.setup(runtime.result, mission, runtime, save_failed)
	result_panel.retry_requested.connect(_retry_mission)
	result_panel.campaign_requested.connect(_return_to_campaign)


func _retry_mission() -> void:
	CampaignLauncher.offer(mission.id)
	get_tree().change_scene_to_file(CAMPAIGN_MISSION_SCENE)


func _return_to_campaign() -> void:
	get_tree().change_scene_to_file(_selection_scene())


func _selection_scene() -> String:
	return TUTORIAL_SCENE if mission != null and mission.mode == &"tutorial" else CAMPAIGN_SCENE


func _on_menu_requested() -> void:
	## En campaña y tutorial, salir de la pausa devuelve a la selección de misión;
	## el menú principal sigue a un botón de distancia desde allí.
	get_tree().change_scene_to_file(_selection_scene())


func objective_row_count() -> int:
	return objectives_panel.row_count() if objectives_panel != null else 0
