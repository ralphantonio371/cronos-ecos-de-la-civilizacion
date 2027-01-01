class_name UnitsView
extends Node3D

## Sincroniza las entidades de simulación con sus vistas. Crea y destruye
## nodos según aparezcan o desaparezcan entidades.

const TEAM_COLORS := {
	1: Color(0.30, 0.52, 0.95),
	2: Color(0.90, 0.32, 0.28),
	3: Color(0.35, 0.80, 0.42),
	4: Color(0.85, 0.78, 0.25),
}

var _views: Dictionary = {}
var _selected: Dictionary = {}
var human_player: int = 1


func sync(state: GameState, delta: float) -> void:
	var seen := {}
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_alive():
			continue
		seen[entity_id] = true
		var view: UnitView = _views.get(entity_id, null)
		if view == null:
			view = _create_view(entity, state)
		if view == null:
			continue
		_apply_era_style(view, state, entity)
		view.update_from(entity, delta, state.tick)
		view.set_selected(_selected.has(entity_id))
		view.visible = entity.owner_id == human_player or _is_visible(state, entity)
	for entity_id: int in _views.keys():
		if not seen.has(entity_id):
			var stale: UnitView = _views[entity_id]
			stale.queue_free()
			_views.erase(entity_id)


func _is_visible(state: GameState, entity: SimEntity) -> bool:
	var cell := state.map.cell_at_raw(entity.position.x.raw, entity.position.y.raw)
	return state.is_visible_to(human_player, cell)


func _create_view(entity: SimEntity, state: GameState) -> UnitView:
	var view := UnitView.new()
	view.entity_id = entity.id
	var color: Color = TEAM_COLORS.get(entity.owner_id, Color.WHITE)
	if entity.is_building:
		var definition: BuildingDef = GameData.building(entity.type_id)
		view.setup_building(color, definition.footprint if definition != null else 4)
	elif entity.resource_kind != &"":
		view.setup_resource(entity.resource_kind)
	else:
		view.setup(color)
	_apply_era_style(view, state, entity)
	view.position = Vector3(
		float(entity.position.x.raw) / 1000.0,
		0.0,
		float(entity.position.y.raw) / 1000.0
	)
	add_child(view)
	_views[entity.id] = view
	return view


func _apply_era_style(view: UnitView, state: GameState, entity: SimEntity) -> void:
	## El arte de la era y la civilización se aplica desde el jugador dueño, que
	## es de donde salen la era alcanzada y la civilización elegida.
	var player := state.get_player(entity.owner_id) if state != null else null
	if player == null:
		return
	## Se llama en cada cuadro: el modelo solo se rehace si la era o la
	## civilización cambiaron. Así una unidad que ya estaba en el mapa cambia de
	## arte al avanzar de era, en vez de quedarse con el de la era anterior.
	view.apply_era_style(player.era, player.civilization, _role_of(entity), entity.type_id)


func _role_of(entity: SimEntity) -> StringName:
	## Rol de la unidad a partir de su categoría en los datos: aldeano, infantería,
	## arquero, caballería o asedio. Los edificios y los recursos no tienen rol.
	if entity.is_building or entity.resource_kind != &"":
		return &""
	var definition: UnitDef = GameData.unit(entity.type_id)
	if definition == null:
		return &""
	return definition.category


func set_selection(ids: Array) -> void:
	_selected.clear()
	for entity_id: int in ids:
		_selected[entity_id] = true
	for entity_id: int in _views.keys():
		var view: UnitView = _views[entity_id]
		view.set_selected(_selected.has(entity_id))


func get_view(entity_id: int) -> UnitView:
	return _views.get(entity_id, null)


func clear() -> void:
	for entity_id: int in _views.keys():
		var view: UnitView = _views[entity_id]
		view.queue_free()
	_views.clear()
	_selected.clear()
