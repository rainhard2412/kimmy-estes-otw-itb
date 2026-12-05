shader_type canvas_item;
// LAYAR HITAM-PUTIH — aba-aba LASER SUPER NOVA.
//
// Permintaan pemilik: "layar player warnanya jadi hitam putih semua, habis itu
// indikator supernova muncul dimana terlihat, habis itu saat dia muncul naik ke
// atas hitam putihnya baru hilang."
//
// Dipasang pada ColorRect FULLSCREEN di atas BackBufferCopy (lihat
// LastBossScreenFx). `amount` 0 = normal, 1 = hitam-putih penuh.
// Warna TIDAK dijepit: tiang nova di bawahnya menulis HDR (> 1.0); luminansinya
// dipertahankan supaya tanda & tiangnya tetap MENYALA putih di dunia abu-abu.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
// Kontras tambahan saat hitam-putih (dunia terasa "membeku").
uniform float contrast : hint_range(0.5, 2.5) = 1.25;
// Peredupan ringan supaya tiang nova makin menonjol.
uniform float darken : hint_range(0.0, 1.0) = 0.12;

void fragment() {
	vec3 scr = texture(screen_tex, SCREEN_UV).rgb;
	float a = clamp(amount, 0.0, 1.0);
	float lum = dot(scr, vec3(0.299, 0.587, 0.114));
	// Kontras hanya di rentang biasa (0..1); bagian HDR dibiarkan terang.
	float g = lum <= 1.0
		? clamp((lum - 0.5) * mix(1.0, contrast, a) + 0.5, 0.0, 1.0)
		: lum;
	vec3 gray = vec3(g) * (1.0 - darken * a * step(g, 1.0));
	COLOR = vec4(mix(scr, gray, a), 1.0);
}
