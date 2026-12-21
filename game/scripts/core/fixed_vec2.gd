class_name FixedVec2
extends RefCounted

## Vector 2D de componentes Fixed. Se usa en toda la simulación.

var x: Fixed
var y: Fixed


func _init(px: Fixed = null, py: Fixed = null) -> void:
	x = px if px != null else Fixed.new()
	y = py if py != null else Fixed.new()


static func from_ints(px: int, py: int) -> FixedVec2:
	return FixedVec2.new(Fixed.from_int(px), Fixed.from_int(py))


static func from_raw(px: int, py: int) -> FixedVec2:
	return FixedVec2.new(Fixed.from_raw(px), Fixed.from_raw(py))


static func zero() -> FixedVec2:
	return FixedVec2.new()


func add(other: FixedVec2) -> FixedVec2:
	return FixedVec2.new(x.add(other.x), y.add(other.y))


func sub(other: FixedVec2) -> FixedVec2:
	return FixedVec2.new(x.sub(other.x), y.sub(other.y))


func mul_scalar(scalar: Fixed) -> FixedVec2:
	return FixedVec2.new(x.mul(scalar), y.mul(scalar))


func equals(other: FixedVec2) -> bool:
	return x.equals(other.x) and y.equals(other.y)


func to_text() -> String:
	return "(%s, %s)" % [x.to_text(), y.to_text()]
