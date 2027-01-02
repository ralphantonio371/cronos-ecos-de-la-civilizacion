class_name TransportRules
extends RefCounted

## Reglas de transporte (docs/31 §8). Subir exige estar pegado al transporte, tener
## sitio y dominio compatible. Bajar coloca a cada unidad en tierra firme libre, a
## uno o dos pasos del transporte. Todo entero y en orden fijo: el mismo estado da
## siempre la misma carga y la misma bajada.

## Hasta qué distancia, en celdas, se busca un sitio de desembarco.
const DROP_RADIUS: int = 2


## Capacidad real de carga: la base del transporte más el bono de su dueño. Solo
## los transportes navales reciben bonus de capacidad (docs/03, drakares).
static func capacity_of(state: GameState, transport: SimEntity) -> int:
	var base := transport.transport_capacity
	if base <= 0:
		return 0
	if transport.domain != Domains.NAVAL:
		return base
	var percent := state.modifiers_for(transport.owner_id).transport_capacity_bonus_percent()
	return base * (100 + percent) / 100


static func can_load(state: GameState, transport: SimEntity, cargo: SimEntity) -> bool:
	if state.map == null:
		return false
	if transport.transport_capacity <= 0:
		return false
	# Un transporte no se mete dentro de otro.
	if cargo.transport_capacity > 0:
		return false
	var transport_def := GameData.unit(transport.type_id)
	if transport_def == null:
		return false
	if cargo.domain != transport_def.cargo_domain:
		return false
	if state.cargo_count(transport.id) >= capacity_of(state, transport):
		return false
	return adjacent(state, transport, cargo)


## Pegado significa estar en la misma celda o en una contigua, incluidas las diagonales.
static func adjacent(state: GameState, transport: SimEntity, cargo: SimEntity) -> bool:
	var map := state.map
	var from_cell := map.cell_at_raw(transport.position.x.raw, transport.position.y.raw)
	var to_cell := map.cell_at_raw(cargo.position.x.raw, cargo.position.y.raw)
	if from_cell < 0 or to_cell < 0:
		return false
	var dx := absi(map.cell_x(from_cell) - map.cell_x(to_cell))
	var dy := absi(map.cell_y(from_cell) - map.cell_y(to_cell))
	return maxi(dx, dy) <= 1


## Celdas ocupadas por unidades vivas en el mapa. Los edificios ya bloquean el suelo.
static func occupied_cells(state: GameState) -> Dictionary:
	var cells: Dictionary = {}
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.is_building or not entity.is_alive():
			continue
		var cell := state.map.cell_at_raw(entity.position.x.raw, entity.position.y.raw)
		if cell >= 0:
			cells[cell] = true
	return cells


## Lo que se bajaría del transporte, como pares [id de la unidad, celda de desembarco].
## only_id 0 baja todo lo que quepa; cualquier otro id baja solo esa unidad.
static func plan_unload(state: GameState, transport: SimEntity, only_id: int) -> Array:
	var plan: Array = []
	if state.map == null:
		return plan
	var occupied := occupied_cells(state)
	for cargo_id: int in state.cargo_of(transport.id):
		if only_id != 0 and cargo_id != only_id:
			continue
		var cell := drop_cell(state, transport, occupied)
		if cell < 0:
			break
		occupied[cell] = true
		plan.append([cargo_id, cell])
		if only_id != 0:
			break
	return plan


## Primera celda caminable y libre alrededor del transporte. Recorre los anillos de
## radio 1 a DROP_RADIUS en orden fijo, de arriba a la izquierda hacia abajo a la derecha.
static func drop_cell(state: GameState, transport: SimEntity, occupied: Dictionary) -> int:
	var map := state.map
	var origin := map.cell_at_raw(transport.position.x.raw, transport.position.y.raw)
	if origin < 0:
		return -1
	var cx := map.cell_x(origin)
	var cy := map.cell_y(origin)
	for radius: int in range(1, DROP_RADIUS + 1):
		for dy: int in range(-radius, radius + 1):
			for dx: int in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var x := cx + dx
				var y := cy + dy
				if not map.is_walkable_xy(x, y):
					continue
				var cell := map.index(x, y)
				if occupied.has(cell):
					continue
				return cell
	return -1
