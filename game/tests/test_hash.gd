extends RefCounted

## Pruebas del hash de estado: canonicalidad y sensibilidad.


static func _build_state(reverse_order: bool, hp_value: int) -> GameState:
	var state := GameState.new()
	state.reset(4242)
	state.add_player(1, "Uno")
	state.add_player(2, "Dos")
	var indices := [1, 2, 3, 4, 5]
	if reverse_order:
		indices.reverse()
	for index: int in indices:
		var entity := SimEntity.new()
		entity.id = index
		entity.owner_id = 1
		entity.type_id = &"infanteria"
		entity.position = FixedVec2.from_ints(index, index * 2)
		entity.velocity = FixedVec2.new()
		entity.hp = hp_value
		entity.max_hp = hp_value
		state.entities[index] = entity
	state.next_entity_id = 6
	return state


static func run(t: TestContext) -> void:
	t.begin("Hash: independiente del orden de inserción")
	var state_a := _build_state(false, 100)
	var state_b := _build_state(true, 100)
	t.eq(state_a.compute_hash(), state_b.compute_hash(), "el mismo contenido produce el mismo hash")

	t.begin("Hash: sensible a los cambios")
	var state_c := _build_state(false, 90)
	t.ne(state_a.compute_hash(), state_c.compute_hash(), "cambiar la vida cambia el hash")

	t.begin("Hash: estable entre llamadas")
	t.eq(state_a.compute_hash(), state_a.compute_hash(), "dos llamadas seguidas coinciden")
