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


func _init() -> void:
	position = FixedVec2.new()
	velocity = FixedVec2.new()


func is_alive() -> bool:
	return alive and hp > 0


func apply_damage(amount: int) -> void:
	if amount <= 0:
		return
	hp -= amount
	if hp <= 0:
		hp = 0
		alive = false
