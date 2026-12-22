# Relay de CRONOS

Servidor intermedio que reenvía el tráfico de una partida entre jugadores y anfitrión. Se usa
cuando los jugadores pueden alcanzar un servidor público pero no al anfitrión directamente.

El código vive con el juego y se ejecuta con el mismo binario de Godot:

- `game/scripts/main/relay_server.gd`: relay sin interfaz.
- `game/scripts/tools/relay_register.gd`: registro del anfitrión con latidos.
- `game/scripts/net/relay_core.gd`, `relay_protocol.gd`, `relay_engine.gd`: lógica, protocolo y
  motor de reenvío.

La guía completa, con puertos, límites y solución de problemas, está en
`docs/12_red_y_conectividad.md`.

## Arranque rápido

```
godot --headless --path game --script res://scripts/main/relay_server.gd -- \
  --port 27016 --rooms 2 --max-peers 8 --bandwidth 65536
```

Cada sala usa un puerto consecutivo y muestra un código de seis caracteres. El anfitrión se
registra con:

```
godot --headless --path game --script res://scripts/tools/relay_register.gd -- \
  --relay DIRECCION_DEL_RELAY --relay-port 27016 --codigo CODIGO --puerto-anfitrion 27015
```

## Límites

- El relay debe poder alcanzar el puerto del anfitrión.
- El ancho de banda se limita por jugador; lo que se pasa se descarta.
- Un paquete de juego mayor de 256 bytes nunca se confunde con un mensaje de control.
- El registro caduca si el anfitrión deja de enviar latidos y se cierra.

## Despliegue en un servidor

1. Copia el repositorio o el binario exportado al servidor.
2. Abre en el cortafuegos los puertos UDP del relay (27016 y siguientes, uno por sala).
3. Copia `relay/cronos-relay.service` a `/etc/systemd/system/`, ajusta rutas y usuario.
4. Ejecuta `systemctl daemon-reload` y `systemctl enable --now cronos-relay`.
5. Revisa el estado con `systemctl status cronos-relay` y los mensajes con `journalctl -u cronos-relay`.
