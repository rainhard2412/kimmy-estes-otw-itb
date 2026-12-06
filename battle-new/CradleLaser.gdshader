shader_type canvas_item;
// Laser attack_6 A Cradle. Dipasang pada ColorRect yang direntang sepanjang
// sinar: UV.x = sepanjang sinar (0 = pangkal di ujung jari), UV.y = melintang.
// Lebar rect = lebar GLOW maksimum; lebar yang tampak diatur `width` (0..1,
// bagian dari tinggi rect), jadi sinar bisa melebar/menyempit tanpa mengubah
// ukuran node. Semua visual dari kode (tidak ada gambar).

uniform vec4 core_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.55, 0.85, 1.0);
// Lebar pita terang (0..1 dari tinggi rect).
uniform float width : hint_range(0.0, 1.0) = 0.5;
// Kecerahan keseluruhan; 0 = tak tampak.
uniform float intensity : hint_range(0.0, 4.0) = 1.0;
// Lebar inti putih relatif terhadap pita.
uniform float core_ratio : hint_range(0.0, 1.0) = 0.35;
// true = inti MENGGANTI glow (inti gelap tetap gelap, dipakai Mandate of Heaven);
// false = inti ditambahkan di atas glow (Cradle, inti putih).
uniform bool opaque_core = false;
// Getaran energi yang mengalir sepanjang sinar.
uniform float scroll_speed = 10.0;
uniform float wave_density = 32.0;
uniform float wave_strength : hint_range(0.0, 1.0) = 0.55;
// Kedip cepat (0 = tanpa kedip).
uniform float flicker : hint_range(0.0, 1.0) = 0.12;
// Panjang sinar dalam px, supaya pola gelombang tidak ikut meregang.
uniform float beam_length = 1400.0;
// Riak yang merambat dari pangkal: ripple_pos = posisi muka gelombang (px dari
// pangkal, < 0 = tidak ada), ripple_amp = simpangan melintang di pangkal (0..1,
// pecahan setengah tinggi rect), meluruh sejauh ripple_decay px & ekornya
// ripple_trail px di belakang muka; ripple_wavelength = panjang gelombang (px).
uniform float ripple_pos = -1.0;
uniform float ripple_amp = 0.0;
uniform float ripple_decay = 350.0;
uniform float ripple_trail = 260.0;
uniform float ripple_wavelength = 70.0;

void fragment() {
	float along_px = UV.x * beam_length;
	// Muka gelombang menyapu sinar: di belakang muka (d >= 0) sinar bergoyang
	// melintang, amplitudo terbesar di pangkal dan menyusut ke ujung.
	float rd = ripple_pos - along_px;
	float y_off = 0.0;
	if (rd >= 0.0 && ripple_pos >= 0.0) {
		float env = exp(-along_px / ripple_decay) * exp(-rd / ripple_trail) * smoothstep(0.0, 12.0, rd);
		y_off = ripple_amp * env * sin(rd / ripple_wavelength * 6.2831);
	}
	float across = abs((UV.y - 0.5) * 2.0 - y_off); // 0 di tengah, 1 di tepi rect
	float half_w = max(width, 0.0001);
	float d = across / half_w;                      // 0 di tengah, 1 di tepi pita

	float wave = sin(along_px / wave_density - TIME * scroll_speed * 6.2831);
	float wobble = 1.0 + wave * wave_strength;

	// Inti: tegas & putih. Glow: jatuh halus sampai keluar pita.
	float core = 1.0 - smoothstep(core_ratio * 0.7, core_ratio, d / wobble);
	float glow = exp(-d * d * 2.2) * (1.0 - smoothstep(0.85, 1.6, d));

	float fl = 1.0 - flicker * (0.5 + 0.5 * sin(TIME * 73.0 + UV.x * 9.0));
	// Pangkal menyala sedikit lebih terang (muzzle), ujung jauh sedikit redup.
	float muzzle = 1.0 + 0.6 * exp(-along_px / 18.0);

	vec3 col = opaque_core ? mix(glow_color.rgb * glow, core_color.rgb, core) : glow_color.rgb * glow + core_color.rgb * core;
	float a = clamp((glow * 0.85 + core) * intensity * fl * muzzle, 0.0, 1.0);
	COLOR = vec4(col * intensity * muzzle, a);
}
