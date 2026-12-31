class_name SimEntity
extends RefCounted

## Entidad de simulación. Identificador estable y estado plano, sin nodos.

enum Task {
	IDLE = 0,
	GATHER = 1,
	RETURN = 2,
	ATTACK = 3,
}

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

## Anti-atasco: dos unidades que se empujan en simetría pueden bloquearse
## indefinidamente. Tras varios ticks sin avanzar se desactivan sus colisiones
## unos instantes para que puedan rodear el atasco y seguir su ruta.
var stuck_ticks: int = 0
var ghost_ticks: int = 0
var last_position_x_raw: int = 0
var last_position_y_raw: int = 0

## Economía (Fase 3).
var is_building: bool = false
var resource_kind: StringName = &""
var resource_amount: int = 0
var carry_kind: StringName = &""
var carry_amount: int = 0
var carry_capacity: int = 0
var gather_ticks_per_unit: int = 20
var gather_target_id: int = 0
var gather_progress: int = 0
var task: int = Task.IDLE
## Tick antes del que no se vuelve a buscar ruta de entrega. Evita un A* por tick
## cuando el punto de entrega no tiene camino.
var route_retry_tick: int = 0

## Combate (Fase 4).
var category: StringName = &"civil"
## Dominio de movimiento (tierra, naval o aereo); ver Domains.
var domain: StringName = &"tierra"
var attack: int = 0
var armor: int = 0
var attack_range_raw: int = 900
var attack_cooldown_ticks: int = 30
var attack_cooldown_remaining: int = 0
var attack_target_id: int = 0
var projectiles_enabled: bool = false
var sight_raw: int = 6000
var kills: int = 0
## Combustible que consume por periodo (FuelSystem). 0 si no usa combustible.
var fuel_upkeep: int = 0
## Plazas de transporte (0 si no transporta). Ver docs/31 §6.
var transport_capacity: int = 0
## Id del transporte que lleva a esta unidad a bordo; 0 si no está embarcada.
var embarked_in: int = 0
## Quemadura (docs/03: dromón de fuego y dhow). `burn_per_period` es lo que aplica
## al golpear; `burn_received`, `burn_ticks_left` y `burn_source` es lo que sufre.
var burn_per_period: int = 0
var burn_naval_only: bool = false
var burn_received: int = 0
var burn_ticks_left: int = 0
var burn_source: int = 0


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


func clear_task() -> void:
	task = Task.IDLE
	gather_target_id = 0
	gather_progress = 0
	attack_target_id = 0
	attack_cooldown_remaining = 0


func is_carrying() -> bool:
	return carry_amount > 0 and carry_kind != &""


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
