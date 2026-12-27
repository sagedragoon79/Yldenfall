shader_type canvas_item;
// The air rising through a pocket of wrong gravity (design bible 12.237): strands of
// light that climb, with sides that tear and a head that breaks up. One art pixel at a
// time, each a tone of the ramp. DriftAir.tone_at is the same sum in GDScript, for the tests.

uniform sampler2D grain : filter_nearest;
uniform vec4 ramp[4] : source_color;
// The pocket (art px), its clock (s), and where in the grain it reads, so no two are alike.
uniform vec2 size = vec2(192.0, 400.0);
uniform float t = 0.0;
uniform float seed = 0.0;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

float cell(ivec2 c) {
	return texelFetch(grain, c & ivec2(63), 0).r;
}

float noise(vec2 c) {
	ivec2 i = ivec2(floor(c));
	vec2 f = fract(c);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell(i), cell(i + ivec2(1, 0)), f.x), mix(cell(i + ivec2(0, 1)), cell(i + ivec2(1, 1)), f.x), f.y);
}

int tone_at(vec2 a) {
	float slow = a.y + t * 52.0;
	float fast = a.y + t * 96.0;
	float foot = size.y - a.y;
	// The sides tear, and spread to the pocket's whole width where the air leaves the floor.
	float spread = 0.25 + 0.75 * clamp(foot / 60.0, 0.0, 1.0);
	float west = (1.0 + 26.0 * noise(vec2(seed + 3.5, slow / 40.0))) * spread;
	float east = (1.0 + 26.0 * noise(vec2(seed + 9.5, slow / 46.0))) * spread;
	float side = clamp(min(a.x - west, size.x - a.x - east) / 20.0, 0.0, 1.0);
	// The head breaks up into tongues of unlike height.
	float head = clamp((a.y - 64.0 * noise(vec2(a.x / 15.0 + seed, t * 0.5))) / 130.0, 0.0, 1.0);
	float whole = side * head * clamp(0.5 + foot / 16.0, 0.0, 1.0);
	float x = a.x + 32.0 * (noise(vec2(seed + 21.5 + a.x / 120.0, slow / 58.0)) - 0.5);
	float k = 0.55 * noise(vec2(x / 5.0 + seed, slow / 84.0)) + 0.45 * noise(vec2(x / 3.0 + seed + 31.0, fast / 46.0));
	k += (whole - 1.0) * 0.75;
	// It is brightest at its source and dims as it climbs.
	k += 0.07 - 0.2 * foot / size.y;
	k += 0.16 * whole * clamp(1.0 - foot / 70.0, 0.0, 1.0);
	return k > 0.8 ? 4 : (k > 0.68 ? 3 : (k > 0.55 ? 2 : (k > 0.24 ? 1 : 0)));
}

void fragment() {
	int tone = tone_at(floor(local * 2.0) + 0.5);
	COLOR = tone == 0 ? vec4(0.0) : ramp[tone - 1] * COLOR;
}
