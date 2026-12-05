shader_type canvas_item;
render_mode blend_add;
// LASER AMORA (fase lorong / kabur). Dipasang pada ColorRect yang direntang
// sepanjang sinar: UV.x = sepanjang sinar, UV.y = melintang.
//
// Beda dari CradleLaser (battle-new/, tidak diubah): laser ini untuk Amora —
// inti putih dengan tepi ungu-magenta, serat energi yang mengalir cepat, dan
// "retakan" terang yang berpendar. Dipakai juga untuk tahap pengisian tenaga
// (`charge` < 1) di mana sinar masih tipis dan belum berbahaya.

uniform vec4 core_color : source_color = vec4(1.0, 0.98, 1.0, 1.0);
uniform vec4 glow_color : source_color = vec4(0.85, 0.3, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(1.0, 0.35, 0.75, 1.0);
// Lebar pita terang (0..1 dari tinggi rect).
uniform float width : hint_range(0.0, 1.0) = 0.5;
// 0 = sedang mengisi (tipis, redup), 1 = sinar penuh.
uniform float charge : hint_range(0.0, 1.0) = 1.0;
uniform float intensity : hint_range(0.0, 6.0) = 3.0;
uniform float core_ratio : hint_range(0.0, 1.0) = 0.3;
uniform float beam_length = 900.0;
uniform float seed = 0.0;
// Kecepatan serat energi mengalir sepanjang sinar.
uniform float flow_speed = 3.2;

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

void fragment() {
	float along = UV.x * beam_length;
	float c = clamp(charge, 0.0, 1.0);
	// Saat mengisi, sinar masih tipis: lebar tumbuh dengan ease-in.
	float w = max(width * mix(0.12, 1.0, c * c), 0.0001);

	// Serat energi: noise yang mengalir cepat sepanjang sinar, membuat tepi
	// sinar bergetar sedikit (bukan pita lurus mati).
	float fiber = vnoise(vec2(along * 0.035 - TIME * flow_speed, seed * 3.0));
	float y_off = (fiber - 0.5) * 0.18 * c;
	float across = abs((UV.y - 0.5) * 2.0 - y_off);
	float d = across / w;

	// Inti putih tegas + glow eksponensial + tepi magenta tipis.
	float core = 1.0 - smoothstep(core_ratio * 0.65, core_ratio, d);
	float glow = exp(-d * d * 2.0) * (1.0 - smoothstep(0.9, 1.7, d));
	float rim = exp(-pow((d - 0.85) * 3.0, 2.0)) * 0.8;

	// Retakan terang yang merambat: kilau terang yang lewat cepat.
	float crack = vnoise(vec2(along * 0.012 - TIME * flow_speed * 2.3, seed));
	float spark = smoothstep(0.82, 0.98, crack) * (1.0 - smoothstep(0.6, 1.2, d));

	// Pangkal lebih terang (muzzle).
	float muzzle = 1.0 + 0.7 * exp(-along / 26.0);

	vec3 col = core_color.rgb * (core + spark * 0.9)
		+ glow_color.rgb * glow
		+ edge_color.rgb * rim;
	float a = clamp((core + glow * 0.9 + rim * 0.5 + spark * 0.5) * mix(0.35, 1.0, c), 0.0, 1.0);
	COLOR = vec4(col * intensity * muzzle * mix(0.4, 1.0, c), a);
}
