extends Control

## Pantalla de arranque de la Fase 1. Solo muestra la versión y el estado del núcleo.

@onready var _label: Label = $Label


func _ready() -> void:
	_label.text = "%s\nv%s — Fase 1: núcleo determinista" % [AppConfig.GAME_NAME, AppConfig.VERSION]
