class_name MinimapView
extends Control

## Minimapa funcional: terreno pregenerado como textura, puntos de unidades y
## edificios del jugador y de los rivales visibles, y un marco con la zona que
## mira la cámara. Se redibuja cada fotograma, pero solo dibuja una textura y
## unas decenas de puntos, así que el coste es despreciable.

const SIZE: Vector2 = Vector2(216, 216)
const TEAM_COLORS := {
	0: Color(0.80, 0.80, 0.80),
	1: Color(0.35, 0.58, 1.00),
	2: Color(0.95, 0.38, 0.32),
	3: Color(0.40, 0.85, 0.48),
	4: Color(0.90, 0.82, 0.30),
}

var map: MapDef
var state: GameState
var human_player: int = 1
var camera: RtsCamera

var _texture: ImageTexture


func setup(p_map: MapDef, p_state: GameState, p_human_player: int, p_camera: RtsCamera) -> void:
	map = p_map
	state = p_state
	human_player = p_human_player
	camera = p_camera
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_texture()


func _build_texture() -> void:
	if map == null:
		return
	var image := Image.create(map.width, map.height, false, Image.FORMAT_RGBA8)
	for y: int in range(map.height):
		for x: int in range(map.width):
			var terrain_type := map.terrain_at(x, y)
			var color: Color = FogView.TERRAIN_COLORS.get(terrain_type, Color(0.2, 0.2, 0.2))
			image.set_pixel(x, y, color)
	_texture = ImageTexture.create_from_image(image)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _texture == null or state == null or map == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.85), true)
	draw_texture_rect(_texture, Rect2(Vector2.ZERO, size), false)
	var scale_x := size.x / float(map.width)
	var scale_y := size.y / float(map.height)
	var dot := maxf(scale_x, 1.6)
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if not entity.is_alive():
			continue
		if entity.owner_id != human_player and not _is_entity_visible(entity_id):
			continue
		var point := Vector2(
			float(entity.position.x.raw) / 1000.0 * scale_x,
			float(entity.position.y.raw) / 1000.0 * scale_y
		)
		var color: Color = TEAM_COLORS.get(entity.owner_id, Color.WHITE)
		if entity.resource_kind != &"":
			color = Color(0.55, 0.75, 0.45)
		elif entity.is_building:
			draw_rect(Rect2(point - Vector2(dot, dot), Vector2(dot, dot) * 2.0), color, true)
			continue
		draw_rect(Rect2(point - Vector2(dot * 0.5, dot * 0.5), Vector2(dot, dot)), color, true)
	if camera != null:
		var focus := Vector2(camera.focus.x, camera.focus.z)
		var center := Vector2(focus.x * scale_x, focus.y * scale_y)
		var half := 12.0 * maxf(scale_x, 1.0)
		draw_rect(
			Rect2(center - Vector2(half, half * 0.6), Vector2(half * 2.0, half * 1.2)),
			Color(0.95, 0.95, 0.85, 0.9),
			false,
			1.5
		)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.85, 0.85, 0.80, 0.7), false, 1.0)


func _is_entity_visible(entity_id: int) -> bool:
	var cell := state.map.cell_at_raw(
		state.entities[entity_id].position.x.raw,
		state.entities[entity_id].position.y.raw
	)
	return state.is_visible_to(human_player, cell)
