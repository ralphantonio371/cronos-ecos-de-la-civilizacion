class_name FuelRules
extends RefCounted

## Reglas del combustible (docs/02 y docs/31 §9). Todo entero: la simulación
## debe dar el mismo resultado en cualquier plataforma.

## Lo que cabe en el almacén sin depósito. docs/02 da +500 por depósito de
## combustible y no escribe la base; se fija aquí como regla del juego.
const BASE_CAPACITY: int = 500
## Capacidad que añade cada depósito de combustible terminado (docs/02).
const DEPOSIT_CAPACITY: int = 500
const DEPOSIT_ID: StringName = &"deposito_de_combustible"
## Cada cuántos ticks se cobra el consumo de las unidades que usan combustible.
const PERIOD_TICKS: int = 200


static func capacity_for(state: GameState, player_id: int) -> int:
	var deposits := 0
	for entity_id: int in state.entities:
		var entity: SimEntity = state.entities[entity_id]
		if entity.owner_id == player_id and entity.is_building and entity.is_alive() and entity.type_id == DEPOSIT_ID:
			deposits += 1
	return BASE_CAPACITY + DEPOSIT_CAPACITY * deposits
