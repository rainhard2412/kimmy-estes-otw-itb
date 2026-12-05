shader_type canvas_item;
render_mode blend_add;
// Garis tipis selebar layar di ujung sabetan. UV.x = sepanjang garis (tengah = ujung busur),
// UV.y = melintang. Alpha dari modulate node.

uniform vec4 core_color : source_color = vec4(1.0, 0.96, 0.92, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.25, 0.18, 1.0);
uniform float intensity : hint_range(0.0, 4.0) = 1.6;
// Seberapa cepat garis meredup menjauhi ujung (besar = lebih pendek).
uniform float falloff = 1.6;

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float y = abs(UV.y * 2.0 - 1.0);
	float along = pow(1.0 - x, falloff);
	vec3 col = core_color.rgb * exp(-y * y * 40.0) + glow_color.rgb * exp(-y * y * 4.0) * 0.7;
	COLOR = vec4(col * along * intensity, COLOR.a);
}
