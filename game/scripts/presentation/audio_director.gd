class_name AudioDirector
extends Node

## Director de audio de la partida. Junta la biblioteca sintetizada con la
## mezcla adaptativa: mantiene un reproductor por capa de música, aplica el
## volumen que dicta `AudioMixer` y dispara los efectos de sonido.
##
## No consulta el reloj ni el azar: el estado de la mezcla sale del estado de la
## partida que recibe, así que se puede comprobar con pruebas.

const SFX_VOICES := 4

var _layers: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_next: int = 0
var _era: int = 0
var _mix: Dictionary = {}


func setup(era: int) -> void:
	_era = era if ArtPalette.has_era(era) else 1
	for layer: StringName in AudioMixer.LAYERS:
		var player := AudioStreamPlayer.new()
		player.name = String(layer)
		player.stream = AudioLibrary.music_layer(_era, layer)
		add_child(player)
		_play_if_in_tree(player)
		_layers[layer] = player
	for index: int in SFX_VOICES:
		var sfx_player := AudioStreamPlayer.new()
		sfx_player.name = "sfx_%d" % index
		add_child(sfx_player)
		_sfx_players.append(sfx_player)
	update_from({&"era": _era})


func set_era(era: int) -> void:
	## Al cambiar de era se vuelve a sintetizar la música de esa era. Las capas
	## siguen sonando en el mismo reproductor para no cortar la mezcla.
	if not ArtPalette.has_era(era) or era == _era:
		return
	_era = era
	for layer: StringName in _layers.keys():
		var player: AudioStreamPlayer = _layers[layer]
		player.stream = AudioLibrary.music_layer(era, layer)
		_play_if_in_tree(player)


func update_from(state: Dictionary) -> void:
	## Aplica la mezcla adaptativa. Se puede llamar en cada cuadro: solo escribe
	## decibelios, no vuelve a sintetizar nada.
	if _layers.is_empty():
		return
	var with_era := state.duplicate()
	if not with_era.has(&"era"):
		with_era[&"era"] = _era
	_mix = AudioMixer.mix(with_era)
	for layer: StringName in AudioMixer.LAYERS:
		var player: AudioStreamPlayer = _layers.get(layer, null)
		if player != null:
			player.volume_db = AudioMixer.volume_db(float(_mix.get(layer, 0.0)))


func play_sfx(id: StringName) -> bool:
	## Dispara un efecto de sonido en una voz libre por turno. Devuelve falso si
	## el efecto no existe, para que un identificador mal escrito se note.
	var stream := AudioLibrary.sfx(id)
	if stream == null:
		return false
	if _sfx_players.is_empty():
		return false
	var player := _sfx_players[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx_players.size()
	player.stream = stream
	_play_if_in_tree(player)
	return true


func _play_if_in_tree(player: AudioStreamPlayer) -> void:
	## Reproducir exige estar dentro del árbol. Fuera de él el flujo queda
	## asignado y listo, sin errores, para que el director se pueda montar y
	## probar antes de colgarse de una escena.
	if player.is_inside_tree():
		player.play()


func era() -> int:
	return _era


func mix_state() -> Dictionary:
	return _mix.duplicate()


func layer_player(layer: StringName) -> AudioStreamPlayer:
	return _layers.get(layer, null) as AudioStreamPlayer
