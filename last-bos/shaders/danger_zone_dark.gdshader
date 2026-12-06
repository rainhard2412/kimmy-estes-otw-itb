shader_type canvas_item;
render_mode blend_mix;
// TANDA BAHAYA untuk latar PUTIH (blend_mix, bukan blend_add — tanda aditif
// tidak terlihat di atas putih). Uniform & bentuk sama dengan danger_zone.gdshader:
//   shape = 0 -> LINGKARAN, shape = 1 -> PITA/LAJUR (UV.x sepanjang, UV.y melintang)
// Isi berpola garis miring + tepi berdenyut + gelang hitung mundur.

uniform int shape = 0;
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color : source_color = vec4(1.0, 0.25, 0.3, 1.0);
uniform float intensity : hint_range(0.0, 4.0) = 1.4;
uniform float edge_soft : hint_range(0.001, 0.2) = 0.035;
uniform float aspect = 1.0;

void fragment() {
	float dist;
	vec2 stripe_uv;
	if (shape == 0) {
		vec2 d = (UV - 0.5) * 2.0;
		dist = length(d);
		stripe_uv = d;
	} else {
		dist = abs(UV.y - 0.5) * 2.0;
		stripe_uv = vec2(UV.x * aspect, UV.y);
	}
	if (dist > 1.02) {
		COLOR = vec4(0.0);
	} else {
		float c = clamp(charge, 0.0, 1.0);
		float pulse = 0.55 + 0.45 * sin(TIME * mix(6.0, 26.0, c * c));
		float edge = (1.0 - smoothstep(0.0, edge_soft, abs(dist - 0.985))) * mix(0.6, 1.0, pulse);

		float s = fract((stripe_uv.x + stripe_uv.y) * 7.0 - TIME * 1.6);
		float stripes = smoothstep(0.45, 0.5, s) * (1.0 - smoothstep(0.75, 0.8, s));
		float fill = (0.12 + 0.22 * c + stripes * (0.08 + 0.2 * c)) * smoothstep(1.0, 0.85, dist);

		float countdown_r = mix(0.2, 0.985, c);
		float countdown = (1.0 - smoothstep(0.0, edge_soft * 1.2, abs(dist - countdown_r))) * 0.85;

		// Tepi & gelang hitung mundur lebih gelap dari isinya supaya tegas di putih.
		vec3 col = mix(color.rgb, vec3(0.08, 0.0, 0.12), clamp(edge * 0.7 + countdown, 0.0, 1.0));
		float a = clamp((fill + edge * 0.9 + countdown * 0.8) * min(intensity, 1.6), 0.0, 0.95);
		COLOR = vec4(col, a);
	}
}
