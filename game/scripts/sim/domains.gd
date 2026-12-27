class_name Domains
extends RefCounted

## Dominios de movimiento (docs/04 §4.1). Cada unidad vive en uno:
##   tierra: a pie o a caballo; usa las celdas transitables del mapa.
##   naval: solo sobre agua; no sale a tierra ni se cuela entre edificios.
##   aereo: vuela sobre todo el terreno y los edificios; solo lo atacan
##          las unidades que declaran capacidad antiaérea (CombatRules).
## Todas las consultas son enteras y deterministas: ordenan el anillo de
## búsqueda igual que PathHelper, para que dos máquinas elijan la misma celda.

const TIERRA: StringName = &"tierra"
const NAVAL: StringName = &"naval"
const AEREO: StringName = &"aereo"
const ALL: Array = [&"tierra", &"naval", &"aereo"]

## Distancia, en celdas, que puede haber entre la huella de un edificio portuario
## y el agua más cercana para poder construirlo.
const WATER_REACH: int = 2
## Radio, en celdas, en el que una unidad naval busca agua al nacer.
const WATER_SPAWN_RADIUS: int = 4


static func is_valid(domain: StringName) -> bool:
	return ALL.has(domain)


## ¿Hay agua en la huella (centro en cx, cy) o a `reach` celdas de ella?
static func touches_water(map: MapDef, cx: int, cy: int, footprint: int, reach: int = WATER_REACH) -> bool:
	if map == null:
		return false
	var half := footprint / 2
	for y: int in range(cy - half - reach, cy + (footprint - half - 1) + reach + 1):
		for x: int in range(cx - half - reach, cx + (footprint - half - 1) + reach + 1):
			if map.is_water_xy(x, y):
				return true
	return false


## Agua más cercana a `origin_cell` dentro de `radius` celdas, en anillos
## crecientes y con orden fijo. Devuelve -1 si no hay agua en ese radio.
static func nearest_water_cell(map: MapDef, origin_cell: int, radius: int) -> int:
	if map == null or not map.index_in_bounds(origin_cell):
		return -1
	var origin_x := map.cell_x(origin_cell)
	var origin_y := map.cell_y(origin_cell)
	for ring: int in range(0, radius + 1):
		for offset_y: int in range(-ring, ring + 1):
			for offset_x: int in range(-ring, ring + 1):
				if maxi(absi(offset_x), absi(offset_y)) != ring:
					continue
				if map.is_water_xy(origin_x + offset_x, origin_y + offset_y):
					return map.index(origin_x + offset_x, origin_y + offset_y)
	return -1


## Un objetivo naval solo se ataca desde el agua o desde la costa adyacente
## (docs/04 §2.1, regla 1). Un edificio cuenta como costa si toca el agua a una
## celda de distancia; una unidad, si tiene agua en su celda o en las vecinas.
static func is_coastal_target(map: MapDef, cx: int, cy: int, footprint: int) -> bool:
	return touches_water(map, cx, cy, footprint, 1)
