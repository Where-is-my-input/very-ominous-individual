shader_type canvas_item;
// What is behind the menus: a clearing of the game's world, in the same drawings and
// tones as backdrop.gdshader. One lamp makes a page of what it shines on, and the
// liquid fog keeps away from the row in use. menu_scene.gd tells it what changes.

uniform sampler2D mist : repeat_enable, filter_linear;
uniform sampler2D clouds : repeat_enable, filter_linear;
uniform sampler2D shapes : repeat_enable, filter_linear;
uniform sampler2D hatch : repeat_enable, filter_linear;
uniform sampler2D picture : repeat_disable, filter_linear;

uniform vec2 size = vec2(1152.0, 648.0); // px
uniform float clock; // seconds
uniform vec2 lamp = vec2(880.0, 96.0); // its bulb, px
uniform float ground = 602.0; // px
uniform float spread = 0.8; // px the light goes to each side, for one down
uniform float lit = 1.0; // the lamp, 0 to 1
uniform float shown = 0.0; // the picture
uniform float glow = 0.24; // how bright it is in the dark
uniform float veil = 0.0; // how dark it is where text lies, on the left
uniform vec2 row = vec2(-1000.0); // the row in use, px
uniform vec4 picture_at = vec4(690.0, 96.0, 580.0, 580.0); // px: its corner and size


const float SHAPES = 768.0;
const float SURFACE = 0.36; // how much fog makes the edge of the liquid

void fragment() {
	vec2 at = UV * size;
	vec2 from = at - lamp;
	float wide = max(from.y, 1.0) * spread;
	float inside = smoothstep(1.2, -1.2, abs(from.x) - wide) * step(0.0, from.y) * lit;
	float strength = 1.0 - 0.42 * from.y / (ground - lamp.y) - 0.22 * pow(clamp(abs(from.x) / wide, 0.0, 1.0), 2.0);

	// Far off.
	float up = 1.0 + (at.y - ground) / SHAPES;
	float farShape = texture(shapes, vec2((at.x + 40.0) / 2048.0, up)).r;
	float nearShape = texture(shapes, vec2((at.x + 600.0 + 6.0 * sin(clock * 0.05)) / 2048.0, up)).g;
	float ends = smoothstep(0.0, 0.17, up);
	farShape *= ends;
	nearShape *= ends;

	// The liquid fog.
	vec2 aside = (at - row) / vec2(330.0, 74.0);
	float parted = exp(-dot(aside, aside));
	vec2 moved = at + vec2(clock * 7.0, 0.0) + (at - row) * parted * 0.5;
	float cloud = mix(texture(clouds, moved * vec2(0.0007, 0.0017) + vec2(0.0, clock * 0.004)).r,
			texture(clouds, moved * vec2(0.0016, 0.0036) - vec2(clock * 0.008, 0.31)).r, 0.35);
	float hair = texture(mist, moved * vec2(0.00105, 0.0021) - vec2(clock * 0.016, 0.0)).g;
	float much = exp(-(ground - at.y) / 190.0) * (0.35 + cloud * 1.3) - parted * 0.9;
	float body = smoothstep(SURFACE, SURFACE + 0.05, much);
	float deep = smoothstep(SURFACE, 1.15, much);
	float change = max(fwidth(much), 0.0001);
	float line = 1.0 - smoothstep(0.6, 1.8, abs(much - SURFACE - 0.02) / change);
	line *= smoothstep(0.0008, 0.0020, change / fwidth(at.x));

	float drift = texture(mist, at * vec2(0.0007, 0.0013) + vec2(clock * 0.006, 0.0)).r;
	float drift2 = texture(mist, at * vec2(0.0009, 0.0019) + vec2(-clock * 0.009, 0.5)).r;
	float low = smoothstep(-160.0, 560.0, at.y);

	// The drawing: r is its tone, g how much of it there is.
	vec2 onPicture = (at - picture_at.xy) / picture_at.zw;
	vec4 drawn = texture(picture, onPicture);
	float here = drawn.a * shown * step(0.0, onPicture.x) * step(onPicture.x, 1.0) * step(0.0, onPicture.y) * step(onPicture.y, 1.0);
	// Its sides end in the dark, not in a cut.
	here *= smoothstep(0.0, 0.12, onPicture.x) * smoothstep(1.0, 0.8, onPicture.x) * smoothstep(0.02, 0.24, onPicture.y);

	float dark = (0.022 + 0.085 * low * drift) * (1.0 - 0.41 * farShape);
	dark += 0.055 * low * smoothstep(0.35, 0.9, drift2);
	dark = mix(dark, 0.012, nearShape * (0.55 + 0.35 * drift));
	dark = mix(dark, drawn.r * glow + 0.01, here);
	dark = mix(dark, 0.10 + 0.05 * deep + 0.05 * hair, body * mix(0.85, 0.7, here));
	dark = max(dark, line * 0.19);

	// Under the lamp what stands there is ink on a page, the fog chalk.
	float ink = max(farShape * 0.3, nearShape * 0.62) + texture(hatch, at / 512.0).r * 0.09;
	float page = 0.60 * (1.0 - ink);
	page = mix(page, drawn.r * 1.12, here);
	page = mix(page, page * 0.6 + 0.30 + 0.12 * hair, body * mix(0.7, 0.45, here));
	page = mix(page, 1.0, line * 0.8) * strength;

	float tone = mix(dark, page, inside);
	tone *= mix(1.0, 0.22, veil * smoothstep(860.0, 560.0, at.x));
	// The wall it all stands on.
	float wall = step(ground, at.y);
	float scribble = texture(hatch, at / 512.0).r * 0.075 * (1.0 - smoothstep(0.0, 70.0, at.y - ground));
	tone = mix(tone, scribble, wall);
	COLOR = vec4(vec3(tone), 1.0);
}
