extends SceneTree

## Auditoría de accesibilidad de la interfaz. Construye las pantallas de verdad en
## modo headless y mide sobre ellas, en vez de revisar el código a ojo: contraste
## de cada texto contra el fondo que realmente tiene detrás, tamaño de letra
## efectivo y si cada control interactivo se puede alcanzar con el teclado.
##
## Uso:
##   godot --headless --path . --script res://scripts/tools/audit_accessibility.gd
##
## Devuelve código 0 si todo cumple y 1 si algo falla. Los umbrales son los de
## WCAG AA: 4.5:1 para texto normal y 3:1 para texto grande (24 px o más).

const SCRIPTS := [
	"res://scripts/presentation/main_menu.gd",
	"res://scripts/presentation/settings_screen.gd",
	"res://scripts/presentation/lobby_screen.gd",
	"res://scripts/presentation/civ_select_screen.gd",
	"res://scripts/presentation/campaign_screen.gd",
	"res://scripts/presentation/replay_browser_screen.gd",
	"res://scripts/presentation/map_editor_screen.gd",
	"res://scripts/presentation/pause_menu.gd",
	"res://scripts/presentation/disconnect_panel.gd",
	"res://scripts/presentation/era_panel.gd",
	"res://scripts/presentation/command_card.gd",
	"res://scripts/presentation/build_menu.gd",
	"res://scripts/presentation/game_hud.gd",
	"res://scripts/presentation/resource_bar.gd",
	"res://scripts/presentation/campaign_objectives_panel.gd",
	"res://scripts/presentation/campaign_result_panel.gd",
]

const MIN_FONT_SIZE := 12
const LARGE_TEXT_SIZE := 24
const CONTRAST_NORMAL := 4.5
const CONTRAST_LARGE := 3.0

## Controles que muestran texto al jugador y por tanto se miden.
const TEXT_CONTROLS := ["Label", "Button", "CheckBox", "OptionButton", "RichTextLabel"]

## Controles con los que se interactúa y que deben poder enfocarse con el teclado.
const FOCUS_CONTROLS := ["Button", "CheckBox", "OptionButton", "LineEdit", "HSlider", "SpinBox"]

var _problems: Array[String] = []
var _measurements: int = 0
var _focus_measurements: int = 0


func _init() -> void:
	print("Auditoría de accesibilidad de la interfaz")
	print("Umbrales: contraste %.1f:1 normal y %.1f:1 grande (%d px), letra mínima %d px"
		% [CONTRAST_NORMAL, CONTRAST_LARGE, LARGE_TEXT_SIZE, MIN_FONT_SIZE])
	var audited := 0
	for path: String in SCRIPTS:
		if not await _audit_screen(path):
			continue
		audited += 1
	print("")
	print("Pantallas auditadas: %d" % audited)
	if audited == 0:
		print("RESULTADO: FALLOS — no se pudo auditar ninguna pantalla")
		quit(1)
		return
	print("Mediciones de texto: %d" % _measurements)
	print("Controles enfocables comprobados: %d" % _focus_measurements)
	if _problems.is_empty():
		print("RESULTADO: OK — sin problemas de accesibilidad medibles")
		quit(0)
		return
	print("RESULTADO: %d problemas" % _problems.size())
	for problem: String in _problems:
		print("  [FALLO] " + problem)
	quit(1)


func _audit_screen(path: String) -> bool:
	var script: Script = load(path)
	if script == null:
		_problems.append("%s: no se pudo cargar el script" % path)
		return false
	var instance: Variant = script.new()
	if instance == null or not (instance is Node):
		_problems.append("%s: no se pudo construir la pantalla" % path)
		return false
	var screen: Node = instance
	root.add_child(screen)
	await process_frame
	await process_frame
	var background := _composite_background(screen)
	var texts := 0
	for node: Node in _walk(screen):
		if not (node is Control):
			continue
		var control := node as Control
		if not _is_visible(control):
			continue
		var kind := _kind_of(control)
		if kind == "":
			continue
		if TEXT_CONTROLS.has(kind):
			texts += _audit_text(path, control, kind, background)
		if FOCUS_CONTROLS.has(kind):
			_audit_focus(path, control, kind)
	print("  %s: %d textos medidos, %d controles enfocables"
		% [path.get_file(), texts, _focusables(screen).size()])
	screen.queue_free()
	await process_frame
	return true


## Controles que reciben foco de verdad, contando los compuestos por su control interno.
func _focusables(screen: Node) -> Array[Control]:
	var result: Array[Control] = []
	for node: Node in _walk(screen):
		if not (node is Control):
			continue
		var control := node as Control
		if not _is_visible(control):
			continue
		if not FOCUS_CONTROLS.has(_kind_of(control)):
			continue
		var target := _focus_target(control)
		if target.focus_mode == Control.FOCUS_NONE or _is_disabled(target):
			continue
		result.append(target)
	return result


## Contraste de un texto contra el fondo compuesto que tiene detrás.
func _audit_text(path: String, control: Control, kind: String, fallback: Color) -> int:
	var text := _text_of(control, kind)
	if text.strip_edges().is_empty():
		return 0
	var size := control.get_theme_font_size("font_size")
	if size < MIN_FONT_SIZE:
		_problems.append("%s: «%s» usa letra de %d px, por debajo del mínimo de %d"
			% [path.get_file(), _short(text), size, MIN_FONT_SIZE])
	var color := control.get_theme_color("font_color")
	var background := _composite_background(control)
	if background.a < 0.01:
		background = fallback
	var shown := _over(color, background)
	var ratio := contrast_ratio(shown, background)
	var needed := CONTRAST_LARGE if size >= LARGE_TEXT_SIZE else CONTRAST_NORMAL
	_measurements += 1
	if ratio + 0.001 < needed:
		_problems.append("%s: «%s» tiene contraste %.2f:1 y necesita %.1f:1 (letra %d px)"
			% [path.get_file(), _short(text), ratio, needed, size])
	return 1


## Alcanzar con el teclado. Algunos controles compuestos, como SpinBox, delegan el
## foco en un control interno; se comprueba el que de verdad lo recibe.
func _audit_focus(path: String, control: Control, kind: String) -> void:
	_focus_measurements += 1
	var target := _focus_target(control)
	if target.focus_mode == Control.FOCUS_NONE and not _is_disabled(target):
		_problems.append("%s: %s «%s» no se puede alcanzar con el teclado"
			% [path.get_file(), kind, _text_of(control, kind)])


func _focus_target(control: Control) -> Control:
	if control is SpinBox:
		var line := (control as SpinBox).get_line_edit()
		if line != null:
			return line
	return control


func _kind_of(control: Control) -> String:
	for kind: String in TEXT_CONTROLS:
		if control.is_class(kind):
			return kind
	for kind: String in FOCUS_CONTROLS:
		if control.is_class(kind):
			return kind
	return ""


func _text_of(control: Control, kind: String) -> String:
	if kind == "OptionButton":
		var option := control as OptionButton
		if option.selected >= 0 and option.selected < option.item_count:
			return option.get_item_text(option.selected)
		return ""
	if kind == "SpinBox":
		return ""
	if control.has_method("get_text"):
		return String(control.call("get_text"))
	return ""


func _is_disabled(control: Control) -> bool:
	if control is BaseButton:
		return (control as BaseButton).disabled
	if control is LineEdit:
		return (control as LineEdit).editable == false
	return false


func _is_visible(control: Control) -> bool:
	var node: Node = control
	while node != null:
		if node is CanvasItem and not (node as CanvasItem).visible:
			return false
		node = node.get_parent()
	return true


## Fondo resultante de componer todas las capas que hay detrás del control:
## paneles, rectángulos de color y el fondo de la pantalla.
func _composite_background(control: Node) -> Color:
	var layers: Array[Color] = []
	var node: Node = control.get_parent() if control.get_parent() != null else control
	while node != null:
		if node is ColorRect:
			layers.push_front((node as ColorRect).color)
		elif node is PanelContainer:
			var style := (node as PanelContainer).get_theme_stylebox("panel")
			if style is StyleBoxFlat:
				layers.push_front((style as StyleBoxFlat).bg_color)
		node = node.get_parent()
	var result := Color(0.0, 0.0, 0.0, 1.0)
	for layer: Color in layers:
		result = _over(layer, result)
	return result


## Color de una capa sobre otra, con transparencia.
func _over(top: Color, bottom: Color) -> Color:
	var alpha := top.a
	var out := Color(
		top.r * alpha + bottom.r * (1.0 - alpha),
		top.g * alpha + bottom.g * (1.0 - alpha),
		top.b * alpha + bottom.b * (1.0 - alpha),
		1.0
	)
	return out


## Luminancia relativa según WCAG 2.1.
static func luminance(color: Color) -> float:
	return (
		0.2126 * _channel(color.r)
		+ 0.7152 * _channel(color.g)
		+ 0.0722 * _channel(color.b)
	)


static func _channel(value: float) -> float:
	var channel := clampf(value, 0.0, 1.0)
	if channel <= 0.03928:
		return channel / 12.92
	return pow((channel + 0.055) / 1.055, 2.4)


## Relación de contraste entre dos colores opacos, de 1:1 a 21:1.
static func contrast_ratio(first: Color, second: Color) -> float:
	var a := luminance(first)
	var b := luminance(second)
	var high := maxf(a, b)
	var low := minf(a, b)
	return (high + 0.05) / (low + 0.05)


func _walk(node: Node) -> Array[Node]:
	var result: Array[Node] = []
	for child: Node in node.get_children():
		result.append(child)
		result.append_array(_walk(child))
	return result


func _short(text: String) -> String:
	var clean := text.strip_edges().replace("\n", " ")
	if clean.length() > 42:
		return clean.substr(0, 42) + "…"
	return clean
