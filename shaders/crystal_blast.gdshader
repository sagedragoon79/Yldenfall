shader_type canvas_item;
render_mode unshaded;
// A ball of stillglass about to burst, and bursting (CrystalBlast, design bible 12.282), painted in
// whole art pixels on the world's own grid, in the tones of the core's lens. Nothing is painted
// past `radius`: what is lit is what hurts.

const float ART = 0.5;
// How thick its edge is as a tell begins, and how much it thickens as it nears.
const float RIM = 1.0;
const float RIM_GROWS = 1.0;
// How much deeper its deepest facet is than its shallowest.
const float FACET = 1.6;
// The share of the way out its light stands as the tell begins.
const float FILL_FROM = 0.4;

uniform float radius = 56.0;
// How far through the tell, 0 to 1.
uniform float k = 0.0;
// What is left of the burst, 1 as it goes off to 0; under 0 while it is a tell.
uniform float burn = -1.0;
// Where the ground cuts it off, down from the middle.
uniform float ground = 10000.0;
uniform float clock = 0.0;

const vec3 NIGHT = vec3(0.169, 0.322, 0.471);   // sky-2
const vec3 MID = vec3(0.318, 0.647, 0.804);    // sky-4
const vec3 PALE = vec3(0.518, 0.796, 0.839);   // sky-5
const vec3 BRIGHT = vec3(0.710, 0.890, 0.882);  // sky-6
const vec3 HOT = vec3(0.886, 0.953, 0.937);    // sky-7

varying vec2 at;
varying flat vec2 middle;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	middle = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

float chance(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// A wander from 0 to 1 round the ring, whole at the seam: `n` steps to a turn.
float around(float turn, float n, float salt) {
	float x = turn * n;
	float i = floor(x);
	float f = fract(x);
	return mix(chance(mod(i, n) + salt), chance(mod(i + 1.0, n) + salt), f * f * (3.0 - 2.0 * f));
}

void lay(inout vec4 to, vec3 c, float a) {
	if (a > to.a) {
		to = vec4(c, a);
	}
}

void fragment() {
	vec2 cell = floor(at / ART);
	vec2 q = (cell + 0.5) * ART - middle;
	float r = length(q);
	float turn = atan(q.y, q.x) / TAU + 0.5;
	float dither = mod(cell.x + cell.y, 2.0) < 1.0 ? 0.5 : 0.0;
	vec4 c = vec4(0.0);
	if (r < radius && q.y < ground) {
		// As many teeth as stand about five px apart.
		float n = floor(radius * 1.15);
		float tooth = turn * n;
		float id = mod(floor(tooth), n);
		float across = abs(fract(tooth) - 0.5) * 2.0;
		if (burn < 0.0) {
			// How far it will reach, closed and bright from the first frame to the last, along the
			// ground too, on a dark seam so nothing behind swallows it.
			float edge = min(radius - r, ground - q.y);
			// It is cut glass: whole at its outer side, and its facets differ in depth on the inner one.
			float facet = floor(turn * floor(radius * 0.4));
			float rim = RIM + RIM_GROWS * k + (r > radius - 6.0 ? FACET * chance(facet + 9.0) : 0.0);
			// Light wells up from the middle to meet it: when it is full, it goes off.
			float front = radius * mix(FILL_FROM, 1.0, k);
			// Glass at the front of it, in splinters that point the way it is going.
			float tall = radius * 0.13 * chance(id + 60.0) * (1.0 - k * 0.5);
			if (r < front) {
				float s = r / front;
				lay(c, MID, 0.14 + 0.12 * k + floor(s * s * 3.0 + dither) * 0.05);
			}
			if (r < front + tall * (1.0 - across) && r > front - 1.0) {
				lay(c, fract(tooth) < 0.5 ? PALE : MID, 0.55 + 0.3 * k);
			}
			if (edge < rim + 1.0) {
				lay(c, NIGHT, 0.9);
			}
			if (edge < rim) {
				c = vec4(k > 0.7 || edge < RIM ? HOT : (chance(facet + 70.0) > 0.4 ? BRIGHT : PALE), 1.0);
			}
		} else {
			// The burst: the full shell goes hard and tears open from the inside. It stands at the
			// edge from its first frame, the one that harms and that a hit holds, and it is hollow,
			// so what burst is seen through it.
			float front = radius;
			float torn = around(turn, 23.0, 5.0);
			float deep = radius * 0.3 * (0.25 + 0.65 * torn) * (0.35 + 0.65 * burn);
			float back = front - r;
			if (back > 0.0) {
				if (back < deep * 2.0) {
					lay(c, NIGHT, 0.55 * burn);
				}
				if (back < deep) {
					lay(c, MID, 0.35 + 0.6 * burn);
				}
				if (back < deep * 0.55) {
					c = vec4(BRIGHT, 0.4 + 0.6 * burn);
				}
				if (back < deep * 0.22 && burn > 0.3) {
					c = vec4(HOT, 1.0);
				}
			}
			// Its splinters thrown out with it, long and thin.
			float fly = front * (0.35 + 0.65 * chance(id + 33.0));
			if (chance(id + 90.0) > 0.6 && r < fly && r > fly - radius * 0.3 * burn && r > radius * 0.3 && across < 0.55) {
				lay(c, r > fly - 4.0 ? HOT : PALE, 0.35 + 0.65 * burn);
			}
		}
	}
	COLOR = c;
}
