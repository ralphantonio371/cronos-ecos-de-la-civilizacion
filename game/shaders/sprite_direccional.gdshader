shader_type spatial;

// Sprite direccional con color de jugador por máscara. La región del Sprite3D
// ya recorta las UV al fotograma, así que aquí solo se muestrea y se tiñe.

render_mode unshaded, cull_disabled, blend_mix, depth_draw_opaque, shadows_disabled;

uniform sampler2D atlas_tex : source_color, filter_linear_mipmap;
uniform sampler2D mascara_tex : source_color, filter_linear_mipmap;
uniform vec4 color_jugador : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 tinte_luz : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform bool usar_mascara = false;

void fragment() {
	vec4 base = texture(atlas_tex, UV);
	vec3 rgb = base.rgb;
	if (usar_mascara) {
		float mascara = texture(mascara_tex, UV).a;
		rgb = mix(rgb, rgb * color_jugador.rgb, mascara);
	}
	// El shader es unshaded: el tinte del ciclo de día y del clima llega por
	// uniforme para que el sprite no quede iluminado igual a medianoche que a
	// mediodía mientras el terreno se oscurece.
	rgb *= tinte_luz.rgb;
	ALBEDO = rgb;
	ALPHA = base.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
