shader_type canvas_item;
render_mode unshaded;
// A ball of stillglass about to burst, and bursting (CrystalBlast, design bible 12.282), painted in
// whole art pixels on the world's own grid. Nothing is painted past `radius`: what is lit is what
// hurts. The warning is an empty shape in the tell's gold (TellMark), and only the burst is glass,
// in the tones of the core's lens (pass 867, 12.292).

const float ART = 0.5;
// How thick its edge is as a tell begins, and how much it thickens as it nears.
const float RIM = 1.0;
const float RIM_GROWS = 0.5;
// Its edge is cut glass, straight from corner to corner: this many faces to a px of reach, and
// never under FACES_LEAST. Every corner stands on the edge of what it harms (pass 864).
const float FACES = 0.25;
const float FACES_LEAST = 10.0;
// How wide a splinter is at its foot, as a share of the reach.
const float SPLINTER = 0.15;
// The last of the tell, when every splinter has all but arrived and the shell goes hot.
const float LAST = 0.8;

// How dark it is inside, and how thick a splinter's outline is.
const float SHADE = 0.45;
const float LINE = 0.75;
// Its edge is breaking: shards of earth and root are wedged along it, each this long and up to this deep,
// and dust is driven out through it, in this many streams (pass 874, 12.299).
const float WEDGE = 9.0;
const float WEDGE_DEEP = 11.0;
const float DUST = 30.0;
const vec3 EARTH_DARK = vec3(0.12, 0.07, 0.1);
const vec3 EARTH = vec3(0.25, 0.15, 0.15);
const vec3 EARTH_LIT = vec3(0.4, 0.25, 0.17);

uniform float radius = 56.0;
// How far through the tell, 0 to 1.
uniform float k = 0.0;
// What is left of the burst, 1 as it goes off to 0; under 0 while it is a tell.
uniform float burn = -1.0;
// Where the ground cuts it off, down from the middle.
uniform float ground = 10000.0;
// How big what bursts is: its splinters come out of it, so all of the tell is seen.
uniform float body = 0.0;
uniform float clock = 0.0;

const vec3 NIGHT = vec3(0.169, 0.322, 0.471);   // sky-2
const vec3 MID = vec3(0.318, 0.647, 0.804);    // sky-4
const vec3 PALE = vec3(0.518, 0.796, 0.839);   // sky-5
const vec3 BRIGHT = vec3(0.710, 0.890, 0.882);  // sky-6
const vec3 HOT = vec3(0.886, 0.953, 0.937);    // sky-7

// The tell's gold, as TellMark has it: time left, time gone, the last of it, and the dark under it.
const vec3 WAITING = vec3(0.84, 0.62, 0.26);
const vec3 GOLD = vec3(1.0, 0.82, 0.38);
const vec3 GOLD_HOT = vec3(1.0, 0.92, 0.57);
const vec4 SEAM = vec4(0.1, 0.05, 0.08, 0.85);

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

// Where corner `i` of `n` stands, as an angle: no two faces are as long as each other.
float corner(float i, float n) {
	return (i + 0.3 * chance(mod(i, n) + 9.0)) / n * TAU;
}

// How far inside a splinter's side a point is, for one that grows from the middle along `a` to `tip`.
// The second value is which of its two faces the point is on.
vec2 splinter(vec2 q, float a, float tip, float foot) {
	vec2 way = vec2(cos(a), sin(a));
	float side = q.x * way.y - q.y * way.x;
	return vec2(foot * (1.0 - dot(q, way) / tip) - abs(side), side);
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
			// Which of its faces this is, from corner to corner.
			float n_faces = max(FACES_LEAST, floor(radius * FACES));
			float angle = turn * TAU;
			float i = floor(turn * n_faces);
			if (angle < corner(i, n_faces)) {
				i -= 1.0;
			}
			float from = corner(i, n_faces);
			float to = corner(i + 1.0, n_faces);
			vec2 p = vec2(cos(angle), sin(angle)) * r;
			float half_span = (to - from) * 0.5;
			float mid = from + half_span;
			// How far it will reach, closed and bright from the first frame to the last, along the
			// ground too, on a dark seam so nothing behind swallows it.
			float edge = min(radius * cos(half_span) - r * cos(angle - mid), ground - q.y);
			float rim = RIM + RIM_GROWS * k;
			bool last = k >= LAST;
			// Splinters drive out of it to every corner, and one between: they arrive as it goes off.
			float front = mix(body, radius, k);
			float foot = radius * SPLINTER;
			vec2 best = splinter(p, from, front, foot);
			vec2 other = splinter(p, to, front, foot);
			if (other.x > best.x) {
				best = other;
			}
			other = splinter(p, mid, mix(body, radius * cos(half_span), k) * mix(0.9, 1.0, k), foot * 0.8);
			if (other.x > best.x) {
				best = other;
			}
			// The bright gold climbs the shell from the ground to its crown, and is there as it goes off.
			float foot_at = min(ground, radius);
			bool gone = (foot_at - q.y) / (foot_at + radius) <= k;
			vec3 hot = last ? GOLD_HOT : GOLD;
			if (edge > 0.0) {
				// Inside it is a low dark, and no light: what is filled and bright is what hurts.
				lay(c, SEAM.rgb, SHADE);
				// The dust it drives ahead of it, thrown from the body to the edge.
				float stream = turn * DUST;
				float grain = mod(floor(stream), DUST);
				float out_at = mix(body, radius, fract(chance(grain + 70.0) + k * 1.5));
				if (abs(r - out_at) < 0.75 && abs(fract(stream) - 0.5) * r * TAU / DUST < 0.75) {
					lay(c, WAITING, 0.9);
				}
				// The wedges: torn earth, pointing in, lit along the edge they hang from.
				float walk = edge < ground - q.y ? r * sin(angle - mid) + i * 17.0 : q.x;
				float wedge = floor(walk / WEDGE);
				float w = fract(walk / WEDGE);
				float tip = 0.25 + 0.5 * chance(wedge + 41.0);
				float deep = WEDGE_DEEP * (0.3 + 0.7 * chance(wedge + 57.0)) * (w < tip ? w / tip : (1.0 - w) / (1.0 - tip));
				if (edge < rim + deep + 1.0) {
					c = vec4(EARTH_DARK, 1.0);
				}
				if (edge < rim + deep) {
					c = vec4(w < tip ? EARTH_LIT : EARTH, 1.0);
				}
				if (best.x > -1.0) {
					c = vec4(EARTH_DARK, 1.0);
				}
				if (best.x > 0.0) {
					c = vec4(best.y > 0.0 ? EARTH_LIT : EARTH, 1.0);
				}
				if (best.x > 0.0 && best.x < LINE) {
					c = vec4(hot, 1.0);
				}
				if (edge < rim + 1.0) {
					lay(c, SEAM.rgb, SEAM.a);
				}
				if (edge < rim) {
					c = vec4(gone ? hot : WAITING, 1.0);
				}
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
