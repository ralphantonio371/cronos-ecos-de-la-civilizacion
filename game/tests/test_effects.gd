extends RefCounted

## Pruebas del paso S8 de la fase 14: efectos, destrucción y persistencia.
##
## Lo que se demuestra aquí, que es lo que pide la aceptación del paso:
##   1. El registro de efectos no altera el hash de simulación, comparando dos
##      partidas idénticas tick a tick con efectos y sin ellos.
##   2. Los golpes, las bajas y los derribos producen sus sucesos.
##   3. Los arqueros producen proyectil y los cuerpos a cuerpo impacto.
##   4. El límite de decals se respeta y el reciclado es circular y determinista.
##   5. En preset bajo los efectos se reducen sin perder información de juego.
##   6. El derrumbe de un edificio deja cráter, salvo en preset bajo, donde es adorno.

const LEDGER := preload("res://scripts/presentation/effects_ledger.gd")
const BATTLE := preload("res://scripts/presentation/battle_effects.gd")


static func _build_world(map_size: int = 48) -> Dictionary:
	var state := GameState.new()
	state.reset(4242)
	var map := MapDef.new(map_size, map_size)
	map.recompute_checksum()
	state.set_map(map)
	state.add_player(1, "Uno")
	state.add_player(2, "Dos")
	var loop := GameLoop.new()
	loop.setup(state)
	loop.add_system(MovementSystem.new())
	loop.add_system(CombatSystem.new())
	loop.add_system(VisionSystem.new())
	return {"state": state, "loop": loop}


static func _issue_attack(loop: GameLoop, player_id: int, attacker: SimEntity, target: SimEntity, sequence: int) -> void:
	var command := AttackCommand.new()
	command.player_id = player_id
	command.entity_id = attacker.id
	command.target_id = target.id
	command.sequence = sequence
	command.tick = 0
	loop.command_queue.schedule(command, 0)


static func _battle(world: Dictionary) -> Dictionary:
	## Un arquero y un guerrero de cada bando, todos atacando: así hay golpes a
	## distancia, golpes cuerpo a cuerpo y bajas en pocos cientos de ticks.
	var state: GameState = world["state"]
	var loop: GameLoop = world["loop"]
	var uno := Spawner.spawn_unit(state, 1, &"guerrero", FixedVec2.from_raw(20000, 20000))
	var dos := Spawner.spawn_unit(state, 2, &"guerrero", FixedVec2.from_raw(20600, 20000))
	var arquero_uno := Spawner.spawn_unit(state, 1, &"arquero", FixedVec2.from_raw(19400, 20000))
	var arquero_dos := Spawner.spawn_unit(state, 2, &"arquero", FixedVec2.from_raw(21200, 20000))
	var sequence := 1
	for pair: Array in [[uno, dos], [dos, uno], [arquero_uno, dos], [arquero_dos, uno]]:
		_issue_attack(loop, pair[0].owner_id, pair[0], pair[1], sequence)
		sequence += 1
	return {"uno": uno, "dos": dos, "arquero_uno": arquero_uno, "arquero_dos": arquero_dos}


static func _duel(world: Dictionary) -> Dictionary:
	var state: GameState = world["state"]
	var loop: GameLoop = world["loop"]
	var uno := Spawner.spawn_unit(state, 1, &"guerrero", FixedVec2.from_raw(20000, 20000))
	var dos := Spawner.spawn_unit(state, 2, &"guerrero", FixedVec2.from_raw(20500, 20000))
	_issue_attack(loop, 1, uno, dos, 1)
	_issue_attack(loop, 2, dos, uno, 2)
	return {"uno": uno, "dos": dos}


static func _kinds(events: Array) -> Dictionary:
	var counts := {}
	for event: Dictionary in events:
		var kind := int(event[&"kind"])
		counts[kind] = int(counts.get(kind, 0)) + 1
	return counts


static func run(t: TestContext) -> void:
	_test_hash_inmutable(t)
	_test_golpes_y_bajas(t)
	_test_proyectil_de_arquero(t)
	_test_fuego_y_derrumbe(t)
	_test_limite_y_reciclado_de_decals(t)
	_test_preset_bajo_no_pierde_informacion(t)
	_test_crater_de_derrumbe(t)


static func _test_hash_inmutable(t: TestContext) -> void:
	t.begin("Efectos: el registro no altera el hash de simulación")
	var control := _build_world()
	var observed := _build_world()
	_battle(control)
	_battle(observed)
	var state_control: GameState = control["state"]
	var state_observed: GameState = observed["state"]
	var loop_control: GameLoop = control["loop"]
	var loop_observed: GameLoop = observed["loop"]
	var ledger := LEDGER.new()
	ledger.setup(state_observed, GraphicsQuality.Preset.HIGH)
	var diverged_at := -1
	var observed_events := 0
	for tick: int in 400:
		loop_control.advance_ticks(1)
		loop_observed.advance_ticks(1)
		observed_events += ledger.observe(state_observed).size()
		if state_control.compute_hash() != state_observed.compute_hash():
			diverged_at = tick
			break
	t.eq(diverged_at, -1, "el hash se mantiene igual tick a tick con efectos y sin ellos")
	t.ok(observed_events > 0, "el registro sí vio sucesos, la comparación no es vacía")
	t.ok(int(ledger.stats[&"golpes"]) > 0, "se contaron golpes reales durante la batalla")
	t.ok(int(ledger.stats[&"bajas"]) > 0, "se contaron bajas reales durante la batalla")


static func _test_golpes_y_bajas(t: TestContext) -> void:
	t.begin("Efectos: golpe, baja y huella en el suelo")
	var world := _build_world()
	var state: GameState = world["state"]
	var loop: GameLoop = world["loop"]
	# Solo dos guerreros: con arqueros de por medio todo el daño se atribuye a
	# quien dispara y este caso dejaría de probar el impacto cuerpo a cuerpo.
	var units := _duel(world)
	var ledger := LEDGER.new()
	ledger.setup(state, GraphicsQuality.Preset.HIGH)
	var kinds := {}
	for tick: int in 400:
		loop.advance_ticks(1)
		var events := ledger.observe(state)
		var counts := _kinds(events)
		for kind: int in counts:
			kinds[kind] = int(kinds.get(kind, 0)) + int(counts[kind])
	t.ok(int(kinds.get(EffectsLedger.Kind.IMPACT, 0)) > 0, "hubo impactos cuerpo a cuerpo")
	t.ok(int(kinds.get(EffectsLedger.Kind.DEATH, 0)) > 0, "hubo muertes con su polvo")
	t.ok(int(ledger.stats[&"bajas"]) > 0, "el registro contó las bajas")
	t.ok(ledger.decal_written() >= int(ledger.stats[&"bajas"]), "cada baja dejó su huella")
	var unit: SimEntity = units["uno"]
	t.ok(unit != null, "la batalla se construyó con unidades")


static func _test_proyectil_de_arquero(t: TestContext) -> void:
	t.begin("Efectos: el arquero dispara proyectil visible")
	var world := _build_world()
	var state: GameState = world["state"]
	var loop: GameLoop = world["loop"]
	var arquero := Spawner.spawn_unit(state, 1, &"arquero", FixedVec2.from_raw(20000, 20000))
	var objetivo := Spawner.spawn_unit(state, 2, &"guerrero", FixedVec2.from_raw(23500, 20000))
	t.ok(arquero.projectiles_enabled, "el arquero tiene proyectiles activados por sus datos")
	_issue_attack(loop, 1, arquero, objetivo, 1)
	var ledger := LEDGER.new()
	ledger.setup(state, GraphicsQuality.Preset.HIGH)
	var proyectiles := 0
	var impactos := 0
	for tick: int in 240:
		loop.advance_ticks(1)
		var counts := _kinds(ledger.observe(state))
		proyectiles += int(counts.get(EffectsLedger.Kind.PROJECTILE, 0))
		impactos += int(counts.get(EffectsLedger.Kind.IMPACT, 0))
	t.ok(proyectiles > 0, "hay flechas volando cuando dispara un arquero")
	t.eq(impactos, 0, "un arquero no produce impacto cuerpo a cuerpo")


static func _test_fuego_y_derrumbe(t: TestContext) -> void:
	t.begin("Efectos: un edificio arde y se derrumba")
	var world := _build_world()
	var state: GameState = world["state"]
	var building := Spawner.spawn_building(state, 1, &"centro_urbano", FixedVec2.from_raw(16000, 16000))
	t.ok(building != null and building.is_building, "el edificio se creó")
	var ledger := LEDGER.new()
	ledger.setup(state, GraphicsQuality.Preset.HIGH)
	ledger.observe(state)
	building.hp = building.max_hp / 2
	var fuego := _kinds(ledger.observe(state))
	t.ok(int(fuego.get(EffectsLedger.Kind.FIRE, 0)) > 0, "con la mitad de vida el edificio arde")
	t.ok(ledger.fire_intensity(building.id) > 0.0, "el registro guarda la intensidad del fuego")
	var id := building.id
	state.kill_entity(id, 0)
	var derrumbe := _kinds(ledger.observe(state))
	t.ok(int(derrumbe.get(EffectsLedger.Kind.COLLAPSE, 0)) > 0, "el derribo produce su derrumbe")
	t.eq(ledger.fire_intensity(id), 0.0, "el fuego se apaga al desaparecer el edificio")
	t.eq(int(ledger.stats[&"derribos"]), 1, "el registro contó el derribo")


static func _test_limite_y_reciclado_de_decals(t: TestContext) -> void:
	t.begin("Efectos: límite de decals y reciclado determinista")
	var world := _build_world()
	var state: GameState = world["state"]
	var ledger := LEDGER.new()
	ledger.setup(state, GraphicsQuality.Preset.HIGH)
	var limit := ledger.decal_limit()
	t.eq(limit, int(EffectsLedger.DECAL_LIMITS[GraphicsQuality.Preset.HIGH]), "el límite sale del preset")
	var extra := 7
	for index: int in limit + extra:
		ledger.add_decal(Vector2(float(index), 0.0))
	t.eq(ledger.decal_count(), limit, "nunca se guardan más decals que el límite")
	t.eq(ledger.decal_written(), limit + extra, "se escribieron todos, aunque se reciclaran")
	t.eq(ledger.decal_cursor(), extra, "el cursor quedó donde toca tras dar la vuelta")
	var reciclado_ok := true
	for slot: int in limit:
		# Tras dar la vuelta, cada ranura guarda su última escritura: la del
		# principio del ciclo para las primeras, la única que tuvo para el resto.
		var esperado := Vector2(float(slot + limit if slot < extra else slot), 0.0)
		if ledger.decal_at(slot) != esperado:
			reciclado_ok = false
	t.ok(reciclado_ok, "el reciclado es circular: la más vieja se reescribe primero")
	var otro := LEDGER.new()
	otro.setup(state, GraphicsQuality.Preset.HIGH)
	for index: int in limit + extra:
		otro.add_decal(Vector2(float(index), 0.0))
	t.eq(otro.decal_at(0), ledger.decal_at(0), "dos ejecuciones iguales dan el mismo resultado")
	var bajo := LEDGER.new()
	bajo.setup(state, GraphicsQuality.Preset.LOW)
	t.ok(bajo.decal_limit() < limit, "el preset bajo guarda menos huellas")


static func _test_preset_bajo_no_pierde_informacion(t: TestContext) -> void:
	t.begin("Efectos: el preset bajo reduce el adorno pero no la información")
	var alto := _build_world()
	var bajo := _build_world()
	_battle(alto)
	_battle(bajo)
	var state_alto: GameState = alto["state"]
	var state_bajo: GameState = bajo["state"]
	var loop_alto: GameLoop = alto["loop"]
	var loop_bajo: GameLoop = bajo["loop"]
	var ledger_alto := LEDGER.new()
	ledger_alto.setup(state_alto, GraphicsQuality.Preset.HIGH)
	var ledger_bajo := LEDGER.new()
	ledger_bajo.setup(state_bajo, GraphicsQuality.Preset.LOW)
	var sucesos_alto := 0
	var sucesos_bajo := 0
	for tick: int in 400:
		loop_alto.advance_ticks(1)
		loop_bajo.advance_ticks(1)
		sucesos_alto += ledger_alto.observe(state_alto).size()
		sucesos_bajo += ledger_bajo.observe(state_bajo).size()
	t.ok(sucesos_bajo < sucesos_alto, "el preset bajo emite menos adornos que el alto")
	t.eq(int(ledger_bajo.stats[&"golpes"]), int(ledger_alto.stats[&"golpes"]), "los golpes contados son los mismos")
	t.eq(int(ledger_bajo.stats[&"bajas"]), int(ledger_alto.stats[&"bajas"]), "las bajas contadas son las mismas")
	t.ok(ledger_bajo.decal_count() > 0, "en bajo las huellas del suelo siguen existiendo")


static func _test_crater_de_derrumbe(t: TestContext) -> void:
	## El cráter es geometría de presentación, no estado: aquí se comprueba que el
	## derrumbe lo coloca, que el tope se respeta y que en Bajo no se dibuja.
	t.begin("Efectos: el derrumbe deja cráter y en bajo no se dibuja")
	var world := _build_world()
	var state: GameState = world["state"]
	var alto := BATTLE.new()
	alto.setup(state, GraphicsQuality.Preset.HIGH)
	t.eq(alto.crater_count(), 0, "sin derrumbes no hay cráteres")
	var collapse := {&"position": Vector2(20.0, 20.0), &"scale": 2.0}
	alto._collapse(collapse)
	t.eq(alto.crater_count(), 1, "un derrumbe deja un cráter")
	for index: int in 12:
		alto._collapse({&"position": Vector2(20.0 + float(index), 20.0), &"scale": 1.0})
	t.eq(alto.crater_count(), BATTLE.MAX_CRATERS, "el tope de cráteres se respeta")
	var bajo := BATTLE.new()
	bajo.setup(state, GraphicsQuality.Preset.LOW)
	bajo._collapse(collapse)
	t.eq(bajo.crater_count(), 0, "en bajo el cráter no se dibuja: es adorno, no información")
	alto.free()
	bajo.free()
