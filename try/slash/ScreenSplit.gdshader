shader_type canvas_item;
// Layar terbelah sepanjang garis potong: kedua sisi didorong menjauh satu sama lain
// (tegak lurus garis) + sedikit geser searah garis. Celah di antaranya kosong
// dengan pinggir menyala. ColorRect penuh layar di CanvasLayer.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform vec2 center = vec2(0.5); // titik pada garis, dalam SCREEN_UV
uniform float angle = 0.0;       // arah garis (radian, ruang layar)
uniform float amount = 0.0;      // jarak tiap sisi menjauh, piksel layar; 0 = tanpa efek
uniform float slide = 0.0;       // geser searah garis, piksel layar (sisi berlawanan arah)
uniform float invert : hint_range(0.0, 1.0) = 0.0;
uniform vec4 gap_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 seam_color : source_color = vec4(1.0, 0.85, 0.8, 1.0);

void fragment() {
	vec2 px = (SCREEN_UV - center) / SCREEN_PIXEL_SIZE;
	vec2 dir = vec2(cos(angle), sin(angle));
	vec2 nrm = vec2(-dir.y, dir.x);
	float dist = dot(px, nrm);
	float side = dist < 0.0 ? -1.0 : 1.0;

	vec2 shift = (nrm * amount + dir * slide) * side;
	vec3 col = texture(screen_tex, SCREEN_UV - shift * SCREEN_PIXEL_SIZE).rgb;
	col = mix(col, 1.0 - col, invert); // balik warna isi layar saja, bukan celahnya

	// Piksel dalam jarak `amount` dari garis = celah yang ditinggalkan kedua sisi.
	float in_gap = 1.0 - smoothstep(amount - 1.5, amount, abs(dist));
	float seam = exp(-abs(abs(dist) - amount) * 0.5) * step(0.01, amount);
	col = mix(col, gap_color.rgb, in_gap) + seam_color.rgb * seam;
	COLOR = vec4(col, 1.0);
}
