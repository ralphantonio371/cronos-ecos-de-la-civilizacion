shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Decoración con viento: las matas se doblan y las piedras no se mueven. La
// fase de cada instancia llega por los datos propios del MultiMesh, así que dos
// matas vecinas nunca se mecen al mismo tiempo, y el tiempo llega del tick de la
// partida: el viento no depende del reloj del sistema.

uniform vec4 albedo_tint : source_color = vec4(0.26, 0.40, 0.17, 1.0);
uniform float wind_time = 0.0;
uniform float wind_strength = 0.22;
// Cuánto se dobla esta pieza: cero en las piedras, alto en la hierba.
uniform float flexibility = 0.6;
uniform float roughness_value = 0.9;

varying float sway_amount;

void vertex() {
	// La fase viene del hash de la celda guardado como dato propio de instancia.
	float phase = INSTANCE_CUSTOM.r * 6.2831853;
	float sway = sin(wind_time * 1.7 + phase) * 0.65
		+ sin(wind_time * 2.9 + phase * 1.7) * 0.35;
	// Solo se dobla lo que está por encima de la base: la mata gira desde el
	// suelo, no se desplaza entera.
	float bend = max(VERTEX.y, 0.0);
	VERTEX.x += sway * wind_strength * bend * flexibility;
	VERTEX.z += sway * wind_strength * 0.45 * bend * flexibility;
	sway_amount = sway;
}

void fragment() {
	// Las hojas que se doblan a favor del viento se aclaran un poco: es el
	// cambio de orientación respecto a la luz, sin coste de iluminación extra.
	vec3 base = albedo_tint.rgb * (1.0 + sway_amount * 0.06 * flexibility);
	ALBEDO = base;
	ROUGHNESS = roughness_value;
	SPECULAR = 0.25;
}
