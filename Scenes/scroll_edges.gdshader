shader_type canvas_item;
// Text that scrolls goes out at the edge it runs past, where there is more of it.
// credits.gd tells it where the edges are.

uniform vec2 edges = vec2(0.0, 648.0); // px: the top and the bottom
uniform vec2 more = vec2(0.0); // 1 where there is more
const float OUT = 40.0; // px

varying float down;

void vertex() {
	down = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}

void fragment() {
	COLOR.a *= mix(1.0, smoothstep(edges.x, edges.x + OUT, down), more.x);
	COLOR.a *= mix(1.0, smoothstep(edges.y, edges.y - OUT, down), more.y);
}
