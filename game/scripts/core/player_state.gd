class_name PlayerState
extends RefCounted

## Estado de un jugador dentro de la simulación. No conoce nodos ni presentación.

const RESOURCE_KEYS := [
	&"food", &"wood", &"stone", &"gold", &"knowledge",
	&"faith", &"energy", &"fuel", &"data",
]

var id: int = 0
var display_name: String = ""
var era: int = 1
var alive: bool = true
var resources: Dictionary = {}


func _init(p_id: int = 0, p_display_name: String = "") -> void:
	id = p_id
	display_name = p_display_name
	for key: StringName in RESOURCE_KEYS:
		resources[key] = 0


func get_resource(key: StringName) -> int:
	return int(resources.get(key, 0))


func set_resource(key: StringName, amount: int) -> void:
	resources[key] = maxi(0, amount)


func add_resource(key: StringName, amount: int) -> void:
	set_resource(key, get_resource(key) + amount)


func can_afford(cost: Dictionary) -> bool:
	for key: StringName in cost.keys():
		if get_resource(key) < int(cost[key]):
			return false
	return true


func pay(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	for key: StringName in cost.keys():
		add_resource(key, -int(cost[key]))
	return true
