# Dirección gráfica fotorrealista — propuesta exploratoria

> **Estado:** propuesta de I+D, no normativa. No sustituye la dirección vigente de
> `docs/08_graficos_arte_audio.md`.
>
> **Motivo:** el proyecto mantiene hoy un estilo de realismo estilizado y la Fase 10 del plan es la de
> interfaz y accesibilidad. El texto original llamaba «Fase 10» a este overhaul; para evitar una colisión
> con el plan vigente, debe tratarse como una candidata a fase gráfica futura, no como una obligación de
> la fase actual.
>
> **Alcance:** documenta una visión de máxima calidad para evaluar más adelante. No autoriza a cambiar el
> renderizador, introducir un fork del motor, añadir assets masivos ni alterar la simulación. Cualquier
> implementación requeriría una tarea acotada, presupuesto de rendimiento, licencias de assets y pruebas
> que demuestren que no rompe compilación, determinismo, campaña, repeticiones ni multijugador.
>
> **Ubicación:** `docs/16_direccion_grafica_fotorrealista.md`.
>
> **Rama futura sugerida:** `feature/photoreal-graphics`, solo si se abre una fase específica.

## 1. Visión y objetivo visual

El objetivo no es una «mejora» de Age of Empires II, sino una reinvención visual que aproveche el potencial
de Godot 4.8 para alcanzar un nivel de fotorrealismo cinematográfico en un RTS. La referencia no es un juego
de estrategia clásico, sino combinar la claridad de lectura de un RTS con la calidad visual de una
superproducción de Unreal Engine 5.

### Principios rectores

- **Fotorrealismo funcional:** cada material, luz y efecto debe ser físicamente plausible. Se prohíben los
  atajos estilizados. La iluminación, las sombras y las reflexiones deben comportarse como en el mundo real.
- **Legibilidad a distancia de RTS:** aunque el detalle sea extremo, las siluetas de unidades y edificios
  deben ser inconfundibles a la distancia de cámara isométrica. Se aplicará «realismo funcional»: detalle
  realista sin sacrificar la lectura estratégica.
- **Densidad visual sin límites:** el juego no se limitará por el tamaño de los archivos. Se priorizará la
  máxima calidad de texturas (8K–16K para héroes y edificios clave), mallas de altísimo poligonaje
  (millones de triángulos por unidad) y efectos volumétricos complejos.
- **Mundo vivo y destructivo:** el terreno no es un decorado; reacciona a la batalla. Cráteres, vegetación
  quemada, nieve derretida y huellas deben persistir.

## 2. Base tecnológica: Godot 4.8 y fork «Mariner»

Para alcanzar el máximo potencial, el proyecto debería compilarse con el fork `shibisty/godot`, basado en
Godot 4.8-stable, que añade capacidades de renderizado de nivel UE5.

### Capacidades obligatorias a habilitar

| Característica | Uso en el juego |
|---|---|
| DLSS / FSR 3.1 + Frame Generation | Resolución 4K nativa con escalado temporal de máxima calidad; generación de fotogramas para mantener 120+ FPS con todo activado. |
| Ray Tracing (Vulkan/D3D12) | Trazado de rayos para sombras del sol, reflexiones en agua y superficies metálicas, y oclusión ambiental de precisión. |
| Path Tracing (opcional, modo «Cinematic») | Modo de captura de pantalla o vídeo con path tracing completo para tráilers y modo foto. |
| Geometría Virtual (Cluster LOD + Visibility Buffer) | Millones de triángulos por unidad o edificio sin coste de CPU. El LOD se selecciona en GPU, con rasterizado por software para instancias pequeñas (piedras, hierba). |
| DDGI + Screen Probes | Iluminación global dinámica de altísima calidad en escenarios abiertos, superior a SDFGI. |
| Sombras avanzadas | Caché de sombras desplazable, mapas de sombras por objeto, sombras de contacto y sombras translúcidas coloreadas. |
| Materiales con clima | Mapa de cielo/oclusión, humedad, película de agua y nieve integrados en los materiales. |
| Post-procesado | GTAO, motion blur, lens flare, profundidad de campo, autoexposición por histograma y color grading. |
| Materiales multi-scattering | Difusión multi-scattering, micro-sombreado, sheen, iridiscencia de película fina y refracción física. |
| Streaming de texturas | Obligatorio para texturas 8K/16K. Presupuesto de VRAM configurable (mínimo 8 GB, objetivo 12–16 GB). |

## 3. Iluminación y atmósfera: el corazón del fotorrealismo

### 3.1 Unidades de luz físicas (obligatorio)

Activar `Rendering > Lights And Shadows > Use Physical Light Units`. Toda la iluminación se definirá en
lúmenes, lux y kelvin basados en referencias reales (Physically Based). Esto permite que un amanecer, un
mediodía o una noche cerrada se sientan auténticos.

### 3.2 Iluminación global dinámica

- **Por defecto:** DDGI del fork Mariner para exteriores y mapas grandes. Es la opción de mayor calidad en
  tiempo real para niveles abiertos.
- **Interiores y cuevas:** VoxelGI para una calidad superior en espacios cerrados pequeños o medianos.
- **Modo «Calidad Máxima»:** Path Tracing completo con ReSTIR para miles de luces, para GPUs entusiastas.

### 3.3 Atmósfera volumétrica

- Niebla volumétrica de alta densidad con dispersión de luz (God Rays) realista.
- Nubes volumétricas con sombras proyectadas sobre el terreno, no un simple skybox.
- Cielo dinámico con ciclo día/noche completo, fases lunares, estrellas y auroras en biomas polares.

### 3.4 Sombras

- **Sombras del sol:** ray-traced si el hardware lo permite, con PSSM de cuatro cascadas como fallback.
- **Sombras de contacto** para vegetación, escombros y unidades: críticas para que los objetos pequeños se
  asienten en el terreno.
- **Sombras translúcidas coloreadas:** hojas, cristales y telas proyectan sombras con tinte.

## 4. Materiales y texturas: PBR de ultra alta fidelidad

### 4.1 Flujo de trabajo PBR obligatorio

Cada material debe usar `StandardMaterial3D` o un shader personalizado con el conjunto completo:

- Albedo sin iluminación horneada.
- Normal Map con `normal_enabled = true`.
- Roughness y Metallic empaquetados en ORM.
- Ambient Occlusion.
- Height/Displacement para teselación con desplazamiento real en piedra, tierra y murallas.

### 4.2 Resolución y densidad

- **Unidades y héroes:** texturas 8K–16K para albedo, normal y roughness. Piel con subsurface scattering
  para realismo orgánico.
- **Edificios:** 8K para muros y tejados; 4K para detalles secundarios.
- **Terreno:** splatmapping con hasta ocho capas de materiales (hierba, tierra, roca, arena, nieve, barro,
  ceniza y agua) en resolución 4K por capa, con displacement real para dar volumen a surcos y rocas.
- **Vegetación:** texturas de hoja 2K–4K con alpha cutout y analytic fringe para bordes nítidos sin dientes
  de sierra.

### 4.3 Materiales especializados

- **Metales:** F0 preestablecidos para oro, hierro, bronce y acero; iridiscencia de película fina para
  armaduras ornamentadas y refracción física para vidrio y gemas.
- **Agua:** shader de océano con reflexiones planares y SSR para ríos y lagos; espuma y oleaje con
  teselación.
- **Telas y cuero:** sheen para terciopelo y satén; micro-sombreado para pliegues.
- **Piel:** subsurface scattering con mapas de grosor y porosidad variable.

## 5. Geometría y modelado: millones de polígonos sin límites

### 5.1 Unidades

- **Presupuesto:** 500.000–2.000.000 de triángulos por unidad de élite (caballeros, héroes). Sin LODs
  manuales: la Geometría Virtual gestiona automáticamente la densidad en GPU.
- **Detalle real:** correas, remaches, costuras en la ropa, expresiones faciales (blendshapes) y ojos con
  reflejos corneales visibles en primeros planos.
- **Variación:** cada instancia de unidad tiene variaciones procedurales de equipo, desgaste y suciedad para
  evitar el efecto «clon».

### 5.2 Edificios y estructuras

- Modelado modular con piezas de alta densidad (10–50 millones de triángulos por edificio completo).
- Interiores falsos detrás de ventanas y puertas para dar profundidad sin geometría real.
- Impostores octaédricos para edificios lejanos, manteniendo calidad cinematográfica a cualquier distancia.

### 5.3 Terreno

- Mallas de terreno con millones de vértices esculpidos proceduralmente para crear crestas, acantilados y
  mesetas.
- Teselación con desplazamiento real para que las rocas y surcos tengan volumen físico, no solo normal map.

## 6. Efectos visuales y partículas

- **Fuego y humo volumétricos:** simulaciones de fluidos en GPU para incendios de edificios y bosques.
- **Destrucción física:** los edificios se desmoronan en escombros con física real, no animaciones
  prefabricadas. Los cráteres de artillería persisten en el terreno durante toda la partida.
- **Sangre y heridas:** decals dinámicos sobre el terreno y las unidades; heridas que persisten visualmente.
- **Clima dinámico:** lluvia con porosidad variable (la piedra absorbe, el metal solo brilla); nieve que se
  acumula en superficies horizontales; barro que ralentiza y deja huellas.
- **Huellas y senderos:** las unidades dejan huellas en el barro y la nieve; los caminos muy transitados se
  convierten en tierra compacta.

## 7. Cámara y presentación

- **Cámara RTS cinematográfica:** zoom sin límites, desde vista de pájaro hasta casi a ras de suelo, con
  profundidad de campo y motion blur suaves para no marear.
- **Modo Foto / Cinematic:** activa Path Tracing completo, DOF físico, autoexposición por histograma y color
  grading profesional. Permite guardar capturas en 8K.
- **Iluminación de escena para menús y cámara de héroe:** ReflectionProbes de alta resolución y un entorno
  HDRI de estudio para la pantalla de selección de civilización.

## 8. Rendimiento y escalabilidad

- **Presupuesto de VRAM:** configurar `rendering/textures/streaming/memory_budget_mb` en 12288 MB como
  mínimo; el juego debe funcionar en GPUs de 16 GB o más con todo activado.
- **Escalado temporal:** DLSS o FSR en modo «Calidad» o «Ultra Calidad» para 4K nativo. Frame Generation
  para alcanzar 120 FPS en monitores de alta frecuencia.
- **Opciones gráficas:** preset «Extremo» (Path Tracing + 16K), «Ultra» (Ray Tracing + 8K), «Alto»
  (DDGI + 4K) y «Medio» (SDFGI + 2K). El juego nunca debe verse estilizado en ningún preset; solo cambia
  la resolución y el método de GI.
- **Carga de texturas:** streaming obligatorio con `min_lod = 0` y `max_lod = 3` por defecto para equilibrar
  calidad y tiempos de carga.

## 9. Integración con el repositorio existente

Esta propuesta debe permanecer separada de la dirección normativa hasta que exista una validación técnica.

- **Documento:** `docs/16_direccion_grafica_fotorrealista.md`.
- **Dirección vigente:** `docs/08_graficos_arte_audio.md` sigue siendo la referencia de arte y audio.
- **Plan vigente:** la Fase 10 sigue siendo interfaz y accesibilidad; la Fase 12 sigue siendo arte, audio y
  pulido visual. Este documento no renombra ni sustituye esas fases.
- **Código:** cualquier rama `feature/photoreal-graphics` debe mantener la simulación determinista separada
  de la presentación y no puede alterar campaña, repeticiones, LAN ni online sin pruebas específicas.
- **CI y pruebas:** antes de adoptar cualquier parte, añadir una prueba de rendimiento reproducible y una
  captura de referencia. No se acepta una mejora visual que degrade la legibilidad o el determinismo.

## 10. Criterios de aceptación de la propuesta

1. Una captura del modo «Extremo» debe ser indistinguible de un render offline de la misma escena en
   Blender Cycles.
2. En una partida 8v8 a zoom mínimo, el jugador debe identificar cada tipo de unidad por su silueta en menos
   de 0,5 segundos.
3. Tras 30 minutos de partida, el terreno debe mostrar cráteres, vegetación quemada y senderos persistentes
   y visualmente creíbles.
4. 60 FPS estables en 1440p con preset «Ultra» en una GPU de gama alta; 30 FPS en preset «Extremo» con Path
   Tracing.
5. Sin popping de LOD visible, sin texturas borrosas en primeros planos y sin sombras flotantes en unidades.

## 11. Anexo: pipeline de importación de texturas 16K

1. **Origen:** escaneo fotogramétrico (Megascans, Poly Haven) o generación en Substance Designer a 16K.
2. **Empaquetado ORM:** Roughness en canal R, Metallic en canal G, AO en canal B (formato estándar glTF).
3. **Compresión:** BC7 o ASTC para GPU; nunca JPEG para albedo o normal.
4. **Streaming:** configurar el `.import` de Godot con `detect_3d/compress_to = 0` y
   `mipmaps/generate = true`. El presupuesto de VRAM se gestiona con
   `rendering/textures/streaming/memory_budget_mb`.
5. **Validación:** script `tools/validate_textures.gd` que comprueba resolución mínima, canales presentes y
   ausencia de iluminación horneada en albedo.

## 12. Anexo: árbol de shaders del terreno

El shader de terreno debe componerse de:

- **Nodo SplatMap** de ocho canales para mezclar ocho materiales PBR.
- **Nodo HeightBlend** para evitar transiciones lineales entre capas; usa el canal de altura para mezclar de
  forma natural.
- **Nodo MacroVariation** con ruido de baja frecuencia para romper la repetición de texturas en mapas
  grandes.
- **Nodo Displacement** con teselación, `displacement_enabled = true` y `displacement_scale` configurable
  por bioma.
- **Nodo Weathering** con máscara de humedad y nieve global que oscurece el albedo y baja la roughness en
  superficies mojadas.

## 13. Anexo: configuración del fork Mariner

- Clonar `shibisty/godot` y fijar un commit verificado. El repositorio público existe con licencia MIT
  y `master` declara Godot 4.8-stable, pero no publica la rama `4.8-stable` que citaba esta propuesta.
- Compilar con `scons platform=linuxbsd target=editor production=yes` o el equivalente de Windows.
- Verificar que `rendering/rendering_device/driver` use Vulkan o D3D12.
- Activar en `project.godot`:
  - `rendering/anti_aliasing/quality/use_debanding = true`
  - `rendering/lights_and_shadows/use_physical_light_units = true`
  - `rendering/environment/glow/upscale_mode = 1`
  - `rendering/textures/streaming/memory_budget_mb = 12288`
  - `rendering/global_illumination/gi/use_half_resolution = false`
- Documentar en `docs/17_config_fork_mariner.md` los pasos exactos y las versiones de driver probadas
  cuando exista una validación real del fork.

## 14. Estado de adopción

Esta propuesta no está adoptada. No hay que presentarla como una capacidad existente del juego, como una
fase terminada ni como una promesa de rendimiento. Cualquier trabajo futuro debe empezar por una evaluación
de viabilidad y por una comparación medida contra la dirección vigente de `docs/08_graficos_arte_audio.md`.

## 15. Verificación y base aplicada (2026-12-23)

- El fork `shibisty/godot` es público y MIT. Su `master` declara Godot 4.8-stable y el README enumera
  las capacidades avanzadas, pero no hay una rama `4.8-stable` publicada ni una compilación integrada
  en este repositorio. Cualquier uso futuro debe fijar un commit y validar la compilación.
- El repositorio sigue sin assets de arte, materiales, texturas o modelos. Por tanto no se puede
  producir el overhaul fotorrealista ni afirmar que existe.
- Se añadió una base de presentación con Godot 4.8 oficial: oclusión ambiental, luz indirecta, brillo,
  niebla de profundidad y ajuste de color moderados en `GraphicsQuality`. No usa el fork, no carga
  assets externos, no introduce ray tracing ni path tracing y no toca la simulación.
- La propuesta completa continúa sin adoptarse. Esta base no cambia los presupuestos de arte de
  `docs/08_graficos_arte_audio.md` ni convierte la fase gráfica en terminada.
