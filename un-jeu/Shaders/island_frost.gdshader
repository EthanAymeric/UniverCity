shader_type canvas_item;

uniform float frost_amount : hint_range(0.0, 1.0) = 0.0;
uniform float wave_radius : hint_range(0.0, 2.5) = 0.0;
uniform float sparkle_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float time_phase = 0.0;
uniform vec2 epicenter_uv = vec2(0.5, 0.5);
uniform float aspect_ratio : hint_range(0.25, 4.0) = 1.64;

float hash21(vec2 p) {
	vec2 q = fract(p * vec2(127.1, 311.7));
	q += dot(q, q + 34.23);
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
	if (frost_amount <= 0.001) {
		COLOR = tex;
	} else {
		vec2 delta = UV - epicenter_uv;
		delta.x *= aspect_ratio;
		float dist = length(delta);

		// Onde cristalline de gel stylisée
		float wobble = (value_noise(UV * 15.0 + vec2(time_phase * 0.08, -time_phase * 0.06)) - 0.5) * 0.055;
		float wave_mask = smoothstep(wave_radius + 0.08, wave_radius - 0.08, dist + wobble);
		float local_frost = clamp(wave_mask * frost_amount, 0.0, 1.0);

		float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));

		// Classification des zones de l'île (mer, herbe, plage, contours d'encre)
		float is_water = smoothstep(0.01, 0.08, tex.b - tex.g) * smoothstep(0.02, 0.10, tex.b - tex.r);
		float is_grass = smoothstep(0.02, 0.12, tex.g - tex.r) * smoothstep(0.08, 0.22, tex.g - tex.b);
		float is_sand = (1.0 - is_water) * (1.0 - is_grass) * smoothstep(0.54, 0.72, tex.r) * smoothstep(0.44, 0.60, tex.g);
		float is_ink = 1.0 - smoothstep(0.16, 0.30, luma);

		// Congères et banquise blanche-cyan en aplats cartoon
		float snow_patch = smoothstep(0.36, 0.66, value_noise(UV * 14.0 + vec2(1.7, 3.2)));
		vec3 snow_shadow = vec3(0.75, 0.90, 0.99);
		vec3 snow_bright = vec3(0.95, 0.99, 1.00);
		vec3 grass_snow = mix(snow_shadow, snow_bright, snow_patch) * (0.86 + 0.18 * luma);

		// Banquise côtière givrée sur le sable
		vec3 sand_ice = vec3(0.83, 0.94, 1.00) * (0.84 + 0.20 * luma);

		// Falaises glacées bleu-ardoise
		vec3 rock_ice = vec3(0.38, 0.56, 0.74) * (0.72 + 0.42 * luma);

		// Mer arctique bleu profond + reflets de glace dérivante
		float ice_sheet = smoothstep(0.58, 0.78, value_noise(UV * vec2(18.0, 15.0) + vec2(2.1, -1.4)));
		vec3 arctic_sea = mix(vec3(0.07, 0.21, 0.42), vec3(0.14, 0.38, 0.64), snow_patch);
		arctic_sea = mix(arctic_sea, vec3(0.66, 0.88, 0.98), ice_sheet * 0.42);

		vec3 land_target = mix(rock_ice, grass_snow, is_grass);
		land_target = mix(land_target, sand_ice, is_sand);
		vec3 frozen_rgb = mix(land_target, arctic_sea, is_water);

		// Scintillement cristallin de neige
		float glint_n = value_noise(UV * vec2(52.0, 42.0) + vec2(time_phase * 0.35, -time_phase * 0.25));
		float snow_glint = smoothstep(0.78, 0.94, glint_n) * sparkle_intensity * (1.0 - is_ink);
		frozen_rgb = clamp(frozen_rgb + vec3(0.30, 0.42, 0.48) * snow_glint, vec3(0.0), vec3(1.0));

		// Préserver les contours cartoon sombres
		frozen_rgb = mix(frozen_rgb, tex.rgb * 0.75 + vec3(0.04, 0.08, 0.14), is_ink * 0.80);

		vec3 result_rgb = mix(tex.rgb, frozen_rgb, local_frost);

		// Front de gel lumineux cyan-blanc au passage de l'onde
		float edge_band = smoothstep(0.070, 0.0, abs((dist + wobble * 0.65) - wave_radius));
		float edge_glow = edge_band * sparkle_intensity;
		vec3 ice_ring = mix(vec3(0.32, 0.86, 1.0), vec3(0.95, 0.99, 1.0), smoothstep(0.30, 0.90, edge_band));
		result_rgb = mix(result_rgb, ice_ring, clamp(edge_glow * 0.78, 0.0, 0.85));

		COLOR = vec4(result_rgb, tex.a);
	}
}
