class_name MapEditorView
extends Control

## Vista 2D editable del documento de mapas. Reutiliza los colores de
## `TerrainView` y dibuja una textura por celda en vez de duplicar la malla 3D:
## el editor necesita señalar celdas con precisión y funciona igual a cualquier
## escala de interfaz.

signal cell_clicked(cell: int, button: int)

const PADDING: float = 12.0

var document: MapEditorDocument
var _texture: ImageTexture


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func set_document(p_document: MapEditorDocument) -> void:
	document = p_document
	_rebuild_texture()
	queue_redraw()


func refresh() -> void:
	_rebuild_texture()
	queue_redraw()


func cell_at_position(point: Vector2) -> int:
	if document == null or document.width <= 0 or document.height <= 0:
		return -1
	var map_rect := _map_rect()
	if not map_rect.has_point(point):
		return -1
	var cell_width := map_rect.size.x / float(document.width)
	var cell_height := map_rect.size.y / float(document.height)
	var x := int((point.x - map_rect.position.x) / cell_width)
	var y := int((point.y - map_rect.position.y) / cell_height)
	if x < 0 or y < 0 or x >= document.width or y >= document.height:
		return -1
	return y * document.width + x


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and (mouse.button_index == MOUSE_BUTTON_LEFT or mouse.button_index == MOUSE_BUTTON_RIGHT):
			var cell := cell_at_position(mouse.position)
			if cell >= 0:
				cell_clicked.emit(cell, int(mouse.button_index))
			accept_event()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.95), true)
	if document == null or _texture == null or document.width <= 0 or document.height <= 0:
		return
	var map_rect := _map_rect()
	draw_texture_rect(_texture, map_rect, false)
	draw_rect(map_rect, Color(0.32, 0.52, 0.48, 0.95), false, 2.0)
	var cell_width := map_rect.size.x / float(document.width)
	var cell_height := map_rect.size.y / float(document.height)
	var radius := clampf(minf(cell_width, cell_height) * 0.32, 2.5, 7.0)
	for cell: int in document.start_cells:
		var center := Vector2(
			map_rect.position.x + (float(document.cell_x(cell)) + 0.5) * cell_width,
			map_rect.position.y + (float(document.cell_y(cell)) + 0.5) * cell_height
		)
		draw_circle(center, radius, Color(0.96, 0.92, 0.76, 1.0))
		draw_arc(center, radius, 0.0, TAU, 18, Color(0.05, 0.08, 0.11, 1.0), 1.5)


func _map_rect() -> Rect2:
	var available := size - Vector2(PADDING, PADDING) * 2.0
	if document == null or document.width <= 0 or document.height <= 0 or available.x <= 0.0 or available.y <= 0.0:
		return Rect2()
	var cell_scale := minf(available.x / float(document.width), available.y / float(document.height))
	var map_size := Vector2(float(document.width), float(document.height)) * cell_scale
	return Rect2((size - map_size) * 0.5, map_size)


func _rebuild_texture() -> void:
	_texture = null
	if document == null or document.width <= 0 or document.height <= 0:
		return
	if document.terrain.size() != document.width * document.height:
		return
	var image := Image.create(document.width, document.height, false, Image.FORMAT_RGBA8)
	for y: int in range(document.height):
		for x: int in range(document.width):
			var terrain_type := document.terrain[y * document.width + x]
			var color: Color = TerrainView.COLORS.get(terrain_type, Color.MAGENTA)
			image.set_pixel(x, y, color)
	_texture = ImageTexture.create_from_image(image)
