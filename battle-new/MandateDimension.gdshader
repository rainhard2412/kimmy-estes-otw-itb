shader_type canvas_item;
// Tiga "dimensi" Mandate fase 2, satu shader (MandateDimension.gd memilihnya):
//   0 = kaleidoskop biru   (serangan edgeball)
//   1 = garis terpelintir  (serangan dash)
//   2 = pusaran derau biru tua (serangan laser barrage)
// mode_a -> mode_b dicampur `blend` supaya pergantian dimensi bisa cross-fade.
// `invert` membalik warna (dipakai saat ruang pecah di ujung dash).

uniform int mode_a : hint_range(0, 2) = 0;
uniform int mode_b : hint_range(0, 2) = 0;
uniform float blend : hint_range(0.0, 1.0) = 0.0;
uniform float invert : hint_range(0.0, 1.0) = 0.0;
uniform float speed = 1.0;
// Lebar : tinggi arena, supaya polanya tidak gepeng.
uniform vec2 aspect = vec2(960.0, 540.0);


float hash12(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}


float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}


// Kaleidoskop: sudut dilipat ke satu juring lalu dicerminkan, jadi polanya
// berulang simetris seperti di dalam kaleidoskop.
vec3 kaleidoscope(vec2 p, float t) {
	float r = length(p);
	float a = atan(p.y, p.x) + t * 0.12;
	float seg = 6.2831853 / 8.0;
	a = abs(mod(a, seg) - seg * 0.5);
	vec2 q = vec2(cos(a), sin(a)) * r;
	float v = sin(q.x * 16.0 + t * 1.1) * sin(q.y * 16.0 - t * 0.7);
	float rings = sin(r * 20.0 - t * 1.4);
	float m = clamp(0.5 + 0.34 * v + 0.26 * rings, 0.0, 1.0);
	vec3 c = mix(vec3(0.02, 0.05, 0.20), vec3(0.28, 0.58, 1.0), m);
	// Pusatnya lebih terang: sumber cahaya dimensi ini.
	return c + vec3(0.05, 0.12, 0.3) * smoothstep(0.7, 0.0, r);
}


// Deretan garis yang dipelintir parah: putaran bertambah dengan jarak dari
// pusat, lalu garisnya sendiri digelombangkan lagi.
vec3 twisted_lines(vec2 p, float t) {
	float r = length(p);
	float tw = r * 8.0 + sin(r * 13.0 - t * 1.2) * 1.7;
	float cs = cos(tw);
	float sn = sin(tw);
	vec2 q = vec2(p.x * cs - p.y * sn, p.x * sn + p.y * cs);
	float lines = sin(q.y * 55.0 + sin(q.x * 6.0 + t) * 3.4);
	float m = smoothstep(0.08, 0.95, abs(lines));
	vec3 c = mix(vec3(0.30, 0.60, 1.0), vec3(0.02, 0.04, 0.15), m);
	return c;
}


// Pusaran: sudut diputar makin cepat ke pusat, diisi derau biru tua.
vec3 noise_vortex(vec2 p, float t) {
	float r = length(p);
	float a = atan(p.y, p.x) + t * 0.35 + 2.0 / (r + 0.28);
	vec2 q = vec2(a * 1.3, log(r + 0.09) * 2.0 - t * 0.25);
	float n = value_noise(q * 3.0) * 0.6 + value_noise(q * 7.0) * 0.28
		+ value_noise(q * 15.0) * 0.12;
	vec3 c = mix(vec3(0.01, 0.02, 0.08), vec3(0.10, 0.26, 0.62), n);
	// Mata pusaran: gelap pekat.
	return mix(c, vec3(0.0, 0.0, 0.03), smoothstep(0.5, 0.0, r));
}


vec3 pattern(int m, vec2 p, float t) {
	if (m == 1) {
		return twisted_lines(p, t);
	}
	if (m == 2) {
		return noise_vortex(p, t);
	}
	return kaleidoscope(p, t);
}


void fragment() {
	// Koordinat -1..1 di sumbu pendek, diperlebar sesuai aspek arena.
	vec2 p = (UV - 0.5) * 2.0 * vec2(aspect.x / max(aspect.y, 1.0), 1.0);
	float t = TIME * speed;
	vec3 c = pattern(mode_a, p, t);
	if (blend > 0.0) {
		c = mix(c, pattern(mode_b, p, t), blend);
	}
	c = mix(c, vec3(1.0) - c, invert);
	COLOR = vec4(c, 1.0);
}
