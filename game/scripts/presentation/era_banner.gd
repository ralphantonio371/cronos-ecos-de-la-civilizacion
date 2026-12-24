class_name EraBanner
extends Control

## Aviso de cambio de era. Solo presentación: aparece, se desvanece y no toca la
## simulación. Sirve como transición mínima mientras la Fase 12 añade arte y
## audio definitivos.

var _label: Label
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.offset_top = 150
	_label.offset_left = -480
	_label.offset_right = 480
	_label.add_theme_font_size_override("font_size", 40)
	_label.add_theme_color_override("font_color", Color(0.98, 0.92, 0.70))
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_label.add_theme_constant_override("shadow_offset_x", 3)
	_label.add_theme_constant_override("shadow_offset_y", 3)
	_label.modulate = Color(1, 1, 1, 0)
	add_child(_label)


func announce(text: String, era: int = 0) -> void:
	## El color del aviso sale del acento de interfaz de la era, que ya cumple
	## el contraste mínimo sobre los paneles. Sin era se conserva el color base.
	if _label == null:
		return
	if era > 0 and ArtPalette.has_era(era):
		_label.add_theme_color_override("font_color", ArtPalette.ui_accent(era))
	_label.text = text
	_label.modulate = Color(1, 1, 1, 1)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(1.6)
	_tween.tween_property(_label, "modulate:a", 0.0, 1.4)
