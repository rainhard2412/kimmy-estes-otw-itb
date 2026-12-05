shader_type canvas_item;
// Tubuh Amora menjadi GALAKSI, rambut & pakaian menjadi MERAH, saat dia berubah
// jadi wujud Aeon di animasi kalah. Dipasang ke sprite bos (PoseAnimator).
//
// Mana bagian galaksi vs merah ditentukan `mask_tex` (PNG seukuran idle.png):
//   - putih pekat  = jadi GALAKSI (tubuh/kulit/wajah)
//   - hitam pekat  = jadi MERAH   (rambut + pakaian)
//   - transparan   = dibiarkan apa adanya
// Tanpa mask (use_mask=false): ditebak dari kecerahan — bagian paling terang
// (rambut/jubah putih) jadi merah, sisanya galaksi. Hanya placeholder sampai
// mask dibuat.

uniform sampler2D mask_tex : filter_linear, hint_default_transparent;
uniform bool use_mask = false;
// 0 = wujud asli, 1 = wujud Aeon penuh.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;
uniform vec4 red_color : source_color = vec4(0.88, 0.07, 0.11, 1.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 5; i++) {
		v += amp * vnoise(p);
		p *= 2.0;
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	if (base.a < 0.01) {
		COLOR = base;
	} else {
		float t = TIME * 0.04 + seed;
		// Nebula berjalan pelan.
		vec2 g = UV * 6.0;
		float neb = fbm(g + vec2(t, -t * 0.5));
		float neb2 = fbm(g * 1.7 - vec2(t * 0.7, t));
		vec3 deep = vec3(0.03, 0.0, 0.09);
		vec3 purple = vec3(0.33, 0.1, 0.62);
		vec3 pink = vec3(0.82, 0.26, 0.72);
		vec3 galaxy = mix(deep, purple, smoothstep(0.3, 0.72, neb));
		galaxy = mix(galaxy, pink, smoothstep(0.55, 0.92, neb2) * 0.6);
		// Bintang berkelip.
		vec2 sc = floor(UV * 420.0);
		float star = step(0.986, hash(sc + floor(seed * 7.0)));
		float tw = 0.5 + 0.5 * sin(TIME * 3.0 + hash(sc) * 30.0);
		galaxy += vec3(star * tw);
		// Pertahankan lipatan bayangan gambar asli.
		float lum = dot(base.rgb, vec3(0.299, 0.587, 0.114));
		galaxy *= (0.55 + 0.85 * lum);

		float galaxy_amt;
		float red_amt;
		if (use_mask) {
			vec4 m = texture(mask_tex, UV);
			float white = step(0.5, m.r) * step(0.5, m.g) * step(0.5, m.b);
			galaxy_amt = white * m.a;
			red_amt = (1.0 - white) * step(0.5, m.a);
		} else {
			float hair = smoothstep(0.72, 0.95, lum);
			red_amt = hair;
			galaxy_amt = 1.0 - hair;
		}
		vec3 red = red_color.rgb * (0.35 + 0.95 * lum);
		vec3 outc = base.rgb;
		outc = mix(outc, galaxy, clamp(galaxy_amt, 0.0, 1.0) * progress);
		outc = mix(outc, red, clamp(red_amt, 0.0, 1.0) * progress);
		// <= 1.0: badan Amora tidak ikut menyala lewat glow (hanya serangan).
		COLOR = vec4(min(outc, vec3(1.0)), base.a);
	}
}
