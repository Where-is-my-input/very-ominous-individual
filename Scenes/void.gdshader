shader_type canvas_item;
render_mode unshaded; // no lamp reaches into it
// The void: a hole that hair is drawn into from all around, and that has run out over the
// ground. In it, eyes open for whoever comes near, and follow them.
// void.gd tells it what changes; the hair is tools/objects_art.gd's.

uniform sampler2D hair : repeat_enable, filter_linear;
uniform float clock; // seconds of play
uniform float near : hint_range(0.0, 1.0); // 1: someone is about to walk into it
uniform vec2 someone; // where they are, px from its middle
// As many as EYES. A loop that ends at a constant is written out turn by turn: a browser
// then takes a second to make the shader, not a fifth of one.
uniform int eyes_there = 12;

const vec2 MIDDLE = vec2(-4.0, -14.0);
const float WIDE = 140.0;
const float GROUND = 227.0; // px under its middle
const float CHALK = 0.62;
const float REACH = 95.0; // px around it, from where the hair comes
const int EYES = 12;
// Where each eye is, half its width (px), and how near one has to be for it to open, 0 to 1.
const vec4 SOCKETS[EYES] = {
	vec4(4.0, -22.0, 30.0, 0.12), vec4(-62.0, -56.0, 13.0, 0.42), vec4(56.0, -74.0, 10.0, 0.55), vec4(-76.0, 14.0, 9.0, 0.62),
	vec4(70.0, 6.0, 15.0, 0.34), vec4(-26.0, -96.0, 8.0, 0.70), vec4(-36.0, 54.0, 12.0, 0.48), vec4(38.0, 66.0, 8.0, 0.66),
	vec4(22.0, -106.0, 6.0, 0.80), vec4(-72.0, 118.0, 9.0, 0.74), vec4(16.0, 134.0, 13.0, 0.56), vec4(78.0, 108.0, 7.0, 0.68) };

varying vec2 at; // px from its middle

void vertex() {
	at = VERTEX;
}

float ragged(float turn, float slow) {
	return 5.0 * sin(turn * 3.0 + slow * 0.31) + 3.0 * sin(turn * 7.0 - slow * 0.47 + 1.0) + 1.5 * sin(turn * 19.0 + slow * 0.6);
}

// px out of the hole; below 0, how deep in it.
float hole(vec2 spot, float off) {
	vec2 from = spot - MIDDLE;
	float ball = length(from) - WIDE - ragged(atan(from.y, from.x), clock + off);
	// Run out over the ground, wider the lower.
	float down = GROUND - spot.y;
	float edge = 104.0 + 44.0 * exp(-max(down, 0.0) / 20.0) + 4.0 * sin(spot.y * 0.09 + clock * 0.5 + sign(from.x) * 2.0 + off) + 2.0 * sin(spot.y * 0.27 - off);
	float pool = max(abs(from.x) - edge, -spot.y);
	float blend = clamp(0.5 + 0.5 * (pool - ball) / 50.0, 0.0, 1.0);
	return mix(pool, ball, blend) - 50.0 * blend * (1.0 - blend);
}

// Tone and how much it covers. Two lids in chalk, and a white that shines, as all eyes here.
vec2 eyes(vec2 spot) {
	vec2 found = vec2(0.0);
	for (int i = 0; i < eyes_there; i++) {
		float size = SOCKETS[i].z;
		vec2 middle = SOCKETS[i].xy + vec2(sin(clock * 0.23 + float(i) * 1.7), cos(clock * 0.19 + float(i) * 2.3)) * 3.0;
		vec2 from = spot - middle;
		if (abs(from.x) > size * 1.4 || abs(from.y) > size) {
			continue;
		}
		float open = smoothstep(SOCKETS[i].w, SOCKETS[i].w + 0.16, near);
		float there = smoothstep(SOCKETS[i].w - 0.12, SOCKETS[i].w, near);
		// It blinks, each in its own time.
		open *= smoothstep(0.0, 0.02, abs(fract(clock * (0.13 + 0.02 * float(i % 3)) + float(i) * 0.37) - 0.5));
		float x = from.x / size;
		float along = clamp(1.0 - x * x, 0.0, 1.0);
		float pen = 0.6 + size * 0.025;
		// Shut, the two lie on one line that hangs down.
		float top = size * along * mix(0.30, -0.66, open);
		float low = size * along * mix(0.30, 0.42, open);
		// Past the corners the upper lid goes on, down and out.
		float upper = abs(from.y - top - size * 0.5 * max(abs(x) - 1.0, 0.0)) - pen * 0.6 * along;
		float lower = abs(from.y - low) + step(1.0, abs(x)) * 9.0;
		float line = max(1.0 - smoothstep(pen, pen + 1.0, upper), 0.75 * (1.0 - smoothstep(pen * 0.5, pen * 0.5 + 1.0, lower)));
		line *= 1.0 - smoothstep(1.12, 1.35, abs(x));
		float inside = smoothstep(top - 0.5, top + 0.5, from.y) * (1.0 - smoothstep(low - 0.5, low + 0.5, from.y)) * step(abs(x), 1.0);
		vec2 way = someone - middle;
		vec2 looks = way / max(length(way), 1.0) * size * vec2(0.42, 0.20);
		float ball = length(from - looks);
		float white = 1.0 - smoothstep(size * 0.2, size * 0.2 + 1.0, ball);
		// The biggest has a ring, too.
		float ring = i == 0 ? 0.5 * (1.0 - smoothstep(0.5, 1.5, abs(ball - size * 0.36))) : 0.0;
		float tone = max(line * CHALK, max(white, ring) * inside * smoothstep(0.05, 0.3, open));
		found = max(found, vec2(tone, max(line, inside)) * there);
	}
	return found;
}

void fragment() {
	float away = hole(at, 0.0);
	vec2 from = at - MIDDLE;
	float turn = atan(from.y, from.x) / TAU;
	float far = length(from);
	// The hair goes round it, and in: faster the nearer.
	float swirl = log(max(far, 8.0));
	float locks = texture(hair, vec2(turn * 2.0 + swirl * 0.42 - clock * 0.022, far / 340.0 + clock * 0.020)).r;
	locks = max(locks, 0.75 * texture(hair, vec2(turn * 3.0 + swirl * 0.55 - clock * 0.034 + 0.4, far / 250.0 + clock * 0.031 + 0.5)).r);
	float around = smoothstep(REACH, 0.0, away);
	float within = smoothstep(-105.0, 0.0, away);
	float strands = locks * (away > 0.0 ? around * around : within * within * 0.95);
	// Thicker where it goes over the edge.
	strands = max(strands, smoothstep(0.12, 0.5, locks) * (1.0 - smoothstep(0.0, 9.0, abs(away))));

	// The edge itself, gone over three times where it is drawn at all.
	float drawn = smoothstep(-0.35, 0.5, sin(turn * TAU * 4.0 + clock * 0.13) + 0.7 * sin(turn * TAU * 9.0 - clock * 0.21));
	float steep = max(length(vec2(dFdx(away), dFdy(away))) / fwidth(at.x), 1.0); // as thick on a slope
	float line = 0.75 * drawn * (1.0 - smoothstep(0.5, 1.6, abs(away) / steep));
	line = max(line, 0.55 * (1.0 - drawn * 0.6) * (1.0 - smoothstep(0.3, 1.3, abs(hole(at, 2.4) - 4.0) / steep)));
	line = max(line, 0.45 * (1.0 - smoothstep(0.2, 1.2, abs(hole(at, 5.1) + 5.0) / steep)));

	float black = max(1.0 - smoothstep(-1.0, 1.0, away), 0.9 * smoothstep(60.0, 0.0, away));
	float tone = max(strands * CHALK, line);
	float cover = max(black, max(strands, line));
	vec2 seen = eyes(at);
	tone = mix(tone, seen.x, seen.y);
	// Nothing of it under the ground.
	cover *= 1.0 - smoothstep(GROUND + 1.0, GROUND + 3.0, at.y);
	COLOR = vec4(vec3(tone), cover);
}
