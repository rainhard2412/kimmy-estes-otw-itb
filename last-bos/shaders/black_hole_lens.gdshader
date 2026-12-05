shader_type canvas_item;
// LENSA LUBANG HITAM — MENEKUK MAP seperti lubang hitam sungguhan.
//
// SATU ColorRect fullscreen di CanvasLayer UI, DI ATAS sebuah BackBufferCopy
// (lihat LastBossScreenFx) sehingga `screen_tex` berisi dunia yang sudah
// digambar. Satu pass ini menangani SEMUA lubang hitam sekaligus (lewat array),
// jadi tidak ada biaya membaca layar berulang per-lubang.
//
// Tiap lubang menarik gambar ke pusatnya; seluruh map (latar, Bara, serangan
// lain) ikut tertekuk. Blend normal. Warna TIDAK dijepit: layar yang dibaca
// berisi nilai HDR (> 1.0) dari serangan, dan menjepitnya akan mematikan glow
// semua serangan selama lubang hitam aktif. Lensa sendiri tidak menambah
// cahaya di atas 1.0 (cincin hanya x0.5).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
// Lebar x / lebar y viewport, supaya lingkaran tetap bundar.
uniform float aspect = 1.777;
// Jumlah lubang aktif (0..8).
uniform int hole_count = 0;
// Pusat tiap lubang dalam UV layar.
uniform vec2 holes[8];
// Jari-jari pengaruh lensa tiap lubang (UV-x).
uniform float radii[8];
// Kekuatan tarikan tiap lubang (0..1).
uniform float strengths[8];
uniform float void_ratio : hint_range(0.0, 1.0) = 0.22;
uniform vec4 ring_color : source_color = vec4(0.85, 0.45, 1.0, 1.0);
uniform float swirl : hint_range(-4.0, 4.0) = 1.1;

void fragment() {
	vec2 off = vec2(0.0);      // total pergeseran sampel (UV)
	float dark = 0.0;          // gelap cakram (maks antar lubang)
	float ring = 0.0;          // cincin akresi (jumlah)

	for (int i = 0; i < hole_count; i++) {
		float st = strengths[i];
		if (st <= 0.0) { continue; }
		float r = max(radii[i], 0.0001);
		vec2 d = SCREEN_UV - holes[i];
		d.x *= aspect;
		float dist = length(d);
		if (dist >= r) { continue; }
		float f = dist / r;
		float pull = pow(1.0 - f, 2.2) * st;
		float ang = swirl * pull;
		float ca = cos(ang);
		float sa = sin(ang);
		vec2 rot = vec2(d.x * ca - d.y * sa, d.x * sa + d.y * ca);
		vec2 sample_d = rot * (1.0 - pull * 0.85);
		sample_d.x /= aspect;
		off += (holes[i] + sample_d) - SCREEN_UV;

		float vr = max(void_ratio, 0.001);
		dark = max(dark, (1.0 - smoothstep(vr * 0.7, vr, f)) * st);
		ring += exp(-pow((f - vr * 1.4) / max(vr * 0.6, 0.001), 2.0)) * st;
	}

	vec2 suv = clamp(SCREEN_UV + off, vec2(0.0), vec2(1.0));
	vec3 scr = texture(screen_tex, suv).rgb;
	vec3 col = scr * (1.0 - clamp(dark, 0.0, 1.0));
	col += ring_color.rgb * clamp(ring, 0.0, 1.0) * 0.5;
	COLOR = vec4(col, 1.0);
}
