shader_type canvas_item;
// The title as it was lettered: white letters, scribbled over in black. On the dark
// the scribbled parts were gone; here they are grey, so the words can be read.

uniform float scribbled = 0.34;

void fragment() {
	vec4 drawn = texture(TEXTURE, UV);
	COLOR = vec4(vec3(mix(scribbled, 1.0, drawn.r)), drawn.a * COLOR.a);
}
