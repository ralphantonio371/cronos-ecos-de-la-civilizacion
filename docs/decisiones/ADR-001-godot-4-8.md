# ADR-001 — Usar Godot 4.8 estable

- Estado: aceptada
- Fecha: 2026-12-21
- Contexto: Fase 0 del plan de implementación

## Contexto

El proyecto se desarrolla desde cero como RTS con 15 eras y 24 civilizaciones. Necesitábamos un motor con
escena 2D/3D madura, render Forward+ para gráficos de calidad, exportación a escritorio y soporte de red
de bajo nivel (ENet, UDP) para el modelo de lockstep determinista descrito en `docs/06_multijugador.md`.

## Decisión

Se fija Godot 4.8 estable como versión única del proyecto, tanto en desarrollo local como en CI.
La versión se verifica con `godot --version` y debe imprimir `4.8.stable`.

## Justificación

1. Godot es gratuito, de código abierto y sin regalías, lo que encaja con un proyecto independiente.
2. `ENetMultiplayerPeer` y `PacketPeerUDP` cubren los requisitos de LAN, online y descubrimiento local.
3. El render Forward+ con MSAA y el pipeline de importación de assets cubren la meta de "mejores gráficos".
4. Fijar una versión concreta evita que diferencias de motor rompan el determinismo entre clientes.

## Consecuencias

- Toda contribución debe usar 4.8; las actualizaciones de motor requieren un ADR nuevo.
- La CI descarga el binario 4.8 oficial, por lo que no depende de instalaciones locales.
- Las APIs marcadas como obsoletas en 4.8 se evitan desde el inicio.
