shader_type canvas_item;
// Sabetan bulan sabit. Dipasang di ColorRect persegi; bentuk elips didapat
// dari scale non-uniform node induknya. Semua visual dari kode.
// progress 0 -> 1 menyapu kepala sabetan sepanjang busur lalu ekornya menghilang.

uniform vec4 rim_color : source_color = vec4(1.0, 0.96, 0.92, 1.0);
uniform vec4 body_color : source_color = vec4(0.95, 0.22, 0.16, 1.0);
uniform vec4 inner_color : source_color = vec4(0.30, 0.02, 0.03, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.5;
// Busur dalam radian: mulai di arc_start, sepanjang arc_span.
uniform float arc_start = 0.0;
uniform float arc_span : hint_range(0.5, 6.283) = 5.0;
// Panjang jejak yang tampak (bagian dari busur).
uniform float trail_length : hint_range(0.05, 1.0) = 0.75;
uniform float radius : hint_range(0.1, 1.0) = 0.94;
uniform float thickness : hint_range(0.01, 1.0) = 0.38;
// Ketajaman pinggir putih panas.
uniform float rim_sharpness = 9.0;
// Goresan halus searah busur (kesan gerak).
uniform float streak_density = 70.0;
uniform float streak_strength : hint_range(0.0, 1.0) = 0.55;
uniform float intensity : hint_range(0.0, 4.0) = 1.3;
uniform vec4 fill_color : source_color = vec4(0.35, 0.03, 0.04, 1.0);
uniform float fill_alpha : hint_range(0.0, 1.0) = 0.4;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
			mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float r = length(uv);
	float t = mod(atan(uv.y, uv.x) - arc_start, TAU) / arc_span; // 0..1 sepanjang busur

	float head = progress * (1.0 + trail_length);
	float s = (t - (head - trail_length)) / trail_length; // 0 = ekor, 1 = kepala
	float in_window = step(0.0, s) * step(s, 1.0) * step(t, 1.0);

	// Tebal maksimum dekat kepala, runcing di kedua ujung.
	float w = thickness * pow(max(sin(PI * pow(clamp(s, 0.0, 1.0), 1.6)), 0.0), 0.7);
	w *= smoothstep(0.0, 0.04, t) * smoothstep(1.0, 0.96, t);

	float aa = 0.012;
	float inner_r = radius - w;
	float mask = in_window * smoothstep(0.0, aa, radius - r) * smoothstep(0.0, aa, r - inner_r);
	float d = clamp((radius - r) / max(w, 1e-4), 0.0, 1.0); // 0 = pinggir luar, 1 = dalam

	float n = noise(vec2(r * streak_density, t * 4.0 + TIME * 0.5));
	vec3 col = mix(body_color.rgb, inner_color.rgb, smoothstep(0.05, 1.0, d));
	col *= 1.0 - streak_strength * (1.0 - n) * d;
	col = mix(col, rim_color.rgb, exp(-d * rim_sharpness));

	float fade = smoothstep(0.0, 0.35, s);
	float alpha = mask * mix(1.0, 0.45, d) * fade;
	// Isi gelap transparan di bidang yang tersapu (seperti di referensi).
	float fill = in_window * fade * fill_alpha * smoothstep(0.0, aa, inner_r - r) * smoothstep(radius * 0.35, inner_r, r) * smoothstep(0.0, 0.25, s) * smoothstep(1.0, 0.85, s);
	vec3 out_col = mix(fill_color.rgb, col * intensity, alpha / max(alpha + fill * (1.0 - alpha), 1e-4));
	COLOR = vec4(out_col, alpha + fill * (1.0 - alpha));
}
