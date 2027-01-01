class_name DirectionalSprite
extends Sprite3D

## Sprite direccional pre-renderizado, al estilo de Age of Empires II: muestra
## el fotograma del rumbo que toca según hacia dónde mira la unidad y avanza la
## animación a un ritmo fijo, sin depender del framerate.
##
## Se apoya en la región del Sprite3D para recortar el fotograma del atlas, así
## que el shader solo tiene que muestrear la textura con las UV ya recortadas.

signal animacion_terminada(nombre: StringName)

const SHADER := "res://shaders/sprite_direccional.gdshader"
## Ritmo que se usa cuando ni quien llama ni el atlas dicen nada.
const FPS_POR_DEFECTO := 12.0

var atlas: SpriteAtlas
var animacion: StringName = &"idle"
var rumbo: int = 0
var fps: float = FPS_POR_DEFECTO
var bucle: bool = true
var indice: int = 0

var _acumulado: float = 0.0
var _material: ShaderMaterial
var _mascara: Texture2D
var _color_jugador: Color = Color.WHITE
var _tinte_luz: Color = Color.WHITE
var _alto_mundo: float = 1.0


func _ready() -> void:
	## Los sprites vivos reciben el tinte del ciclo de día desde WeatherView sin
	## que cada vista tenga que guardar punteros a todas las unidades.
	add_to_group(&"sprites_direccionales")


func configurar(atlas_nuevo: SpriteAtlas, animacion_inicial: StringName = &"idle") -> void:
	## Monta el sprite con el atlas indicado. Si el atlas no tiene la animación
	## pedida, cae a la primera disponible para no quedarse en blanco.
	atlas = atlas_nuevo
	if atlas == null:
		return
	centered = true
	billboard = BaseMaterial3D.BILLBOARD_DISABLED
	shaded = false
	double_sided = true
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	texture = atlas.textura
	_material = ShaderMaterial.new()
	_material.shader = load(SHADER) as Shader
	_material.set_shader_parameter("atlas_tex", atlas.textura)
	_material.set_shader_parameter("color_jugador", _color_jugador)
	_material.set_shader_parameter("tinte_luz", _tinte_luz)
	_material.set_shader_parameter("usar_mascara", false)
	material_override = _material
	reproducir(animacion_inicial)


func reproducir(nombre: StringName, velocidad: float = -1.0, repetir: bool = true) -> void:
	## Cambia de animación conservando el rumbo. El fotograma vuelve a cero
	## salvo que se pida la misma animación, que continúa donde estaba.
	if atlas == null:
		return
	if not atlas.tiene_animacion(nombre):
		return
	if nombre != animacion or indice >= atlas.fotogramas(nombre, rumbo):
		indice = 0
		_acumulado = 0.0
	animacion = nombre
	## El ritmo lo manda quien llama; si no dice nada, lo dicta el atlas, que
	## guarda el fps de cada animación; y si el atlas es antiguo y no lo trae,
	## se usa el valor por defecto. Así el paso puede durar 0.600 s exactos sin
	## que quien reproduce tenga que conocer los tiempos de la simulación.
	var ritmo := velocidad if velocidad > 0.0 else atlas.fps(nombre)
	fps = ritmo if ritmo > 0.0 else FPS_POR_DEFECTO
	bucle = repetir
	_aplicar_fotograma()


func fijar_rumbo(nuevo: int) -> void:
	if atlas == null or atlas.rumbos.is_empty():
		return
	rumbo = posmod(nuevo, atlas.rumbos.size())
	indice = clampi(indice, 0, maxi(atlas.fotogramas(animacion, rumbo) - 1, 0))
	_aplicar_fotograma()


func fijar_direccion(direccion: Vector3) -> void:
	## Elige el rumbo a partir de la dirección de avance en el mundo.
	if atlas == null:
		return
	fijar_rumbo(SpriteAtlas.rumbo_para(direccion, maxi(atlas.rumbos.size(), 1)))


func avanzar(delta: float) -> void:
	## Reloj de la animación. Con fps a cero la animación queda congelada, que
	## es lo que necesitan los edificios y las unidades detenidas.
	if atlas == null or fps <= 0.0:
		return
	var total := atlas.fotogramas(animacion, rumbo)
	if total <= 1:
		return
	_acumulado += delta * fps
	while _acumulado >= 1.0:
		_acumulado -= 1.0
		indice += 1
		if indice >= total:
			if bucle:
				indice = 0
			else:
				indice = total - 1
				_acumulado = 0.0
				animacion_terminada.emit(animacion)
				break
	_aplicar_fotograma()


func fijar_color_jugador(color: Color) -> void:
	## Tiñe solo las zonas marcadas en la máscara, igual que el color de bando
	## de Age of Empires II.
	_color_jugador = color
	if _material == null:
		return
	_material.set_shader_parameter("color_jugador", color)


func fijar_mascara(mascara: Texture2D) -> void:
	_mascara = mascara
	if _material == null:
		return
	_material.set_shader_parameter("mascara_tex", mascara)
	_material.set_shader_parameter("usar_mascara", mascara != null)


func fijar_tinte_luz(color: Color) -> void:
	## Tinte del ciclo de día y del clima, aplicado por WeatherView a todos los
	## sprites del grupo. Blanco neutro devuelve el sprite a su color horneado.
	_tinte_luz = color
	if _material == null:
		return
	_material.set_shader_parameter("tinte_luz", color)


func tinte_luz() -> Color:
	return _tinte_luz


func ajustar_altura(altura: float) -> void:
	## Escala el sprite para que mida `altura` unidades de mundo y lo ancla por
	## los pies: el centro del nodo queda en el suelo, no en mitad del cuerpo.
	_alto_mundo = maxf(altura, 0.01)
	_aplicar_fotograma()


func alto_mundo() -> float:
	return _alto_mundo


func _aplicar_fotograma() -> void:
	if atlas == null:
		return
	var total := atlas.fotogramas(animacion, rumbo)
	if total <= 0:
		return
	indice = clampi(indice, 0, total - 1)
	var rect := atlas.rect_fotograma(animacion, rumbo, indice)
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	region_enabled = true
	region_rect = rect
	## El tamaño en pantalla sale del recorte y de la altura pedida: así una
	## imagen de 256 px y otra de 1024 px ocupan lo mismo en el mundo.
	var alto_px := rect.size.y
	pixel_size = _alto_mundo / alto_px
	## Anclaje por los pies.
	offset = Vector2(0.0, rect.size.y * 0.5)
