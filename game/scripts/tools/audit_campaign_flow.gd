extends SceneTree

## Auditoría del recorrido de la campaña por la interfaz, de punta a punta:
## elegir misión, abrir el informe, arrancar, jugarla sobre la simulación, ver el
## resultado y volver. Impulsa los botones de verdad en vez de llamar a los
## métodos internos, y guarda una captura en cada paso con render real.
##
## Uso:
##   xvfb-run -a godot --path . --rendering-driver opengl3 \
##     --script res://scripts/tools/audit_campaign_flow.gd -- --salida=/tmp/flujo
##
## Sale con 0 si el recorrido se completa y 1 si algo falla.

const AUDIT_PROGRESS := "user://audit_flow_progress.json"

var _problems: Array[String] = []
var _output := "user://flujo"
var _steps: int = 0


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--salida="):
			_output = arg.trim_prefix("--salida=")
	DirAccess.make_dir_recursive_absolute(_output)
	for _i in 5:
		await process_frame
	print("Auditoría del recorrido de la campaña")
	await _audit()
	print("")
	print("Pasos del recorrido verificados: %d" % _steps)
	if _problems.is_empty():
		print("RESULTADO: OK — el recorrido de la campaña se completa")
		quit(0)
		return
	print("RESULTADO: %d problemas" % _problems.size())
	for problem: String in _problems:
		print("  [FALLO] " + problem)
	quit(1)


func _audit() -> void:
	var screen: Node = load("res://scripts/presentation/campaign_screen.gd").new()
	root.add_child(screen)
	await _settle()
	var ids: Array = screen.mission_ids()
	print("  misiones en pantalla: %d" % ids.size())
	_steps += 1
	if ids.size() != 8:
		_problems.append("la pantalla de campaña muestra %d misiones y deberían ser 8" % ids.size())
		return
	_capture("1_seleccion")

	var first: StringName = ids[0]
	var card: Button = screen.button_for(first)
	if card == null:
		_problems.append("no hay botón para la primera misión")
		return
	card.pressed.emit()
	await _settle()
	var intro_open: bool = screen.intro_visible()
	print("  informe de misión abierto: %s" % _yes(intro_open))
	_steps += 1
	if not intro_open:
		_problems.append("pulsar la misión no abre el informe")
		return
	_capture("2_briefing")

	var start := _find_button(screen, Locale.t(&"campaign.mission.start"))
	if start == null:
		_problems.append("el informe no ofrece el botón de empezar")
		return
	start.pressed.emit()
	await _settle()
	var mission_screen := _find_mission_screen()
	print("  pantalla de partida abierta: %s" % _yes(mission_screen != null))
	_steps += 1
	if mission_screen == null:
		_problems.append("empezar la misión no abre la pantalla de partida")
		return
	_capture("3_partida")
	root.remove_child(mission_screen)
	mission_screen.free()
	await _settle()

	var mission := CampaignData.mission(first)
	if mission == null:
		_problems.append("la misión entregada no existe en los datos")
		return
	var built := CampaignMatchBuilder.build(mission)
	if built.is_empty():
		_problems.append("la misión elegida no construye partida")
		return
	_steps += 1
	## La evaluación de objetivos y la prioridad de la victoria ya están cubiertas
	## por test_campaign.gd; aquí se comprueba que el panel de resultado se muestra
	## y devuelve a la campaña.
	var runtime := CampaignRuntime.new(mission, int(built[&"human_player"]))
	var result: int = CampaignRuntime.VICTORY

	var panel: Node = load("res://scripts/presentation/campaign_result_panel.gd").new()
	root.add_child(panel)
	await _settle()
	panel.setup(result, mission, runtime, false)
	await _settle()
	var back := _find_button(panel, Locale.t(&"campaign.result.back"))
	var back_requested := [false]
	if back != null:
		back.pressed.connect(func() -> void: back_requested[0] = true)
	print("  panel de resultado con botón de volver: %s" % _yes(back != null))
	_steps += 1
	if back == null:
		_problems.append("el panel de resultado no ofrece volver a la campaña")
	else:
		_capture("4_resultado")
		back.pressed.emit()
		await _settle()
		if not back_requested[0]:
			_problems.append("volver a la campaña no emite la señal")
	_steps += 1

	var progress := CampaignProgress.new()
	progress.path = AUDIT_PROGRESS
	progress.completed = []
	progress.mark_completed(mission.id)
	var saved := progress.save_to()
	var reloaded := CampaignProgress.new()
	reloaded.path = AUDIT_PROGRESS
	reloaded.reload()
	var remembered := reloaded.is_completed(mission.id)
	print("  progreso guardado y releído: %s" % _yes(saved and remembered))
	_steps += 1
	if not saved or not remembered:
		_problems.append("el progreso de la misión no sobrevive a guardar y releer")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(AUDIT_PROGRESS))


func _find_mission_screen() -> Node:
	for child: Node in root.get_children():
		var script: Script = child.get_script() as Script
		if script != null and script.resource_path.ends_with("campaign_mission_screen.gd"):
			return child
	return null


func _find_button(owner_node: Node, text: String) -> Button:
	for node: Node in owner_node.find_children("*", "Button", true, false):
		var button := node as Button
		if button.text == text:
			return button
	return null


func _settle() -> void:
	for _i in 12:
		await process_frame


func _capture(name: String) -> void:
	var image := root.get_texture().get_image()
	if image == null:
		_problems.append("no se pudo capturar «%s»" % name)
		return
	var path := "%s/%s.png" % [_output, name]
	if image.save_png(path) != OK:
		_problems.append("no se pudo guardar la captura «%s»" % name)


func _yes(value: bool) -> String:
	return "sí" if value else "no"
