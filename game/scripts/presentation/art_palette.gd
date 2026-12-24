class_name ArtPalette
extends RefCounted

## Paleta de arte del juego. Es la traducción a color de las notas de arte
## normativas de `docs/02_las_15_eras.md` (anexo A) y de la identidad de las
## civilizaciones del anexo B. Solo presentación: no la usa la simulación.
##
## Reglas que sostiene este módulo:
## - Cada era tiene un estilo propio y medible: colores, metal, rugosidad y la
##   luz que pide su nota de arte.
## - Cada civilización tiene un acento propio, y no existe civilización sin
##   acento ni acento sin civilización.
## - El acento de interfaz de una era se aclara hasta cumplir el contraste
##   mínimo sobre los paneles, conservando el tono. El contraste se calcula con
##   la misma fórmula WCAG que usa la auditoría de accesibilidad.

## Colores de panel usados por las pantallas. El acento de interfaz debe
## leerse sobre el más claro de los dos.
const PANEL_COLOR := Color(0.05, 0.08, 0.11)
const CARD_COLOR := Color(0.09, 0.14, 0.18)
const TEXT_COLOR := Color(0.94, 0.93, 0.86)

## Contraste mínimo de texto normal de las WCAG 2.1 AA.
const MIN_CONTRAST := 4.5
## Diferencia de tono máxima admitida al aclarar un acento para interfaz.
const MAX_HUE_SHIFT_DEGREES := 12.0

## Estilos por era. `primary` y `secondary` son los colores de edificios y
## unidades, `accent` el color de estandartes y detalles, y `sun_color`,
## `sun_energy` y `fog_density` la iluminación que describe la nota de arte.
const ERA_STYLES := {
	1: {
		&"primary": Color(0.36, 0.27, 0.19),
		&"secondary": Color(0.52, 0.42, 0.30),
		&"accent": Color(0.45, 0.47, 0.52),
		&"metal": 0.0,
		&"roughness": 0.95,
		&"sun_color": Color(0.98, 0.86, 0.74),
		&"sun_energy": 0.85,
		&"fog_density": 0.010,
	},
	2: {
		&"primary": Color(0.55, 0.38, 0.24),
		&"secondary": Color(0.44, 0.42, 0.26),
		&"accent": Color(0.62, 0.64, 0.42),
		&"metal": 0.05,
		&"roughness": 0.90,
		&"sun_color": Color(1.00, 0.92, 0.78),
		&"sun_energy": 1.00,
		&"fog_density": 0.006,
	},
	3: {
		&"primary": Color(0.58, 0.44, 0.30),
		&"secondary": Color(0.62, 0.45, 0.22),
		&"accent": Color(0.85, 0.66, 0.26),
		&"metal": 0.55,
		&"roughness": 0.45,
		&"sun_color": Color(1.00, 0.97, 0.90),
		&"sun_energy": 1.20,
		&"fog_density": 0.002,
	},
	4: {
		&"primary": Color(0.40, 0.38, 0.36),
		&"secondary": Color(0.30, 0.29, 0.28),
		&"accent": Color(0.60, 0.35, 0.30),
		&"metal": 0.50,
		&"roughness": 0.60,
		&"sun_color": Color(1.00, 0.90, 0.76),
		&"sun_energy": 1.05,
		&"fog_density": 0.004,
	},
	5: {
		&"primary": Color(0.86, 0.82, 0.72),
		&"secondary": Color(0.62, 0.20, 0.18),
		&"accent": Color(0.20, 0.32, 0.62),
		&"metal": 0.35,
		&"roughness": 0.50,
		&"sun_color": Color(1.00, 0.98, 0.94),
		&"sun_energy": 1.30,
		&"fog_density": 0.001,
	},
	6: {
		&"primary": Color(0.48, 0.48, 0.47),
		&"secondary": Color(0.28, 0.22, 0.18),
		&"accent": Color(0.55, 0.30, 0.42),
		&"metal": 0.30,
		&"roughness": 0.75,
		&"sun_color": Color(0.96, 0.82, 0.70),
		&"sun_energy": 0.80,
		&"fog_density": 0.014,
	},
	7: {
		&"primary": Color(0.72, 0.68, 0.60),
		&"secondary": Color(0.66, 0.30, 0.24),
		&"accent": Color(0.30, 0.40, 0.66),
		&"metal": 0.35,
		&"roughness": 0.65,
		&"sun_color": Color(0.94, 0.94, 0.92),
		&"sun_energy": 0.95,
		&"fog_density": 0.008,
	},
	8: {
		&"primary": Color(0.78, 0.74, 0.66),
		&"secondary": Color(0.70, 0.44, 0.34),
		&"accent": Color(0.72, 0.48, 0.30),
		&"metal": 0.60,
		&"roughness": 0.35,
		&"sun_color": Color(1.00, 0.96, 0.88),
		&"sun_energy": 1.15,
		&"fog_density": 0.003,
	},
	9: {
		&"primary": Color(0.52, 0.42, 0.34),
		&"secondary": Color(0.38, 0.38, 0.40),
		&"accent": Color(0.76, 0.60, 0.28),
		&"metal": 0.50,
		&"roughness": 0.55,
		&"sun_color": Color(0.98, 0.88, 0.72),
		&"sun_energy": 1.00,
		&"fog_density": 0.009,
	},
	10: {
		&"primary": Color(0.45, 0.38, 0.33),
		&"secondary": Color(0.34, 0.34, 0.35),
		&"accent": Color(0.66, 0.32, 0.24),
		&"metal": 0.45,
		&"roughness": 0.70,
		&"sun_color": Color(0.86, 0.84, 0.80),
		&"sun_energy": 0.90,
		&"fog_density": 0.018,
	},
	11: {
		&"primary": Color(0.60, 0.58, 0.55),
		&"secondary": Color(0.45, 0.47, 0.50),
		&"accent": Color(0.78, 0.66, 0.36),
		&"metal": 0.65,
		&"roughness": 0.40,
		&"sun_color": Color(0.94, 0.88, 0.78),
		&"sun_energy": 1.00,
		&"fog_density": 0.012,
	},
	12: {
		&"primary": Color(0.42, 0.44, 0.36),
		&"secondary": Color(0.50, 0.36, 0.28),
		&"accent": Color(0.36, 0.42, 0.32),
		&"metal": 0.40,
		&"roughness": 0.80,
		&"sun_color": Color(0.84, 0.84, 0.82),
		&"sun_energy": 0.75,
		&"fog_density": 0.020,
	},
	13: {
		&"primary": Color(0.48, 0.50, 0.52),
		&"secondary": Color(0.30, 0.36, 0.44),
		&"accent": Color(0.80, 0.30, 0.28),
		&"metal": 0.55,
		&"roughness": 0.50,
		&"sun_color": Color(0.78, 0.86, 0.98),
		&"sun_energy": 0.85,
		&"fog_density": 0.011,
	},
	14: {
		&"primary": Color(0.52, 0.60, 0.70),
		&"secondary": Color(0.70, 0.76, 0.82),
		&"accent": Color(0.30, 0.70, 0.90),
		&"metal": 0.70,
		&"roughness": 0.25,
		&"sun_color": Color(0.72, 0.80, 0.96),
		&"sun_energy": 0.65,
		&"fog_density": 0.007,
	},
	15: {
		&"primary": Color(0.58, 0.62, 0.66),
		&"secondary": Color(0.72, 0.76, 0.80),
		&"accent": Color(0.98, 0.62, 0.22),
		&"metal": 0.70,
		&"roughness": 0.30,
		&"sun_color": Color(0.76, 0.84, 0.98),
		&"sun_energy": 0.70,
		&"fog_density": 0.006,
	},
}

## Acento de cada civilización del anexo B. Las claves coinciden exactamente
## con `GameData.civilizations()`; la prueba lo comprueba en los dos sentidos.
const CIV_ACCENTS := {
	&"egipcios": Color(0.88, 0.72, 0.30),
	&"romanos": Color(0.78, 0.24, 0.24),
	&"griegos": Color(0.30, 0.52, 0.80),
	&"persas": Color(0.32, 0.60, 0.58),
	&"cartagineses": Color(0.52, 0.30, 0.62),
	&"chinos": Color(0.34, 0.68, 0.50),
	&"indios": Color(0.90, 0.62, 0.24),
	&"mayas": Color(0.26, 0.66, 0.66),
	&"aztecas": Color(0.36, 0.56, 0.34),
	&"incas": Color(0.80, 0.40, 0.56),
	&"mongoles": Color(0.72, 0.58, 0.38),
	&"bizantinos": Color(0.56, 0.36, 0.74),
	&"vikingos": Color(0.42, 0.58, 0.72),
	&"arabes": Color(0.30, 0.64, 0.44),
	&"otomanos": Color(0.72, 0.28, 0.32),
	&"japoneses": Color(0.86, 0.36, 0.34),
	&"coreanos": Color(0.52, 0.74, 0.62),
	&"espanoles": Color(0.82, 0.48, 0.24),
	&"franceses": Color(0.34, 0.44, 0.78),
	&"britanicos": Color(0.30, 0.38, 0.60),
	&"alemanes": Color(0.48, 0.50, 0.52),
	&"rusos": Color(0.30, 0.56, 0.40),
	&"estadounidenses": Color(0.32, 0.46, 0.72),
	&"zulues": Color(0.76, 0.40, 0.28),
}

const STYLE_KEYS := [
	&"primary", &"secondary", &"accent", &"metal", &"roughness",
	&"sun_color", &"sun_energy", &"fog_density",
]


static func has_era(era: int) -> bool:
	return ERA_STYLES.has(era)


static func style(era: int) -> Dictionary:
	## Devuelve una copia para que nadie modifique la tabla compartida.
	return (ERA_STYLES.get(era, ERA_STYLES[1]) as Dictionary).duplicate()


static func civ_accent(civ_id: StringName) -> Color:
	return CIV_ACCENTS.get(civ_id, TEXT_COLOR)


static func has_civ(civ_id: StringName) -> bool:
	return CIV_ACCENTS.has(civ_id)


static func unit_albedo(era: int, civ_id: StringName) -> Color:
	## La unidad lleva el color de su era y el acento de su civilización.
	return (style(era)[&"primary"] as Color).lerp(civ_accent(civ_id), 0.35)


static func building_albedo(era: int, civ_id: StringName) -> Color:
	## El edificio es más oscuro que la unidad para separarse del terreno.
	return (style(era)[&"secondary"] as Color).lerp(civ_accent(civ_id), 0.25).darkened(0.08)


static func relative_luminance(color: Color) -> float:
	## Luminancia relativa de las WCAG 2.1 sobre el canal sRGB.
	return (
		0.2126 * _linearize(color.r)
		+ 0.7152 * _linearize(color.g)
		+ 0.0722 * _linearize(color.b)
	)


static func contrast_ratio(a: Color, b: Color) -> float:
	var first := relative_luminance(a)
	var second := relative_luminance(b)
	var lighter := maxf(first, second)
	var darker := minf(first, second)
	return (lighter + 0.05) / (darker + 0.05)


static func ui_accent(era: int) -> Color:
	## Acento de interfaz legible sobre los paneles. Se aclara el acento de la
	## era hasta alcanzar el contraste mínimo sobre el panel más claro,
	## conservando el tono. El resultado es determinista.
	var base := style(era)[&"accent"] as Color
	var candidate := base
	var step := 0.02
	while contrast_ratio(candidate, CARD_COLOR) < MIN_CONTRAST and candidate.v < 1.0:
		candidate = Color.from_hsv(
			candidate.h,
			candidate.s * 0.985,
			minf(candidate.v + step, 1.0)
		)
	return candidate


static func hue_distance_degrees(a: Color, b: Color) -> float:
	## Distancia de tono en grados, teniendo en cuenta que el círculo cierra.
	var diff := absf(a.h - b.h) * 360.0
	if diff > 180.0:
		diff = 360.0 - diff
	return diff


static func color_distance(a: Color, b: Color) -> float:
	## Distancia euclídea en RGB, suficiente para comprobar que dos colores no
	## se confunden entre sí.
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


static func _linearize(channel: float) -> float:
	if channel <= 0.03928:
		return channel / 12.92
	return pow((channel + 0.055) / 1.055, 2.4)
