class_name BuildingCatalog
extends RefCounted

## Catálogo generado por tools/generar_catalogo_edificios.py desde
## docs/02_las_15_eras.md (edificios de era) y docs/03_civilizaciones.md
## (edificios únicos). No editar a mano: cambiar los documentos y regenerar.
## Costo, vida y tiempo de los edificios únicos son provisionales (PROVISIONAL).
## Las unidades que entrena cada edificio vienen de UNIT_BUILDING en el generador.

static func register(buildings: Dictionary) -> void:
	for entry: Dictionary in _ENTRIES:
		var id: StringName = entry["id"]
		if buildings.has(id):
			if entry["civ"] != &"":
				buildings[id].era = entry["era"]
			continue
		var footprint: int = entry["footprint"]
		var cost: Dictionary = entry["cost"]
		if cost.is_empty():
			cost = {&"wood": 40 * footprint * footprint, &"stone": 20 * footprint * footprint}
		var hp: int = entry["hp"] if entry["hp"] > 0 else 150 * footprint * footprint
		var def := BuildingDef.new()
		def.id = id
		def.display_name = entry["name"]
		def.civilization = entry["civ"]
		def.footprint = footprint
		def.cost = cost
		def.hp = hp
		def.build_ticks = 200 * footprint
		def.radius_raw = 300 * footprint + 100
		def.sight_raw = 7000
		def.population_provided = entry["pop"]
		def.drop_off_kinds = entry["drop"]
		def.trains = entry["trains"].duplicate()
		def.era = entry["era"]
		buildings[id] = def

const _ENTRIES: Array = [
	{"id": &"hogar_comunal", "name": "Hogar Comunal", "civ": &"", "footprint": 3, "cost": {&"wood": 200}, "hp": 0, "drop": [&"food"], "pop": 0, "era": 1, "trains": []},
	{"id": &"refugio_de_pieles", "name": "Refugio de pieles", "civ": &"", "footprint": 2, "cost": {&"wood": 30}, "hp": 0, "drop": [], "pop": 5, "era": 1, "trains": []},
	{"id": &"monticulo_de_recoleccion", "name": "Montículo de recolección", "civ": &"", "footprint": 2, "cost": {&"wood": 40}, "hp": 0, "drop": [&"wood", &"stone"], "pop": 0, "era": 1, "trains": []},
	{"id": &"taller_de_silex", "name": "Taller de sílex", "civ": &"", "footprint": 3, "cost": {&"wood": 80, &"stone": 20}, "hp": 0, "drop": [], "pop": 0, "era": 1, "trains": [&"guerrero_de_lanza_de_silex", &"hendedor"]},
	{"id": &"empalizada_de_estacas", "name": "Empalizada de estacas", "civ": &"", "footprint": 1, "cost": {&"wood": 5}, "hp": 300, "drop": [], "pop": 0, "era": 1, "trains": []},
	{"id": &"puesto_de_caza", "name": "Puesto de caza", "civ": &"", "footprint": 2, "cost": {&"wood": 50}, "hp": 0, "drop": [&"food"], "pop": 0, "era": 1, "trains": [&"cazador"]},
	{"id": &"centro_de_aldea", "name": "Centro de aldea", "civ": &"", "footprint": 4, "cost": {&"wood": 250, &"stone": 50}, "hp": 0, "drop": [], "pop": 0, "era": 2, "trains": [&"hondero", &"guerrero_de_maza", &"lancero_tribal"]},
	{"id": &"casa_de_adobe", "name": "Casa de adobe", "civ": &"", "footprint": 2, "cost": {&"wood": 45}, "hp": 0, "drop": [], "pop": 8, "era": 2, "trains": []},
	{"id": &"granero", "name": "Granero", "civ": &"", "footprint": 3, "cost": {&"wood": 70}, "hp": 0, "drop": [&"food"], "pop": 0, "era": 2, "trains": []},
	{"id": &"corral", "name": "Corral", "civ": &"", "footprint": 3, "cost": {&"wood": 80, &"food": 20}, "hp": 0, "drop": [], "pop": 0, "era": 2, "trains": []},
	{"id": &"molino_de_mano", "name": "Molino de mano", "civ": &"", "footprint": 2, "cost": {&"wood": 60}, "hp": 0, "drop": [&"food"], "pop": 0, "era": 2, "trains": []},
	{"id": &"pozo", "name": "Pozo", "civ": &"", "footprint": 1, "cost": {&"stone": 40}, "hp": 0, "drop": [], "pop": 0, "era": 2, "trains": []},
	{"id": &"empalizada_de_madera", "name": "Empalizada de madera", "civ": &"", "footprint": 1, "cost": {&"wood": 8}, "hp": 500, "drop": [], "pop": 0, "era": 2, "trains": []},
	{"id": &"puerto_primitivo", "name": "Puerto primitivo", "civ": &"", "footprint": 4, "cost": {&"wood": 120}, "hp": 0, "drop": [&"food"], "pop": 0, "era": 2, "trains": [&"canoa"]},
	{"id": &"centro_urbano", "name": "Centro urbano", "civ": &"", "footprint": 5, "cost": {&"wood": 400, &"stone": 200, &"gold": 100}, "hp": 0, "drop": [], "pop": 0, "era": 3, "trains": []},
	{"id": &"casa_de_ladrillo", "name": "Casa de ladrillo", "civ": &"", "footprint": 2, "cost": {&"wood": 60, &"stone": 20}, "hp": 0, "drop": [], "pop": 10, "era": 3, "trains": []},
	{"id": &"almacen", "name": "Almacén", "civ": &"", "footprint": 3, "cost": {&"wood": 100}, "hp": 0, "drop": [&"food", &"wood", &"stone", &"gold"], "pop": 0, "era": 3, "trains": []},
	{"id": &"cuartel", "name": "Cuartel", "civ": &"", "footprint": 3, "cost": {&"wood": 120, &"stone": 40}, "hp": 0, "drop": [], "pop": 0, "era": 3, "trains": [&"lancero_de_bronce", &"espadachin", &"carro_de_guerra", &"espadachin_de_hierro", &"lancero_pesado", &"arquero_compuesto", &"jefe_de_guerra", &"falangista", &"legionario", &"arquero_de_elite", &"sargento", &"arquero_largo", &"ballestero", &"ballestero_de_elite", &"arcabucero_temprano", &"mosquetero", &"piquero"]},
	{"id": &"herreria", "name": "Herrería", "civ": &"", "footprint": 3, "cost": {&"wood": 150, &"gold": 50}, "hp": 0, "drop": [], "pop": 0, "era": 3, "trains": []},
	{"id": &"muralla_de_piedra", "name": "Muralla de piedra", "civ": &"", "footprint": 1, "cost": {&"stone": 12}, "hp": 1200, "drop": [], "pop": 0, "era": 3, "trains": []},
	{"id": &"torre_de_vigilancia", "name": "Torre de vigilancia", "civ": &"", "footprint": 2, "cost": {&"stone": 80, &"wood": 40}, "hp": 0, "drop": [], "pop": 0, "era": 3, "trains": []},
	{"id": &"mercado", "name": "Mercado", "civ": &"", "footprint": 4, "cost": {&"wood": 150, &"gold": 80}, "hp": 0, "drop": [], "pop": 0, "era": 3, "trains": []},
	{"id": &"puerto", "name": "Puerto", "civ": &"", "footprint": 4, "cost": {&"wood": 150, &"gold": 60}, "hp": 0, "drop": [&"food"], "pop": 0, "era": 3, "trains": [&"galera", &"carraca", &"galeon", &"fragata", &"ironclad"]},
	{"id": &"biblioteca", "name": "Biblioteca", "civ": &"", "footprint": 3, "cost": {&"wood": 180, &"gold": 100}, "hp": 0, "drop": [], "pop": 0, "era": 4, "trains": []},
	{"id": &"establo", "name": "Establo", "civ": &"", "footprint": 3, "cost": {&"wood": 150, &"gold": 60}, "hp": 0, "drop": [], "pop": 0, "era": 4, "trains": [&"caballeria_ligera", &"catafracto", &"elefante_de_guerra", &"coracero", &"caballeria_de_exploracion"]},
	{"id": &"herreria_grande", "name": "Herrería grande", "civ": &"", "footprint": 3, "cost": {&"wood": 220, &"gold": 120}, "hp": 0, "drop": [], "pop": 0, "era": 4, "trains": []},
	{"id": &"taller_de_asedio", "name": "Taller de asedio", "civ": &"", "footprint": 4, "cost": {&"wood": 200, &"gold": 100}, "hp": 0, "drop": [], "pop": 0, "era": 4, "trains": [&"ariete", &"onagro", &"ariete_pesado"]},
	{"id": &"muralla_de_piedra_gruesa", "name": "Muralla de piedra gruesa", "civ": &"", "footprint": 1, "cost": {&"stone": 20}, "hp": 2000, "drop": [], "pop": 0, "era": 4, "trains": []},
	{"id": &"torre_de_arqueros", "name": "Torre de arqueros", "civ": &"", "footprint": 2, "cost": {&"stone": 120, &"wood": 60}, "hp": 0, "drop": [], "pop": 0, "era": 4, "trains": []},
	{"id": &"academia", "name": "Academia", "civ": &"", "footprint": 4, "cost": {&"wood": 300, &"gold": 200}, "hp": 0, "drop": [], "pop": 0, "era": 5, "trains": [&"ingeniero"]},
	{"id": &"templo", "name": "Templo", "civ": &"", "footprint": 3, "cost": {&"wood": 200, &"stone": 100}, "hp": 0, "drop": [], "pop": 0, "era": 5, "trains": []},
	{"id": &"foro", "name": "Foro", "civ": &"", "footprint": 5, "cost": {&"wood": 250, &"gold": 150}, "hp": 0, "drop": [], "pop": 0, "era": 5, "trains": []},
	{"id": &"anfiteatro", "name": "Anfiteatro", "civ": &"", "footprint": 4, "cost": {&"wood": 300, &"stone": 200}, "hp": 0, "drop": [], "pop": 50, "era": 5, "trains": []},
	{"id": &"muralla_con_torres", "name": "Muralla con torres", "civ": &"", "footprint": 1, "cost": {&"stone": 25, &"gold": 5}, "hp": 2500, "drop": [], "pop": 0, "era": 5, "trains": []},
	{"id": &"maravilla", "name": "Maravilla", "civ": &"", "footprint": 7, "cost": {&"wood": 1000, &"stone": 1000, &"gold": 1000}, "hp": 0, "drop": [], "pop": 0, "era": 5, "trains": []},
	{"id": &"carena", "name": "Carena", "civ": &"", "footprint": 5, "cost": {&"wood": 250, &"gold": 150}, "hp": 0, "drop": [], "pop": 0, "era": 5, "trains": [&"trirreme", &"dromon"]},
	{"id": &"castillo", "name": "Castillo", "civ": &"", "footprint": 6, "cost": {&"stone": 600, &"wood": 400, &"gold": 200}, "hp": 0, "drop": [], "pop": 0, "era": 6, "trains": [&"caballero", &"caballero_pesado"]},
	{"id": &"monasterio", "name": "Monasterio", "civ": &"", "footprint": 3, "cost": {&"stone": 200, &"wood": 150}, "hp": 0, "drop": [], "pop": 0, "era": 6, "trains": [&"monje"]},
	{"id": &"molino_de_agua", "name": "Molino de agua", "civ": &"", "footprint": 3, "cost": {&"wood": 150, &"stone": 80}, "hp": 0, "drop": [], "pop": 0, "era": 6, "trains": []},
	{"id": &"granja_grande", "name": "Granja grande", "civ": &"", "footprint": 3, "cost": {&"wood": 100}, "hp": 0, "drop": [], "pop": 0, "era": 6, "trains": []},
	{"id": &"muralla_almenada", "name": "Muralla almenada", "civ": &"", "footprint": 1, "cost": {&"stone": 30, &"gold": 8}, "hp": 3000, "drop": [], "pop": 0, "era": 6, "trains": []},
	{"id": &"torre_del_homenaje", "name": "Torre del homenaje", "civ": &"", "footprint": 3, "cost": {&"stone": 200, &"wood": 100}, "hp": 0, "drop": [], "pop": 0, "era": 6, "trains": []},
	{"id": &"universidad", "name": "Universidad", "civ": &"", "footprint": 4, "cost": {&"wood": 350, &"gold": 250}, "hp": 0, "drop": [], "pop": 0, "era": 7, "trains": []},
	{"id": &"gremio_de_mercaderes", "name": "Gremio de mercaderes", "civ": &"", "footprint": 4, "cost": {&"wood": 300, &"gold": 200}, "hp": 0, "drop": [], "pop": 0, "era": 7, "trains": [&"mercader"]},
	{"id": &"banco", "name": "Banco", "civ": &"", "footprint": 3, "cost": {&"gold": 300, &"wood": 200}, "hp": 0, "drop": [], "pop": 0, "era": 7, "trains": []},
	{"id": &"fundicion_de_canones", "name": "Fundición de cañones", "civ": &"", "footprint": 4, "cost": {&"wood": 350, &"gold": 250}, "hp": 0, "drop": [], "pop": 0, "era": 7, "trains": [&"bombarda"]},
	{"id": &"muralla_artillada", "name": "Muralla artillada", "civ": &"", "footprint": 1, "cost": {&"stone": 35, &"gold": 10}, "hp": 3500, "drop": [], "pop": 0, "era": 7, "trains": []},
	{"id": &"casa_consistorial", "name": "Casa consistorial", "civ": &"", "footprint": 4, "cost": {&"wood": 400, &"stone": 200, &"gold": 150}, "hp": 0, "drop": [], "pop": 0, "era": 7, "trains": []},
	{"id": &"imprenta", "name": "Imprenta", "civ": &"", "footprint": 3, "cost": {&"wood": 300, &"gold": 250}, "hp": 0, "drop": [], "pop": 0, "era": 8, "trains": []},
	{"id": &"observatorio", "name": "Observatorio", "civ": &"", "footprint": 3, "cost": {&"stone": 250, &"gold": 200}, "hp": 0, "drop": [], "pop": 0, "era": 8, "trains": []},
	{"id": &"arsenal", "name": "Arsenal", "civ": &"", "footprint": 5, "cost": {&"wood": 400, &"gold": 300}, "hp": 0, "drop": [], "pop": 0, "era": 8, "trains": [&"artilleria_de_campana", &"canon_de_campana"]},
	{"id": &"bastion", "name": "Bastión", "civ": &"", "footprint": 3, "cost": {&"stone": 250, &"gold": 150}, "hp": 0, "drop": [], "pop": 0, "era": 8, "trains": []},
	{"id": &"academia_de_arte", "name": "Academia de arte", "civ": &"", "footprint": 4, "cost": {&"wood": 300, &"gold": 200}, "hp": 0, "drop": [], "pop": 100, "era": 8, "trains": []},
	{"id": &"central_de_carbon", "name": "Central de carbón", "civ": &"", "footprint": 4, "cost": {&"wood": 400, &"gold": 300}, "hp": 0, "drop": [], "pop": 0, "era": 9, "trains": []},
	{"id": &"fabrica_textil", "name": "Fábrica textil", "civ": &"", "footprint": 4, "cost": {&"wood": 350, &"gold": 250, &"energy": 100}, "hp": 0, "drop": [], "pop": 0, "era": 9, "trains": []},
	{"id": &"escuela_militar", "name": "Escuela militar", "civ": &"", "footprint": 4, "cost": {&"wood": 350, &"gold": 250}, "hp": 0, "drop": [], "pop": 0, "era": 9, "trains": [&"oficial"]},
	{"id": &"cuartel_moderno", "name": "Cuartel moderno", "civ": &"", "footprint": 5, "cost": {&"wood": 400, &"gold": 200}, "hp": 0, "drop": [], "pop": 0, "era": 9, "trains": [&"fusilero_de_linea", &"dragon"]},
	{"id": &"fuerte_de_tierra", "name": "Fuerte de tierra", "civ": &"", "footprint": 4, "cost": {&"stone": 300, &"wood": 200}, "hp": 0, "drop": [], "pop": 0, "era": 9, "trains": []},
	{"id": &"academia_de_ciencias", "name": "Academia de ciencias", "civ": &"", "footprint": 4, "cost": {&"wood": 400, &"gold": 300}, "hp": 0, "drop": [], "pop": 0, "era": 9, "trains": [&"ingeniero_de_minas"]},
	{"id": &"fabrica", "name": "Fábrica", "civ": &"", "footprint": 5, "cost": {&"wood": 500, &"gold": 400, &"energy": 150}, "hp": 0, "drop": [], "pop": 0, "era": 10, "trains": [&"tren_blindado"]},
	{"id": &"estacion_de_ferrocarril", "name": "Estación de ferrocarril", "civ": &"", "footprint": 5, "cost": {&"wood": 450, &"gold": 300}, "hp": 0, "drop": [], "pop": 0, "era": 10, "trains": []},
	{"id": &"alto_horno", "name": "Alto horno", "civ": &"", "footprint": 4, "cost": {&"wood": 450, &"gold": 350, &"energy": 200}, "hp": 0, "drop": [], "pop": 0, "era": 10, "trains": []},
	{"id": &"arsenal_industrial", "name": "Arsenal industrial", "civ": &"", "footprint": 5, "cost": {&"wood": 500, &"gold": 400, &"energy": 150}, "hp": 0, "drop": [], "pop": 0, "era": 10, "trains": [&"canon_de_retrocarga", &"ametralladora_gatling", &"artilleria_de_sitio", &"ametralladora_pesada", &"ametralladora_de_escuadra", &"artilleria_de_largo_alcance"]},
	{"id": &"cuartel_industrial", "name": "Cuartel industrial", "civ": &"", "footprint": 4, "cost": {&"wood": 400, &"gold": 250}, "hp": 0, "drop": [], "pop": 0, "era": 10, "trains": [&"fusilero", &"rifleman", &"infanteria_colonial", &"infanteria_de_trinchera", &"infanteria_motorizada", &"infanteria_mecanizada", &"infanteria_de_elite"]},
	{"id": &"deposito_de_combustible", "name": "Depósito de combustible", "civ": &"", "footprint": 3, "cost": {&"wood": 300, &"gold": 200}, "hp": 0, "drop": [], "pop": 0, "era": 10, "trains": []},
	{"id": &"estacion_central", "name": "Estación central", "civ": &"", "footprint": 6, "cost": {&"wood": 600, &"gold": 450, &"energy": 200}, "hp": 0, "drop": [], "pop": 0, "era": 11, "trains": []},
	{"id": &"banco_central", "name": "Banco central", "civ": &"", "footprint": 4, "cost": {&"gold": 500, &"wood": 300}, "hp": 0, "drop": [], "pop": 0, "era": 11, "trains": []},
	{"id": &"academia_naval", "name": "Academia naval", "civ": &"", "footprint": 5, "cost": {&"wood": 500, &"gold": 400, &"energy": 150}, "hp": 0, "drop": [], "pop": 0, "era": 11, "trains": [&"acorazado"]},
	{"id": &"fuerte_de_hormigon", "name": "Fuerte de hormigón", "civ": &"", "footprint": 4, "cost": {&"stone": 400, &"wood": 250}, "hp": 0, "drop": [], "pop": 0, "era": 11, "trains": []},
	{"id": &"oficina_de_telegrafos", "name": "Oficina de telégrafos", "civ": &"", "footprint": 3, "cost": {&"wood": 300, &"gold": 250}, "hp": 0, "drop": [], "pop": 0, "era": 11, "trains": []},
	{"id": &"museo", "name": "Museo", "civ": &"", "footprint": 4, "cost": {&"wood": 400, &"gold": 300}, "hp": 0, "drop": [], "pop": 100, "era": 11, "trains": []},
	{"id": &"aerodromo", "name": "Aeródromo", "civ": &"", "footprint": 6, "cost": {&"wood": 700, &"gold": 500, &"energy": 250}, "hp": 0, "drop": [], "pop": 0, "era": 12, "trains": [&"globo_de_observacion", &"caza", &"bombardero", &"helicoptero", &"caza_a_reaccion"]},
	{"id": &"fabrica_de_tanques", "name": "Fábrica de tanques", "civ": &"", "footprint": 6, "cost": {&"wood": 700, &"gold": 500, &"energy": 300}, "hp": 0, "drop": [], "pop": 0, "era": 12, "trains": [&"tanque_ligero", &"tanque_pesado", &"tanque_principal"]},
	{"id": &"trincheras", "name": "Trincheras", "civ": &"", "footprint": 1, "cost": {&"wood": 20, &"stone": 10}, "hp": 0, "drop": [], "pop": 0, "era": 12, "trains": []},
	{"id": &"bunker", "name": "Búnker", "civ": &"", "footprint": 3, "cost": {&"stone": 400, &"wood": 250, &"energy": 150}, "hp": 0, "drop": [], "pop": 0, "era": 12, "trains": []},
	{"id": &"hospital_de_campana", "name": "Hospital de campaña", "civ": &"", "footprint": 4, "cost": {&"wood": 350, &"gold": 250}, "hp": 0, "drop": [], "pop": 150, "era": 12, "trains": []},
	{"id": &"refineria", "name": "Refinería", "civ": &"", "footprint": 4, "cost": {&"wood": 450, &"gold": 350, &"energy": 200}, "hp": 0, "drop": [], "pop": 0, "era": 12, "trains": []},
	{"id": &"centro_de_datos", "name": "Centro de datos", "civ": &"", "footprint": 5, "cost": {&"wood": 600, &"gold": 500, &"energy": 300}, "hp": 0, "drop": [], "pop": 0, "era": 13, "trains": []},
	{"id": &"base_de_misiles", "name": "Base de misiles", "civ": &"", "footprint": 5, "cost": {&"wood": 700, &"gold": 600, &"energy": 400}, "hp": 0, "drop": [], "pop": 0, "era": 13, "trains": [&"misil_tactico", &"misil_de_crucero"]},
	{"id": &"radar", "name": "Radar", "civ": &"", "footprint": 3, "cost": {&"wood": 350, &"gold": 300, &"energy": 200}, "hp": 0, "drop": [], "pop": 0, "era": 13, "trains": []},
	{"id": &"bunker_nuclear", "name": "Búnker nuclear", "civ": &"", "footprint": 4, "cost": {&"stone": 600, &"wood": 400}, "hp": 0, "drop": [], "pop": 0, "era": 13, "trains": []},
	{"id": &"puerto_moderno", "name": "Puerto moderno", "civ": &"", "footprint": 6, "cost": {&"wood": 600, &"gold": 450, &"energy": 200}, "hp": 0, "drop": [], "pop": 0, "era": 13, "trains": [&"submarino", &"submarino_nuclear", &"fragata_moderna"]},
	{"id": &"central_nuclear", "name": "Central nuclear", "civ": &"", "footprint": 5, "cost": {&"wood": 800, &"gold": 700, &"energy": 400}, "hp": 0, "drop": [], "pop": 0, "era": 13, "trains": []},
	{"id": &"centro_de_investigacion", "name": "Centro de investigación", "civ": &"", "footprint": 5, "cost": {&"wood": 700, &"gold": 600, &"energy": 350}, "hp": 0, "drop": [], "pop": 0, "era": 14, "trains": []},
	{"id": &"fabrica_automatizada", "name": "Fábrica automatizada", "civ": &"", "footprint": 6, "cost": {&"wood": 800, &"gold": 700, &"energy": 500}, "hp": 0, "drop": [], "pop": 0, "era": 14, "trains": [&"vehiculo_blindado", &"dron_de_reconocimiento", &"vehiculo_autonomo"]},
	{"id": &"centro_de_satelites", "name": "Centro de satélites", "civ": &"", "footprint": 4, "cost": {&"wood": 600, &"gold": 500, &"data": 400}, "hp": 0, "drop": [], "pop": 0, "era": 14, "trains": []},
	{"id": &"hospital_moderno", "name": "Hospital moderno", "civ": &"", "footprint": 4, "cost": {&"wood": 500, &"gold": 400}, "hp": 0, "drop": [], "pop": 200, "era": 14, "trains": []},
	{"id": &"centro_de_ciberseguridad", "name": "Centro de ciberseguridad", "civ": &"", "footprint": 4, "cost": {&"wood": 550, &"gold": 450, &"data": 300}, "hp": 0, "drop": [], "pop": 0, "era": 14, "trains": []},
	{"id": &"centro_de_mando", "name": "Centro de mando", "civ": &"", "footprint": 6, "cost": {&"wood": 900, &"gold": 800, &"data": 500}, "hp": 0, "drop": [], "pop": 0, "era": 15, "trains": [&"sistema_antiaereo"]},
	{"id": &"fabrica_de_drones", "name": "Fábrica de drones", "civ": &"", "footprint": 5, "cost": {&"wood": 700, &"gold": 600, &"energy": 400}, "hp": 0, "drop": [], "pop": 0, "era": 15, "trains": [&"dron_armado"]},
	{"id": &"centro_de_ciberseguridad_avanzado", "name": "Centro de ciberseguridad avanzado", "civ": &"", "footprint": 5, "cost": {&"wood": 700, &"gold": 600, &"data": 450}, "hp": 0, "drop": [], "pop": 0, "era": 15, "trains": [&"operador_ciber"]},
	{"id": &"base_aerea_moderna", "name": "Base aérea moderna", "civ": &"", "footprint": 6, "cost": {&"wood": 800, &"gold": 700, &"energy": 400}, "hp": 0, "drop": [], "pop": 0, "era": 15, "trains": [&"bombardero_estrategico", &"caza_furtivo", &"caza_de_sexta_generacion"]},
	{"id": &"centro_logistico_autonomo", "name": "Centro logístico autónomo", "civ": &"", "footprint": 5, "cost": {&"wood": 750, &"gold": 650, &"energy": 450}, "hp": 0, "drop": [], "pop": 0, "era": 15, "trains": []},
	{"id": &"egipcios_cantera_real", "name": "Cantera real", "civ": &"egipcios", "footprint": 3, "cost": {&"food": 5, &"gold": 5, &"stone": 10, &"wood": 115}, "hp": 0, "drop": [], "pop": 0, "era": 3, "trains": []}, # PROVISIONAL
	{"id": &"egipcios_templo_funerario", "name": "Templo funerario", "civ": &"egipcios", "footprint": 4, "cost": {&"gold": 50, &"stone": 10, &"wood": 175}, "hp": 0, "drop": [], "pop": 0, "era": 4, "trains": []}, # PROVISIONAL
	{"id": &"romanos_castrum", "name": "Castrum", "civ": &"romanos", "footprint": 5, "cost": {&"gold": 100, &"stone": 200, &"wood": 400}, "hp": 0, "drop": [], "pop": 0, "era": 4, "trains": []}, # PROVISIONAL
	{"id": &"romanos_calzada_romana", "name": "Calzada romana", "civ": &"romanos", "footprint": 1, "cost": {&"stone": 15, &"wood": 5}, "hp": 0, "drop": [], "pop": 0, "era": 3, "trains": []}, # PROVISIONAL
	{"id": &"griegos_acropolis", "name": "Acrópolis", "civ": &"griegos", "footprint": 6, "cost": {}, "hp": 0, "drop": [], "pop": 0, "era": 5, "trains": []}, # PROVISIONAL
	{"id": &"griegos_gimnasio", "name": "Gimnasio", "civ": &"griegos", "footprint": 3, "cost": {&"food": 5, &"gold": 35, &"stone": 5, &"wood": 135}, "hp": 0, "drop": [], "pop": 0, "era": 4, "trains": []}, # PROVISIONAL
	{"id": &"persas_camino_real", "name": "Camino real", "civ": &"persas", "footprint": 1, "cost": {&"stone": 15, &"wood": 5}, "hp": 0, "drop": [], "pop": 0, "era": 3, "trains": []}, # PROVISIONAL
	{"id": &"persas_jardin_del_paraiso", "name": "Jardín del paraíso", "civ": &"persas", "footprint": 4, "cost": {&"gold": 50, &"stone": 10, &"wood": 175}, "hp": 0, "drop": [], "pop": 0, "era": 4, "trains": []}, # PROVISIONAL
	{"id": &"cartagineses_cothon", "name": "Cothon", "civ": &"cartagineses", "footprint": 6, "cost": {}, "hp": 0, "drop": [], "pop": 0, "era": 4, "trains": []}, # PROVISIONAL
	{"id": &"cartagineses_factoria_comercial", "name": "Factoría comercial", "civ": &"cartagineses", "footprint": 3, "cost": {&"food": 5, &"gold": 5, &"stone": 10, &"wood": 115}, "hp": 0, "drop": [], "pop": 0, "era": 3, "trains": []}, # PROVISIONAL
	{"id": &"chinos_gran_muralla", "name": "Gran Muralla", "civ": &"chinos", "footprint": 2, "cost": {&"stone": 30, &"wood": 50}, "hp": 0, "drop": [], "pop": 0, "era": 4, "trains": []}, # PROVISIONAL
	{"id": &"chinos_academia_imperial", "name": "Academia imperial", "civ": &"chinos", "footprint": 5, "cost": {&"gold": 135, &"stone": 65, &"wood": 300}, "hp": 0, "drop": [], "pop": 0, "era": 6, "trains": []}, # PROVISIONAL
	{"id": &"chinos_taller_de_polvora", "name": "Taller de pólvora", "civ": &"chinos", "footprint": 4, "cost": {&"gold": 115, &"stone": 40, &"wood": 260}, "hp": 0, "drop": [], "pop": 0, "era": 7, "trains": []}, # PROVISIONAL
	{"id": &"indios_fuerte_de_elefantes", "name": "Fuerte de elefantes", "civ": &"indios", "footprint": 5, "cost": {&"gold": 135, &"stone": 65, &"wood": 300}, "hp": 0, "drop": [], "pop": 0, "era": 6, "trains": []}, # PROVISIONAL
	{"id": &"indios_bazar_de_especias", "name": "Bazar de especias", "civ": &"indios", "footprint": 4, "cost": {&"gold": 65, &"stone": 35, &"wood": 210}, "hp": 0, "drop": [], "pop": 0, "era": 5, "trains": []}, # PROVISIONAL
	{"id": &"mayas_piramide_escalonada", "name": "Pirámide escalonada", "civ": &"mayas", "footprint": 5, "cost": {&"gold": 100, &"stone": 200, &"wood": 400}, "hp": 0, "drop": [], "pop": 0, "era": 4, "trains": []}, # PROVISIONAL
	{"id": &"mayas_milpa_intensiva", "name": "Milpa intensiva", "civ": &"mayas", "footprint": 2, "cost": {&"wood": 45}, "hp": 0, "drop": [], "pop": 0, "era": 2, "trains": []}, # PROVISIONAL
	{"id": &"aztecas_templo_mayor", "name": "Templo mayor", "civ": &"aztecas", "footprint": 5, "cost": {&"gold": 135, &"stone": 65, &"wood": 300}, "hp": 0, "drop": [], "pop": 0, "era": 6, "trains": []}, # PROVISIONAL
	{"id": &"aztecas_chinampa", "name": "Chinampa", "civ": &"aztecas", "footprint": 2, "cost": {&"stone": 30, &"wood": 50}, "hp": 0, "drop": [], "pop": 0, "era": 5, "trains": []}, # PROVISIONAL
	{"id": &"incas_tambo", "name": "Tambo", "civ": &"incas", "footprint": 3, "cost": {&"food": 5, &"gold": 30, &"stone": 15, &"wood": 140}, "hp": 0, "drop": [], "pop": 0, "era": 5, "trains": []}, # PROVISIONAL
	{"id": &"incas_qollqa", "name": "Qollqa", "civ": &"incas", "footprint": 3, "cost": {&"food": 5, &"gold": 20, &"stone": 45, &"wood": 135}, "hp": 0, "drop": [], "pop": 0, "era": 6, "trains": []}, # PROVISIONAL
	{"id": &"mongoles_campamento_nomada", "name": "Campamento nómada", "civ": &"mongoles", "footprint": 4, "cost": {&"gold": 65, &"stone": 35, &"wood": 210}, "hp": 0, "drop": [], "pop": 0, "era": 6, "trains": []}, # PROVISIONAL
	{"id": &"mongoles_puesto_de_saqueo", "name": "Puesto de saqueo", "civ": &"mongoles", "footprint": 2, "cost": {&"stone": 30, &"wood": 50}, "hp": 0, "drop": [], "pop": 0, "era": 7, "trains": []}, # PROVISIONAL
	{"id": &"bizantinos_muralla_de_tres_capas", "name": "Muralla de tres capas", "civ": &"bizantinos", "footprint": 2, "cost": {&"stone": 30, &"wood": 50}, "hp": 0, "drop": [], "pop": 0, "era": 6, "trains": []}, # PROVISIONAL
	{"id": &"bizantinos_taller_de_fuego_griego", "name": "Taller de fuego griego", "civ": &"bizantinos", "footprint": 4, "cost": {&"gold": 65, &"stone": 35, &"wood": 210}, "hp": 0, "drop": [], "pop": 0, "era": 6, "trains": []}, # PROVISIONAL
	{"id": &"vikingos_astillero_vikingo", "name": "Astillero vikingo", "civ": &"vikingos", "footprint": 5, "cost": {&"gold": 135, &"stone": 65, &"wood": 300}, "hp": 0, "drop": [], "pop": 0, "era": 6, "trains": []}, # PROVISIONAL
	{"id": &"vikingos_campamento_de_saqueo", "name": "Campamento de saqueo", "civ": &"vikingos", "footprint": 3, "cost": {&"food": 5, &"gold": 20, &"stone": 45, &"wood": 135}, "hp": 0, "drop": [], "pop": 0, "era": 6, "trains": []}, # PROVISIONAL
	{"id": &"arabes_casa_de_la_sabiduria", "name": "Casa de la Sabiduría", "civ": &"arabes", "footprint": 5, "cost": {&"gold": 135, &"stone": 65, &"wood": 300}, "hp": 0, "drop": [], "pop": 0, "era": 6, "trains": []}, # PROVISIONAL
	{"id": &"arabes_bazar", "name": "Bazar", "civ": &"arabes", "footprint": 4, "cost": {&"gold": 65, &"stone": 35, &"wood": 210}, "hp": 0, "drop": [], "pop": 0, "era": 5, "trains": []}, # PROVISIONAL
	{"id": &"otomanos_tophane", "name": "Tophane", "civ": &"otomanos", "footprint": 5, "cost": {&"gold": 175, &"stone": 50, &"wood": 325}, "hp": 0, "drop": [], "pop": 0, "era": 8, "trains": []}, # PROVISIONAL
	{"id": &"otomanos_cuartel_de_jenizaros", "name": "Cuartel de jenízaros", "civ": &"otomanos", "footprint": 4, "cost": {&"gold": 125, &"stone": 40, &"wood": 265}, "hp": 0, "drop": [], "pop": 0, "era": 8, "trains": []}, # PROVISIONAL
	{"id": &"japoneses_castillo_japones", "name": "Castillo japonés", "civ": &"japoneses", "footprint": 6, "cost": {&"gold": 200, &"stone": 600, &"wood": 400}, "hp": 0, "drop": [], "pop": 0, "era": 7, "trains": []}, # PROVISIONAL
	{"id": &"japoneses_dojo", "name": "Dojo", "civ": &"japoneses", "footprint": 4, "cost": {&"gold": 115, &"stone": 40, &"wood": 260}, "hp": 0, "drop": [], "pop": 0, "era": 7, "trains": []}, # PROVISIONAL
	{"id": &"coreanos_torre_de_senal", "name": "Torre de señal", "civ": &"coreanos", "footprint": 2, "cost": {&"stone": 30, &"wood": 50}, "hp": 0, "drop": [], "pop": 0, "era": 6, "trains": []}, # PROVISIONAL
	{"id": &"coreanos_taller_de_hwacha", "name": "Taller de hwacha", "civ": &"coreanos", "footprint": 4, "cost": {&"gold": 115, &"stone": 40, &"wood": 260}, "hp": 0, "drop": [], "pop": 0, "era": 7, "trains": []}, # PROVISIONAL
	{"id": &"espanoles_casa_de_contratacion", "name": "Casa de Contratación", "civ": &"espanoles", "footprint": 5, "cost": {&"gold": 175, &"stone": 50, &"wood": 325}, "hp": 0, "drop": [], "pop": 0, "era": 8, "trains": []}, # PROVISIONAL
	{"id": &"espanoles_presidio", "name": "Presidio", "civ": &"espanoles", "footprint": 4, "cost": {&"gold": 125, &"stone": 40, &"wood": 265}, "hp": 0, "drop": [], "pop": 0, "era": 8, "trains": []}, # PROVISIONAL
	{"id": &"franceses_academia_militar", "name": "Academia militar", "civ": &"franceses", "footprint": 5, "cost": {&"gold": 180, &"stone": 40, &"wood": 340}, "hp": 0, "drop": [], "pop": 0, "era": 9, "trains": []}, # PROVISIONAL
	{"id": &"franceses_bastion_frances", "name": "Bastión francés", "civ": &"franceses", "footprint": 4, "cost": {&"energy": 5, &"gold": 150, &"stone": 45, &"wood": 285}, "hp": 0, "drop": [], "pop": 0, "era": 9, "trains": []}, # PROVISIONAL
	{"id": &"britanicos_torre_de_senales", "name": "Torre de señales", "civ": &"britanicos", "footprint": 3, "cost": {&"food": 5, &"gold": 40, &"stone": 40, &"wood": 140}, "hp": 0, "drop": [], "pop": 0, "era": 7, "trains": []}, # PROVISIONAL
	{"id": &"britanicos_astillero_real", "name": "Astillero real", "civ": &"britanicos", "footprint": 6, "cost": {&"gold": 200, &"stone": 600, &"wood": 400}, "hp": 0, "drop": [], "pop": 0, "era": 8, "trains": []}, # PROVISIONAL
	{"id": &"alemanes_complejo_industrial", "name": "Complejo industrial", "civ": &"alemanes", "footprint": 6, "cost": {&"gold": 200, &"stone": 600, &"wood": 400}, "hp": 0, "drop": [], "pop": 0, "era": 10, "trains": []}, # PROVISIONAL
	{"id": &"alemanes_taller_de_blindados", "name": "Taller de blindados", "civ": &"alemanes", "footprint": 6, "cost": {&"energy": 190, &"gold": 410, &"stone": 150, &"wood": 600}, "hp": 0, "drop": [], "pop": 0, "era": 12, "trains": []}, # PROVISIONAL
	{"id": &"rusos_fortaleza_de_invierno", "name": "Fortaleza de invierno", "civ": &"rusos", "footprint": 5, "cost": {&"gold": 175, &"stone": 50, &"wood": 325}, "hp": 0, "drop": [], "pop": 0, "era": 8, "trains": []}, # PROVISIONAL
	{"id": &"rusos_fabrica_colectiva", "name": "Fábrica colectiva", "civ": &"rusos", "footprint": 6, "cost": {&"gold": 200, &"stone": 600, &"wood": 400}, "hp": 0, "drop": [], "pop": 0, "era": 10, "trains": []}, # PROVISIONAL
	{"id": &"estadounidenses_cadena_de_montaje", "name": "Cadena de montaje", "civ": &"estadounidenses", "footprint": 6, "cost": {&"gold": 200, &"stone": 600, &"wood": 400}, "hp": 0, "drop": [], "pop": 0, "era": 10, "trains": []}, # PROVISIONAL
	{"id": &"estadounidenses_base_aerea", "name": "Base aérea", "civ": &"estadounidenses", "footprint": 6, "cost": {&"energy": 190, &"gold": 410, &"stone": 150, &"wood": 600}, "hp": 0, "drop": [], "pop": 0, "era": 12, "trains": []}, # PROVISIONAL
	{"id": &"zulues_kraal", "name": "Kraal", "civ": &"zulues", "footprint": 4, "cost": {&"energy": 5, &"gold": 150, &"stone": 45, &"wood": 285}, "hp": 0, "drop": [], "pop": 0, "era": 9, "trains": []}, # PROVISIONAL
	{"id": &"zulues_puesto_de_guerra", "name": "Puesto de guerra", "civ": &"zulues", "footprint": 3, "cost": {&"food": 5, &"gold": 70, &"stone": 55, &"wood": 140}, "hp": 0, "drop": [], "pop": 0, "era": 10, "trains": []}, # PROVISIONAL
]
