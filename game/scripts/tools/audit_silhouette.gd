extends SceneTree

## Auditoría de siluetas: rasteriza el modelo de unidad y de edificio de cada era
## y mide el solape entre todas las parejas. Dos eras que se parezcan demasiado
## se leen igual en pantalla, así que el solape tiene que quedar bajo. Hace lo
## mismo con los cinco roles de unidad: un lancero y un arquero tienen que
## distinguirse a simple vista, no solo por el color del bando.
## Imprime los números reales y devuelve 0 si todo está dentro del límite.

const MAX_UNIT_IOU := 0.90
const MAX_BUILDING_IOU := 0.90
const MAX_ROLE_IOU := 0.80
const ROLES: Array[StringName] = [&"civil", &"infanteria", &"arquero", &"caballeria", &"asedio"]


func _initialize() -> void:
	var fallos := 0
	var siluetas_unidad: Array = []
	var siluetas_edificio: Array = []
	for era in range(1, 16):
		siluetas_unidad.append(Silhouette.rasterize(ModelLibrary.unit_mesh(era)))
		siluetas_edificio.append(Silhouette.rasterize(ModelLibrary.building_mesh(era)))

	print("Siluetas de unidad (cobertura de píxeles llenos):")
	for i in range(siluetas_unidad.size()):
		var cobertura := Silhouette.coverage(siluetas_unidad[i])
		print("  era %2d -> %.3f" % [i + 1, cobertura])
		if cobertura <= 0.0:
			print("    FALLO: silueta vacía")
			fallos += 1

	var peor_unidad := _peor_pareja(siluetas_unidad)
	print(
		"Unidad: peor solape %.3f entre eras %d y %d (límite %.2f)"
		% [peor_unidad.iou, peor_unidad.a, peor_unidad.b, MAX_UNIT_IOU]
	)
	if peor_unidad.iou > MAX_UNIT_IOU:
		fallos += 1

	var peor_edificio := _peor_pareja(siluetas_edificio)
	print(
		"Edificio: peor solape %.3f entre eras %d y %d (límite %.2f)"
		% [peor_edificio.iou, peor_edificio.a, peor_edificio.b, MAX_BUILDING_IOU]
	)
	if peor_edificio.iou > MAX_BUILDING_IOU:
		fallos += 1

	fallos += _auditar_roles()

	var con_geometria := 0
	for era in range(1, 16):
		var metricas := ModelLibrary.metrics(ModelLibrary.unit_mesh(era))
		if metricas.vertices > 0 and metricas.triangles > 0:
			con_geometria += 1
		else:
			print("FALLO: la unidad de la era %d no tiene geometría" % era)
			fallos += 1
	print("Unidades con geometría real: %d de 15" % con_geometria)

	if fallos == 0:
		print("AUDITORÍA DE SILUETAS: OK")
	else:
		print("AUDITORÍA DE SILUETAS: %d fallos" % fallos)
	quit(0 if fallos == 0 else 1)


func _auditar_roles() -> int:
	## Se comparan los roles con el mismo rasero dentro de dos eras distintas: si
	## en alguna de las dos el par se confunde, la silueta no está resuelta.
	var fallos := 0
	for era: int in [5, 12]:
		var siluetas: Array = []
		for role: StringName in ROLES:
			var mesh := ModelLibrary.unit_mesh(era, &"", role)
			var grid := Silhouette.rasterize(mesh)
			siluetas.append(grid)
			if Silhouette.coverage(grid) <= 0.0:
				print("FALLO: el rol %s de la era %d no tiene silueta" % [role, era])
				fallos += 1
		var peor := {"iou": 0.0, "a": &"", "b": &""}
		for i in range(siluetas.size()):
			for j in range(i + 1, siluetas.size()):
				var valor := Silhouette.iou(siluetas[i], siluetas[j])
				if valor > peor.iou:
					peor = {"iou": valor, "a": ROLES[i], "b": ROLES[j]}
		print(
			"Roles era %d: peor solape %.3f entre %s y %s (límite %.2f)"
			% [era, peor.iou, peor.a, peor.b, MAX_ROLE_IOU]
		)
		if peor.iou > MAX_ROLE_IOU:
			fallos += 1
	return fallos


func _peor_pareja(siluetas: Array) -> Dictionary:
	var peor := {"iou": 0.0, "a": 0, "b": 0}
	for i in range(siluetas.size()):
		for j in range(i + 1, siluetas.size()):
			var valor := Silhouette.iou(siluetas[i], siluetas[j])
			if valor > peor.iou:
				peor = {"iou": valor, "a": i + 1, "b": j + 1}
	return peor
