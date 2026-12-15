shader_type canvas_item;
uniform float highlight : hint_range(0.0, 1.0) = 0.0;
void fragment() {
 vec4 original = COLOR;
 COLOR = vec4(mix(original.rgb, vec3(1.0), highlight * 0.28), original.a);
}
