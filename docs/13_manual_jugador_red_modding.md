# Manual de jugador, red y modding

Este documento reúne lo que un jugador necesita para instalar y jugar, lo que un
administrador necesita para montar una partida en red y lo que un modder
necesita para cambiar datos del juego. Todo lo que se cita aquí —rutas,
comandos, opciones y nombres de función— existe en el código; la prueba
`game/tests/test_docs_guia.gd` lo comprueba en cada ejecución de la suite y falla
si este documento menciona algo que ya no está.

## 1. Jugar

### Requisitos

El juego corre sobre Godot 4.8. Las partidas exportadas no necesitan Godot
instalado: los paquetes de `build/` son autónomos.

### Arrancar el juego

Desde la raíz del repositorio:

```
godot --path game
```

La escena de arranque es `res://scenes/main/main.tscn`. El menú principal ofrece
Jugar, Tutorial, Campaña, Editor, Repeticiones, Multijugador y Ajustes.

### Ajustes y datos guardados

Los ajustes se guardan en `user://settings.cfg`. Los mapas creados en el editor
se guardan en `user://map_editor.json`. En Linux, `user://` corresponde a
`~/.local/share/godot/app_userdata/`; en Windows, a `%APPDATA%`.

### Comandos de desarrollo

```
godot --headless --path game --script res://tests/run_tests.gd
godot --headless --path game --script res://scripts/tools/check_architecture.gd
godot --headless --path game --script res://scripts/tools/balance_sim.gd -- --partidas=6 --ticks=9000
```

El primero ejecuta la suite completa, el segundo comprueba que la simulación no
depende de la presentación y el tercero mide partidas de IA contra IA y escribe
una fila por partida.

## 2. Red

### Servidor dedicado

El servidor sin interfaz se arranca así:

```
godot --headless --path game --script res://scripts/main/dedicated_server.gd -- --port 27015 --max-players 8 --log-level info
```

Opciones admitidas por el servidor dedicado:

- `--port`: puerto de escucha. El valor por defecto es `DedicatedServerConfig.DEFAULT_PORT`, 27015.
- `--max-players`: número máximo de jugadores de la sala.
- `--map`: mapa que se juega.
- `--password`: contraseña de la sala.
- `--log-level`: detalle del registro.
- `--config`: archivo de configuración alternativo.
- `--help` y `--version`: muestran la ayuda y la versión y terminan.

El registro del servidor se escribe en `user://logs`, en el archivo `server.log`.

### Comprobar la conectividad

```
godot --headless --path game --script res://scripts/tools/check_connectivity.gd -- --port 27015
```

La herramienta abre el puerto indicado y dice si se puede escuchar en él.

### Registro en el relé

Para partidas que atraviesan NAT se registra la sala en un relé:

```
godot --headless --path game --script res://scripts/tools/relay_register.gd -- --relay 203.0.113.9 --relay-port 27016 --codigo ABC234 --puerto-anfitrion 27015
```

Opciones: `--relay` (dirección del relé), `--relay-port` (puerto del relé),
`--codigo` (código de sala) y `--puerto-anfitrion` (puerto local de la partida).

El detalle del protocolo, la lista de paquetes y el antidesincronización están en
[`docs/12_red_y_conectividad.md`](12_red_y_conectividad.md) y en
[`docs/06_multijugador.md`](06_multijugador.md).

## 3. Modding

El juego no carga contenido externo: los datos viven en el código y se cambian
editando los archivos de datos y volviendo a ejecutar las pruebas. Es una
decisión deliberada para que la simulación siga siendo determinista y
verificable.

### Dónde están los datos

Todo el contenido de unidades, edificios, eras, tecnologías y civilizaciones está
en `res://scripts/data/game_data.gd`, repartido en estas funciones:

- `_define_units`: unidades, con coste, vida, ataque y capacidades.
- `_define_buildings`: edificios, con huella, coste y qué unidades entrenan.
- `_define_eras`: las quince eras, con coste y ticks de avance.
- `_define_techs`: árbol de tecnologías con dependencias y efectos.
- `_define_civilizations`: las veinticuatro civilizaciones y sus bonificaciones.

Las campañas y sus misiones están en `res://scripts/data/campaign_data.gd`.

### Cómo comprobar un cambio

Después de tocar los datos hay que validar y volver a pasar la suite:

```
godot --headless --path game --script res://tests/run_tests.gd
```

La propia validación de datos es `GameData.validate_all`, que rechaza costes
negativos, referencias a unidades inexistentes y edificios sin definición. La
suite la ejecuta, así que un dato mal escrito no llega a la partida.

### Mapas propios

El editor del menú principal genera mapas que se guardan en
`user://map_editor.json`. Ese archivo se puede editar a mano y volver a cargar
desde el editor; el formato está descrito en `res://scripts/core/map_editor_document.gd`.

### Reglas que un mod no puede romper

Un cambio de datos no puede introducir nodos ni relojes en la simulación. La
comprobación de arquitectura lo verifica sobre los archivos de `game/scripts/sim`:

```
godot --headless --path game --script res://scripts/tools/check_architecture.gd
```
