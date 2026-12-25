extends SceneTree

## Medición temporal: coste real de generar mapas de textura por código.

func _initialize() -> void:
	for side: int in [512, 1024, 2048]:
		var started := Time.get_ticks_usec()
		var data := PackedByteArray()
		data.resize(side * side * 4)
		var index := 0
		for y: int in side:
			for x: int in side:
				var h := (x * 73856093) ^ (y * 19349663)
				h = (h ^ (h >> 13)) * 1274126177
				var value := (h >> 8) & 255
				data[index] = value
				data[index + 1] = (value * 3) & 255
				data[index + 2] = (value * 7) & 255
				data[index + 3] = 255
				index += 4
		var elapsed := Time.get_ticks_usec() - started
		print("%d px: %.1f ms" % [side, float(elapsed) / 1000.0])
	quit(0)
