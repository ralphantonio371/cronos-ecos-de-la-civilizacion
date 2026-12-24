class_name CostReport
extends RefCounted

## Desglose legible de costes para la interfaz. No toma decisiones ni toca el
## estado: recibe un coste y un jugador y devuelve texto, de modo que los
## tooltips puedan explicar por qué una acción está disponible o bloqueada.

const NAMES := {
	&"food": "comida",
	&"wood": "madera",
	&"stone": "piedra",
	&"gold": "oro",
	&"knowledge": "conocimiento",
	&"faith": "fe",
	&"energy": "energía",
	&"fuel": "combustible",
	&"data": "datos",
}


static func display_name(key: StringName) -> String:
	## El nombre del recurso se resuelve al pintar, con el valor de la tabla como
	## respaldo si un recurso nuevo todavía no está traducido.
	return Locale.data_text(&"resource", key, String(NAMES.get(key, String(key))))


static func keys_of(cost: Dictionary) -> Array:
	## Orden fijo por recurso canónico para que el texto no cambie entre
	## ejecuciones ni entre clientes.
	var result: Array = []
	for key: StringName in PlayerState.RESOURCE_KEYS:
		if cost.has(key):
			result.append(key)
	for key: Variant in cost.keys():
		if not result.has(key):
			result.append(key)
	return result


static func summary(cost: Dictionary) -> String:
	var parts := PackedStringArray()
	for key: StringName in keys_of(cost):
		parts.append("%d %s" % [int(cost[key]), display_name(key)])
	return " · ".join(parts)


static func missing(cost: Dictionary, player: PlayerState) -> Dictionary:
	## Recursos que faltan, con la cantidad exacta. Vacío significa que alcanza.
	var result: Dictionary = {}
	if player == null:
		return result
	for key: StringName in keys_of(cost):
		var needed := int(cost[key])
		var have := player.get_resource(key)
		if have < needed:
			result[key] = needed - have
	return result


static func affordable(cost: Dictionary, player: PlayerState) -> bool:
	return missing(cost, player).is_empty()


static func missing_text(cost: Dictionary, player: PlayerState) -> String:
	var gaps := missing(cost, player)
	var parts := PackedStringArray()
	for key: StringName in keys_of(gaps):
		parts.append("%d %s" % [int(gaps[key]), display_name(key)])
	return ", ".join(parts)


static func breakdown(cost: Dictionary, player: PlayerState) -> String:
	## Una línea por recurso con lo que cuesta y lo que hay, marcando en rojo
	## lógico (texto) lo que falta para que el tooltip se explique solo.
	var lines := PackedStringArray()
	for key: StringName in keys_of(cost):
		var needed := int(cost[key])
		var line := "%s: %d" % [display_name(key), needed]
		if player != null:
			var have := player.get_resource(key)
			if have < needed:
				line += " (tienes %d, faltan %d)" % [have, needed - have]
			else:
				line += " (tienes %d)" % have
		lines.append(line)
	return "\n".join(lines)


static func tooltip(cost: Dictionary, player: PlayerState, header: String = "") -> String:
	## Tooltip completo: encabezado opcional, desglose y veredicto. Sirve igual
	## para tecnologías, eras y producción.
	var parts := PackedStringArray()
	if not header.is_empty():
		parts.append(header)
	var lines := breakdown(cost, player)
	if not lines.is_empty():
		parts.append(lines)
	if player != null:
		if affordable(cost, player):
			parts.append("Puedes pagarlo ahora.")
		else:
			parts.append("Falta: %s" % missing_text(cost, player))
	return "\n".join(parts)
