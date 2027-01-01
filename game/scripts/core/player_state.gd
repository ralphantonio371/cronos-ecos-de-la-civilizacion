class_name PlayerState
extends RefCounted

## Estado de un jugador dentro de la simulación. No conoce nodos ni presentación.

const RESOURCE_KEYS := [
	&"food", &"wood", &"stone", &"gold", &"knowledge",
	&"faith", &"energy", &"fuel", &"data",
]
## Recursos que se recolectan como nodo y se convierten al entregarse (docs/02, eras
## 9 y 12): carbón en una central da energía; petróleo en una refinería, combustible.
const RAW_KINDS := [&"coal", &"oil"]
const CONVERSIONS := {&"coal": &"energy", &"oil": &"fuel"}

var id: int = 0
var display_name: String = ""
var era: int = 1
var alive: bool = true
var resources: Dictionary = {}
## Oro ganado por saqueo costero y por comercio marítimo (medición, no se guarda).
var gold_from_loot: int = 0
var gold_from_naval: int = 0
var population_used: int = 0
var population_capacity: int = 0

## Cola de producción: cada entrada es [id_edificio, id_unidad, ticks_restantes, población].
var production: Array = []

## Era (Fase 5): avance en curso con su objetivo, ticks restantes y lo pagado,
## para poder devolver la mitad si se cancela. Todo entero y serializable.
var advance_target: int = 0
var advance_remaining: int = 0
var advance_paid: Dictionary = {}

## Tecnologías aprendidas y la que se está investigando. `tech_version` sube con
## cada tecnología nueva y sirve para invalidar la caché de modificadores.
var civilization: StringName = &""
var legacy_active: bool = false
## Si el último cobro de combustible se pudo pagar (FuelSystem). Sin combustible,
## las unidades que lo usan no operan.
var fuel_ok: bool = true
var techs: Array = []
var tech_version: int = 0
var researching_id: StringName = &""
var research_remaining: int = 0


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


static func is_gather_kind(kind: StringName) -> bool:
	return RESOURCE_KEYS.has(kind) or RAW_KINDS.has(kind)


## Entrega de un recurso recolectado. Carbón y petróleo se convierten en energía
## y combustible. El combustible no pasa de la capacidad del almacén: el excedente
## se pierde, como en cualquier entrega que no cabe.
func deposit(kind: StringName, amount: int, fuel_capacity: int) -> void:
	if amount <= 0:
		return
	var target: StringName = CONVERSIONS.get(kind, kind)
	var added := amount
	if target == &"fuel":
		added = clampi(fuel_capacity - get_resource(&"fuel"), 0, amount)
	add_resource(target, added)


func population_free() -> int:
	return maxi(0, population_capacity - population_used)


func queued_population() -> int:
	var total := 0
	for entry: Array in production:
		total += int(entry[3])
	return total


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


func is_advancing_era() -> bool:
	return advance_target > 0


func is_researching() -> bool:
	return researching_id != &""


func has_tech(tech_id: StringName) -> bool:
	return techs.has(tech_id)


func learn_tech(tech_id: StringName) -> void:
	if has_tech(tech_id):
		return
	techs.append(tech_id)
	techs.sort()
	tech_version += 1
