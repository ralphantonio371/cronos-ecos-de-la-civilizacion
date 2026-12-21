class_name SimEntity
extends RefCounted

## Entidad de simulación. Identificador estable y estado plano, sin nodos.

var id: int = 0
var owner_id: int = 0
var type_id: StringName = &""
var position: FixedVec2
var velocity: FixedVec2
var hp: int = 100
var max_hp: int = 100
var alive: bool = true

## Navegación y colisión (Fase 2).
var radius_raw: int = 300
var speed_raw: int = 2500
var immovable: bool = false
var path: PackedInt32Array = PackedInt32Array()
var path_index: int = 0


func _init() -> void:
	position = FixedVec2.new()
	velocity = FixedVec2.new()


func is_alive() -> bool:
	return alive and hp > 0


func has_path() -> bool:
	return path_index < path.size()


func clear_path() -> void:
	path = PackedInt32Array()
	path_index = 0
	velocity = FixedVec2.new()


func current_target_cell() -> int:
	if not has_path():
		return -1
	return path[path_index]


func apply_damage(amount: int) -> void:
	if amount <= 0:
		return
	hp -= amount
	if hp <= 0:
		hp = 0
		alive = false
