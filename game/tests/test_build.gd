extends RefCounted

## Pruebas del comando de construcción: validación de civilización, recursos y
## terreno, cobro del coste, colocación del edificio y serialización.


static func _build_state() -> GameState:
	var state := GameState.new()
	state.reset(4242)
	var map := MapDef.new(48, 48)
	map.recompute_checksum()
	state.set_map(map)
	var player := state.add_player(1, "Uno")
	player.civilization = &"egipcios"
	player.set_resource(&"wood", 1000)
	player.set_resource(&"stone", 1000)
	return state


static func _command(building_id: StringName, cell_x: int, cell_y: int) -> BuildCommand:
	var command := BuildCommand.new()
	command.player_id = 1
	command.building_id = building_id
	command.cell_x = cell_x
	command.cell_y = cell_y
	return command


static func run(t: TestContext) -> void:
	t.begin("Construcción: validación básica")
	var state := _build_state()
	var command := _command(&"casa", 10, 10)
	t.eq(command.type, GameCommand.Type.BUILD, "el comando es de construcción")
	t.ok(command.validate(state), "una casa en terreno libre es válida")
	var unknown := _command(&"edificio_inventado", 10, 10)
	t.ok(not unknown.validate(state), "un edificio desconocido no se puede construir")

	t.begin("Construcción: civilización y recursos")
	var foreign := _command(&"romanos_castrum", 10, 10)
	t.ok(not foreign.validate(state), "no se puede construir el edificio de otra civilización")
	var own := _command(&"egipcios_cantera_real", 10, 10)
	t.ok(not own.validate(state), "la cantera real (era 3) no se puede construir en era 1")
	state.get_player(1).era = 3
	t.ok(own.validate(state), "el edificio propio de la civilización sí se puede construir en su era")
	var poor := GameState.new()
	poor.reset(7)
	var poor_map := MapDef.new(48, 48)
	poor_map.recompute_checksum()
	poor.set_map(poor_map)
	var poor_player := poor.add_player(1, "Pobre")
	poor_player.civilization = &"egipcios"
	for key: StringName in PlayerState.RESOURCE_KEYS:
		poor_player.set_resource(key, 0)
	t.ok(not _command(&"casa", 10, 10).validate(poor), "sin madera no se construye")

	t.begin("Construcción: terreno ocupado y límites")
	t.ok(not _command(&"casa", -5, 10).validate(state), "fuera del mapa no se construye")
	state.map.set_cell(20, 20, MapDef.Terrain.AGUA, false)
	t.ok(not _command(&"casa", 20, 20).validate(state), "sobre agua no se construye")
	var corner := _command(&"casa", 0, 0)
	t.ok(not corner.validate(state), "la huella no puede salirse del mapa por el borde")

	t.begin("Construcción: cobro y colocación")
	var fresh := _build_state()
	var before := fresh.get_player(1).get_resource(&"wood")
	var build := _command(&"casa", 12, 12)
	t.ok(build.validate(fresh), "la casa cabe en el mapa")
	build.apply(fresh)
	t.eq(fresh.get_player(1).get_resource(&"wood"), before - 30, "se cobra la madera de la casa")
	var built := 0
	for entity_id: int in fresh.entities.keys():
		var entity: SimEntity = fresh.entities[entity_id]
		if entity.is_building and entity.type_id == &"casa":
			built += 1
	t.eq(built, 1, "aparece una casa en el estado")
	t.ok(not build.validate(fresh), "no se puede volver a construir sobre la misma casa")
	t.eq(fresh.get_player(1).population_capacity, 10, "la casa aporta población")

	t.begin("Construcción: serialización")
	var original := _command(&"casa", 7, 9)
	original.player_id = 3
	original.tick = 120
	original.sequence = 5
	var decoded := CommandCodec.decode(CommandCodec.encode(original))
	t.ok(decoded is BuildCommand, "el comando vuelve como construcción")
	if decoded is BuildCommand:
		t.eq(decoded.building_id, &"casa", "se conserva el edificio")
		t.eq(decoded.cell_x, 7, "se conserva la columna")
		t.eq(decoded.cell_y, 9, "se conserva la fila")
		t.eq(decoded.player_id, 3, "se conserva el jugador")
		t.eq(decoded.tick, 120, "se conserva el tick")
		t.eq(decoded.sequence, 5, "se conserva la secuencia")
