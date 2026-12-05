shader_type canvas_item;
render_mode blend_add;
// TANDA BAHAYA (telegraph) untuk serangan area: lingkaran/lajur yang akan kena.
// Dipasang pada ColorRect. Dua mode bentuk:
//   shape = 0 -> LINGKARAN (pusat di tengah rect)
//   shape = 1 -> PITA/LAJUR (melintang rect: UV.x sepanjang, UV.y melintang)
//
// Tampilan: isi tipis berpola garis miring yang mengalir (hazard stripes yang
// halus, bukan kotak merah polos) + tepi terang yang berdenyut makin cepat
// mendekati `charge` = 1, + gelang hitung mundur yang menyempit ke tepi.

uniform int shape = 0;
// 0 = baru muncul, 1 = tepat sebelum kena.
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color : source_color = vec4(1.0, 0.25, 0.3, 1.0);
uniform float intensity : hint_range(0.0, 4.0) = 1.4;
// Kekerasan tepi (px-ish dalam UV). Kecil = tegas.
uniform float edge_soft : hint_range(0.001, 0.2) = 0.035;
// Rasio tinggi/lebar rect untuk pita (supaya garis miring tidak gepeng).
uniform float aspect = 1.0;

void fragment() {
	float dist;      // 0 di tengah, 1 di tepi bentuk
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
		// Denyut tepi: makin cepat & terang menjelang kena.
		float pulse = 0.55 + 0.45 * sin(TIME * mix(6.0, 26.0, c * c));
		float edge = 1.0 - smoothstep(0.0, edge_soft, abs(dist - 0.985));
		edge *= mix(0.55, 1.0, pulse);

		// Garis miring mengalir (pola peringatan), samar di tengah.
		float s = fract((stripe_uv.x + stripe_uv.y) * 7.0 - TIME * 1.6);
		float stripes = smoothstep(0.45, 0.5, s) * (1.0 - smoothstep(0.75, 0.8, s));
		float fill = 0.10 + 0.18 * c + stripes * (0.06 + 0.16 * c);
		fill *= smoothstep(1.0, 0.85, dist);

		// Gelang hitung mundur: menyempit dari dalam tepat ke tepi saat c = 1,
		// jadi pemain melihat "waktunya habis" tanpa perlu angka.
		float countdown_r = mix(0.2, 0.985, c);
		float countdown = 1.0 - smoothstep(0.0, edge_soft * 1.2, abs(dist - countdown_r));
		countdown *= 0.85;

		vec3 col = color.rgb * (fill + edge * 1.6) + vec3(1.0, 0.95, 0.85) * countdown * 0.9;
		float a = clamp(fill + edge + countdown * 0.8, 0.0, 1.0);
		COLOR = vec4(col * intensity, a);
	}
}
