shader_type canvas_item;
// All that is behind the level, in one go: the dark, what stands in it, the fog
// far off, and the liquid fog that lies in the level. Nothing of it is ever in
// front of anything, so it hides no lamp, ledge, button or spider. stage.gd tells
// it what changes; the pictures are tools/ink_art.gd's.
// Everything goes by its place in the world, so it is the same in every area.
// Tones are as seen in the dark, 0 to 1: AMBIENT of light_meter.gd is undone.

uniform sampler2D mist : repeat_enable, filter_linear;
uniform sampler2D clouds_soft : repeat_enable, filter_linear; // the clouds of `mist` in finer tones
uniform sampler2D shapes : repeat_enable, filter_linear;
uniform sampler2D hatch : repeat_enable, filter_linear;
uniform sampler2D watchers : repeat_disable, filter_linear;
uniform sampler2D pool : repeat_disable, filter_linear; // where the fog lies when still, how plain the trees are, 0 in a hollow
uniform sampler2D pushed : repeat_disable, filter_linear; // fog_field.gd
uniform vec4 land; // where `pool` lies in the world: its top left corner and its size, px
uniform vec4 window; // and `pushed`
uniform float clock; // seconds of play

const float AMBIENT = 0.25;
const float FIRST_GROUND = 640.0;

group_uniforms tones;
uniform float darkness = 0.022;
uniform float haze = 0.085; // the fog far off
uniform float liquid = 0.10; // the fog in the level, and how much more deep in it
uniform float liquid_deep = 0.05;
uniform float strands = 0.05; // the hair drawn in it
uniform float crest = 0.19; // the line round it
uniform float page = 0.098; // under a lamp, before the lamp's energy
group_uniforms;

// What stands far off: where its ground is (px), which storey of it this is, and how
// much of it shows.
uniform float ground = 640.0;
uniform float storey = 0.0;
uniform float standing = 1.0;
uniform vec2 watcher; // where the one in the level has its feet, px
uniform float watching = 0.0;

const float SURFACE = 0.36; // how much fog makes the edge of the liquid
const float BURNS = 0.436; // of a lamp's middle: where the player starts to burn
const vec2 SHAPES = vec2(2048.0, 768.0);
const vec2 WATCHER = vec2(192.0, 320.0);

varying vec2 world;
varying flat vec2 eye; // the middle of the screen, in the world
varying float paper; // how bright a lamp makes this spot

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	eye = (inverse(CANVAS_MATRIX) * inverse(SCREEN_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

// How far (px) from its feet a spot is on something far off, that moves with the
// eye by `follows`: 0 as the level does, 1 as the screen does.
vec2 farOff(vec2 follows) {
	return vec2(world.x, world.y - ground) - vec2(eye.x, eye.y - ground) * follows;
}

vec3 shapeAt(vec2 spot, float along) {
	vec2 at = vec2(spot.x / SHAPES.x + along, clamp(1.0 + spot.y / SHAPES.y, 0.001, 0.999));
	// It ends in fog above, and below its feet.
	return texture(shapes, at).rgb * smoothstep(-SHAPES.y, 130.0 - SHAPES.y, spot.y) * (1.0 - smoothstep(-40.0, 60.0, spot.y));
}

void fragment() {
	// The liquid fog. What is drawn in it goes with it when it is pushed.
	vec2 still = (world - land.xy) / land.zw;
	vec2 at = (world - window.xy) / window.zw;
	vec2 next = 34.5 / window.zw; // a place of the field
	float push = texture(pushed, at).r;
	vec2 slope = vec2(texture(pushed, at + vec2(next.x, 0.0)).r - texture(pushed, at - vec2(next.x, 0.0)).r,
			texture(pushed, at + vec2(0.0, next.y)).r - texture(pushed, at - vec2(0.0, next.y)).r);
	vec2 moved = world + slope * 38.0;
	float clouds = mix(texture(clouds_soft, moved * vec2(0.0007, 0.0017) + vec2(clock * 0.007, clock * 0.003)).r,
			texture(clouds_soft, moved * vec2(0.0016, 0.0036) - vec2(clock * 0.011, 0.31)).r, 0.35);
	float hair = texture(mist, moved * vec2(0.00105, 0.0021) + vec2(-clock * 0.014, 0.07 * sin(clock * 0.21 + world.x * 0.002))).g;
	vec3 here = texture(pool, still).rgb;
	float much = here.r * (0.35 + clouds * 1.3) - max(push, 0.0) * 1.15 - min(push, 0.0) * 0.55;
	float body = smoothstep(SURFACE, SURFACE + 0.05, much);
	float deep = smoothstep(SURFACE, 1.15, much);
	float change = max(fwidth(much), 0.0001);
	float line = 1.0 - smoothstep(0.6, 1.8, abs(much - SURFACE - 0.02) / change);
	// Not round the specks where a puff only just comes up.
	line *= smoothstep(0.0008, 0.0020, change / fwidth(world.x));

	// Far off, two rows of shapes with a slow fog in front of each.
	vec2 far = farOff(vec2(0.75, 0.55));
	vec2 closer = farOff(vec2(0.45, 0.30));
	float trees = here.g * here.b * standing;
	float farShape = shapeAt(far, 0.31 * storey).r * trees;
	float nearShape = shapeAt(closer, 0.37 + 0.27 * storey).g * trees;
	vec2 onWatcher = (world - watcher) / WATCHER + vec2(0.5, 1.0);
	float standsThere = texture(watchers, onWatcher).r * step(onWatcher.y, 1.0) * watching;
	nearShape = max(nearShape, standsThere);
	float low = mix(0.62, smoothstep(-760.0, 60.0, far.y), standing) * here.b;
	// The fog there doesn't change with the storey.
	vec2 up = vec2(0.0, ground - FIRST_GROUND);
	float drift = texture(mist, (far + up * 0.45) * vec2(0.0007, 0.0013) + vec2(clock * 0.006, 0.0)).r;
	float drift2 = texture(mist, (closer + up * 0.70) * vec2(0.0009, 0.0019) + vec2(-clock * 0.009, 0.5)).r;
	float dark = (darkness + haze * low * drift) * (1.0 - 0.41 * farShape);
	dark += haze * 0.65 * low * smoothstep(0.35, 0.9, drift2);
	dark = mix(dark, 0.012, nearShape * (0.55 + 0.35 * drift));
	// Around the player the dark shows through: she
	// stands out from it.
	dark = mix(dark, 0.02, smoothstep(0.0, 0.45, push) * 0.95);
	dark = mix(dark, liquid + liquid_deep * deep + strands * hair, body * 0.85);
	// The one in the level stands in the fog, not behind it.
	dark = mix(dark, 0.02, standsThere * body * 0.55);
	dark = max(dark, line * crest);

	// Under a lamp it is a page: what stands far off is ink on it, the fog chalk.
	float ink = max(farShape * 0.25, nearShape * 0.4) + texture(hatch, world / 512.0).r * 0.10;
	paper = page * (1.0 - ink) + body * (0.028 + 0.02 * hair) * (1.0 - standsThere) + line * 0.03;

	COLOR = vec4(vec3(dark / AMBIENT), 1.0);
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY, LIGHT_COLOR.a);
	} else {
		// Clearly brighter from where it burns (light_meter.gd).
		float strength = LIGHT_COLOR.r;
		float seen = strength * 0.62 + 0.38 * smoothstep(BURNS - 0.011, BURNS + 0.011, strength);
		LIGHT = vec4(vec3(paper * seen * LIGHT_ENERGY), 1.0);
	}
}
