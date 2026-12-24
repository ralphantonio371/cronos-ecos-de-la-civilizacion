extends RefCounted

## Pruebas de las barras de vida. Cubren la clasificación por tramos, la paleta
## accesible, la regla de visibilidad, el anclaje del relleno y el recorrido
## completo desde la entidad de simulación hasta la malla de la vista.


static func run(t: TestContext) -> void:
	_test_roles(t)
	_test_colors(t)
	_test_visibility(t)
	_test_layout(t)
	_test_view(t)


static func _test_roles(t: TestContext) -> void:
	t.begin("Barras de vida: tramos de color")
	t.eq(HealthBar.color_role(1.0), &"ok", "la vida llena es el tramo sano")
	t.eq(HealthBar.color_role(0.61), &"ok", "por encima del 60 % sigue sana")
	t.eq(HealthBar.color_role(0.6), &"warn", "el 60 % exacto ya es aviso")
	t.eq(HealthBar.color_role(0.31), &"warn", "entre 30 % y 60 % es aviso")
	t.eq(HealthBar.color_role(0.3), &"danger", "el 30 % exacto ya es peligro")
	t.eq(HealthBar.color_role(0.0), &"danger", "sin vida es peligro")


static func _test_colors(t: TestContext) -> void:
	t.begin("Barras de vida: color según la paleta")
	var normal := GameSettings.palette(&"ninguno")
	t.eq(HealthBar.color_for(1.0, &"ninguno"), normal[&"ok"], "la vida sana usa el papel ok")
	t.eq(HealthBar.color_for(0.5, &"ninguno"), normal[&"warn"], "la vida media usa el papel warn")
	t.eq(HealthBar.color_for(0.1, &"ninguno"), normal[&"danger"], "la vida baja usa el papel danger")
	for mode: StringName in GameSettings.COLORBLIND_MODES:
		t.ok(
			HealthBar.color_for(0.1, mode) == GameSettings.palette(mode)[&"danger"],
			"el tramo de peligro respeta la paleta %s" % String(mode)
		)
	t.ne(
		HealthBar.color_for(0.1, &"deuteranopia"),
		HealthBar.color_for(0.1, &"ninguno"),
		"deuteranopia cambia de verdad el color de peligro"
	)
	t.ne(
		HealthBar.color_for(1.0, &"deuteranopia"),
		HealthBar.color_for(1.0, &"ninguno"),
		"deuteranopia cambia de verdad el color sano"
	)


static func _test_visibility(t: TestContext) -> void:
	t.begin("Barras de vida: cuándo se muestran")
	t.ok(not HealthBar.should_show(1.0, false), "a plena vida y sin seleccionar no se muestra")
	t.ok(HealthBar.should_show(1.0, true), "seleccionar muestra la barra aunque esté sana")
	t.ok(HealthBar.should_show(0.99, false), "una unidad dañada muestra la barra sin seleccionar")
	t.ok(HealthBar.should_show(0.0, false), "una unidad sin vida muestra la barra")
	t.ok(not HealthBar.should_show(0.999, false), "el redondeo al máximo no cuenta como daño")


static func _test_layout(t: TestContext) -> void:
	t.begin("Barras de vida: relleno anclado a la izquierda")
	var bar := HealthBar.new()
	bar.setup(1.15)
	t.ok(bar.get_child_count() == 2, "la barra monta fondo y relleno")
	t.ok(not bar.visible, "sin vida perdida y sin selección la barra no se ve")
	t.eq(bar.fill_width(), HealthBar.WIDTH, "a plena vida el relleno ocupa todo el ancho")
	bar.set_ratio(0.5)
	t.ok(bar.visible, "con media vida la barra se muestra")
	t.ok(is_equal_approx(bar.fill_width(), HealthBar.WIDTH * 0.5), "media vida deja medio relleno")
	var fill := bar.get_child(1) as MeshInstance3D
	var left_edge := fill.position.x - (HealthBar.WIDTH * fill.scale.x) * 0.5
	t.ok(
		is_equal_approx(left_edge, -HealthBar.WIDTH * 0.5),
		"el borde izquierdo no se mueve al bajar la vida"
	)
	bar.set_ratio(0.25)
	t.ok(is_equal_approx(bar.fill_width(), HealthBar.WIDTH * 0.25), "un cuarto de vida deja un cuarto de relleno")
	bar.set_ratio(1.5)
	t.eq(bar.ratio, 1.0, "una proporción mayor que uno se recorta")
	bar.set_ratio(-2.0)
	t.eq(bar.ratio, 0.0, "una proporción negativa se recorta a cero")
	bar.set_ratio(1.0)
	bar.set_selected(true)
	t.ok(bar.visible, "seleccionar vuelve a mostrar la barra")
	bar.set_selected(false)
	t.ok(not bar.visible, "deseleccionar una entidad sana la oculta")
	bar.set_ratio(0.2)
	var before := bar.get_child(1) as MeshInstance3D
	var color_before := (before.material_override as StandardMaterial3D).albedo_color
	bar.set_colorblind_mode(&"deuteranopia")
	var color_after := ((bar.get_child(1) as MeshInstance3D).material_override as StandardMaterial3D).albedo_color
	t.ne(color_after, color_before, "el modo daltónico repinta el relleno")
	t.eq(color_after, GameSettings.palette(&"deuteranopia")[&"danger"], "el relleno usa el peligro de la paleta activa")
	bar.free()


static func _test_view(t: TestContext) -> void:
	t.begin("Barras de vida: de la simulación a la vista")
	var entity := SimEntity.new()
	entity.max_hp = 100
	entity.hp = 100
	var unit := UnitView.new()
	unit.setup(Color(0.3, 0.5, 0.9))
	t.ok(unit.get_child_count() >= 3, "la unidad monta malla, anillo y barra")
	t.eq(unit.health_ratio_from(entity), 1.0, "la vida llena se lee como uno")
	entity.apply_damage(40)
	t.ok(is_equal_approx(unit.health_ratio_from(entity), 0.6), "el daño baja la proporción")
	var bar := unit.get_health_bar()
	t.ok(bar != null, "la barra cuelga de la vista de la unidad")
	unit.update_health(unit.health_ratio_from(entity), false)
	t.ok(bar.visible, "una unidad dañada muestra la barra al actualizarse")
	t.ok(is_equal_approx(bar.ratio, 0.6), "la barra refleja el daño de la simulación")
	t.eq(entity.hp, 60, "dibujar la barra no altera la vida simulada")
	unit.update_health(1.0, false)
	t.ok(not bar.visible, "una unidad sana sin selección oculta la barra")
	unit.set_selected(true)
	t.ok(bar.visible, "seleccionar la unidad muestra su barra")
	var resource := SimEntity.new()
	resource.resource_kind = &"wood"
	resource.max_hp = 100
	resource.hp = 100
	var node := UnitView.new()
	node.setup_resource(&"wood")
	t.ok(node.get_health_bar() == null, "los nodos de recurso no llevan barra")
	unit.free()
	node.free()
