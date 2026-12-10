shader_type canvas_item;

void fragment() {
	float wave = cos(TIME * 3.0) + 0.2;
	COLOR.rgb *= vec3(1.0) + wave;
}