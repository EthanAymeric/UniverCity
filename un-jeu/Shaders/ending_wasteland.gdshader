shader_type canvas_item;

uniform float devastation : hint_range(0.0, 1.0) = 0.0;
uniform float wave_radius : hint_range(0.0, 2.5) = 0.0;
uniform float heat_intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec2 epicenter_uv = vec2(0.5, 0.5);
uniform float scorch_radius : hint_range(0.0, 0.5) = 0.085;
uniform float aspect_ratio : hint_range(0.25, 4.0) = 1.64;

float hash21(vec2 p) {
	vec2 q = fract(p * vec2(123.34, 456.21));
	q += dot(q, q + 45.32);
	return fract(q.x * q.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (devastation <= 0.001) {
		COLOR = tex;
	} else {
		vec2 delta = UV - epicenter_uv;
		delta.x *= aspect_ratio;
		float dist = length(delta);

		// Onde de choc irrégulière stylisée (bords dessinés cartoon)
		float wobble = (value_noise(UV * 14.0) - 0.5) * 0.055;
		float wave_mask = smoothstep(wave_radius + 0.08, wave_radius - 0.09, dist + wobble);
		float local_dev = clamp(wave_mask * devastation, 0.0, 1.0);

		float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));

		// Classification douce des zones de l'île (herbe, sable, eau, contours noirs)
		float is_water = smoothstep(0.01, 0.08, tex.b - tex.g) * smoothstep(0.02, 0.10, tex.b - tex.r);
		float is_grass = smoothstep(0.02, 0.12, tex.g - tex.r) * smoothstep(0.08, 0.22, tex.g - tex.b);
		float is_sand = (1.0 - is_water) * (1.0 - is_grass) * smoothstep(0.56, 0.72, tex.r) * smoothstep(0.46, 0.60, tex.g);
		float is_ink = 1.0 - smoothstep(0.16, 0.30, luma);

		// Plaques de cendres stylisées en aplats cartoon (2 tons discrets)
		float ash_patch = smoothstep(0.42, 0.58, value_noise(UV * 18.0 + vec2(3.7, 1.9)));
		vec3 grass_ash_dark = vec3(0.24, 0.22, 0.20);
		vec3 grass_ash_mid = vec3(0.35, 0.32, 0.28);
		vec3 grass_wasteland = mix(grass_ash_dark, grass_ash_mid, ash_patch) * (0.72 + 0.45 * luma);

		// Sable recouvert de suie
		vec3 sand_wasteland = vec3(0.43, 0.40, 0.36) * (0.75 + 0.38 * luma);

		// Falaises / rochers / arbres calcinés
		vec3 rock_wasteland = vec3(0.27, 0.24, 0.22) * (0.65 + 0.55 * luma);

		// Océan pollué vert-gris toxique
		vec3 water_polluted = mix(vec3(0.14, 0.23, 0.23), vec3(0.21, 0.28, 0.24), ash_patch) * (0.75 + 0.40 * luma);

		vec3 land_target = mix(rock_wasteland, grass_wasteland, is_grass);
		land_target = mix(land_target, sand_wasteland, is_sand);
		vec3 devastated_rgb = mix(land_target, water_polluted, is_water);

		// Préserver les traits d'encre cartoon sombres
		devastated_rgb = mix(devastated_rgb, tex.rgb * 0.55, is_ink * 0.75);

		// Zone carbonisée profonde autour du pas de tir
		float scorch_mask = smoothstep(scorch_radius * 1.45, scorch_radius * 0.35, dist + wobble * 0.5);
		float scorch_strength = scorch_mask * (1.0 - is_water) * clamp(devastation * 1.4, 0.0, 1.0);
		devastated_rgb = mix(devastated_rgb, vec3(0.13, 0.11, 0.10), scorch_strength * 0.78);

		vec3 result_rgb = mix(tex.rgb, devastated_rgb, local_dev);

		// Anneau incandescent cartoon au passage du front de souffle
		float edge_band = smoothstep(0.065, 0.0, abs((dist + wobble * 0.7) - wave_radius));
		float edge_glow = edge_band * heat_intensity * (1.0 - is_water * 0.65);
		vec3 fire_tint = mix(vec3(0.96, 0.36, 0.16), vec3(1.0, 0.85, 0.42), smoothstep(0.35, 0.9, edge_band));
		result_rgb = mix(result_rgb, fire_tint, clamp(edge_glow * 0.78, 0.0, 0.85));

		COLOR = vec4(result_rgb, tex.a);
	}
}
