# Anexo D — Arquitectura técnica en Godot

Este anexo amplía la Sección 8 con estructura de clases, esquemas de datos, ejemplos de código y decisiones de implementación.

## 1. Configuración del proyecto

### 1.1 Ajustes obligatorios de `project.godot`

| Ajuste | Valor | Motivo |
|---|---|---|
| `rendering/renderer/rendering_method` | `forward_plus` | Calidad visual en escritorio |
| `display/window/size/viewport_width` | 1920 | Resolución base |
| `display/window/size/viewport_height` | 1080 | Resolución base |
| `display/window/stretch/mode` | `canvas_items` | Escalado de interfaz |
| `physics/common/physics_ticks_per_second` | 60 | Frecuencia de presentación |
| `application/run/max_fps` | 0 | Sin límite, con VSync |
| `rendering/anti_aliasing/quality/msaa_3d` | 2× | Calidad, desactivable |
| `input_devices/pointing/emulate_touch_from_mouse` | false | No es juego móvil |
| `network/limits/debugger/max_queued_messages` | 4096 | Depuración de red |

La simulación no depende de `physics_ticks_per_second`: usa su propio acumulador a 20 Hz.

### 1.2 Autoloads permitidos

Solo estos, en este orden, y cada uno documentado:

1. `AppConfig` — configuración persistente del jugador.
2. `GameDatabase` — carga y valida los recursos de datos.
3. `EventBus` — señales globales tipadas.
4. `NetworkManager` — estado de conexión y salas.
5. `AudioManager` — buses y reproducción.
6. `SceneRouter` — transiciones de escena.

Prohibido añadir autoloads sin ADR. El estado de la partida no vive en autoloads: vive en `GameState`, instanciado por partida.

## 2. Clases del núcleo

### 2.1 Bucle de simulación

```gdscript
class_name GameLoop
extends Node

const TICK_RATE: int = 20
const TICK_DELTA: int = 50  # milisegundos enteros

var _accumulator_ms: int = 0
var _current_tick: int = 0
var _state: GameState
var _command_queue: CommandQueue

func _physics_process(delta: float) -> void:
    _accumulator_ms += int(delta * 1000.0)
    while _accumulator_ms >= TICK_DELTA:
        _accumulator_ms -= TICK_DELTA
        _advance_tick()

func _advance_tick() -> void:
    var commands: Array[GameCommand] = _command_queue.pop_for_tick(_current_tick)
    for command in commands:
        if command.validate(_state):
            command.apply(_state)
        else:
            _state.log_rejected_command(command)
    _state.run_systems()
    _current_tick += 1
    _state.post_tick(_current_tick)
```

Reglas: `_physics_process` solo acumula; toda la lógica está en `_advance_tick`. El estado no conoce nodos.

### 2.2 Punto fijo

```gdscript
class_name Fixed
extends RefCounted

const SCALE: int = 1000

var raw: int

func _init(value: int = 0) -> void:
    raw = value

static func from_int(value: int) -> Fixed:
    return Fixed.new(value * SCALE)

static func from_float(value: float) -> Fixed:
    return Fixed.new(int(round(value * SCALE)))

func add(other: Fixed) -> Fixed:
    return Fixed.new(raw + other.raw)

func mul(other: Fixed) -> Fixed:
    return Fixed.new((raw * other.raw) / SCALE)
```

Toda operación debe tener prueba unitaria de redondeo y de desbordamiento. Prohibido usar `float` en la simulación.

### 2.3 Comandos

```gdscript
class_name GameCommand
extends RefCounted

var player_id: int
var tick: int
var sequence: int
var type: int

func validate(state: GameState) -> bool:
    return false

func apply(state: GameState) -> void:
    pass

func serialize(buffer: StreamPeerBuffer) -> void:
    pass

static func deserialize(buffer: StreamPeerBuffer) -> GameCommand:
    return null
```

Tipos mínimos: `MOVE`, `ATTACK`, `GATHER`, `BUILD`, `TRAIN`, `RESEARCH`, `ADVANCE_ERA`, `SET_RALLY`, `GARRISON`, `STOP`, `DELETE`, `CHAT`, `PING`, `DIPLOMACY`, `MARKET_TRADE`.

## 3. Esquema de datos

### 3.1 `UnitDef`

```gdscript
class_name UnitDef
extends Resource

@export var id: StringName
@export var display_name: String
@export var era: int = 1
@export var civilization: StringName = &"common"
@export var category: StringName = &"infantry"
@export var tags: Array[StringName] = []
@export var max_hp: int = 100
@export var attack_melee: int = 5
@export var attack_ranged: int = 0
@export var range_cells: int = 0
@export var armor_melee: int = 0
@export var armor_ranged: int = 0
@export var speed: Fixed
@export var attack_speed_ms: int = 1500
@export var accuracy: int = 100
@export var vision: int = 7
@export var cost: Dictionary = {}
@export var train_time_ms: int = 10000
@export var population: int = 1
@export var bonus_damage: Dictionary = {}
@export var trained_at: Array[StringName] = []
@export var upgrade_to: StringName = &""
@export var model_scene: PackedScene
@export var icon: Texture2D
```

### 3.2 `CivilizationDef`

```gdscript
class_name CivilizationDef
extends Resource

@export var id: StringName
@export var display_name: String
@export var epithet: String
@export var description: String
@export var era_start: int = 1
@export var era_end: int = 15
@export var is_extinct: bool = false
@export var bonuses: Array[BonusDef] = []
@export var unique_units: Array[StringName] = []
@export var unique_buildings: Array[StringName] = []
@export var unique_techs: Array[StringName] = []
@export var blocked_branches: Array[StringName] = []
@export var legacy_unit: StringName
@export var legacy_tech: StringName
@export var ai_profile: StringName
```

### 3.3 Validación

El validador comprueba, como mínimo:

1. `id` único y en `snake_case`.
2. Referencias existentes en todos los campos de tipo `StringName` que apunten a otros datos.
3. Rangos válidos: `era` entre 1 y 15, `era_start <= era_end`, valores no negativos.
4. `bonus_damage` con etiquetas existentes.
5. `upgrade_to` sin ciclos.
6. `trained_at` apunta a edificios que existen y cuya era es menor o igual.
7. Civilizaciones con `era_end < 15` tienen `legacy_unit` y `legacy_tech` definidos.

Si falla, el juego no arranca en modo de desarrollo y muestra un informe. En producción, registra y usa valores por defecto seguros, pero nunca silencia el error.

## 4. Sistemas y orden de ejecución

| Orden | Sistema | Responsabilidad |
|---|---|---|
| 1 | `MovementSystem` | Posiciones, pathfinding, colisiones, formaciones |
| 2 | `CombatSystem` | Objetivos, ataques, proyectiles, daño, muerte |
| 3 | `EconomySystem` | Recolección, transporte, entrega, mantenimiento |
| 4 | `ProductionSystem` | Colas, costos, población, aparición de unidades |
| 5 | `ConstructionSystem` | Fases, reparación, destrucción de edificios |
| 6 | `TechnologySystem` | Investigación, efectos, prerequisitos |
| 7 | `VisionSystem` | Niebla, exploración, detección |
| 8 | `DiplomacySystem` | Alianzas, tributos, estados |
| 9 | `VictorySystem` | Condiciones de fin de partida |
| 10 | `CleanupSystem` | Eliminación de entidades muertas, compactación |

Cambiar el orden exige ADR y revalidar repeticiones. El orden está pensado para que el movimiento se resuelva antes del combate y la economía después de ambos, de modo que una unidad que muere no recolecte en el mismo tick.

## 5. Presentación

### 5.1 Separación

1. `SimulationView` recibe la lista de entidades visibles y su estado interpolado.
2. Cada entidad visible tiene un `VisualInstance` que se reutiliza desde un pool.
3. Los eventos de simulación se traducen a animaciones y efectos en `PresentationBridge`.
4. La presentación nunca modifica el estado. Si necesita información, la lee.

### 5.2 Interpolación

```gdscript
func _process(_delta: float) -> void:
    var alpha: float = float(_loop.get_accumulator_ms()) / float(GameLoop.TICK_DELTA)
    for visual in _visible_units:
        visual.global_position = visual.previous_position.lerp(visual.current_position, alpha)
```

La interpolación es solo visual. La simulación usa posiciones fijas.

### 5.3 Pools y multimesh

1. Pool de proyectiles: 500 instancias reutilizables.
2. Pool de efectos: 300 instancias.
3. Multimesh para unidades del mismo tipo cuando hay más de 100 en pantalla.
4. Actualización de matrices solo para unidades visibles o en minimapa.

## 6. Guardado y repeticiones

### 6.1 Formato de guardado

```
CRONOS_SAVE v1
[header] version, seed, tick, map_id, player_count
[players] id, civilization, color, team, resources, era
[entities] id, type, position, hp, owner, state
[buildings] id, type, position, hp, owner, construction_progress
[technologies] per player list
[commands] pending queue
[hash] crc32 del bloque de estado
```

Reglas: el guardado es binario y versionado; cargar un guardado en una versión incompatible debe mostrar un mensaje claro, nunca fallar en silencio. La prueba de guardado compara el hash del estado antes y después.

### 6.2 Repeticiones

1. Guarda semilla, configuración, mapa y flujo de comandos con tick.
2. Reproducir es ejecutar la simulación desde cero con esos comandos.
3. La interfaz permite velocidad 1×, 2×, 4×, 8×, pausa, salto a tick y cambio de perspectiva.
4. Una repetición debe reproducir el mismo hash final que la partida original. Si no, es un error bloqueante de determinismo.

## 7. Rendimiento

### 7.1 Presupuestos por frame (16,6 ms a 60 FPS)

| Área | Presupuesto |
|---|---|
| Simulación (20 Hz, repartida) | 8 ms por tick como máximo |
| Presentación y animación | 4 ms |
| Renderizado | 8 ms |
| Interfaz | 1,5 ms |
| Red | 0,5 ms |

### 7.2 Técnicas obligatorias

1. `MultiMeshInstance3D` para densidades altas.
2. `visibility_range` y LOD en todos los modelos.
3. `OccluderInstance3D` en edificios grandes.
4. Actualización de niebla por sectores.
5. Pool de objetos para proyectiles, efectos y unidades visuales.
6. `WorkerThreadPool` solo para tareas sin estado compartido: generación de malla de terreno, carga de assets, cálculo de rutas por lotes. Nunca para la simulación del tick.
7. Perfilado con el monitor de Godot y capturas documentadas en `docs/rendimiento/`.

## 8. Restricciones arquitectónicas verificables

1. `scripts/sim/` no puede contener `extends Node3D` ni referencias a `Camera3D`, `AnimationPlayer` o `AudioStreamPlayer`.
2. `scripts/sim/` no puede importar `res://scripts/presentation/`.
3. Ningún archivo de `scripts/sim/` puede llamar a `randf`, `randi`, `Time`, `OS.get_ticks_msec` ni `Engine.get_frames_per_second`.
4. Todo `Resource` de datos debe tener `id` y `schema_version`.
5. Toda función pública de un sistema debe tener tipos declarados.

Estas reglas se comprueban con un script de análisis en CI (`scripts/tools/check_architecture.gd`) que falla el build si se violan.

## 9. Orden recomendado de implementación técnica

1. `Fixed`, `GameState`, `GameLoop`, `CommandQueue`, `EventBus`.
2. `MapDef`, terreno, pathfinding, movimiento.
3. `UnitDef`, entidades, recolección, construcción, producción.
4. Combate, visión, tecnología, eras.
5. Civilizaciones y modificadores.
6. Red.
7. IA.
8. Presentación y arte.
