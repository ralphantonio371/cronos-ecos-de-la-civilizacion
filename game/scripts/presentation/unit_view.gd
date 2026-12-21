class_name UnitView
extends Node3D

## Representación de una unidad. Solo lee del estado de simulación.

var entity_id: int = 0
var target_position: Vector3 = Vector3.ZERO
var selected: bool = false

var _mesh: MeshInstance3D
var _selection_ring: MeshInstance3D
var _material: StandardMaterial3D


func setup(team_color: Color) -> void:
	_mesh = MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.28
	capsule.height = 0.9
	_mesh.mesh = capsule
	_material = StandardMaterial3D.new()
	_material.albedo_color = team_color
	_material.roughness = 0.7
	_mesh.material_override = _material
	_mesh.position.y = 0.45
	add_child(_mesh)

	_selection_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.36
	ring.outer_radius = 0.46
	_selection_ring.mesh = ring
	var ring_material := StandardMaterial3D.new()
	ring_material.albedo_color = Color(0.95, 0.95, 0.35)
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_selection_ring.material_override = ring_material
	_selection_ring.position.y = 0.05
	_selection_ring.visible = false
	add_child(_selection_ring)


func set_selected(value: bool) -> void:
	selected = value
	if _selection_ring != null:
		_selection_ring.visible = value


func set_health_ratio(ratio: float) -> void:
	if _material != null:
		_material.albedo_color = _material.albedo_color.lerp(Color(0.6, 0.1, 0.1), clampf(1.0 - ratio, 0.0, 0.75))


func update_from(entity: SimEntity, delta: float) -> void:
	## Interpolación visual: la simulación va a 20 Hz y el render a más.
	target_position = Vector3(
		float(entity.position.x.raw) / 1000.0,
		0.0,
		float(entity.position.y.raw) / 1000.0
	)
	var weight := clampf(delta * 12.0, 0.0, 1.0)
	position = position.lerp(target_position, weight)
	var velocity := Vector2(
		float(entity.velocity.x.raw) / 1000.0,
		float(entity.velocity.y.raw) / 1000.0
	)
	if velocity.length_squared() > 0.01:
		var desired_yaw := atan2(velocity.x, velocity.y)
		rotation.y = lerp_angle(rotation.y, desired_yaw, clampf(delta * 10.0, 0.0, 1.0))
