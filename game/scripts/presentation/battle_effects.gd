class_name BattleEffects
extends Node3D

## Efectos de batalla en el mundo 3D: polvo, impactos, flechas, fuego, humo,
## derrumbes, ceniza y las huellas que quedan en el suelo. Es la mitad que
## dibuja; quién decide qué pasa es `EffectsLedger`, que solo lee la simulación.
##
## Todo se dibuja con `CPUParticles3D` y mallas sencillas generadas por código,
## nada importado, y con cantidad de partículas por preset: en `LOW` quedan los
## mínimos que cuentan la batalla y se apagan las flechas y la ceniza, sin que la
## información de juego se pierda, porque las barras de vida y el HUD siguen
## diciendo lo mismo.
##
## El coste está acotado por construcción: como mucho un emisor de fuego por
## edificio ardiendo, un número fijo de proyectiles en vuelo y el límite de
## decales del preset.

const MAX_PROJECTILES: int = 32
const DECAL_DISCS: int = 3
const DECAL_RADII: Array = [0.85, 0.62, 0.45]
const DECAL_Y: float = 0.12
const PROJECTILE_SPEED_SCALE: float = 1.0
## Cráteres: el hueco que deja un edificio al derrumbarse. Se dibujan en anillo
## circular y con tope, igual que las huellas: el más viejo se reescribe.
const MAX_CRATERS: int = 8
const CRATER_Y: float = 0.10

var _ledger: EffectsLedger
var _ledger_state: GameState = null
var _preset: int = GraphicsQuality.Preset.MEDIUM
var _decal_multimesh: MultiMesh
var _decal_mesh_instance: MultiMeshInstance3D = null
var _decal_material: StandardMaterial3D
var _projectiles: Array = []
var _free_projectiles: Array = []
var _fires: Dictionary = {}
var _materials: Dictionary = {}
var _particle_mesh: QuadMesh
var _decals_drawn: int = 0
var _craters: Array = []
var _crater_cursor: int = 0
var _craters_placed: int = 0
var _soft_texture_cache: GradientTexture2D = null


func setup(state: GameState, preset: int) -> void:
	_preset = preset
	_ledger = EffectsLedger.new()
	_ledger.setup(state, preset)
	_particle_mesh = QuadMesh.new()
	_particle_mesh.size = Vector2(0.18, 0.18)
	_build_decals(preset)
	for index: int in MAX_CRATERS:
		_craters.append(_build_crater())
	for index: int in MAX_PROJECTILES:
		_free_projectiles.append(_build_projectile())


func apply_graphics_preset(preset: int) -> void:
	## Cambiar de preset en caliente no puede dejar basura: se reinicia el
	## registro con el límite nuevo y se vacían los emisores de fuego.
	if _ledger == null or preset == _preset:
		return
	_preset = preset
	for entity_id: int in _fires.keys():
		_clear_fire(entity_id)
	_build_decals(preset)
	_decals_drawn = 0
	_ledger = EffectsLedger.new()
	if _ledger_state != null:
		_ledger.setup(_ledger_state, preset)


func decal_limit() -> int:
	return _ledger.decal_limit() if _ledger != null else 0


func decal_count() -> int:
	return _ledger.decal_count() if _ledger != null else 0


func decal_slot(slot: int) -> Vector2:
	return _ledger.decal_at(slot) if _ledger != null else Vector2.ZERO


func active_projectiles() -> int:
	return _projectiles.size()


func burning_count() -> int:
	return _fires.size()


func ledger_stats() -> Dictionary:
	return _ledger.stats if _ledger != null else {}


func update_from_state(state: GameState, delta: float) -> void:
	if _ledger == null:
		return
	_ledger_state = state
	for event: Dictionary in _ledger.observe(state):
		_dispatch(event)
	_sync_decals()
	_advance_projectiles(delta)


func _dispatch(event: Dictionary) -> void:
	match int(event[&"kind"]):
		EffectsLedger.Kind.IMPACT:
			_burst(
				_to_world(event[&"position"], 0.5),
				4 if _preset == GraphicsQuality.Preset.LOW else 8,
				Color(0.78, 0.70, 0.55),
				0.10,
				2.4,
				0.35 + 0.15 * float(event.get(&"strength", 1.0))
			)
		EffectsLedger.Kind.PROJECTILE:
			_launch_projectile(event)
		EffectsLedger.Kind.DEATH:
			_burst(
				_to_world(event[&"position"], 0.35),
				10,
				Color(0.72, 0.64, 0.52),
				0.13,
				1.7,
				0.7
			)
		EffectsLedger.Kind.FIRE:
			_ensure_fire(event)
		EffectsLedger.Kind.COLLAPSE:
			_collapse(event)
		EffectsLedger.Kind.ASH:
			_ash(event)


func _burst(position: Vector3, amount: int, color: Color, size: float, speed: float, lifetime: float) -> void:
	var emitter := CPUParticles3D.new()
	emitter.mesh = _mesh_for(size)
	emitter.material_override = _material_for(color)
	emitter.color_ramp = _fade_ramp(color)
	emitter.amount = maxi(amount, 1)
	emitter.lifetime = lifetime
	emitter.one_shot = true
	emitter.explosiveness = 0.9
	emitter.direction = Vector3.UP
	emitter.spread = 65.0
	emitter.initial_velocity_min = speed * 0.4
	emitter.initial_velocity_max = speed
	emitter.gravity = Vector3(0.0, -3.6, 0.0)
	emitter.scale_amount_min = 0.6
	emitter.scale_amount_max = 1.4
	# Una partícula no proyecta sombra: su quad de cara a la cámara deja una
	# franja negra larguísima en el suelo, que es ensemble suciedad y no efecto.
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitter.position = position
	add_child(emitter)
	emitter.emitting = true
	emitter.finished.connect(emitter.queue_free)


func _collapse(event: Dictionary) -> void:
	var position := _to_world(event[&"position"], 0.6)
	var scale: float = event.get(&"scale", 1.0)
	var amount := int(COLLAPSE_AMOUNT if _preset != GraphicsQuality.Preset.LOW else COLLAPSE_AMOUNT / 2)
	_burst(position, amount, Color(0.55, 0.52, 0.48), 0.24 + 0.06 * scale, 3.2 + scale, 1.6)
	_burst(position + Vector3(0.0, 1.2, 0.0), amount / 2, Color(0.32, 0.30, 0.29), 0.30, 1.4, 2.4)
	# El cráter es adorno, no información: se dibuja en todos los presets menos en
	# Bajo, donde lo que tiene que quedar es la huella del suelo y el humo.
	if _preset != GraphicsQuality.Preset.LOW:
		_place_crater(position, scale)


const COLLAPSE_AMOUNT: int = 32


## Cuántos cráteres hay dibujados ahora mismo (con tope).
func crater_count() -> int:
	return mini(_craters_placed, MAX_CRATERS)


func _build_crater() -> Node3D:
	## Un cráter es un hueco oscuro con la tierra levantada alrededor: un disco
	## hundido y un anillo más claro. Todo generado por código, como el resto del
	## arte del proyecto, y sin sombra propia para no ensuciar la luz de la escena.
	var root := Node3D.new()
	var hollow := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.02
	disc.radial_segments = 18
	disc.rings = 1
	hollow.mesh = disc
	hollow.material_override = _decal_like_material(Color(0.08, 0.07, 0.06, 0.88))
	hollow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hollow.position = Vector3(0.0, CRATER_Y, 0.0)
	root.add_child(hollow)
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.92
	torus.outer_radius = 1.30
	torus.rings = 18
	torus.ring_segments = 8
	rim.mesh = torus
	rim.material_override = _decal_like_material(Color(0.26, 0.20, 0.15, 0.80))
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rim.position = Vector3(0.0, CRATER_Y, 0.0)
	root.add_child(rim)
	root.visible = false
	add_child(root)
	return root


func _decal_like_material(color: Color) -> StandardMaterial3D:
	## Material plano como el de las huellas: sin sombreado, para que el cráter se
	## lea como marca en el suelo y no como una pieza más de la escena.
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 1.0
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func _place_crater(position: Vector3, scale: float) -> void:
	## Coloca el cráter en anillo: al pasar del tope se reescribe el más viejo, que
	## es determinista y no depende del azar ni de la duración de la partida.
	if _craters.is_empty():
		return
	var crater: Node3D = _craters[_crater_cursor]
	_crater_cursor = (_crater_cursor + 1) % MAX_CRATERS
	var radius := clampf(0.8 + 0.45 * scale, 0.9, 2.6)
	crater.position = Vector3(position.x, 0.0, position.z)
	crater.scale = Vector3(radius, 1.0, radius)
	crater.visible = true
	_craters_placed += 1


func _ash(event: Dictionary) -> void:
	var position := _to_world(event[&"position"], 1.0)
	var radius: float = event.get(&"radius", 2.0)
	var emitter := CPUParticles3D.new()
	emitter.mesh = _mesh_for(0.12)
	emitter.material_override = _material_for(Color(0.62, 0.60, 0.58))
	emitter.color_ramp = _fade_ramp(Color(0.62, 0.60, 0.58))
	emitter.amount = 14
	emitter.lifetime = 4.0
	emitter.one_shot = true
	emitter.explosiveness = 0.2
	emitter.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	emitter.emission_sphere_radius = radius
	emitter.direction = Vector3.UP
	emitter.spread = 30.0
	emitter.initial_velocity_min = 0.15
	emitter.initial_velocity_max = 0.5
	emitter.gravity = Vector3(0.0, -0.12, 0.0)
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitter.position = position
	add_child(emitter)
	emitter.emitting = true
	emitter.finished.connect(emitter.queue_free)


func _ensure_fire(event: Dictionary) -> void:
	var entity_id := int(event.get(&"entity_id", 0))
	var intensity: float = event.get(&"intensity", 0.5)
	var radius: float = event.get(&"radius", 1.0)
	var position := _to_world(event[&"position"], 0.4)
	if _fires.has(entity_id):
		_clear_fire(entity_id)
	var holder := Node3D.new()
	holder.position = position
	add_child(holder)
	var flames := CPUParticles3D.new()
	flames.mesh = _mesh_for(0.14 + 0.08 * intensity)
	flames.material_override = _material_for(Color(1.0, 0.55, 0.18))
	flames.color_ramp = _fade_ramp(Color(1.0, 0.55, 0.18))
	flames.amount = int(FIRE_AMOUNT * (0.5 + intensity))
	flames.lifetime = 0.9
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = maxf(radius * 0.6, 0.4)
	flames.direction = Vector3.UP
	flames.spread = 20.0
	flames.initial_velocity_min = 0.6
	flames.initial_velocity_max = 1.6
	flames.gravity = Vector3(0.0, 0.6, 0.0)
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flames.position = Vector3(0.0, 0.3, 0.0)
	holder.add_child(flames)
	var smoke := CPUParticles3D.new()
	smoke.mesh = _mesh_for(0.34)
	smoke.material_override = _material_for(Color(0.30, 0.29, 0.28))
	smoke.color_ramp = _fade_ramp(Color(0.30, 0.29, 0.28))
	smoke.amount = int(SMOKE_AMOUNT * (0.5 + intensity))
	smoke.lifetime = 2.6
	smoke.direction = Vector3.UP
	smoke.spread = 16.0
	smoke.initial_velocity_min = 0.7
	smoke.initial_velocity_max = 1.5
	smoke.gravity = Vector3(0.0, 0.25, 0.0)
	smoke.scale_amount_min = 1.0
	smoke.scale_amount_max = 1.8
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.position = Vector3(0.0, 1.4, 0.0)
	holder.add_child(smoke)
	_fires[entity_id] = holder


const FIRE_AMOUNT: int = 12
const SMOKE_AMOUNT: int = 10


func _clear_fire(entity_id: int) -> void:
	var holder: Node3D = _fires.get(entity_id, null)
	if holder == null:
		return
	_fires.erase(entity_id)
	remove_child(holder)
	holder.queue_free()


func _launch_projectile(event: Dictionary) -> void:
	if _preset == GraphicsQuality.Preset.LOW:
		return
	var node: MeshInstance3D
	if _free_projectiles.is_empty():
		if _projectiles.size() >= MAX_PROJECTILES:
			return
		node = _build_projectile()
	else:
		node = _free_projectiles.pop_back()
	var from := _to_world(event[&"from"], 0.95)
	var to := _to_world(event[&"position"], 0.75)
	node.visible = true
	node.position = from
	_projectiles.append({
		&"node": node,
		&"from": from,
		&"to": to,
		&"arc": float(event.get(&"arc", 1.6)),
		&"duration": maxf(float(event.get(&"travel", 0.24)), 0.05),
		&"elapsed": 0.0,
	})


func _advance_projectiles(delta: float) -> void:
	var finished: Array = []
	for projectile: Dictionary in _projectiles:
		projectile[&"elapsed"] = float(projectile[&"elapsed"]) + delta
		var duration: float = projectile[&"duration"]
		var t: float = clampf(float(projectile[&"elapsed"]) / duration, 0.0, 1.0)
		var from: Vector3 = projectile[&"from"]
		var to: Vector3 = projectile[&"to"]
		var position := from.lerp(to, t)
		position.y += sin(PI * t) * float(projectile[&"arc"])
		var node: MeshInstance3D = projectile[&"node"]
		node.position = position
		if t >= 1.0:
			finished.append(projectile)
			_burst(to, 5, Color(0.80, 0.72, 0.58), 0.12, 1.8, 0.3)
	for projectile: Dictionary in finished:
		_projectiles.erase(projectile)
		var node: MeshInstance3D = projectile[&"node"]
		node.visible = false
		_free_projectiles.append(node)


func _build_projectile() -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.06, 0.06, 0.55)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _material_for(Color(0.86, 0.82, 0.66), true)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visible = false
	add_child(instance)
	return instance


func _build_decals(preset: int) -> void:
	## Cada huella son tres discos de tierra de tamaño distinto y giro propio: un
	## solo cuadrado se leía como una pegatina negra y con textura no se dibujaba
	## en este renderizador, así que la forma irregular sale de la geometría.
	if _decal_mesh_instance != null:
		remove_child(_decal_mesh_instance)
		_decal_mesh_instance.queue_free()
	var limit := int(EffectsLedger.DECAL_LIMITS[preset])
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.02
	disc.radial_segments = 14
	disc.rings = 1
	_decal_multimesh = MultiMesh.new()
	_decal_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_decal_multimesh.mesh = disc
	_decal_multimesh.instance_count = limit * DECAL_DISCS
	_decal_material = StandardMaterial3D.new()
	_decal_material.albedo_color = Color(0.18, 0.13, 0.10, 0.62)
	_decal_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_decal_material.roughness = 1.0
	_decal_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Las ranuras sin usar no se escalan a cero: en este renderizador eso deja
	# barras negras sueltas por la escena. Se ocultan con visible_instance_count.
	_decal_multimesh.visible_instance_count = 0
	_decal_mesh_instance = MultiMeshInstance3D.new()
	_decal_mesh_instance.multimesh = _decal_multimesh
	_decal_mesh_instance.material_override = _decal_material
	# La caja envolvente del MultiMesh no se recalcula al mover sus instancias:
	# sin esto el motor lo descarta por recorte y las huellas no se ven nunca.
	_decal_mesh_instance.custom_aabb = AABB(
		Vector3(-256.0, -8.0, -256.0), Vector3(512.0, 24.0, 512.0)
	)
	add_child(_decal_mesh_instance)


func _sync_decals() -> void:
	## El registro es la única fuente de verdad de las huellas: aquí solo se
	## copian a la malla las ranuras que se escribieron desde el cuadro anterior.
	if _ledger == null or _decal_multimesh == null:
		return
	var limit := _ledger.decal_limit()
	if limit <= 0:
		return
	while _decals_drawn < _ledger.decal_written():
		var slot := _decals_drawn % limit
		var position := _ledger.decal_at(slot)
		var seed := float(_decals_drawn) * 1.7
		for disc: int in DECAL_DISCS:
			var radius: float = float(DECAL_RADII[disc]) * (0.9 + 0.35 * fmod(seed + float(disc) * 0.37, 1.0))
			var offset := Vector3(
				cos(seed + float(disc) * 2.1) * radius * 0.42,
				DECAL_Y + 0.01 * float(disc),
				sin(seed + float(disc) * 2.1) * radius * 0.42
			)
			var basis := Basis().rotated(Vector3.UP, seed + float(disc) * 1.3)
			basis = basis.scaled(Vector3(radius, 1.0, radius))
			_decal_multimesh.set_instance_transform(
				slot * DECAL_DISCS + disc,
				Transform3D(basis, Vector3(position.x, 0.0, position.y) + offset)
			)
		_decals_drawn += 1
	_decal_multimesh.visible_instance_count = mini(_decals_drawn, limit) * DECAL_DISCS


func _mesh_for(size: float) -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(size, size)
	return mesh


func _material_for(color: Color, bright: bool = false) -> StandardMaterial3D:
	var key := "%s|%s" % [color.to_html(), bright]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	# Sin transparencia las partículas salen como cuadrados opacos y tapaban
	# media captura; el desvanecido sale del degradado de color por partícula.
	material.albedo_color = Color(color.r, color.g, color.b, 0.0 if bright else 0.55)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if bright:
		material.albedo_color = color
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 1.6
	if not bright:
		# Sin una textura suave cada partícula es un cuadrado duro; con este
		# degradado radial se lee como humo, polvo o llama.
		material.albedo_texture = _soft_texture()
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED if not bright else BaseMaterial3D.BILLBOARD_DISABLED
	material.billboard_keep_scale = true
	_materials[key] = material
	return material


func _soft_texture() -> GradientTexture2D:
	## Degradado radial blanco que se apaga hacia el borde: es la forma de la
	## partícula. Se genera una sola vez y se comparte entre materiales.
	if _soft_texture_cache != null:
		return _soft_texture_cache
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	_soft_texture_cache = texture
	return texture


func _fade_ramp(color: Color) -> Gradient:
	## La partícula nace con su color y se apaga hasta desaparecer: así el humo
	## y el polvo se disuelven en vez de cortarse de golpe.
	var ramp := Gradient.new()
	ramp.set_color(0, Color(color.r, color.g, color.b, 1.0))
	ramp.set_color(1, Color(color.r, color.g, color.b, 0.0))
	return ramp


func _to_world(point: Vector2, height: float) -> Vector3:
	return Vector3(point.x, height, point.y)
