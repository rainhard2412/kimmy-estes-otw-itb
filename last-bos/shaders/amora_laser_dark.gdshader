shader_type canvas_item;
render_mode blend_mix;
// LASER HITAM AMORA (lorong kabur di DIMENSI PUTIH). Sama bentuknya dengan
// amora_laser.gdshader (UV.x = sepanjang sinar, UV.y = melintang, uniform sama),
// tapi memakai blend_mix: sinar HITAM pekat dengan tepi ungu tua, jadi terbaca
// di latar putih. (blend_add tidak bisa menggambar hitam.)
//
// Tidak memancar: semua warna <= 1.0 (aturan "glow hanya serangan" dijaga
// lewat LastBossBloom; laser gelap memang tidak perlu bersinar).

uniform vec4 core_color : source_color = vec4(0.01, 0.0, 0.03, 1.0);
uniform vec4 edge_color : source_color = vec4(0.45, 0.05, 0.7, 1.0);
uniform float width : hint_range(0.0, 1.0) = 0.5;
// 0 = sedang mengisi (tipis, samar), 1 = sinar penuh.
uniform float charge : hint_range(0.0, 1.0) = 1.0;
uniform float core_ratio : hint_range(0.0, 1.0) = 0.92;
uniform float beam_length = 900.0;
uniform float seed = 0.0;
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
	float w = max(width * mix(0.12, 1.0, c * c), 0.0001);

	// Serat gelap yang mengalir: tepi sinar bergetar.
	float fiber = vnoise(vec2(along * 0.035 - TIME * flow_speed, seed * 3.0));
	float y_off = (fiber - 0.5) * 0.2 * c;
	float across = abs((UV.y - 0.5) * 2.0 - y_off);
	float d = across / w;

	// Inti hitam tegas, lalu halo ungu tua yang memudar ke luar.
	float core = 1.0 - smoothstep(core_ratio * 0.8, core_ratio, d);
	float halo = (1.0 - smoothstep(core_ratio * 0.9, 1.45, d)) * (1.0 - core);
	// Retakan ungu terang yang melintas: tanda sinar ini "hidup".
	float crack = vnoise(vec2(along * 0.014 - TIME * flow_speed * 2.3, seed));
	float spark = smoothstep(0.84, 0.99, crack) * (1.0 - smoothstep(0.5, 1.0, d));

	vec3 col = mix(edge_color.rgb, core_color.rgb, core);
	col = mix(col, vec3(0.8, 0.45, 1.0), spark * 0.55);
	float a = clamp(core + halo * 0.75 + spark * 0.5, 0.0, 1.0) * mix(0.3, 1.0, c);
	COLOR = vec4(col, a);
}
