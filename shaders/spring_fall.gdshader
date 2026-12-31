shader_type canvas_item;
render_mode unshaded;
// A spring's stolen light pouring out of an open bud (HeartLight, design bible 12.282), painted in
// whole art pixels on the world's own grid. It is not a blow, so it is never as bright as one: it
// falls in threads that thin on the way down and is all but gone where the hero stands.

const float ART = 0.5;

// The bud's mouth, from the node's origin: its middle, and half its width and height.
uniform vec2 mouth = vec2(0.0);
uniform vec2 gape = vec2(18.0, 9.0);
// How far under the mouth the floor lies.
uniform float drop = 200.0;
// How far open the bud is, 0 to 1, and how fresh its opening, 1 to 0.
uniform float open = 0.0;
uniform float fresh = 0.0;
// 1 while the Heart winds up a blow: the light stands back.
uniform float hush = 0.0;
uniform float clock = 0.0;

const vec3 NIGHT = vec3(0.169, 0.322, 0.471);   // sky-2
const vec3 DEEP = vec3(0.212, 0.467, 0.667);    // sky-3
const vec3 MID = vec3(0.318, 0.647, 0.804);    // sky-4
const vec3 PALE = vec3(0.518, 0.796, 0.839);   // sky-5
const vec3 BRIGHT = vec3(0.710, 0.890, 0.882);  // sky-6

varying vec2 at;
varying flat vec2 origin;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

float chance(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

float wander(float x, float salt) {
	float i = floor(x);
	float f = fract(x);
	return mix(chance(i + salt), chance(i + 1.0 + salt), f * f * (3.0 - 2.0 * f));
}

void lay(inout vec4 to, vec3 c, float a) {
	if (a > to.a) {
		to = vec4(c, a);
	}
}

void fragment() {
	vec2 cell = floor(at / ART);
	vec2 q = (cell + 0.5) * ART - origin - mouth;
	bool check = mod(cell.x + cell.y, 2.0) < 1.0;
	float dither = check ? 0.5 : 0.0;
	float calm = 1.0 - 0.55 * hush;
	vec4 c = vec4(0.0);

	// The light the mouth throws on the petals round it, in steps.
	float glow = (gape.x + 12.0 + 26.0 * fresh) * open;
	float far = length(q * vec2(1.0, 1.35));
	if (far < glow) {
		lay(c, MID, floor((1.0 - far / glow) * 4.0 + dither) * (0.07 + 0.08 * fresh) * calm);
	}

	// What falls: threads, each its own length and pace, drawn in under the mouth and loose below.
	float down = q.y;
	float reach = drop * open;
	if (down > 0.0 && down < reach) {
		float s = down / drop;
		float half_wide = gape.x * (0.62 - 0.22 * smoothstep(0.0, 0.25, s) + 0.3 * s);
		float sway = (wander(down / 31.0 - clock * 1.1, 11.0) - 0.5) * 5.0 * s;
		float x = q.x - sway;
		float lane = floor(x / (ART * 2.0));
		float edge = abs(x) / half_wide;
		float thread = chance(lane + 71.0);
		// The outer threads give out first, so the fall narrows to nothing and has no sides.
		float lasts = mix(1.05, 0.3, edge * edge) * (0.55 + 0.45 * thread);
		if (edge < 1.0 && s < lasts) {
			float run = wander(down / (12.0 + 16.0 * thread) - clock * (4.0 + 3.0 * thread), lane * 3.0);
			float thin = (1.0 - s / lasts) * (1.0 - 0.5 * edge);
			float strong = floor((run * 0.9 + 0.35) * thin * 5.0 + dither) / 5.0;
			vec3 tone = strong > 0.7 ? PALE : strong > 0.35 ? MID : DEEP;
			lay(c, tone, strong * 0.8 * calm);
		}
		// Drops that come loose of it.
		float id = floor(q.x / 5.0);
		float fall = fract(chance(id + 5.0) + clock * (0.35 + 0.25 * chance(id + 9.0)));
		float dy = down - fall * drop;
		if (abs(q.x) < gape.x * 1.1 && dy > -3.0 && dy < 0.5 && abs(fract(q.x / 5.0) - 0.5) < 0.12) {
			lay(c, dy > -1.0 ? PALE : MID, 0.6 * calm * (1.0 - 0.5 * fall));
		}
	}

	// Where it comes down: rings of light widening on the floor, a pixel or two deep.
	float low = drop - down;
	if (open > 0.95 && low > 0.0 && low < 2.0) {
		for (int i = 0; i < 3; i++) {
			float k = fract(clock * 0.45 + float(i) / 3.0);
			float off = abs(abs(q.x) - 30.0 * k);
			if (off < 3.5 * (1.0 - k) + 0.5) {
				lay(c, k < 0.4 ? PALE : MID, (1.0 - k) * (low < 1.0 ? 0.75 : 0.35) * calm);
			}
		}
	}

	// The light standing in the mouth: hot in the middle, and its lip alive.
	vec2 m = q / gape;
	float r = length(m);
	float lip = open * (0.88 + 0.14 * wander(atan(m.y, m.x) * 2.2 + 9.0, floor(clock * 4.0)));
	if (r < lip) {
		// It stirs like water: its steps are torn, its heart sits low where it spills over, and
		// the back of the hollow stays dark.
		float stir = wander(q.x / 3.5 + clock * 0.8, floor(q.y / 1.5) * 7.0) - 0.5;
		float deepness = length((m - vec2(0.0, 0.35)) * vec2(1.0, 0.9)) + stir * 0.38;
		int tone = deepness < 0.32 ? 4 : deepness < 0.6 ? 3 : deepness < 0.9 ? 2 : deepness < 1.1 ? 1 : 0;
		if (hush > 0.5) {
			tone = max(0, tone - 1);
		}
		c = vec4(tone == 4 ? BRIGHT : tone == 3 ? PALE : tone == 2 ? MID : tone == 1 ? DEEP : NIGHT, 1.0);
	} else if (r < 1.0) {
		// Shut, or opening: a dull ember of it far back.
		lay(c, NIGHT, 0.5 * open);
	}
	COLOR = c;
}
