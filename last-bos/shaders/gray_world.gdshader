shader_type canvas_item;
// LAYAR HITAM-PUTIH — aba-aba LASER SUPER NOVA.
//
// Permintaan pemilik (6 Des 2026): hitam-putihnya BUNDAR dari TENGAH layar lalu
// MENYEBAR ke seluruh layar — termasuk UI (slot skill & bar darah). Lalu di
// tempat tiap supernova akan meletus ada SOBEKAN yang merobek hitam-putihnya
// (dari lantai ke atas), baru ledakannya muncul.
//
// Dipasang pada ColorRect FULLSCREEN di atas BackBufferCopy, di CanvasLayer DI
// ATAS HUD (lihat LastBossScreenFx).
//   amount  0 = normal, 1 = hitam-putih penuh (kekuatan)
//   spread  0..1 = jari-jari lingkaran hitam-putih (1 = menutupi sudut layar)
// Warna TIDAK dijepit: tiang nova di bawahnya menulis HDR (> 1.0); luminansinya
// dipertahankan supaya tanda & tiangnya tetap MENYALA putih di dunia abu-abu.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float spread : hint_range(0.0, 1.0) = 1.0;
// lebar layar / tinggi layar (lingkaran tetap bundar, bukan lonjong)
uniform float aspect = 1.7778;
// ukuran 1 piksel layar dalam UV
uniform vec2 px = vec2(0.003125, 0.005556);
// Kontras tambahan saat hitam-putih (dunia terasa "membeku").
uniform float contrast : hint_range(0.5, 2.5) = 1.25;
// Peredupan ringan supaya tiang nova makin menonjol.
uniform float darken : hint_range(0.0, 1.0) = 0.12;

// SOBEKAN: maks 8 sekaligus. x = pusat (UV), half = setengah lebar (UV),
// open 0..1 (0 = belum ada, 0..0.45 = retakan merambat dari lantai ke atas,
// lalu melebar jadi robekan selebar tiang).
uniform int tear_count = 0;
uniform float tear_x[8];
uniform float tear_half[8];
uniform float tear_open[8];
uniform float tear_seed[8];

float hash1(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float noise1(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash1(i), hash1(i + 1.0), f);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 scr = texture(screen_tex, uv).rgb;
	float a = clamp(amount, 0.0, 1.0);

	// --- lingkaran hitam-putih dari tengah layar
	vec2 p = (uv - 0.5) * vec2(aspect, 1.0);
	float dist = length(p);
	float max_d = length(vec2(aspect, 1.0) * 0.5) + 0.06;
	float r = spread * max_d;
	float edge = 0.035;
	float inside = 1.0 - smoothstep(r - edge, r, dist);
	// Gelombang tepi lingkaran: garis terang tipis di depan perambatannya.
	float front = (1.0 - smoothstep(0.0, 0.012, abs(dist - r))) * step(spread, 0.995);

	// --- sobekan
	float torn = 0.0;   // 1 = di dalam robekan (warna kembali)
	float rim = 0.0;    // tepi robekan menyala
	float shade = 0.0;  // bayangan gelap di luar tepi (kertas terkoyak)
	float yb = 1.0 - uv.y;   // 0 = lantai (bawah layar), 1 = atas
	for (int i = 0; i < 8; i++) {
		if (i >= tear_count) {
			break;
		}
		float o = clamp(tear_open[i], 0.0, 1.0);
		if (o <= 0.0) {
			continue;
		}
		float sd = tear_seed[i];
		// Panjang retakan: merambat dari lantai sampai langit.
		float len = smoothstep(0.0, 0.45, o) * 1.08;
		// Lebar robekan: baru membuka setelah retakan sampai atas.
		float wid = smoothstep(0.35, 1.0, o);
		// Garis tengah condong-miring halus (retakan tidak lurus, tapi juga tidak
		// berisik: amplitudonya kecil supaya LAJUR TIANG tetap terbaca).
		float zig = (noise1(uv.y * 3.5 + sd) - 0.5) * 2.0;
		float hw0 = tear_half[i];
		float cx = tear_x[i] + zig * 0.14 * hw0;
		// Tepi kiri & kanan bergerigi sendiri-sendiri (gerigi kertas terkoyak).
		float jag_l = 0.84 + 0.16 * noise1(uv.y * 26.0 + sd * 7.0);
		float jag_r = 0.84 + 0.16 * noise1(uv.y * 23.0 + sd * 11.0 + 5.0);
		// Ujung atas retakan meruncing.
		float taper = smoothstep(len, len - 0.12, yb);
		float hw_l = hw0 * wid * jag_l * taper;
		float hw_r = hw0 * wid * jag_r * taper;
		float dx = uv.x - cx;
		float hw = dx < 0.0 ? hw_l : hw_r;
		float d = abs(dx);
		float alive = step(yb, len);
		float rim_w = px.x * (1.2 + 1.8 * (1.0 - wid));
		float in_t = (1.0 - step(hw, d)) * alive;
		// Tepi = pita tipis tepat di luar robekan (saat hw = 0: garis retakan).
		float on_rim = (1.0 - smoothstep(0.0, rim_w, d - hw)) * step(hw, d) * alive;
		float on_shade = (1.0 - smoothstep(hw + rim_w, hw + rim_w + px.x * 3.0, d)) * alive;
		torn = max(torn, in_t);
		rim = max(rim, on_rim);
		shade = max(shade, on_shade);
	}

	float lum = dot(scr, vec3(0.299, 0.587, 0.114));
	// Kontras hanya di rentang biasa (0..1); bagian HDR dibiarkan terang.
	float g = lum <= 1.0
		? clamp((lum - 0.5) * mix(1.0, contrast, a) + 0.5, 0.0, 1.0)
		: lum;
	vec3 gray = vec3(g) * (1.0 - darken * a * step(g, 1.0));

	float k = a * inside * (1.0 - torn);
	vec3 col = mix(scr, gray, k);
	// Isi robekan: warna aslinya kembali (sudah lewat `torn`), ditambah rona
	// magenta TIPIS — energi nova merembes keluar dari balik layar.
	col += torn * a * inside * vec3(0.05, 0.012, 0.045);
	// Bayangan tipis di sisi luar robekan, lalu tepi menyala putih-magenta.
	col *= 1.0 - shade * (1.0 - rim) * 0.55 * a * inside * (1.0 - torn);
	col = mix(col, vec3(1.6, 1.15, 1.6), clamp(rim, 0.0, 1.0) * a * inside);
	// Gelombang tepi lingkaran yang sedang menyebar.
	col = mix(col, vec3(1.0), front * a * 0.7);
	COLOR = vec4(col, 1.0);
}
