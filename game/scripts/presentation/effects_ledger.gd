class_name EffectsLedger
extends RefCounted

## Registro de efectos visuales de batalla. Es la mitad pensante de los efectos:
## lee el estado de la simulación tick a tick, compara con lo que vio la última
## vez y devuelve la lista de sucesos que la capa 3D debe dibujar (impacto,
## proyectil, muerte, fuego, derrumbe, ceniza).
##
## Regla que no se rompe: este archivo no escribe ni un campo de `GameState`.
## Solo lee `entities`, `hp`, `alive` y las posiciones. Por eso el hash de la
## simulación es idéntico con efectos y sin ellos, y hay una prueba que lo
## demuestra comparando dos partidas iguales.
##
## Todo lo que aquí se decide es determinista: no hay `randf()` ni reloj. La
## variación de cada suceso sale de una mezcla entera del identificador y del
## tick, así que dos ejecuciones con el mismo estado dibujan lo mismo.

## Sucesos que la capa 3D sabe dibujar.
enum Kind {
	IMPACT,      ## Chispazo o polvo donde entra un golpe cuerpo a cuerpo.
	PROJECTILE,  ## Flecha o piedra de asedio volando del atacante al objetivo.
	DEATH,       ## Nube de polvo al caer una unidad.
	FIRE,        ## Un edificio arde; la intensidad sube según la vida perdida.
	COLLAPSE,    ## Un edificio se derrumba: humo denso y cráter.
	ASH,         ## Ceniza que queda flotando después del derrumbe.
}

## Límite de decals por preset. El suelo guarda huellas y cráteres durante la
## partida, pero nunca más de estas: al llegar al tope se recicla la más antigua
## en orden circular, que es determinista y no depende del azar.
const DECAL_LIMITS := {
	GraphicsQuality.Preset.LOW: 12,
	GraphicsQuality.Preset.MEDIUM: 24,
	GraphicsQuality.Preset.HIGH: 40,
	GraphicsQuality.Preset.ULTRA: 56,
}

## Por debajo de esta fracción de vida un edificio empieza a arder.
const FIRE_THRESHOLD: float = 0.6

## Salto de intensidad de fuego que merece un suceso nuevo. Sin esto el fuego
## emitiría un suceso por tick y no aportaría nada visual.
const FIRE_STEP: float = 0.25

var _preset: int = GraphicsQuality.Preset.MEDIUM
var _known: Dictionary = {}
var _fires: Dictionary = {}
var _decals: Array = []
var _decal_cursor: int = 0
var _decal_written: int = 0
var _seeded: bool = false

## Contadores de lo que se vio, independientes del preset: sirven para probar
## que reducir los efectos en `LOW` no pierde información de juego.
var stats: Dictionary = {
	&"golpes": 0,
	&"bajas": 0,
	&"derribos": 0,
	&"sucesos": 0,
}


func setup(state: GameState, preset: int) -> void:
	## Arranca el registro sobre un estado ya construido. La primera foto no
	## genera sucesos: si no, se dibujaría una batalla que no ha ocurrido.
	_preset = preset
	_known.clear()
	_fires.clear()
	_decal_cursor = 0
	_decal_written = 0
	_decals.clear()
	_decals.resize(decal_limit())
	for index: int in _decals.size():
		_decals[index] = Vector2.ZERO
	for key: StringName in stats:
		stats[key] = 0
	_snapshot(state)
	_seeded = true


func decal_limit() -> int:
	return int(DECAL_LIMITS.get(_preset, DECAL_LIMITS[GraphicsQuality.Preset.MEDIUM]))


func decal_count() -> int:
	return mini(_decal_written, decal_limit())


func decal_written() -> int:
	return _decal_written


func decal_at(slot: int) -> Vector2:
	if slot < 0 or slot >= _decals.size():
		return Vector2.ZERO
	return _decals[slot]


func decal_cursor() -> int:
	return _decal_cursor


func fire_intensity(entity_id: int) -> float:
	return float(_fires.get(entity_id, 0.0))


func burning_ids() -> Array:
	var ids: Array = _fires.keys()
	ids.sort()
	return ids


func observe(state: GameState) -> Array:
	## Devuelve los sucesos de este tick. Cada suceso es un diccionario con
	## `kind`, `position` (mundo, x e y sobre el plano) y los datos que su
	## dibujo necesita.
	var events: Array = []
	if not _seeded:
		setup(state, _preset)
		return events
	var attackers := _attackers_by_target(state)
	var seen := {}
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		seen[entity_id] = true
		var previous: Dictionary = _known.get(entity_id, {})
		if previous.is_empty():
			continue
		if entity.hp < int(previous[&"hp"]):
			stats[&"golpes"] += 1
			_emit_damage(state, events, entity, attackers)
		_track_fire(events, entity)
	for entity_id: int in _known.keys():
		if seen.has(entity_id):
			continue
		var previous: Dictionary = _known[entity_id]
		_emit_death(events, entity_id, previous)
	_snapshot(state)
	stats[&"sucesos"] += events.size()
	return events


func _emit_damage(state: GameState, events: Array, target: SimEntity, attackers: Dictionary) -> void:
	var position := _world(target)
	var attacker: SimEntity = state.get_entity(int(attackers.get(target.id, 0)))
	if attacker != null and attacker.projectiles_enabled and _with_projectiles():
		events.append({
			&"kind": Kind.PROJECTILE,
			&"from": _world(attacker),
			&"position": position,
			&"arc": 1.6 + 0.9 * _noise(attacker.id, target.id),
			&"travel": 0.22 + 0.10 * _noise(target.id, attacker.id),
		})
		return
	if _with_impacts():
		events.append({
			&"kind": Kind.IMPACT,
			&"position": position,
			&"strength": 0.6 + 0.4 * _noise(target.id, target.hp),
		})


func _emit_death(events: Array, entity_id: int, previous: Dictionary) -> void:
	var position: Vector2 = previous[&"position"]
	if bool(previous[&"building"]):
		stats[&"derribos"] += 1
		events.append({
			&"kind": Kind.COLLAPSE,
			&"position": position,
			&"scale": float(previous[&"radius"]) / 1000.0,
		})
		add_decal(position)
		if _with_ash():
			events.append({
				&"kind": Kind.ASH,
				&"position": position,
				&"radius": 2.0 + float(previous[&"radius"]) / 500.0,
			})
		_fires.erase(entity_id)
		return
	stats[&"bajas"] += 1
	add_decal(position)
	if _with_dust():
		events.append({
			&"kind": Kind.DEATH,
			&"position": position,
			&"strength": 0.5 + 0.5 * _noise(entity_id, int(previous[&"hp"])),
		})
	_fires.erase(entity_id)


func _track_fire(events: Array, entity: SimEntity) -> void:
	if not entity.is_building or entity.max_hp <= 0:
		return
	var ratio := float(entity.hp) / float(entity.max_hp)
	if ratio > FIRE_THRESHOLD:
		_fires.erase(entity.id)
		return
	var intensity := clampf(1.0 - ratio / FIRE_THRESHOLD, 0.0, 1.0)
	var was_burning := _fires.has(entity.id)
	var previous := fire_intensity(entity.id)
	_fires[entity.id] = intensity
	# Solo se avisa al encenderse y cada escalón de intensidad: el emisor se
	# queda encendido entre medias y repetirlo cada tick no aporta nada.
	if was_burning and int(previous / FIRE_STEP) == int(intensity / FIRE_STEP):
		return
	events.append({
		&"kind": Kind.FIRE,
		&"entity_id": entity.id,
		&"position": _world(entity),
		&"intensity": intensity,
		&"radius": float(entity.radius_raw) / 1000.0,
	})


func add_decal(position: Vector2) -> int:
	## Guarda una huella en el suelo y devuelve su ranura. Al pasar del límite
	## se reescribe la más antigua: reciclado circular, sin azar.
	var limit := decal_limit()
	if limit <= 0:
		return -1
	var slot := _decal_cursor
	_decals[slot] = position
	_decal_cursor = (slot + 1) % limit
	_decal_written += 1
	return slot


func _attackers_by_target(state: GameState) -> Dictionary:
	## Quién está golpeando a quién en este tick. Se prefiere al atacante que
	## dispara proyectiles, porque es el que explica el impacto a distancia.
	var result := {}
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		if entity.attack_target_id == 0:
			continue
		var current := int(result.get(entity.attack_target_id, 0))
		if current == 0:
			result[entity.attack_target_id] = entity.id
			continue
		if entity.projectiles_enabled:
			var previous: SimEntity = state.get_entity(current)
			if previous == null or not previous.projectiles_enabled:
				result[entity.attack_target_id] = entity.id
	return result


func _snapshot(state: GameState) -> void:
	_known.clear()
	for entity_id: int in state.sorted_entity_ids():
		var entity: SimEntity = state.entities[entity_id]
		_known[entity_id] = {
			&"hp": entity.hp,
			&"building": entity.is_building,
			&"position": _world(entity),
			&"radius": entity.radius_raw,
		}


func _world(entity: SimEntity) -> Vector2:
	return Vector2(float(entity.position.x.raw) / 1000.0, float(entity.position.y.raw) / 1000.0)


func _with_impacts() -> bool:
	return _preset >= GraphicsQuality.Preset.MEDIUM


func _with_projectiles() -> bool:
	return _preset >= GraphicsQuality.Preset.MEDIUM


func _with_dust() -> bool:
	return _preset >= GraphicsQuality.Preset.MEDIUM


func _with_ash() -> bool:
	return _preset >= GraphicsQuality.Preset.HIGH


func _noise(a: int, b: int) -> float:
	## Ruido entero determinista en [0, 1): la misma pareja da siempre el mismo
	## valor, sin depender del azar global ni del orden de ejecución.
	var mixed := (a * 73856093) ^ (b * 19349663)
	mixed = (mixed ^ (mixed >> 13)) * 1274126177
	mixed = mixed ^ (mixed >> 16)
	return float(absi(mixed) % 1000) / 1000.0

