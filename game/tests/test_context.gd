class_name TestContext
extends RefCounted

## Contexto mínimo de pruebas. Sin dependencias externas para que la CI
## funcione solo con Godot (decisión registrada en ADR-002).

var checks: int = 0
var failures: int = 0
var current: String = ""


func begin(name: String) -> void:
	current = name
	print("· %s" % name)


func ok(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		print("  [FALLO] %s" % message)
		push_error("%s: %s" % [current, message])


func eq(actual: Variant, expected: Variant, message: String) -> void:
	checks += 1
	if actual != expected:
		failures += 1
		print("  [FALLO] %s | esperado: %s | obtenido: %s" % [message, str(expected), str(actual)])


func ne(actual: Variant, unexpected: Variant, message: String) -> void:
	checks += 1
	if actual == unexpected:
		failures += 1
		print("  [FALLO] %s | no debía ser: %s" % [message, str(unexpected)])
