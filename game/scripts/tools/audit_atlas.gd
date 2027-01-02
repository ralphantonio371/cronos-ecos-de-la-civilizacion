extends SceneTree

## Audita un atlas horneado y muestra las medidas reales. Sin argumentos
## comprueba el atlas de ejemplo del repositorio.
## Uso:
##   godot --headless --path game --script res://scripts/tools/audit_atlas.gd
##   godot --headless --path game --script res://scripts/tools/audit_atlas.gd -- \
##       --ruta=res://assets/sprites/<pieza>/atlas.json --rumbos=16

const ATLAS_EJEMPLO := "res://assets/sprites/unidad_infanteria_era3/atlas.json"


func _initialize() -> void:
	var ruta := ATLAS_EJEMPLO
	var rumbos := 16
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--ruta="):
			ruta = arg.trim_prefix("--ruta=")
		elif arg.begins_with("--rumbos="):
			rumbos = int(arg.trim_prefix("--rumbos="))
	var atlas := SpriteAtlas.cargar(ruta)
	if atlas == null:
		print("[FALLO] no se pudo cargar el atlas: " + ruta)
		quit(1)
		return
	var resultado := AtlasAudit.auditar(atlas, {
		&"ruta_json": ruta,
		&"rumbos_esperados": rumbos,
	})
	print("Auditoría de " + ruta)
	var medidas: Dictionary = resultado["medidas"]
	var claves: Array[String] = []
	for clave: Variant in medidas.keys():
		claves.append(String(clave))
	claves.sort()
	for clave: String in claves:
		print("  %s: %s" % [clave, str(medidas[clave])])
	for aviso: String in resultado["avisos"]:
		print("  aviso: " + aviso)
	for error: String in resultado["errores"]:
		print("  [ERROR] " + error)
	if resultado["ok"]:
		print("RESULTADO: OK")
		quit(0)
	else:
		print("RESULTADO: FALLOS")
		quit(1)
