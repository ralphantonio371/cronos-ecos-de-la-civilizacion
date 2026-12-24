extends SceneTree

## Auditoría de cierre de la fase 11. No sustituye a las pruebas unitarias: mide de
## punta a punta lo que solo se puede afirmar mirando los datos y los sistemas
## juntos, sobre las misiones reales del repositorio.
##
## Mide:
##   - que la cadena de campaña y la del tutorial se puedan recorrer enteras desde
##     la primera misión hasta la última siguiendo los prerrequisitos;
##   - que cada misión y cada escenario construyan una partida y que dos
##     construcciones separadas den el mismo hash de estado;
##   - que todos los tipos de condición de objetivo usados estén entre los que el
##     catálogo declara;
##   - que un mapa del editor sobreviva a guardar y cargar sin cambiar.
##
## Uso:
##   godot --headless --path . --script res://scripts/tools/audit_campaign.gd
##
## Devuelve 0 si todo cumple y 1 si algo falla.

const AUDIT_MAP_PATH := "user://audit_campaign_map.json"

var _problems: Array[String] = []
var _builds: int = 0


func _init() -> void:
	print("Auditoría de cierre de la fase 11")
	_audit_catalog("Campaña", CampaignData.missions(), CampaignData.errors())
	_audit_catalog("Tutorial", CampaignData.tutorial_missions(), CampaignData.tutorial_errors())
	_audit_editor()
	print("")
	print("Construcciones de partida verificadas: %d" % _builds)
	if _problems.is_empty():
		print("RESULTADO: OK — campaña, tutorial y editor cumplen lo medido")
		quit(0)
		return
	print("RESULTADO: %d problemas" % _problems.size())
	for problem: String in _problems:
		print("  [FALLO] " + problem)
	quit(1)


func _audit_catalog(label: String, missions: Array, errors: PackedStringArray) -> void:
	print("")
	print("%s: %d misiones" % [label, missions.size()])
	if not errors.is_empty():
		_problems.append("%s: los datos no validan (%s)" % [label, ", ".join(errors)])
	var reached := _chain_reach(missions)
	print("  alcanzables desde la primera: %d de %d" % [reached, missions.size()])
	if reached < missions.size():
		_problems.append("%s: la cadena de prerrequisitos no alcanza %d misión(es)"
			% [label, missions.size() - reached])
	for mission: CampaignMissionDef in missions:
		_audit_mission(label, mission)
	_audit_objective_kinds(label, missions)


## Cuántas misiones se alcanzan partiendo de la primera y siguiendo `requires`.
func _chain_reach(missions: Array) -> int:
	if missions.is_empty():
		return 0
	var by_id := {}
	for mission: CampaignMissionDef in missions:
		by_id[mission.id] = mission
	var reached := {}
	var pending: Array[StringName] = [(missions[0] as CampaignMissionDef).id]
	while not pending.is_empty():
		var current: StringName = pending.pop_back()
		if reached.has(current):
			continue
		reached[current] = true
		for mission: CampaignMissionDef in missions:
			if mission.requires.has(current):
				pending.append(mission.id)
	return reached.size()


func _audit_mission(label: String, mission: CampaignMissionDef) -> void:
	var first := CampaignMatchBuilder.build(mission)
	_builds += 1
	if first.is_empty():
		_problems.append("%s: la misión «%s» no construye una partida" % [label, mission.id])
		return
	var second := CampaignMatchBuilder.build(mission)
	_builds += 1
	if second.is_empty():
		_problems.append("%s: la misión «%s» no construye una partida la segunda vez"
			% [label, mission.id])
		return
	var hash_a: int = (first[&"state"] as GameState).compute_hash()
	var hash_b: int = (second[&"state"] as GameState).compute_hash()
	if hash_a != hash_b:
		_problems.append("%s: la misión «%s» no es determinista (%d != %d)"
			% [label, mission.id, hash_a, hash_b])


func _audit_objective_kinds(label: String, missions: Array) -> void:
	var used := {}
	for mission: CampaignMissionDef in missions:
		for objective: Dictionary in mission.objectives:
			var condition: Dictionary = objective.get(&"condition", {})
			used[String(condition.get(&"kind", &""))] = true
	var unknown: Array[String] = []
	for kind: String in used.keys():
		if not CampaignMissionDef.OBJECTIVE_KINDS.has(StringName(kind)):
			unknown.append(kind)
	print("  tipos de objetivo usados: %d" % used.size())
	if not unknown.is_empty():
		_problems.append("%s: tipos de objetivo desconocidos: %s"
			% [label, ", ".join(unknown)])


func _audit_editor() -> void:
	print("")
	print("Editor de mapas")
	var document := MapEditorDocument.from_generated(64, 64, 7)
	var errors := document.validate()
	if not errors.is_empty():
		_problems.append("Editor: el mapa generado no valida (%s)" % ", ".join(errors))
		return
	var before := document.to_dict()
	if not document.save_to(AUDIT_MAP_PATH):
		_problems.append("Editor: no se pudo guardar el mapa de auditoría")
		return
	var loaded := MapEditorDocument.load_from(AUDIT_MAP_PATH)
	if loaded == null:
		_problems.append("Editor: no se pudo cargar el mapa guardado")
		return
	var after := loaded.to_dict()
	var same := JSON.stringify(before) == JSON.stringify(after)
	print("  guardar y cargar devuelve el mismo mapa: %s" % ["sí" if same else "no"])
	if not same:
		_problems.append("Editor: guardar y cargar cambia el mapa")
	var map_def := loaded.to_map_def()
	print("  mapa convertido: %dx%d, %d celdas, %d puntos de inicio"
		% [map_def.width, map_def.height, map_def.cell_count(), loaded.start_cells.size()])
	if map_def.width != document.width or map_def.height != document.height:
		_problems.append("Editor: el mapa convertido no conserva el tamaño")
	if loaded.start_cells.is_empty():
		_problems.append("Editor: el mapa cargado no tiene puntos de inicio")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(AUDIT_MAP_PATH))
