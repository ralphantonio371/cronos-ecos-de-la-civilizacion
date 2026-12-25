# Cómo usar este repositorio

## Qué es esto

Un conjunto de documentos que describen, con el máximo detalle posible, un juego de estrategia en tiempo real en Godot 4.x: **CRONOS: Ecos de la Civilización**. El documento principal, `PROMPT_MAESTRO.md`, está escrito para entregarse a un agente de IA que programe el juego desde cero. Los anexos de esta carpeta amplían cada área con tablas, reglas y criterios de aceptación.

## Orden de lectura recomendado

1. `README.md` de la raíz: mapa general.
2. `PROMPT_MAESTRO.md`, secciones 1 a 4: contrato de trabajo, visión y alcance. Sin esto, el resto no tiene contexto.
3. `PROMPT_MAESTRO.md`, secciones 5 y 6, junto con los anexos A y B: eras y civilizaciones.
4. `PROMPT_MAESTRO.md`, sección 7 y anexo C: mecánicas.
5. `PROMPT_MAESTRO.md`, secciones 8 y 9, con anexos D y E: arquitectura y red. Estas dos secciones condicionan todo lo demás y conviene entenderlas antes de escribir código.
6. `PROMPT_MAESTRO.md`, sección 13 y anexo F: el plan. Es la hoja de ruta operativa.
7. Anexos G, H, I y J según se necesiten.

## Cómo usarlo con un agente de IA

1. Abre una conversación nueva con el agente de programación.
2. Pega el contenido completo de `PROMPT_MAESTRO.md`. Si el agente tiene límite de contexto, pega primero las secciones 1 a 4 y 8, y luego añade secciones conforme avance.
3. Adjunta los anexos como archivos cuando el agente vaya a trabajar en esa área. No hace falta pegarlos todos al inicio.
4. Pide explícitamente una fase por entrega: «Ejecuta la Fase 1 completa con sus criterios de aceptación». No pidas «haz el juego».
5. Revisa la evidencia que entregue. Si no hay pruebas ejecutadas, no está terminado.
6. Si el agente propone saltarse el orden (por ejemplo, empezar por modelos 3D), recuérdale la regla de oro de la sección 1.2.

## Cómo usarlo con un equipo humano

- Cada fase del anexo F se puede asignar a una persona o pareja.
- Las secciones 8 y 9 deben tener un responsable técnico único para evitar decisiones contradictorias.
- El anexo B (civilizaciones) y el anexo A (eras) son trabajo de diseño de contenido y pueden avanzar en paralelo al código, siempre que respeten el esquema de datos de la sección 8.6.

## Reglas de convivencia del repositorio

1. Un cambio de alcance se documenta en `docs/decisiones/` antes de implementarse.
2. Un cambio de balance se acompaña de un informe antes y después.
3. Un cambio de arquitectura requiere un ADR y la validación de que las repeticiones antiguas siguen funcionando o de que se declaran incompatibles.
4. Nada de arte binario sin Git LFS.

## Qué hay más allá de la especificación

El repositorio ya contiene el proyecto jugable en `game/`, además de la especificación. Las fases 0 a 12
están cerradas y la fase 13 está abierta: falta resolver el balance con partidas ganadas, medir el
rendimiento en GPU real y completar el salto gráfico y el empaquetado final. El estado al día está en
`docs/estado_y_continuacion.md`.

Para retomar el desarrollo sin depender del historial de conversación, usa
`docs/27_prompt_cierre_total.md`, que es la instrucción vigente; `docs/26_prompt_autonomo_fases_siguientes.md`
queda como histórico. La propuesta gráfica fotorrealista de
`docs/16_direccion_grafica_fotorrealista.md` es exploratoria y no sustituye la dirección vigente de
`docs/08_graficos_arte_audio.md`.

Para jugar, montar una partida en red o cambiar los datos del juego, el manual operativo es
`docs/13_manual_jugador_red_modding.md`.
