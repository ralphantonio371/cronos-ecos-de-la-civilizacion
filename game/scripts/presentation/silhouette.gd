class_name Silhouette
extends RefCounted

## Siluetas de malla. Proyecta la geometría sobre el plano frontal y la rellena
## en una rejilla, para poder comparar formas sin depender del render ni de la
## GPU. Es la base de la prueba de silueta: dos unidades de eras distintas deben
## leerse como formas distintas aunque el color no ayude.

## Resolución por defecto de la rejilla.
const SIZE := 48


static func rasterize(mesh: Mesh, size: int = SIZE) -> PackedByteArray:
	## Rejilla de `size * size` con 1 donde hay geometría y 0 donde no. La malla
	## se normaliza por su propia caja envolvente, así que se compara la forma y
	## no el tamaño.
	var grid := PackedByteArray()
	grid.resize(size * size)
	if mesh == null or mesh.get_surface_count() == 0:
		return grid
	var aabb := mesh.get_aabb()
	var extent := aabb.size
	if extent.x <= 0.0 or extent.y <= 0.0:
		return grid
	## Se deja un margen para que la silueta no toque el borde de la rejilla.
	var scale := float(size) * 0.9 / maxf(extent.x, extent.y)
	var offset := Vector2(
		(float(size) - extent.x * scale) * 0.5,
		(float(size) - extent.y * scale) * 0.5
	)
	for surface: int in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var triangle_count := indices.size() / 3 if indices.size() > 0 else points.size() / 3
		for triangle: int in triangle_count:
			var i0 := indices[triangle * 3] if indices.size() > 0 else triangle * 3
			var i1 := indices[triangle * 3 + 1] if indices.size() > 0 else triangle * 3 + 1
			var i2 := indices[triangle * 3 + 2] if indices.size() > 0 else triangle * 3 + 2
			var p0 := _project(points[i0], aabb.position, scale, offset, size)
			var p1 := _project(points[i1], aabb.position, scale, offset, size)
			var p2 := _project(points[i2], aabb.position, scale, offset, size)
			_fill_triangle(grid, size, p0, p1, p2)
	return grid


static func coverage(grid: PackedByteArray) -> float:
	if grid.is_empty():
		return 0.0
	var filled := 0
	for value: int in grid:
		if value != 0:
			filled += 1
	return float(filled) / float(grid.size())


static func iou(first: PackedByteArray, second: PackedByteArray) -> float:
	## Intersección sobre unión. Cero significa que no comparten ni un píxel;
	## uno, que son la misma forma.
	if first.size() != second.size() or first.is_empty():
		return 0.0
	var intersection := 0
	var union := 0
	for index: int in first.size():
		var a := first[index] != 0
		var b := second[index] != 0
		if a and b:
			intersection += 1
		if a or b:
			union += 1
	if union == 0:
		return 0.0
	return float(intersection) / float(union)


static func filled_pixels(grid: PackedByteArray) -> int:
	var filled := 0
	for value: int in grid:
		if value != 0:
			filled += 1
	return filled


static func _project(point: Vector3, min_corner: Vector3, scale: float, offset: Vector2, size: int = SIZE) -> Vector2:
	return Vector2(
		(point.x - min_corner.x) * scale + offset.x,
		(float(size) - ((point.y - min_corner.y) * scale + offset.y))
	)


static func _fill_triangle(
	grid: PackedByteArray,
	size: int,
	a: Vector2,
	b: Vector2,
	c: Vector2
) -> void:
	var min_x := maxi(0, int(floor(minf(a.x, minf(b.x, c.x)))))
	var max_x := mini(size - 1, int(ceil(maxf(a.x, maxf(b.x, c.x)))))
	var min_y := maxi(0, int(floor(minf(a.y, minf(b.y, c.y)))))
	var max_y := mini(size - 1, int(ceil(maxf(a.y, maxf(b.y, c.y)))))
	var area := _edge(a, b, c)
	if absf(area) < 0.00001:
		return
	for y: int in range(min_y, max_y + 1):
		for x: int in range(min_x, max_x + 1):
			var point := Vector2(float(x) + 0.5, float(y) + 0.5)
			var w0 := _edge(b, c, point)
			var w1 := _edge(c, a, point)
			var w2 := _edge(a, b, point)
			if area > 0.0:
				if w0 >= 0.0 and w1 >= 0.0 and w2 >= 0.0:
					grid[y * size + x] = 1
			elif w0 <= 0.0 and w1 <= 0.0 and w2 <= 0.0:
				grid[y * size + x] = 1


static func _edge(a: Vector2, b: Vector2, c: Vector2) -> float:
	return (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
