shader_type canvas_item;

uniform float bloom_amount : hint_range(0.0, 1.0) = 0.0;
uniform float wave_radius : hint_range(0.0, 2.5) = 0.0;
uniform float shimmer_intensity : hint_range(0.0, 1.0) = 0.0;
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
	if (bloom_amount <= 0.001) {
		COLOR = tex;
	} else {
		vec2 delta = UV - epicenter_uv;
		delta.x *= aspect_ratio;
		float dist = length(delta);

		// Onde radiale organique de rayonnement doré
		float wobble = (value_noise(UV * 12.0 + vec2(time_phase * 0.12, -time_phase * 0.08)) - 0.5) * 0.045;
		float wave_mask = smoothstep(wave_radius + 0.09, wave_radius - 0.08, dist + wobble);
		float local_bloom = clamp(wave_mask * bloom_amount, 0.0, 1.0);

		float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));

		// Classification douce des zones de la carte (eau, prairies, sable, contours d'encre)
		float is_water = smoothstep(0.01, 0.08, tex.b - tex.g) * smoothstep(0.02, 0.10, tex.b - tex.r);
		float is_grass = smoothstep(0.02, 0.12, tex.g - tex.r) * smoothstep(0.08, 0.22, tex.g - tex.b);
		float is_sand = (1.0 - is_water) * (1.0 - is_grass) * smoothstep(0.54, 0.72, tex.r) * smoothstep(0.44, 0.60, tex.g);
		float is_ink = 1.0 - smoothstep(0.16, 0.30, luma);

		// Aplats stylisés d'émeraude ensoleillée (contraire exact de la cendre)
		float meadow_patch = smoothstep(0.38, 0.64, value_noise(UV * 15.0 + vec2(2.3, 4.1)));
		vec3 emerald_deep = vec3(0.20, 0.68, 0.34);
		vec3 emerald_bright = vec3(0.46, 0.86, 0.36);
		vec3 grass_utopia = mix(emerald_deep, emerald_bright, meadow_patch) * (0.76 + 0.40 * luma);
		grass_utopia = mix(grass_utopia, grass_utopia + vec3(0.10, 0.10, 0.02), 0.32);

		// Plages dorées lumineuses
		vec3 sand_utopia = vec3(0.99, 0.90, 0.66) * (0.82 + 0.24 * luma);

		// Falaises et reliefs réchauffés par le soleil
		vec3 rock_utopia = mix(tex.rgb * vec3(1.10, 1.12, 0.98), vec3(0.68, 0.80, 0.56) * (0.75 + 0.42 * luma), 0.35);

		// Lagon turquoise cristallin avec reflets solaires animés
		float water_sparkle = value_noise(UV * vec2(28.0, 22.0) + vec2(time_phase * 0.45, -time_phase * 0.30));
		float water_glint = smoothstep(0.68, 0.86, water_sparkle) * shimmer_intensity;
		vec3 water_utopia = mix(vec3(0.12, 0.62, 0.86), vec3(0.26, 0.80, 0.95), meadow_patch) * (0.80 + 0.30 * luma);
		water_utopia += vec3(0.32, 0.38, 0.34) * water_glint * 0.65;

		vec3 land_target = mix(rock_utopia, grass_utopia, is_grass);
		land_target = mix(land_target, sand_utopia, is_sand);
		vec3 utopia_rgb = mix(land_target, water_utopia, is_water);

		// Rehausse globale douce de saturation et de chaleur dorée
		vec3 warm_sun = vec3(1.04, 1.01, 0.92);
		utopia_rgb = clamp(utopia_rgb * warm_sun, vec3(0.0), vec3(1.0));

		// Reflet diagonal doux traversant l'île
		float diag_wave = sin((UV.x * 5.2 - UV.y * 3.1) * 3.14159 - time_phase * 1.65);
		float sun_band = smoothstep(0.62, 0.98, diag_wave) * shimmer_intensity * 0.16;
		utopia_rgb += vec3(1.0, 0.92, 0.58) * sun_band * (1.0 - is_ink);

		// Préserver les contours cartoon sombres
		utopia_rgb = mix(utopia_rgb, tex.rgb * 0.88, is_ink * 0.78);

		vec3 result_rgb = mix(tex.rgb, utopia_rgb, local_bloom);

		// Anneau doré-émeraude au passage du front lumineux
		float edge_band = smoothstep(0.075, 0.0, abs((dist + wobble * 0.65) - wave_radius));
		float edge_glow = edge_band * shimmer_intensity * (1.0 - is_water * 0.35);
		vec3 ring_col = mix(vec3(0.30, 0.95, 0.72), vec3(1.0, 0.92, 0.48), smoothstep(0.28, 0.88, edge_band));
		result_rgb = mix(result_rgb, ring_col, clamp(edge_glow * 0.68, 0.0, 0.76));

		COLOR = vec4(result_rgb, tex.a);
	}
}
