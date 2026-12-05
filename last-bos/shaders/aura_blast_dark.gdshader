shader_type canvas_item;
render_mode blend_mix;
// LEDAKAN AURA — pengganti "bola batu jatuh" untuk serangan pamungkas Amora.
// Dipasang pada ColorRect/kotak bujur sangkar; UV (0..1) dipetakan ke cakram
// dengan pusat di tengah. Semua dari kode, tidak ada gambar.
//
// Tiga lapis yang terbit bersamaan supaya terasa seperti ENERGI, bukan bola:
//   1. inti putih-biru yang membengkak lalu pecah
//   2. cincin kejut yang memuai keluar dengan tepi bergerigi (noise)
//   3. pita api/plasma berputar yang tersapu ke luar
//
// `blend_add` + glow (LastBossBloom): warna ditulis di atas 1.0 supaya memancar.

// 0 = belum apa-apa, 1 = ledakan selesai memudar.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
// Radius zona MEMATIKAN sebagai pecahan dari setengah lebar rect (0..1).
uniform float kill_ratio : hint_range(0.0, 1.0) = 0.55;
uniform vec4 core_color : source_color = vec4(1.0, 0.97, 0.9, 1.0);
uniform vec4 inner_color : source_color = vec4(1.0, 0.55, 0.15, 1.0);
uniform vec4 outer_color : source_color = vec4(0.75, 0.18, 0.95, 1.0);
// Kecerahan keseluruhan (dikali di akhir; > 1 = ikut bloom).
uniform float intensity : hint_range(0.0, 6.0) = 3.0;
uniform float seed = 0.0;
// Kekasaran tepi cincin (0 = bundar sempurna).
uniform float turbulence : hint_range(0.0, 1.0) = 0.55;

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
	for (int i = 0; i < 4; i++) {
		v += amp * vnoise(p);
		p *= 2.02;
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 d = (UV - 0.5) * 2.0;        // -1..1
	float r = length(d);
	if (r > 1.0) {
		COLOR = vec4(0.0);
	} else {
		float ang = atan(d.y, d.x);
		float t = clamp(progress, 0.0, 1.0);
		// Muka gelombang memuai cepat lalu melambat (ease-out).
		float front = (1.0 - pow(1.0 - t, 2.4));
		// Tepi bergerigi: jari-jari muka berubah menurut sudut.
		float edge_n = fbm(vec2(cos(ang), sin(ang)) * 2.6 + vec2(seed, -seed));
		float wobble = 1.0 + (edge_n - 0.5) * turbulence * 0.55;
		float front_r = front * wobble;

		// --- 1. inti: membengkak lalu pecah & memudar cepat
		float core_r = kill_ratio * (0.35 + 0.75 * front);
		float core = (1.0 - smoothstep(core_r * 0.55, core_r, r)) * pow(1.0 - t, 1.6);

		// --- 2. cincin kejut: pita tipis di muka gelombang, menebal lalu memudar
		float ring_w = mix(0.07, 0.3, t);
		float ring = exp(-pow((r - front_r) / max(ring_w, 0.001), 2.0));
		ring *= smoothstep(1.0, 0.75, r);          // pudar di tepi rect
		ring *= (1.0 - smoothstep(0.75, 1.0, t));  // habis di akhir

		// --- 3. plasma: pita api berputar, tersapu ke luar mengikuti muka
		vec2 swirl = vec2(cos(ang + front * 2.2), sin(ang + front * 2.2));
		float fire = fbm(swirl * 3.4 + vec2(seed * 1.7, front * 4.0));
		float band = smoothstep(0.42, 0.95, fire);
		// hanya DI DALAM muka gelombang (bagian yang sudah dilalui ledakan)
		band *= smoothstep(front_r + 0.05, front_r - 0.45, r);
		band *= (1.0 - t) * 0.9;

		// Warna: putih di inti -> jingga -> ungu di tepi luar.
		float radial = clamp(r / max(front_r, 0.001), 0.0, 1.0);
		vec3 hot = mix(inner_color.rgb, outer_color.rgb, smoothstep(0.35, 1.0, radial));
		vec3 col = core_color.rgb * core * 1.6
			+ hot * ring * 1.5
			+ mix(inner_color.rgb, core_color.rgb, 0.35) * band;

		// Zona mematikan diberi dasar panas tipis supaya batasnya terbaca pemain.
		float kill_glow = (1.0 - smoothstep(kill_ratio * 0.9, kill_ratio, r)) * (1.0 - t) * 0.35;
		col += inner_color.rgb * kill_glow;

		float a = clamp(core + ring * 0.95 + band * 0.7 + kill_glow, 0.0, 1.0);
		// Versi GELAP untuk latar putih: warna gelap ungu-hitam, bukan aditif.
		vec3 dark = mix(vec3(0.03, 0.0, 0.07), vec3(0.42, 0.04, 0.6), clamp(radial, 0.0, 1.0));
		COLOR = vec4(dark, clamp(a * 1.15, 0.0, 0.95));
	}
}
