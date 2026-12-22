extends RefCounted

## Pruebas del diagnóstico de conectividad. Todo lo que se puede decidir sin
## red se prueba aquí: clasificación de direcciones, estados posibles, resumen,
## consejos y el diccionario que consume la interfaz. La prueba de UPnP real no
## se ejecuta porque depende del router.


static func run(t: TestContext) -> void:
	t.begin("Conectividad: las direcciones se clasifican bien")
	t.eq(ConnectivityTest.parse_ipv4("192.168.1.10").size(), 4, "una IPv4 válida devuelve cuatro octetos")
	t.eq(ConnectivityTest.parse_ipv4("192.168.1.300").size(), 0, "un octeto fuera de rango se rechaza")
	t.eq(ConnectivityTest.parse_ipv4("192.168.1").size(), 0, "una dirección incompleta se rechaza")
	t.eq(ConnectivityTest.parse_ipv4("192.168.01.1").size(), 0, "los ceros a la izquierda se rechazan")
	t.eq(ConnectivityTest.parse_ipv4("no.es.ip").size(), 0, "el texto no numérico se rechaza")
	t.ok(ConnectivityTest.is_private("10.0.0.5"), "10.0.0.0/8 es privada")
	t.ok(ConnectivityTest.is_private("172.20.1.1"), "172.16.0.0/12 es privada")
	t.ok(ConnectivityTest.is_private("192.168.0.2"), "192.168.0.0/16 es privada")
	t.ok(ConnectivityTest.is_private("100.100.50.20"), "100.64.0.0/10 se trata como privada")
	t.ok(not ConnectivityTest.is_private("8.8.8.8"), "una dirección pública no es privada")
	t.ok(ConnectivityTest.is_cgnat("100.64.0.1"), "el inicio del rango compartido se detecta")
	t.ok(ConnectivityTest.is_cgnat("100.127.255.254"), "el final del rango compartido se detecta")
	t.ok(not ConnectivityTest.is_cgnat("100.128.0.1"), "fuera del rango compartido no hay CGNAT")
	t.ok(not ConnectivityTest.is_cgnat("192.168.1.1"), "una dirección privada normal no es CGNAT")
	t.ok(ConnectivityTest.is_loopback("127.0.0.1"), "la dirección local se reconoce")
	t.ok(ConnectivityTest.is_public("8.8.8.8"), "la dirección pública se reconoce")
	t.ok(not ConnectivityTest.is_public("127.0.0.1"), "la dirección local no es pública")
	t.ok(not ConnectivityTest.is_public("224.0.0.1"), "la multidifusión no es pública")
	t.ok(not ConnectivityTest.is_public("0.0.0.0"), "la dirección nula no es pública")

	t.begin("Conectividad: cada estado informa y aconseja")
	var test := ConnectivityTest.new()
	t.eq(test.state, ConnectivityTest.STATE_UNTESTED, "un diagnóstico nuevo está sin probar")
	t.ok(not test.summary().is_empty(), "el estado sin probar tiene resumen")
	t.ok(test.guidance().size() >= 1, "el estado sin probar tiene consejo")
	t.eq(test.to_dictionary()[&"state"], "sin_probar", "el resumen serializa el estado")

	var invalid := ConnectivityTest.new()
	t.eq(invalid.test(0), ConnectivityTest.STATE_INVALID_PORT, "el puerto cero se rechaza")
	t.ok(invalid.summary().contains("inválido"), "el puerto inválido se explica")
	t.ok(invalid.guidance().size() >= 1, "el puerto inválido aconseja")

	var open := ConnectivityTest.new()
	open.port = 27015
	open.external_ip = "203.0.113.9"
	open.state = ConnectivityTest.STATE_OPEN
	t.ok(open.summary().contains("203.0.113.9"), "el resumen muestra la dirección externa")
	t.ok(open.guidance()[0].contains("Comparte"), "el puerto abierto pide compartir la dirección")

	var cgnat := ConnectivityTest.new()
	cgnat.port = 27015
	cgnat.external_ip = "100.70.1.5"
	cgnat.state = ConnectivityTest.STATE_CGNAT
	t.ok(cgnat.summary().contains("CGNAT") or cgnat.summary().contains("compartidas"), "CGNAT se nombra")
	t.ok(cgnat.guidance()[0].contains("operador"), "CGNAT aconseja hablar con el operador")

	var no_public := ConnectivityTest.new()
	no_public.port = 27015
	no_public.external_ip = "192.168.1.40"
	no_public.state = ConnectivityTest.STATE_NO_PUBLIC
	t.ok(no_public.summary().contains("192.168.1.40"), "la dirección no pública se muestra")
	t.ok(no_public.guidance()[0].contains("27015"), "el consejo nombra el puerto a abrir")

	var no_upnp := ConnectivityTest.new()
	no_upnp.port = 27015
	no_upnp.state = ConnectivityTest.STATE_NO_UPNP
	t.ok(no_upnp.guidance()[0].contains("UPnP"), "sin UPnP se aconseja activarlo")
	t.ok(no_upnp.guidance().size() >= 2, "sin UPnP hay alternativa manual")

	var lan := ConnectivityTest.new()
	lan.port = 27015
	lan.local_addresses = PackedStringArray(["192.168.1.40"])
	lan.state = ConnectivityTest.STATE_NO_UPNP
	var lan_steps := lan.guidance()
	t.ok(lan_steps[lan_steps.size() - 1].contains("192.168.1.40"), "el consejo incluye la dirección local")

	var full := open.to_dictionary()
	t.eq(full[&"upnp_mapped"], false, "el diccionario informa del mapeo")
	t.eq((full[&"guidance"] as Array).size() >= 1, true, "el diccionario incluye los consejos")
	t.eq((full[&"local_addresses"] as Array).is_empty(), true, "sin direcciones locales la lista queda vacía")
