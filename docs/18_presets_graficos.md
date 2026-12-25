# Presets gráficos y presupuestos

Este documento recoge la tabla de presets, los parámetros de entorno y luz que aplica cada uno y su
presupuesto de memoria. Se separó de `docs/17_direccion_visual_realista.md` el 25 de diciembre de 2026:
la dirección visual, el pipeline de materiales y los criterios estéticos viven en `docs/17`; aquí solo
está la escalabilidad técnica que los hace ejecutables en equipos modestos.

La implementación vive en `game/scripts/presentation/graphics_quality.gd` (`GraphicsQuality`), se persiste
en `GameSettings` y se elige en `SettingsScreen`.

## 1. Presets (`GraphicsQuality.PRESET_SPECS`)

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
- **Ajuste de color:** `adjustment_enabled = true` (`contrast = 1.02` y `saturation = 1.0` en `LOW`; `1.04` y
  `1.03` en el resto).
- **Exposición:** mapeo de tono filmic, `tonemap_white = 1.0` y `tonemap_exposure = 1.06` solo en `LOW` (`1.0` en
  el resto). La exposición se queda pegada a la unidad para no lavar la paleta de bando ni el modo daltónico.
- **Sombra del sol:** el disco solar tiene tamaño angular de `0,4°` (Bajo), `0,7°` (Medio), `1,0°` (Alto) y `1,3°`
  (Ultra), con `shadow_blur` de `1.0` en Bajo y `1.6` en el resto: el borde de la sombra se abre, no es un filo de
  cuchillo. Alcance de la sombra direccional: `60`, `80`, `110` y `140` metros.
- **Niebla volumétrica:** activa en `HIGH` (`densidad 0,008`, `48 m`) y `ULTRA` (`0,011`, `64 m`). El renderizador
  de compatibilidad no la soporta, así que en ese renderizador no tiene efecto y no hay captura que la enseñe.
- **Terreno (`TerrainView`):** micro-relieve máximo por preset de `0` (Bajo), `0,06` (Medio), `0,12` (Alto) y
  `0,18` (Ultra) unidades de mundo, y detalle de textura de `0,35`/`0,60`/`0,85`/`1,0`. En Bajo el terreno no
  proyecta sombra porque solo hay una cascada de sombra y no llega a cubrirlo.
- **Atmósfera por era (`apply_era_atmosphere`):** la llaman `WeatherView.setup` al montar la partida y
  `WeatherView.set_era` en cada cambio de era, así que ya no es código muerto. Escala la densidad de niebla según
  era desde `MEDIUM` (`fog_scale = 0.10` en `MEDIUM`, `0.15` en `HIGH`/`ULTRA`); el clima y la hora del día modulan
  encima en cada tick, y la niebla del clima usa la misma escala `0.15` para no haber dos densidades distintas de
  la misma niebla.
- **Viewport:** escala 3D `0.75` en `LOW` (`1.0` resto); `MSAA_2X` en `MEDIUM`/`ULTRA`; `TAA` en
  `HIGH`/`ULTRA`.

## 3. Presupuesto de texturas por preset

El presupuesto de VRAM de la tabla es un techo duro: la suma de todas las texturas residentes no puede
superarlo, y el validador de assets y las pruebas de presupuesto comprueban ese límite. La distribución
objetivo, que la fase 14 mide y ajusta con números reales, es esta:

| Concepto | Bajo | Medio | Alto | Ultra |
| --- | --- | --- | --- | --- |
| Terreno (capas de bioma) | 512 px por capa | 1K por capa | 2K por capa | 2K por capa |
| Edificios | 512 px | 1K | 2K | 2K |
| Unidades | 512 px | 1K | 1K | 2K |
| Agua | 512 px | 1K | 1K | 2K |
| Singulares (4K permitido) | no | no | sí, contado aparte | sí, contado aparte |

Decisión medida en la fase 14 (paso S3): el arte generado por código se queda en **512 px por material**
(**1024 px en el terreno**, el único elemento que se ve de cerca y a ras de suelo), con cuatro mapas PBR y
mipmaps. Un juego de cuatro mapas a 512 px ocupa **5,33 MB de VRAM** y a 1024 px **21,33 MB**, y el arte real
completo —13 materiales y 15 variantes de era— suma **149,3 MB** estimados, por debajo del techo de 3584 MB
del preset `HIGH`. Subir de 512 a 1024 multiplica por cuatro la memoria de cada material y cuesta 1450 ms de
generación en el terreno frente a 344 ms de un material a 512: no hay ganancia visible que lo justifique en
pantalla a las distancias de cámara del juego. La tabla de arriba sigue siendo el objetivo para arte
importado y para texturas de bioma del terreno por capas, que aún no existen.

Reglas que acompañan al presupuesto:

- Compresión de textura para GPU en todo lo que pase de 1K, con mipmaps generados.
- Streaming de texturas: ninguna textura por encima de 1K se carga si su preset no la usa.
- Las texturas generadas por código se declaran con su receta y su semilla, y cuentan en el presupuesto
  igual que las importadas.

## 4. Estado de implementación

- `GraphicsQuality` aplica entorno, luz, viewport y atmósfera por era.
- `GameSettings` persiste `graphics_preset`, resolución y modo de ventana; `SettingsScreen` los ofrece.
- `main_screen.gd` aplica el preset guardado a entorno, viewport, luz y densidad de vegetación.
- `SceneryField` filtra la densidad de decoración de forma determinista según el preset y mueve el viento con
  la fuerza que toca: 0,06 en Bajo, 0,18 en Medio, 0,26 en Alto y 0,32 en Ultra. La decoración son tres capas
  de instancias (hierba, piedra y árbol) con su propio material, así que el coste es de tres llamadas de
  dibujo: los árboles densos van en bosque y sueltos, más pequeños, en pradera, y la densidad de los tres
  tipos la filtra el mismo ajuste por preset.
- Las unidades llevan sombra de contacto, una mancha radial sin sombreado bajo los pies, y un desgaste por
  instancia sacado de su identificador. Ninguna de las dos cosas crea texturas nuevas: la mancha es un
  degradado de 64×64 y el desgaste solo cambia color y rugosidad del material compartido, así que el coste
  por unidad es una llamada de dibujo más y no depende del preset.
- `WaterView` mueve la ola con la fuerza del preset: 0,04 en Bajo, 0,14 en Medio, 0,20 en Alto y 0,26 en Ultra.
  La subida de agua a la playa va con el mismo criterio: 0,06 en Bajo, 0,16 en Medio, 0,20 en Alto y 0,25 en
  Ultra, siempre por encima del hueco que deja el nivel de reposo para que en la cresta la ola moje la arena y
  en calma la deje seca. El agua y el viento se empujan desde el tick de la partida, nunca desde el reloj del
  sistema.
- `TerrainView`, `WeatherView` y el resto de vistas respetan el preset para no reactivar efectos costosos
  en `LOW`.

## 5. Pendientes

1. Medir tiempos de cuadro en GPU real para validar los objetivos de 30/60 FPS. No se puede hacer en una
   máquina sin GPU: pertenece al bloque B de la fase 13 y aquí solo se documenta el procedimiento.
2. Ajustar los presupuestos de texturas por capas de bioma cuando exista splatmapping de terreno (paso S4):
   las medidas de memoria del arte actual ya están recogidas en la sección 3.
3. Medir en GPU real el coste de la lámina de agua y del viento por vértice. Aquí solo se puede verificar que el
   movimiento sale del tick y que la fuerza cambia con el preset.
4. Medir en GPU real el coste de la tercera capa de decoración (árboles) y de la sombra de contacto de cada
   unidad. En una máquina sin GPU solo se puede comprobar que el número de llamadas de dibujo no crece sin
   control (tres para la decoración) y que las pruebas pasan.
