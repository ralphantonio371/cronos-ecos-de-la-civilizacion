extends SceneTree

## Captura las pantallas de interfaz con render real y mide, sobre la ventana de
## verdad, si algo se sale de la pantalla al aplicar un factor de escalado.
##
## Uso:
##   xvfb-run -a godot --path . --rendering-driver opengl3 \
##     --script res://scripts/tools/capture_ui.gd -- --escala=2.0 --salida=/tmp/capturas
##
## Escribe un PNG por pantalla y una línea por pantalla con su desborde medido en
## píxeles. Sale con 0 si ninguna pantalla desborda y 1 si alguna lo hace.

const SCREENS := [
	["menu_principal", "res://scripts/presentation/main_menu.gd"],
	["ajustes", "res://scripts/presentation/settings_screen.gd"],
	["sala", "res://scripts/presentation/lobby_screen.gd"],
	["civilizaciones", "res://scripts/presentation/civ_select_screen.gd"],
	["campaña", "res://scripts/presentation/campaign_screen.gd"],
	["repeticiones", "res://scripts/presentation/replay_browser_screen.gd"],
	["editor", "res://scripts/presentation/map_editor_screen.gd"],
	["pausa", "res://scripts/presentation/pause_menu.gd"],
	["desconexion", "res://scripts/presentation/disconnect_panel.gd"],
]

## Algunas pantallas se construyen solo al mostrarse. Se abren antes de medir para
## no capturar un panel vacío y dar por bueno lo que nunca se dibujó.
const SHOW_CALLS := {
	"desconexion": "show_disconnect",
}

var _scale := 1.0
var _output := "user://capturas"
var _problems: Array[String] = []


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--escala="):
			_scale = float(arg.trim_prefix("--escala="))
		elif arg.begins_with("--salida="):
			_output = arg.trim_prefix("--salida=")
	DirAccess.make_dir_recursive_absolute(_output)
	print("Captura de interfaz | escala %.1f | salida %s" % [_scale, _output])
	## La ventana termina de configurarse en los primeros cuadros y sobrescribe el
	## factor si se fija demasiado pronto, así que se aplica cuando ya está lista.
	for _i in 5:
		await process_frame
	root.content_scale_factor = _scale
	for _i in 10:
		await process_frame
	var visible := root.get_visible_rect()
	print("Área visible: %.0f x %.0f" % [visible.size.x, visible.size.y])
	var captured := 0
	for entry: Array in SCREENS:
		var name: String = entry[0]
		var script: Script = load(entry[1])
		if script == null:
			_problems.append("%s: no se pudo cargar" % name)
			continue
		var screen: Node = script.new()
		root.add_child(screen)
		for _i in 5:
			await process_frame
		if SHOW_CALLS.has(name) and screen.has_method(SHOW_CALLS[name]):
			screen.call(SHOW_CALLS[name], Locale.t(&"net.disconnected.hint"))
		for _i in 20:
			await process_frame
		root.content_scale_factor = _scale
		for _i in 10:
			await process_frame
		var worst := {}
		var overflow := _measure(screen, visible, worst)
		var image := root.get_texture().get_image()
		var path := "%s/%s_%d.png" % [_output, name, int(_scale * 100.0)]
		var error := image.save_png(path)
		if error != OK:
			_problems.append("%s: no se pudo guardar la captura (%d)" % [name, error])
		captured += 1
		print("  %-16s desborde %6.0f px  imagen %dx%d -> %s"
			% [name, overflow, image.get_width(), image.get_height(), path.get_file()])
		if overflow > 1.0:
			print("    culpable: %s" % worst.get("detalle", "?"))
			_problems.append("%s: se sale %.0f px de la pantalla al %.0f %% de escalado (%s)"
				% [name, overflow, _scale * 100.0, worst.get("detalle", "?")])
		root.remove_child(screen)
		screen.free()
		await process_frame
	print("Pantallas capturadas: %d" % captured)
	if _problems.is_empty():
		print("RESULTADO: OK — ninguna pantalla se sale con escala %.1f" % _scale)
		quit(0)
		return
	print("RESULTADO: %d problemas" % _problems.size())
	for problem: String in _problems:
		print("  [FALLO] " + problem)
	quit(1)


## Mayor desborde de cualquier control visible fuera del área visible, sin contar
## lo que está dentro de un contenedor con desplazamiento, que puede desbordar.
func _measure(screen: Node, visible: Rect2, worst_control: Dictionary = {}) -> float:
	var worst := 0.0
	for node: Node in _walk(screen):
		if not (node is Control):
			continue
		var control := node as Control
		if not _is_visible(control) or _is_scrollable(control):
			continue
		var rect := control.get_global_rect()
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		var excess := maxf(maxf(rect.end.x - visible.end.x, rect.end.y - visible.end.y),
			maxf(visible.position.x - rect.position.x, visible.position.y - rect.position.y))
		if excess > worst:
			worst = excess
			worst_control["detalle"] = "%s %s rect=%s cadena=%s" % [control.get_class(), control.name, str(rect), _chain(control)]
	return worst


func _chain(control: Control) -> String:
	var parts: Array[String] = []
	var node: Node = control.get_parent()
	while node != null and parts.size() < 6:
		parts.append("%s:%s" % [node.get_class(), node.name])
		node = node.get_parent()
	return " < ".join(parts)


func _is_scrollable(control: Control) -> bool:
	var node: Node = control.get_parent()
	while node != null:
		if node is ScrollContainer:
			return true
		if node is Control and (node as Control).clip_contents:
			return true
		node = node.get_parent()
	return false


func _is_visible(control: Control) -> bool:
	var node: Node = control
	while node != null:
		if node is CanvasItem and not (node as CanvasItem).visible:
			return false
		if node is CanvasLayer and not (node as CanvasLayer).visible:
			return false
		node = node.get_parent()
	return true


func _walk(node: Node) -> Array[Node]:
	var result: Array[Node] = []
	for child: Node in node.get_children():
		result.append(child)
		result.append_array(_walk(child))
	return result
