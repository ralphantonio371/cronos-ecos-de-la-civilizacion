class_name MovementSystem
extends RefCounted

## Sistema de movimiento de la Fase 1: integración determinista sin colisiones.
## Trabaja sobre los enteros crudos para no asignar objetos en el bucle caliente.
## La colisión y el pathfinding llegan en la Fase 2.

const TICK_SECONDS_RAW: int = 50


func step(state: GameState) -> void:
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_alive():
			continue
		var velocity_x := entity.velocity.x.raw
		var velocity_y := entity.velocity.y.raw
		if velocity_x == 0 and velocity_y == 0:
			continue
		entity.position.x.raw += (velocity_x * TICK_SECONDS_RAW) / Fixed.SCALE
		entity.position.y.raw += (velocity_y * TICK_SECONDS_RAW) / Fixed.SCALE
