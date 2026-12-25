shader_type spatial;
render_mode cull_disabled, diffuse_burley;

// Banderín del edificio. El paño ondea con una fase que llega desde el tick de
// simulación, no del reloj: dos clientes ven la misma bandera en el mismo
// instante. La tela va clavada en el asta y ondea más cuanto más lejos de ella.

uniform vec4 cloth_color : source_color = vec4(0.55, 0.16, 0.14, 1.0);
uniform float phase = 0.0;
uniform float amplitude = 0.075;

void vertex() {
	float reach = UV.x * UV.x;
	float wave = sin(UV.x * 8.8 - phase) + 0.35 * sin(UV.x * 17.3 - phase * 1.7);
	VERTEX.z += wave * amplitude * reach;
	VERTEX.y += sin(UV.x * 5.0 - phase * 0.8) * amplitude * 0.30 * reach;
}

void fragment() {
	ALBEDO = cloth_color.rgb;
	ROUGHNESS = 0.86;
	SPECULAR = 0.18;
	// La tela deja pasar la luz: sin este poco de emisión, la cara que queda a
	// contraluz sale casi negra y la bandera se lee como un agujero.
	EMISSION = cloth_color.rgb * 0.32;
	// El paño se ve por las dos caras: sin girar la normal, la cara de atrás
	// saldría en sombra y la bandera se leería como un cartón.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
