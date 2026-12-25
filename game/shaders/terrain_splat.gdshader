shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Terreno con splatmapping: cuatro capas reales de material mezcladas por
// vértice según el bioma, la pendiente y una variación macro que rompe la
// repetición de la textura. Las capas llegan desde MaterialLibrary, así que el
// terreno usa exactamente el mismo arte PBR que el resto del juego.

uniform sampler2D layer_grass : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D layer_dirt : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D layer_rock : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D layer_sand : source_color, filter_linear_mipmap, repeat_enable;

// Repeticiones por unidad de mundo de cada capa: las capas gruesas se ven más
// grandes y las finas más pequeñas, que es como se lee un suelo real.
uniform float grass_scale = 0.55;
uniform float dirt_scale = 0.45;
uniform float rock_scale = 0.70;
uniform float sand_scale = 0.50;

// Mapas de normales de las mismas capas: son los que hacen que el suelo
// devuelva la luz con grano en vez de como una superficie lisa pintada.
uniform sampler2D normal_grass : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_dirt : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_rock : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_sand : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float normal_strength = 1.0;

uniform float roughness_grass = 0.95;
uniform float roughness_dirt = 0.93;
uniform float roughness_rock = 0.82;
uniform float roughness_sand = 0.96;

// Multiplicador global del detalle: en presets bajos el suelo mantiene el color
// y la mezcla pero pierde el microdetalle que solo se aprecia de cerca.
uniform float detail_strength = 1.0;

varying vec4 splat;
varying vec2 world_uv;
varying vec3 world_position;

void vertex() {
	splat = COLOR;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_uv = world_position.xz;
}

void fragment() {
	vec4 weights = max(splat, vec4(0.0));
	float total = weights.r + weights.g + weights.b + weights.a;
	weights = total > 0.0001 ? weights / total : vec4(0.25);

	// Cada capa se muestrea a su propia escala y con un desfase distinto: dos
	// capas nunca repiten el mismo patrón en el mismo sitio.
	vec3 grass = texture(layer_grass, world_uv * grass_scale).rgb;
	vec3 dirt = texture(layer_dirt, world_uv * dirt_scale + vec2(0.37, 0.11)).rgb;
	vec3 rock = texture(layer_rock, world_uv * rock_scale + vec2(0.71, 0.43)).rgb;
	vec3 sand = texture(layer_sand, world_uv * sand_scale + vec2(0.19, 0.83)).rgb;

	// El mezclado es cuadrático para que la capa dominante mande y las demás
	// solo se insinúen en el borde: una mezcla lineal deja el suelo turbio.
	vec4 sharp = weights * weights;
	sharp /= max(sharp.r + sharp.g + sharp.b + sharp.a, 0.0001);
	vec3 ground = grass * sharp.r + dirt * sharp.g + rock * sharp.b + sand * sharp.a;

	// Microdetalle: una segunda muestra a escala grande aporta la variación de
	// manchas que hace que el suelo no parezca una textura repetida.
	vec3 macro = texture(layer_grass, world_uv * grass_scale * 0.11).rgb;
	ground *= mix(1.0, 0.76 + macro.g * 0.24, detail_strength);

	// Grano fino: la última pasada de detalle que evita que el suelo se vea
	// como una mancha de color cuando la cámara está cerca.
	vec3 grain = texture(layer_grass, world_uv * grass_scale * 3.1).rgb;
	ground = mix(ground, ground * (0.84 + grain.g * 0.16), detail_strength * 0.55);

	// Normal map mezclado con los mismos pesos que el color: la roca aporta su
	// relieve, la hierba casi nada.
	vec3 normal_map =
		texture(normal_grass, world_uv * grass_scale).rgb * sharp.r
		+ texture(normal_dirt, world_uv * dirt_scale + vec2(0.37, 0.11)).rgb * sharp.g
		+ texture(normal_rock, world_uv * rock_scale + vec2(0.71, 0.43)).rgb * sharp.b
		+ texture(normal_sand, world_uv * sand_scale + vec2(0.19, 0.83)).rgb * sharp.a;
	normal_map = normalize(normal_map * 2.0 - 1.0) * 0.5 + 0.5;

	ALBEDO = ground;
	NORMAL_MAP = normal_map;
	NORMAL_MAP_DEPTH = normal_strength;
	ROUGHNESS = clamp(
		roughness_grass * sharp.r + roughness_dirt * sharp.g
		+ roughness_rock * sharp.b + roughness_sand * sharp.a,
		0.0,
		1.0
	);
	SPECULAR = 0.35;
	METALLIC = 0.0;
}
