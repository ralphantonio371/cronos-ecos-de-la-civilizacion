extends Node

## Configuración global de la aplicación. Autoload permitido (ver anexo D).

const GAME_NAME: String = "CRONOS: Ecos de la Civilización"
const VERSION: String = "0.1.0"


func _ready() -> void:
	InputActions.register_all()
