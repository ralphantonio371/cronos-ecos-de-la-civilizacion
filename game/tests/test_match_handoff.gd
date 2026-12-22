extends RefCounted

## Pruebas del traspaso de la sesión de red de la sala a la partida: debe ser de
## un solo uso y no dejar sesiones colgadas si nadie la recoge.


static func run(t: TestContext) -> void:
	t.begin("Traspaso de sesión: entrega y recogida")
	MatchHandoff.take()
	t.ok(not MatchHandoff.has_pending(), "al empezar no hay nada pendiente")
	var session := NetworkSession.new()
	MatchHandoff.offer(session)
	t.ok(MatchHandoff.has_pending(), "la sala deja la sesión preparada")
	t.ok(MatchHandoff.take() == session, "la partida recoge la misma sesión")
	t.ok(not MatchHandoff.has_pending(), "el traspaso se consume al recogerlo")
	t.ok(MatchHandoff.take() == null, "no se puede recoger dos veces")
	session.free()
