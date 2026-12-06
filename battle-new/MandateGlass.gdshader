shader_type canvas_item;
// Kaca pecah Mandate of Heaven. Dipasang pada ColorRect persegi yang pusatnya =
// titik pecah (koordinat p: -1..1 dari setengah sisi rect).
// Pecahan = sel Voronoi dari N titik benih di dalam lingkaran retakan
// (benih diisi MandateGlass.gd). Tiap pecahan terlempar menjauhi pusat dan
// berputar; pixel milik pecahan i kalau, setelah gerak pecahan i dibalik,
// titiknya masih di sel Voronoi i dan di dalam lingkaran. Semua dari kode.

const int N = 20;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
// Jari-jari lingkaran awal (satuan p).
uniform float start_radius = 0.45;
// Jauh terbang pecahan tercepat (satuan p).
uniform float spread = 0.5;
uniform vec2 seeds[20];
// x = laju 0..1 (x spread), y = putaran total (radian, bertanda).
uniform vec2 motion[20];
uniform vec4 glass_color : source_color = vec4(0.6, 0.88, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.92, 1.0, 1.0, 1.0);

float hash1(float n) {
	return fract(sin(n * 91.345 + 7.13) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float t = progress;
	float fly = 1.0 - pow(1.0 - t, 3.0);   // melesat lalu melambat
	vec4 col = vec4(0.0);

	for (int i = 0; i < N; i++) {
		vec2 s = seeds[i];
		float sl = length(s);
		vec2 dir = sl > 0.001 ? s / sl : vec2(cos(float(i)), sin(float(i)));
		vec2 moved = s + dir * spread * motion[i].x * fly;
		float a = -motion[i].y * fly;
		vec2 d = p - moved;
		vec2 q = s + vec2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a));
		float qr = length(q);
		if (qr > start_radius) {
			continue;
		}
		// Di sel Voronoi i? Jarak ke garis bagi dengan tiap benih lain = tepi.
		float edge = start_radius - qr;
		bool inside = true;
		for (int j = 0; j < N; j++) {
			if (j == i) {
				continue;
			}
			vec2 dv = seeds[j] - s;
			float e = -dot(q - (s + seeds[j]) * 0.5, dv) / max(length(dv), 0.0001);
			if (e < 0.0) {
				inside = false;
				break;
			}
			edge = min(edge, e);
		}
		if (!inside) {
			continue;
		}
		float h = hash1(float(i));
		float rim = 1.0 - smoothstep(0.0, 0.03, edge);
		// Kilau: garis terang menyapu pecahan, fasenya ikut putaran pecahan.
		float glint = smoothstep(0.8, 1.0, sin(q.x * 7.0 + q.y * 5.0 + a * 3.0 + h * 6.28) * 0.5 + 0.5);
		vec3 c = mix(glass_color.rgb * (0.85 + 0.15 * h), edge_color.rgb, clamp(rim + glint * 0.7, 0.0, 1.0));
		float alpha = 0.5 + 0.2 * h + rim * 0.45 + glint * 0.35;
		// Pudar: pecahan cepat (terbang jauh) hilang lebih dulu.
		alpha *= 1.0 - smoothstep(0.35 + 0.45 * (1.0 - motion[i].x), 1.0, t);
		col = vec4(c, clamp(alpha, 0.0, 1.0));
		break;
	}

	// Kilat tumbukan di tengah + gelombang kejut tipis yang melebar.
	float r = length(p);
	float flash = exp(-r * r * 40.0) * (1.0 - smoothstep(0.0, 0.2, t));
	float wave_r = start_radius * (1.0 + 1.4 * fly);
	float wave = exp(-pow((r - wave_r) * 30.0, 2.0)) * (1.0 - t) * 0.5;
	float glow = clamp(flash + wave, 0.0, 1.0);
	float out_a = col.a + glow * (1.0 - col.a);
	vec3 out_rgb = (col.rgb * col.a + edge_color.rgb * glow * (1.0 - col.a)) / max(out_a, 0.0001);
	COLOR = vec4(out_rgb, out_a);
}
