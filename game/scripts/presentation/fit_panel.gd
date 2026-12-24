class_name FitPanel
extends RefCounted

## Ajusta un panel centrado de tamaño fijo para que quepa en el área visible con
## cualquier escala de interfaz. El contenido pasa a un contenedor con
## desplazamiento, de modo que al 200 % nada quede cortado: lo que no cabe se
## desplaza. A tamaño normal el panel conserva el aspecto que tenía.

## Margen mínimo que se deja entre el panel y el borde de la pantalla.
const MARGIN := 24.0


## Recoloca el contenido del panel dentro de un contenedor con desplazamiento y
## ajusta el tamaño del panel al área visible. Devuelve el contenedor creado.
static func apply(panel: PanelContainer, wanted: Vector2) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	if panel.get_child_count() > 0:
		var content := panel.get_child(0) as Control
		if content != null:
			panel.remove_child(content)
			scroll.add_child(content)
			content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)
	fit(panel, wanted)
	var viewport := panel.get_viewport()
	if viewport != null:
		viewport.size_changed.connect(func() -> void: fit(panel, wanted))
	return scroll


## Tamaño del panel: el deseado, recortado al área visible menos el margen.
static func fit(panel: PanelContainer, wanted: Vector2) -> void:
	if not is_instance_valid(panel):
		return
	var viewport := panel.get_viewport()
	if viewport == null:
		return
	var area := viewport.get_visible_rect().size
	var size := Vector2(minf(wanted.x, area.x - MARGIN * 2.0), minf(wanted.y, area.y - MARGIN * 2.0))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -size.x * 0.5
	panel.offset_right = size.x * 0.5
	panel.offset_top = -size.y * 0.5
	panel.offset_bottom = size.y * 0.5
