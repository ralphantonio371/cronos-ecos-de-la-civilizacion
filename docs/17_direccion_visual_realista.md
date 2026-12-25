# Dirección visual realista — Presupuestos y presets gráficos

Este documento define la línea base de calidad visual escalable implementada en Godot (`game/scripts/presentation/graphics_quality.gd`), diseñada para funcionar de forma estable en equipos de **8–16 GB de RAM** y **2–4 GB de VRAM** sin depender todavía de forks externos ni packs masivos de assets PBR.

## 1. Presets gráficos (`GraphicsQuality.PRESET_SPECS`)

| Preset | Enum / ID | Resolución objetivo | FPS objetivo | RAM (GB) | VRAM (MB) | `render_scale` | Cascadas de sombra | `gi_mode` | Densidad vegetación | `aa_mode` |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Bajo | `LOW` (`low`) | `1280×720` | 30 | 8 | 1536 | `0.75` | 1 (`SHADOW_ORTHOGONAL`) | `ssao` | `0.35` | `none` |
| Medio | `MEDIUM` (`medium`) | `1920×1080` | 60 | 8 | 2048 | `1.0` | 2 (`SHADOW_PARALLEL_2_SPLITS`) | `ssao_ssil` | `0.65` | `msaa_2x` |
| Alto | `HIGH` (`high`) | `2560×1440` | 60 | 16 | 3584 | `1.0` | 4 (`SHADOW_PARALLEL_4_SPLITS`) | `sdfgi` | `0.85` | `taa` |
| Ultra | `ULTRA` (`ultra`) | `2560×1440` | 60 | 16 | 4096 | `1.0` | 4 (`SHADOW_PARALLEL_4_SPLITS`) | `sdfgi` | `1.0` | `taa_msaa_2x` |

## 2. Parámetros de entorno y luz aplicados

- **SSAO:** activo desde `LOW` (`ssao_radius = 1.0`, `ssao_power = 1.35`, `ssao_light_affect = 0.08`).
  - `LOW`: intensidad `0.70`, detalle `0.25`.
  - `MEDIUM`: intensidad `0.90`, detalle `0.35`.
  - `HIGH`: intensidad `1.15`, detalle `0.45`.
  - `ULTRA`: intensidad `1.25`, detalle `0.55`.
- **SSIL, Glow y Niebla:** activados desde `MEDIUM`.
- **SDFGI:** activado desde `HIGH`.
- **Ajuste de color:** `adjustment_enabled = true` (`contrast = 1.02` y `saturation = 1.0` en `LOW`; `1.04` y `1.03` en el resto).
- **Atmósfera por era (`apply_era_atmosphere`):** escala la densidad de niebla según era desde `MEDIUM` (`fog_scale = 0.10` en `MEDIUM`, `0.15` en `HIGH`/`ULTRA`).
- **Viewport:** escala 3D `0.75` en `LOW` (`1.0` resto); `MSAA_2X` en `MEDIUM`/`ULTRA`; `TAA` en `HIGH`/`ULTRA`.

## 3. Componentes implementados (commits en `main`)

- `game/scripts/presentation/graphics_quality.gd` (`da5b817`, `6efd81c`): enum `Preset`, tabla `PRESET_SPECS`, `preset_spec()`, `apply_to_environment()`, `apply_to_light()`, `apply_to_viewport()` y `apply_era_atmosphere()`.
- `GameSettings` (`d705732`, `35151d2`): persistencia y acceso a `graphics_preset`.
- `SettingsScreen` (`24d76e3`): selector de calidad gráfica (Bajo/Medio/Alto/Ultra).
- `game/scripts/main/main_screen.gd` (`1453c60`, `22f665a`): aplica preset guardado a entorno, viewport, luz y densidad de vegetación de `SceneryField`.
- `game/scripts/presentation/terrain_view.gd` (`84c0694`): normales `Vector3.UP` y sombreado PBR por píxel (`SHADING_MODE_PER_PIXEL`, `roughness = 0.92`, `metallic = 0.0`, sin `cast_shadow`).
- `game/scripts/presentation/scenery_field.gd` (`5016518`): filtrado determinista de densidad MultiMesh según el preset.
- Pruebas (`4e889fd`, `35151d2`): verificación de presets, presupuestos VRAM, luz por era e integración en `GameSettings`.

## 4. Pendientes inmediatos

1. Verificar e integrar `GraphicsQuality.apply_era_atmosphere()` en `main_screen.gd` (arranque y cambio de era).
2. Actualizar `docs/estado_y_continuacion.md` con el estado real tras estos commits gráficos.
3. Medir tiempos de cuadro en GPU real para validar los objetivos de 30/60 FPS en cada preset.
4. Evaluar en una rama separada el salto futuro a assets PBR/ORM externos documentado como propuesta exploratoria en `docs/16_direccion_grafica_fotorrealista.md`.
