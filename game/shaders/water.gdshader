shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley, specular_schlick_ggx;

// Agua de río y costa. La ola se calcula en el vértice —suma de tres senos— y su
// normal sale de la derivada analítica de esa misma suma, así que la luz responde
// al oleaje de verdad y no a una textura que se mueve. La espuma aparece en la
// costa, donde llega el dato de cercanía a tierra, y en las crestas.

uniform vec4 shallow_color : source_color = vec4(0.14, 0.38, 0.46, 1.0);
uniform vec4 deep_color : source_color = vec4(0.03, 0.10, 0.20, 1.0);
uniform vec4 foam_color : source_color = vec4(0.86, 0.90, 0.92, 1.0);
uniform vec3 sky_color : source_color = vec3(0.52, 0.66, 0.82);

// Tiempo de presentación en segundos de juego: lo empuja el tick de la partida,
// nunca el reloj del sistema, para que el agua no se desfase entre clientes.
uniform float wave_time = 0.0;
uniform float wave_scale = 0.55;
uniform float wave_strength = 0.10;
uniform float wave_speed = 1.1;
// Ancho de la franja de espuma, en fracción de cinco celdas de costa.
uniform float foam_reach = 0.12;
// Subida de agua sobre la playa: la ola rompe, invade un poco la arena y se
// retira. Se desvanece al alejarse de la orilla, así que no hay agua tierra
// adentro ni un borde recto al final de la lámina.
uniform float swash_strength = 0.14;

varying vec2 shore_data;
varying vec3 world_position;
varying float crest;
varying float swash;
varying float ground_height;
varying float sheet_height;

// Onda larga y lenta de subida y retirada. Va desfasada de la ola corta para
// que la orilla no suba a la vez en todo el mapa.
float swash_height(vec2 point, float time) {
	float first = sin(point.x * 0.31 + time * 0.42);
	float second = sin(point.y * 0.23 - time * 0.31 + 1.7);
	return (first * 0.62 + second * 0.38) * 0.5 + 0.5;
}

float wave_height(vec2 point, float time) {
	float first = sin(point.x * 1.7 + time * 1.3) * 0.55;
	float second = sin(point.y * 1.1 - time * 0.9) * 0.30;
	float third = sin((point.x + point.y) * 2.3 + time * 1.7) * 0.15;
	return first + second + third;
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// UV2.x es la altura del terreno que hay bajo este vértice.
	ground_height = UV2.x;
	shore_data = UV;
	vec2 point = world_position.xz * wave_scale;
	float time = wave_time * wave_speed;
	float height = wave_height(point, time);
	VERTEX.y += height * wave_strength;
	// Derivada analítica de la suma de senos: la normal sigue al oleaje.
	float delta = 0.05;
	float dx = (
		wave_height(point + vec2(delta, 0.0), time) - wave_height(point - vec2(delta, 0.0), time)
	) / (2.0 * delta);
	float dz = (
		wave_height(point + vec2(0.0, delta), time) - wave_height(point - vec2(0.0, delta), time)
	) / (2.0 * delta);
	NORMAL = normalize(vec3(-dx * wave_strength * wave_scale * 3.0, 1.0, -dz * wave_strength * wave_scale * 3.0));
	crest = clamp(height * 0.5 + 0.5, 0.0, 1.0);
	// UV.x llega con signo: positivo dentro del agua, negativo tierra adentro.
	// La subida es máxima justo en la orilla y se apaga a dos celdas y media.
	float shore_signed = abs(UV.x);
	float reach = 1.0 - smoothstep(0.0, 2.5, shore_signed);
	float rise = swash_height(world_position.xz, wave_time * 0.55);
	float spill = rise * swash_strength * reach;
	VERTEX.y += spill;
	swash = clamp(spill / max(swash_strength, 0.001) * reach, 0.0, 1.0);
	sheet_height = VERTEX.y;
}

void fragment() {
	// shore_data.x son las celdas hasta la orilla —interpoladas entre vértices,
	// así que el color no va a saltos— y shore_data.y la profundidad relativa:
	// cero justo en el borde del agua, uno en el fondo. Es lo que hace que la
	// costa sea una curva y no una fila de cuadrados.
	float shore_cells = max(shore_data.x, 0.0);
	float coverage = clamp(shore_data.y, 0.0, 1.0);
	float depth = clamp(shore_cells / 3.5, 0.0, 1.0);
	vec3 water = mix(shallow_color.rgb, deep_color.rgb, smoothstep(0.0, 0.6, depth));

	// Fresnel: el agua refleja el cielo casi en horizontal y casi nada en picado.
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - facing, 3.0);
	water = mix(water, sky_color, fresnel * 0.5);

	// Espuma: una orla en la franja en que el agua aún es muy poco profunda, más
	// algo en las crestas altas. El borde es suave porque la profundidad lo es.
	float edge_foam = smoothstep(0.02, 0.28, coverage) * (1.0 - smoothstep(0.34, 0.92, coverage));
	float crest_foam = smoothstep(0.72, 1.0, crest) * 0.3;
	// La lámina que sube a la playa lleva su propia orla de espuma: es lo que
	// hace que se lea el avance y la retirada del agua sobre la arena.
	float wash_foam = swash * smoothstep(0.25, 0.85, swash) * 0.85;
	float foam = clamp(edge_foam * 0.55 + crest_foam + wash_foam, 0.0, 1.0);

	ALBEDO = mix(water, foam_color.rgb, foam * 0.6);
	ROUGHNESS = mix(0.06, 0.55, foam);
	METALLIC = 0.05;
	SPECULAR = 0.65;
	// Transparencia: en la orilla se ve el fondo, en el centro del lago el agua
	// tapa; y el borde se desvanece con la profundidad en vez de cortarse.
	float body = mix(0.55, 0.93, depth) + foam * 0.3;
	// Sobre tierra no hay profundidad que valga: manda la altura de la subida, y
	// el terreno tapa la parte de lámina que queda por debajo de la arena. Así
	// el agua asoma en la playa solo lo que de verdad sube.
	float wet = clamp(swash * 1.15, 0.0, 1.0);
	// Adelgazado: cuanto menos sobresale la lámina del suelo, más transparente.
	// Es lo que hace que el agua que sube a la playa se lea como una película
	// fina que se retira, sin un borde recortado contra la arena.
	float above_ground = sheet_height - ground_height;
	float thin = smoothstep(0.0, 0.075, above_ground);
	ALPHA = clamp(max(body * smoothstep(0.0, 0.5, coverage), wet * 0.9 * thin), 0.0, 1.0);
	if (ALPHA < 0.01) {
		discard;
	}
}
