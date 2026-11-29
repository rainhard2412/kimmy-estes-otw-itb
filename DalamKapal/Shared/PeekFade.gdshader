shader_type canvas_item;
// "Peek" into the neighbouring room through a doorway.
// Fully visible right at the doorway, fading out with distance, so the room next door
// shows a little instead of only empty space. Positions are in room pixels.

uniform vec2 door_center = vec2(0.0);
uniform float inner_radius = 20.0;
uniform float outer_radius = 84.0;
// Slightly darker than the current room, so it reads as "another room".
uniform float brightness : hint_range(0.0, 1.0) = 0.75;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float fade = 1.0 - smoothstep(inner_radius, outer_radius, distance(world_pos, door_center));
	COLOR.rgb *= brightness;
	COLOR.a *= fade;
}
