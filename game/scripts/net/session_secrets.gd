class_name SessionSecrets
extends RefCounted

## Verificadores de secretos de sesión. La contraseña y el token de reconexión
## nunca viajan en claro: el saludo solo lleva un SHA-256 con dominio separado.
## Así el relay, que reenvía paquetes opacos, no puede leer ninguno de los dos.

const DOMAIN: String = "CRONOS-SESSION-V1"
const PURPOSE_PASSWORD: StringName = &"password"
const PURPOSE_RECONNECT: StringName = &"reconnect"


static func digest(purpose: StringName, secret: String) -> String:
	## Un secreto vacío se representa como vacío para no confundirlo con un
	## verificador válido. El propósito evita reutilizar un valor entre campos.
	if secret.is_empty():
		return ""
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(("%s|%s|%s" % [DOMAIN, String(purpose), secret]).to_utf8_buffer())
	return context.finish().hex_encode()
