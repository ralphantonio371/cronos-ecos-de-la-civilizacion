extends SceneTree

## Auditoría del HUD sobre el arte nuevo. La auditoría de accesibilidad mide los
## textos contra el fondo de su propio panel; esto mide lo que de verdad tiene
## detrás el HUD de partida, que es el mundo dibujado: cielo, terreno, agua.
##
## Se construye el HUD real en su resolución real (1920x1080) y, para cada texto,
## se muestrea el fondo que hay detrás en las capturas del arte ya aprobadas —de
## día, de tarde, de noche y con el cielo cubierto— y se calcula el contraste
## WCAG con el peor píxel del rectángulo, no con la media. El peor píxel es el
## que decide si una letra se lee o no.
##
## La sombra de la letra no se cuenta a favor: se mide el texto plano contra el
## fondo. Es el caso conservador, porque una sombra solo puede mejorar la
## lectura, nunca empeorarla.
##
## Uso:
##   godot --headless --path . --script res://scripts/tools/audit_hud_over_art.gd

const ART_DIR := "docs/capturas/fase_14"
const BACKGROUNDS := [
	{"nombre": "mediodía", "archivo": "s9_mediodia.png"},
	{"nombre": "atardecer", "archivo": "s9_atardecer.png"},
	{"nombre": "noche", "archivo": "s9_noche.png"},
	{"nombre": "cielo cubierto", "archivo": "s9_lluvia.png"},
]

## Umbrales de WCAG AA, los mismos que usa la auditoría de accesibilidad.
const CONTRAST_NORMAL := 4.5
const CONTRAST_LARGE := 3.0
const LARGE_TEXT_SIZE := 24
const SAMPLE_STEP := 4

const TEXT_CONTROLS := ["Label", "Button", "CheckBox", "OptionButton", "RichTextLabel"]

var _failures: Array[String] = []
var _measurements: int = 0


func _initialize() -> void:
	print("Auditoría del HUD sobre el arte del juego")
	print("Umbrales: contraste %.1f:1 normal y %.1f:1 grande (%d px); sombra no contada a favor"
		% [CONTRAST_NORMAL, CONTRAST_LARGE, LARGE_TEXT_SIZE])
	var hud := GameHud.new()
	root.add_child(hud)
	await process_frame
	await process_frame
	# La barra de recursos solo enseña etiquetas cuando hay recursos, así que se
	# le dan valores: medir un HUD vacío no dice nada de lo que ve el jugador.
	var state := GameState.new()
	state.reset(4242)
	var player := state.add_player(1, "Uno")
	for key: StringName in PlayerState.RESOURCE_KEYS:
		player.set_resource(key, 240)
	player.population_used = 7
	player.population_capacity = 15
	hud.resource_bar.update_from(player)
	await process_frame
	var texts := _collect_texts(hud)
	if texts.is_empty():
		print("RESULTADO: FALLOS — el HUD no tiene textos que medir")
		quit(1)
		return
	print("Textos del HUD medidos: %d" % texts.size())
	for background: Dictionary in BACKGROUNDS:
		_audit_background(String(background[&"nombre"]), String(background[&"archivo"]), texts)
	print("")
	print("Mediciones de contraste sobre arte: %d" % _measurements)
	if _failures.is_empty():
		print("RESULTADO: OK — el HUD se lee sobre el arte nuevo")
		quit(0)
		return
	print("RESULTADO: %d problemas" % _failures.size())
	for failure: String in _failures:
		print("  [FALLO] " + failure)
	quit(1)


## Todos los textos visibles del HUD con su rectángulo, su color y su tamaño.
func _collect_texts(node: Node) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for child: Node in node.get_children():
		if child is Control:
			var control := child as Control
			if control.is_visible_in_tree():
				var text := _text_of(control)
				if not text.strip_edges().is_empty():
					var font_size := control.get_theme_font_size("font_size")
					result.append({
						&"rect": control.get_global_rect(),
						&"color": control.get_theme_color("font_color"),
						&"size": font_size,
						&"texto": text,
						&"nodo": control.name,
						&"paneles": _panels_behind(control),
					})
		result.append_array(_collect_texts(child))
	return result


## Colores de los paneles que hay entre el texto y el mundo, del más cercano al
## más lejano, para poder componer el fondo real píxel a píxel.
func _panels_behind(control: Control) -> Array[Color]:
	var panels: Array[Color] = []
	var node: Node = control.get_parent()
	while node != null:
		if node is PanelContainer or node is Panel:
			var style := (node as Control).get_theme_stylebox("panel")
			if style is StyleBoxFlat:
				panels.append((style as StyleBoxFlat).bg_color)
		node = node.get_parent()
	return panels


func _text_of(control: Control) -> String:
	if control is OptionButton:
		var option := control as OptionButton
		if option.selected >= 0 and option.selected < option.item_count:
			return option.get_item_text(option.selected)
		return ""
	if control.has_method("get_text"):
		return String(control.call("get_text"))
	return ""


func _audit_background(nombre: String, archivo: String, texts: Array[Dictionary]) -> void:
	var path := ProjectSettings.globalize_path("res://") + "../" + ART_DIR + "/" + archivo
	var image := Image.load_from_file(path)
	if image == null:
		_failures.append("%s: no se pudo leer la captura %s" % [nombre, archivo])
		return
	var worst := 99.0
	var worst_text := ""
	var measured := 0
	for entry: Dictionary in texts:
		var ratio := _worst_ratio(image, entry)
		if ratio < 0.0:
			continue
		measured += 1
		_measurements += 1
		var size := int(entry[&"size"])
		var needed := CONTRAST_LARGE if size >= LARGE_TEXT_SIZE else CONTRAST_NORMAL
		if ratio < needed:
			_failures.append(
				"%s: «%s» tiene contraste %.2f:1 y necesita %.1f:1 (letra %d px)"
				% [nombre, _short(String(entry[&"texto"])), ratio, needed, size]
			)
		if ratio < worst:
			worst = ratio
			worst_text = String(entry[&"texto"])
	print("  %s: %d textos, peor contraste %.2f:1 en «%s»"
		% [nombre, measured, worst, _short(worst_text)])


## Peor contraste de un texto contra los píxeles que tiene detrás. El fondo de
## cada píxel es el arte, tapado por los paneles que haya entre medias.
func _worst_ratio(image: Image, entry: Dictionary) -> float:
	var rect: Rect2 = entry[&"rect"]
	var color: Color = entry[&"color"]
	var panels: Array[Color] = entry[&"paneles"]
	if rect.size.x < 1.0 or rect.size.y < 1.0:
		return -1.0
	var x0 := clampi(int(rect.position.x), 0, image.get_width() - 1)
	var y0 := clampi(int(rect.position.y), 0, image.get_height() - 1)
	var x1 := clampi(int(rect.end.x), 0, image.get_width() - 1)
	var y1 := clampi(int(rect.end.y), 0, image.get_height() - 1)
	if x1 <= x0 or y1 <= y0:
		return -1.0
	var worst := 99.0
	var y := y0
	while y <= y1:
		var x := x0
		while x <= x1:
			var background := image.get_pixel(x, y)
			for panel: Color in panels:
				background = _over(panel, background)
			var shown := _over(color, background)
			var ratio := _ratio(shown, background)
			if ratio < worst:
				worst = ratio
			x += SAMPLE_STEP
		y += SAMPLE_STEP
	return worst


func _over(top: Color, bottom: Color) -> Color:
	var alpha := top.a
	return Color(
		top.r * alpha + bottom.r * (1.0 - alpha),
		top.g * alpha + bottom.g * (1.0 - alpha),
		top.b * alpha + bottom.b * (1.0 - alpha),
		1.0
	)


## Contraste WCAG entre dos colores opacos.
func _ratio(first: Color, second: Color) -> float:
	var a := _luminance(first)
	var b := _luminance(second)
	var lighter := maxf(a, b)
	var darker := minf(a, b)
	return (lighter + 0.05) / (darker + 0.05)


func _luminance(color: Color) -> float:
	return 0.2126 * _channel(color.r) + 0.7152 * _channel(color.g) + 0.0722 * _channel(color.b)


func _channel(value: float) -> float:
	if value <= 0.03928:
		return value / 12.92
	return pow((value + 0.055) / 1.055, 2.4)


func _short(text: String) -> String:
	var clean := text.strip_edges().replace("\n", " ")
	if clean.length() <= 28:
		return clean
	return clean.substr(0, 28) + "…"
