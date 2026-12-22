shader_type canvas_item;
// The objects of the levels, drawn in pen (tools/objects_art.gd): white where it burns, as
// the main character is, and never lost in the dark, where they are grey: what can be
// used stands out from the walls and the fog, and shines on nothing.
// It only looks: light_meter.gd says what burns, and nothing here gives or stops light.

const float AMBIENT = 0.25; // as in light_meter.gd: what the dark leaves of a tone
const float BURNS = 0.436; // of a lamp's middle: where the player starts to burn
const float SHINES = 0.93; // a tone from here on is an eye: bright in the dark too

uniform float dark : hint_range(0.0, 1.0) = 0.44; // how bright white is in the dark
// For what gives shade itself, which would be in its own: where it is lit is seen this far
// (px) above its middle, straight up, or across it if it `leans`.
uniform float above = 0.0;
uniform bool leans = false;

varying float paper;
varying vec2 lit_at;

void vertex() {
	vec2 spot = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	vec2 moved = vec2(0.0);
	if (above > 0.0) {
		vec2 up = leans ? normalize(-MODEL_MATRIX[1].xy) : vec2(0.0, -1.0);
		moved = up * (above - dot(spot - MODEL_MATRIX[3].xy, up));
	}
	lit_at = mat2(CANVAS_MATRIX[0].xy, CANVAS_MATRIX[1].xy) * moved;
}

void fragment() {
	vec4 ink = texture(TEXTURE, UV);
	paper = ink.r;
	float seen = paper * dark + (1.0 - dark) * smoothstep(SHINES, 1.0, paper);
	COLOR = vec4(vec3(seen / AMBIENT), ink.a) * vec4(vec3(1.0), COLOR.a);
	LIGHT_VERTEX.xy += lit_at;
	SHADOW_VERTEX += lit_at;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY, LIGHT_COLOR.a);
	} else {
		// Clearly brighter from where it burns, as the page behind it (backdrop.gdshader).
		float strength = LIGHT_COLOR.r;
		float more = strength * 0.2 + 0.44 * smoothstep(BURNS - 0.011, BURNS + 0.011, strength);
		LIGHT = vec4(vec3(paper * more), 1.0);
	}
}
