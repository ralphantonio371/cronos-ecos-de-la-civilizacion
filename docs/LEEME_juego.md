# CRONOS: Ecos de la Civilización

Juego de estrategia en tiempo real por eras: desde los cavernícolas hasta la actualidad, con
civilizaciones que evolucionan hasta donde la historia las dejó. Hecho con Godot 4.8.

## Qué incluye esta descarga

- `CRONOS.exe` (Windows) o `CRONOS.x86_64` (Linux): el juego completo, con todos los datos dentro
  del propio ejecutable.
- Este archivo con las instrucciones.

No hace falta instalar Godot ni nada más.

## Cómo jugar en Windows

1. Descomprime el archivo zip en una carpeta.
2. Ejecuta `CRONOS.exe`.
3. Elige Jugar para una partida contra la máquina, o Multijugador para LAN o internet.

Windows puede avisar de que el ejecutable no está firmado. Es normal en una compilación propia:
pulsa "Más información" y "Ejecutar de todas formas".

## Cómo jugar en Linux

1. Descomprime el archivo zip.
2. Da permiso de ejecución: `chmod +x CRONOS.x86_64`.
3. Ejecuta `./CRONOS.x86_64`.

## Controles básicos

- Ratón: seleccionar unidades y edificios, dar órdenes sobre el terreno.
- WASD: mover la cámara.
- G: marcar un punto del mapa para tu equipo.
- Escape: menú de pausa.

## Multijugador

- LAN: un jugador crea la sala y los demás la ven en la lista de la red local, o se conectan a su
  dirección IP. El puerto de juego es el UDP 27015.
- Internet: el anfitrión abre el puerto 27015 en su router o activa UPnP; el diagnóstico de
  conectividad de la sala dice qué falta y qué hacer. También hay relay para quien no pueda abrir
  puertos.
- En una partida en red manda el anfitrión: todos los clientes reciben el mismo estado y el juego
  avisa si algo se desincroniza.

## Si algo va mal

- En redes con NAT muy restrictivo, el relay puede no bastar; usa el diagnóstico de conectividad de
  la sala para ver el estado y los consejos.
- El juego guarda la configuración y los registros en la carpeta de datos del usuario de Godot.
