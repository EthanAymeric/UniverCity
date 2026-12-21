shader_type canvas_item;

uniform vec4 bg_color : source_color = vec4(0.84313726, 1.0, 0.84313726, 0.5176471);
uniform vec4 fill_color : source_color = vec4(0.96862745, 0.41568628, 0.15686275, 1.0);
uniform float fill_ratio : hint_range(0.0, 1.0) = 0.0;
uniform vec2 bar_size = vec2(170.0, 20.0);

float rounded_box_sdf(vec2 pt, vec2 half_extents, float radius) {
	vec2 q = abs(pt) - half_extents + vec2(radius);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

void fragment() {
	vec2 size = max(bar_size, vec2(1.0));
	vec2 p = UV * size;
	float r = max(min(size.x, size.y) * 0.5 - 0.5, 0.0);

	// Masque pilule extérieur strict : rien ne peut dépasser des bords arrondis
	float outer_dist = rounded_box_sdf(p - size * 0.5, max(size * 0.5 - vec2(0.5), vec2(0.0)), r);
	float outer_alpha = 1.0 - smoothstep(-0.75, 0.75, outer_dist);
	if (outer_alpha <= 0.001) {
		discard;
	}

	float fill_w = size.x * clamp(fill_ratio, 0.0, 1.0);
	float fill_alpha = 0.0;
	if (fill_w > 0.5) {
		float left_x = -r - 1.0;
		float right_x = fill_w - 0.5;
		float cx = (left_x + right_x) * 0.5;
		float hx = max((right_x - left_x) * 0.5, 0.0);
		float hy = max(size.y * 0.5 - 0.5, 0.0);
		float fr = min(hy, hx);
		float fill_dist = rounded_box_sdf(vec2(p.x - cx, p.y - size.y * 0.5), vec2(hx, hy), fr);
		fill_alpha = 1.0 - smoothstep(-0.75, 0.75, fill_dist);
	}

	// Mélange Porter-Duff (remplissage au-dessus du fond translucide)
	float fa = fill_color.a * fill_alpha;
	float out_a = fa + bg_color.a * (1.0 - fa);
	vec3 out_rgb = (out_a > 0.0001)
		? (fill_color.rgb * fa + bg_color.rgb * bg_color.a * (1.0 - fa)) / out_a
		: bg_color.rgb;

	COLOR = vec4(out_rgb, out_a * outer_alpha);
}
