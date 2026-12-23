# Anexo G — Gráficos, arte y audio

Este anexo amplía la Sección 10 con especificaciones de producción, presupuestos y criterios de revisión.

> **Dirección vigente y propuesta exploratoria.** Este anexo sigue siendo la referencia normativa de arte
> y audio. Existe una propuesta fotorrealista no adoptada en
> `docs/16_direccion_grafica_fotorrealista.md`; no sustituye este documento, no cambia la fase actual y no
> debe aplicarse sin una validación técnica y de rendimiento.

## 1. Estilo visual

**Realismo estilizado.** Proporciones creíbles, materiales con desgaste, formas limpias. La cámara de RTS ve las unidades a entre 12 y 40 metros, así que el detalle fino importa menos que la silueta y el color.

Reglas de legibilidad:

1. Silueta identificable en negro puro.
2. Color de bando en superficies grandes.
3. Contraste de valor entre unidad y terreno de al menos 30 %.
4. Sin patrones de alta frecuencia en la textura base de unidades.
5. Armas y cascos con formas distintivas por categoría, no solo por civilización.

## 2. Paleta por bloque de eras

| Bloque | Eras | Paleta dominante | Materialidad | Iluminación |
|---|---|---|---|---|
| Prehistoria | 1 a 2 | Tierra, hueso, ocre, verde apagado | Piel, madera sin tratar, barro | Amanecer frío, niebla baja |
| Antigüedad | 3 a 5 | Caliza, bronce, mármol, azul y rojo | Piedra, bronce, lino | Mediodía, sombras duras |
| Medieval | 6 a 8 | Piedra gris, teja, madera oscura, heráldica | Piedra, hierro, lana | Atardecer brumoso |
| Moderna | 9 a 11 | Ladrillo, hierro, latón, gris industrial | Ladrillo, hierro, vidrio | Tarde con humo |
| Industrial y guerras | 12 a 13 | Acero, hormigón, camuflaje, verde militar | Acero, hormigón, caucho | Cielo cubierto, humo y polvo |
| Contemporánea | 14 a 15 | Vidrio, acero, LED, azul frío | Vidrio, acero, composites | Noche urbana con reflejos |

## 3. Presupuestos técnicos

### 3.1 Unidades

| Elemento | LOD0 | LOD1 | LOD2 | LOD3 |
|---|---|---|---|---|
| Triángulos | 6 000 | 1 500 | 400 | billboard |
| Materiales | 3 | 2 | 1 | 1 |
| Huesos | 30 | 20 | — | — |
| Animaciones | Todas | Todas | Solo idle y walk | — |

### 3.2 Edificios

| Elemento | LOD0 | LOD1 | LOD2 |
|---|---|---|---|
| Triángulos | 15 000 | 4 000 | 800 |
| Materiales | 5 | 3 | 1 |
| Texturas | 2K | 1K | 512 |

### 3.3 Efectos

1. Partículas GPU para humo, polvo, chispas y fuego.
2. Máximo 40 sistemas de partículas simultáneos en pantalla.
3. Los efectos de impactos se agrupan: 10 impactos en el mismo frame usan un solo sistema.
4. Sin sombras en partículas salvo en calidad alta.

## 4. Pipeline

1. **Modelado** en Blender, escala 1 unidad = 1 metro, origen en el suelo, rotación aplicada.
2. **UVs** sin solapamientos, con margen de 2 píxeles.
3. **Texturas** en PBR: albedo, normal, roughness, metallic. Atlas por era cuando sea posible.
4. **Rigging** humanoide estándar compartido; esqueletos propios para cuadrúpedos, vehículos y aéreos.
5. **Animaciones** con nombres obligatorios y fotograma de impacto declarado.
6. **Exportación** glTF 2.0, un archivo por entidad con LODs o archivos separados con sufijo.
7. **Revisión** con lista de verificación y captura de silueta.
8. **Integración** en `data/` y verificación en el juego.

## 5. Nombres de archivo

```
unit_<civilizacion>_<nombre>_era<NN>.glb
building_<civilizacion>_<nombre>_era<NN>.glb
prop_<bioma>_<nombre>_<variante>.glb
ui_icon_<categoria>_<nombre>.png
sfx_<categoria>_<nombre>_<variante>.ogg
mus_<bloque>_<nombre>_<capa>.ogg
```

Sin espacios, sin mayúsculas, sin acentos. Los archivos que no cumplan se rechazan en revisión.

## 6. Animaciones obligatorias

| Animación | Uso | Notas |
|---|---|---|
| `idle` | Reposo | Variante con arma y sin arma |
| `walk` | Movimiento lento | Bucle |
| `run` | Movimiento rápido | Bucle |
| `attack` | Ataque cuerpo a cuerpo | Con `impact_frame` |
| `attack_ranged` | Ataque a distancia | Con `impact_frame` |
| `death` | Muerte | Sin bucle, se queda en el último frame |
| `build` | Construcción | Bucle de trabajo |
| `gather` | Recolección | Bucle por recurso |
| `carry` | Transporte | Bucle |
| `repair` | Reparación | Bucle |
| `victory` | Victoria | Una vez |
| `taunt` | Provocación | Opcional, solo unidades de élite |

## 7. Audio

### 7.1 Música

1. Una pista por bloque de eras, con tres capas: base, tensión y victoria.
2. Transiciones con fundido de 2 segundos y sincronía de compás.
3. Duración mínima de 90 segundos por capa, con bucle sin costura audible.
4. Sin samples de biblioteca sin licencia documentada.

### 7.2 Efectos

1. Cada unidad tiene al menos 3 variantes de selección, 2 de orden, 2 de ataque y 1 de muerte.
2. Variación de tono de ±5 % para evitar repetición.
3. Los efectos de batalla se limitan a 24 simultáneos con prioridad por cercanía a cámara.
4. Sin clipping: compresor en el bus maestro y limitador a -1 dBFS.

### 7.3 Voces

1. Líneas de confirmación por civilización y era.
2. Registro neutro y respetuoso; nada de acentos caricaturescos.
3. Subtítulos obligatorios para todas las líneas.

## 8. Lista de verificación de arte

- [ ] Silueta legible en negro puro.
- [ ] Escala correcta respecto a unidades existentes.
- [ ] Origen en el suelo y rotación aplicada.
- [ ] UVs sin solapamientos ni estiramientos visibles.
- [ ] Materiales con nombres claros y parámetros expuestos.
- [ ] LODs presentes y con transición sin saltos.
- [ ] Animaciones con nombres correctos y sin bucles defectuosos.
- [ ] Peso de archivo dentro del presupuesto.
- [ ] Sin texturas huérfanas ni materiales duplicados.
- [ ] Captura de revisión adjunta.

## 9. Criterios de aceptación del anexo G

1. Todos los assets pasan la lista de verificación.
2. El rendimiento se mantiene con arte final en el escenario de referencia.
3. La prueba de silueta y la de daltonismo se superan.
4. No hay assets sin usar en el repositorio.
5. Todo archivo de audio tiene licencia documentada.
