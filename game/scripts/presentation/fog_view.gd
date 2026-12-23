class_name FogView
extends Node3D

## Niebla de guerra dibujada como una capa oscura sobre el terreno. La
## simulación decide qué celdas ve cada jugador; esta vista solo lee esa
## información y la convierte en transparencia. Tres estados: visible sin
## oscurecer, explorada pero no visible a media oscuridad, y desconocida casi
## negra.

const TERRAIN_COLORS := {
	MapDef.Terrain.AGUA: Color(0.16, 0.34, 0.56),
	MapDef.Terrain.ARENA: Color(0.72, 0.66, 0.48),
	MapDef.Terrain.HIERBA: Color(0.34, 0.52, 0.25),
	MapDef.Terrain.BOSQUE: Color(0.16, 0.34, 0.16),
	MapDef.Terrain.ROCA: Color(0.42, 0.42, 0.45),
	MapDef.Terrain.ORO: Color(0.78, 0.66, 0.24),
}

const ALPHA_VISIBLE: float = 0.0
const ALPHA_EXPLORED: float = 0.45
const ALPHA_UNKNOWN: float = 0.88
const FOG_HEIGHT: float = 0.07

var _image: Image
var _texture: ImageTexture
var _human_player: int = 1
var _last_tick: int = -1


func setup(map: MapDef, human_player: int) -> void:
	_human_player = human_player
	_image = Image.create(map.width, map.height, false, Image.FORMAT_RGBA8)
	_image.fill(Color(0, 0, 0, ALPHA_UNKNOWN))
	_texture = ImageTexture.create_from_image(_image)

	var plane := PlaneMesh.new()
	plane.size = Vector2(float(map.width), float(map.height))
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_texture = _texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.render_priority = 2
	mesh_instance.material_override = material
	mesh_instance.position = Vector3(float(map.width) * 0.5, FOG_HEIGHT, float(map.height) * 0.5)
	add_child(mesh_instance)


func set_human_player(player_id: int) -> void:
	## Cambiar de perspectiva o reconstruir una repetición debe volver a pintar
	## aunque el tick coincida con el último dibujado.
	_human_player = player_id
	_last_tick = -1


func update_from(state: GameState) -> void:
	if state == null or state.map == null or _image == null:
		return
	if state.tick == _last_tick:
		return
	_last_tick = state.tick
	var visible: PackedByteArray = state.visibility.get(_human_player, PackedByteArray())
	var explored: PackedByteArray = state.explored.get(_human_player, PackedByteArray())
	if visible.size() != _image.get_width() * _image.get_height():
		return
	for y: int in range(_image.get_height()):
		for x: int in range(_image.get_width()):
			var cell := state.map.index(x, y)
			var alpha := ALPHA_UNKNOWN
			if cell < explored.size() and explored[cell] == 1:
				alpha = ALPHA_EXPLORED
			if cell < visible.size() and visible[cell] == 1:
				alpha = ALPHA_VISIBLE
			_image.set_pixel(x, y, Color(0, 0, 0, alpha))
	_texture.update(_image)
