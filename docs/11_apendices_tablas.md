# Anexo J — Apéndices, tablas y glosario

## 1. Glosario

| Término | Definición |
|---|---|
| Aldeano | Unidad económica base; recolecta, construye y repara |
| Autoridad de comandos | Participante que ordena y difunde los comandos en red |
| Condición de Legado | Bonificación que recibe una civilización al alcanzar su era de extinción |
| Edificio de Poder | Edificio requerido para avanzar de era |
| Era de extinción | Última era que puede alcanzar una civilización |
| Hash de estado | Resumen numérico del estado de simulación para detectar divergencias |
| Lockstep | Modelo de red donde todos simulan los mismos comandos en el mismo tick |
| Punto fijo | Representación numérica entera con escala, usada para determinismo |
| Tick | Paso de simulación de 50 ms |
| Unidad única | Unidad exclusiva de una civilización |

## 2. Recursos y símbolos

| Recurso | Símbolo | Era de desbloqueo |
|---|---|---|
| Comida | C | 1 |
| Madera | M | 1 |
| Piedra | P | 1 |
| Oro | O | 3 |
| Conocimiento | K | 4 |
| Fe | Fe | 6 |
| Energía | E | 9 |
| Combustible | Co | 12 |
| Datos | D | 13 |

## 3. Atajos de teclado

Ver Sección 11.4 del prompt maestro.

## 4. Puertos de red

| Puerto | Protocolo | Uso |
|---|---|---|
| 27015 | UDP | Juego |
| 27016 | UDP | Descubrimiento LAN |
| 27017 | UDP | Consulta de estado |
| 27020 | TCP y UDP | Relay |

## 5. Estructura del repositorio

```
/
├── PROMPT_MAESTRO.md
├── README.md
├── docs/
│   ├── 00_como_usar_este_repo.md
│   ├── 01_vision_y_pilares.md
│   ├── 02_las_15_eras.md
│   ├── 03_civilizaciones.md
│   ├── 04_mecanicas_nucleo.md
│   ├── 05_arquitectura_godot.md
│   ├── 06_multijugador.md
│   ├── 07_plan_de_implementacion.md
│   ├── 08_graficos_arte_audio.md
│   ├── 09_ia_y_balance.md
│   ├── 10_pruebas_y_calidad.md
│   └── 11_apendices_tablas.md
└── (futuro) game/, relay/, tools/
```

## 6. Decisiones abiertas

Estas decisiones deben resolverse con un ADR antes de la fase indicada:

| Decisión | Fase límite | Opciones |
|---|---|---|
| Framework de pruebas | 0 | GUT o GdUnit4 |
| Estilo de cámara: rotación libre o fija | 2 | Libre con límites o fija isométrica |
| Uso de C# para algún módulo | 4 | Solo GDScript o GDScript con C# en IA |
| Idioma de las voces | 12 | Histórico, neutro o mixto |
| Alcance de la campaña | 11 | 8 misiones o 5 misiones más largas |
| Modelo de negocio y precio | 13 | Pago único, demo gratuita |
| Soporte de mods | 13 | Solo datos o datos y scripts |

## 7. Riesgos principales

| Riesgo | Impacto | Mitigación |
|---|---|---|
| La carga artística de 15 eras y 24 civilizaciones es enorme | Alto | Variantes por era, reutilización de esqueletos, presupuesto por bloque |
| El determinismo se rompe con facilidad | Alto | Reglas duras, análisis estático, pruebas por hash desde la fase 1 |
| El multijugador llega tarde y obliga a refactorizar | Alto | Arquitectura de comandos desde la fase 1, red en fase 7 |
| El balance de 24 civilizaciones es inviable manualmente | Medio | Simulaciones masivas y ajustes por datos |
| El rendimiento se degrada con muchas unidades | Medio | Presupuestos desde el inicio, pruebas nocturnas |
| El alcance supera al equipo | Alto | Recortes ordenados y documentados, nunca silenciosos |

## 8. Criterios de éxito del proyecto

1. Un jugador puede empezar en la era 1 y llegar a la era 15 en una partida completa.
2. Las 24 civilizaciones son jugables y distintas.
3. La regla de extinción funciona y es comprensible.
4. Ocho jugadores pueden jugar por LAN y por internet sin desincronización.
5. El juego se ve claramente mejor que un RTS de los noventa, con arte coherente y legible.
6. El proyecto se puede mantener: datos separados, pruebas, documentación y arquitectura clara.
