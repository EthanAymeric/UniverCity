shader_type canvas_item;

uniform float crimson_amount : hint_range(0.0, 1.0) = 0.0;
uniform float wave_radius : hint_range(0.0, 2.5) = 0.0;
uniform float pulse_intensity : hint_range(0.0, 1.0) = 0.0;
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
	if (crimson_amount <= 0.001) {
		COLOR = tex;
	} else {
		vec2 delta = UV - epicenter_uv;
		delta.x *= aspect_ratio;
		float dist = length(delta);

		// Onde radiale apocalyptique
		float wobble = (value_noise(UV * 13.0 + vec2(time_phase * 0.10, -time_phase * 0.08)) - 0.5) * 0.055;
		float wave_mask = smoothstep(wave_radius + 0.09, wave_radius - 0.09, dist + wobble);
		float local_crimson = clamp(wave_mask * crimson_amount, 0.0, 1.0);

		float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));

		// Classification des zones de la carte (mer, herbe, plage, traits d'encre)
		float is_water = smoothstep(0.01, 0.08, tex.b - tex.g) * smoothstep(0.02, 0.10, tex.b - tex.r);
		float is_grass = smoothstep(0.02, 0.12, tex.g - tex.r) * smoothstep(0.08, 0.22, tex.g - tex.b);
		float is_sand = (1.0 - is_water) * (1.0 - is_grass) * smoothstep(0.54, 0.72, tex.r) * smoothstep(0.44, 0.60, tex.g);
		float is_ink = 1.0 - smoothstep(0.16, 0.30, luma);

		// Terre blanchie en cendre gris-rose stérile
		float ash_patch = smoothstep(0.38, 0.64, value_noise(UV * 16.0 + vec2(2.4, 5.1)));
		vec3 ash_dark = vec3(0.32, 0.23, 0.24);
		vec3 ash_pale = vec3(0.56, 0.46, 0.45);
		vec3 grass_ruin = mix(ash_dark, ash_pale, ash_patch) * (0.76 + 0.38 * luma);

		// Rivage pâle de sel et de poussière rosée
		vec3 sand_ruin = vec3(0.66, 0.54, 0.52) * (0.80 + 0.24 * luma);

		// Falaises sombres teintées de pourpre-cendré
		vec3 rock_ruin = vec3(0.26, 0.17, 0.19) * (0.72 + 0.42 * luma);

		// Océan rouge sang profond avec reflets carmin ondulants!
		float wave_rip = value_noise(UV * vec2(26.0, 20.0) + vec2(time_phase * 0.42, -time_phase * 0.26));
		float sea_glint = smoothstep(0.58, 0.84, wave_rip) * (0.50 + 0.50 * pulse_intensity);
		vec3 blood_deep = vec3(0.62, 0.05, 0.08);
		vec3 blood_bright = vec3(0.92, 0.13, 0.16);
		vec3 sea_crimson = mix(blood_deep, blood_bright, ash_patch) * (0.86 + 0.28 * luma);
		sea_crimson += vec3(0.55, 0.14, 0.10) * sea_glint * 0.72;

		vec3 land_target = mix(rock_ruin, grass_ruin, is_grass);
		land_target = mix(land_target, sand_ruin, is_sand);
		vec3 ruined_rgb = mix(land_target, sea_crimson, is_water);

		// Voile atmosphérique rougeâtre subtil sur les reliefs
		ruined_rgb = clamp(ruined_rgb * vec3(1.06, 0.90, 0.90), vec3(0.0), vec3(1.0));

		// Préserver les contours sombres cartoon
		ruined_rgb = mix(ruined_rgb, tex.rgb * 0.50 + vec3(0.08, 0.02, 0.03), is_ink * 0.80);

		vec3 result_rgb = mix(tex.rgb, ruined_rgb, local_crimson);

		// Front d'onde incandescente écarlate-or
		float edge_band = smoothstep(0.070, 0.0, abs((dist + wobble * 0.65) - wave_radius));
		float edge_glow = edge_band * pulse_intensity;
		vec3 wave_col = mix(vec3(0.96, 0.18, 0.22), vec3(1.0, 0.84, 0.44), smoothstep(0.30, 0.90, edge_band));
		result_rgb = mix(result_rgb, wave_col, clamp(edge_glow * 0.82, 0.0, 0.88));

		COLOR = vec4(result_rgb, tex.a);
	}
}
