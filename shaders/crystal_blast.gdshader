shader_type canvas_item;
render_mode unshaded;
// A ball of stillglass about to burst, and bursting (CrystalBlast, design bible 12.282), painted in
// whole art pixels on the world's own grid. Nothing is painted past `radius`: what is lit is what
// hurts. The warning is roots of breaking earth lit by the tell's gold (TellMark), standing apart with air
// between them, and only the burst is glass, in the tones of the core's lens (12.292). Neither is ever a
// closed ring: that is what protects (pass 880, 12.305).

const float ART = 0.5;
// The last of the tell, when the light has all but arrived and the roots go hot.
const float LAST = 0.8;
// How dark it is inside, out to the edge of what hurts.
const float SHADE = 0.5;
// Roots of earth stand out to its edge, no two alike, and their points say where it is (pass 875, 12.300).
// One to this many px of reach and never under THORNS_LEAST; the shortest starts this far out from the
// middle, as a share of the reach, and the longest at THORN_LONG.
const float THORNS = 0.33;
const float THORNS_LEAST = 9.0;
const float THORN_SHORT = 0.62;
const float THORN_LONG = 0.4;
// Dust is driven out between them, in this many streams (pass 874, 12.299).
const float DUST = 30.0;
// How far the burst's glass fills between its points, as a share of the reach, as it goes off.
const float FILLED = 0.8;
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
// How big what bursts is: its light comes out of it, so all of the tell is seen.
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

// Where the point of thorn `i` of `n` stands, as an angle: no two gaps are as wide as each other.
float point(float i, float n) {
	return (i + 0.55 * chance(mod(i, n) + 9.0)) / n * TAU;
}

// Thorn `i` of `n` at a point `r` out and `angle` round: how far inside its side that is (px), and how far across
// it, from -1 to 1. It leans as it comes out, and its point stands on the edge of what it harms.
vec2 thorn(float i, float n, float r, float angle, float stout) {
	float id = mod(i, n);
	float root = radius * (chance(id + 21.0) > 0.45 ? THORN_LONG : THORN_SHORT) * mix(0.9, 1.08, chance(id + 47.0));
	float t = (r - root) / (radius - root);
	if (t < 0.0) {
		return vec2(-1.0, 0.0);
	}
	float lean = (chance(id + 63.0) - 0.5) * 0.7 * (1.0 - t) * (1.0 - t);
	float off = (angle - point(i, n) - lean) * r;
	// Thick at a third of its length and torn at its root, then drawn out to its point.
	float wide = TAU / n * radius * mix(0.2, 0.38, chance(id + 5.0)) * mix(1.0, 1.8, stout);
	float half_wide = wide * pow(1.0 - t, mix(1.15, 1.2, stout)) * smoothstep(-0.05, 0.3, t) + 0.6;
	return vec2(half_wide - abs(off), off / half_wide);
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
		// Which root this is nearest. The burst's glass takes the same places, so it goes where they pointed.
		float n_thorns = max(THORNS_LEAST, floor(radius * THORNS));
		float angle = turn * TAU;
		float i = floor(turn * n_thorns);
		if (angle < point(i, n_thorns)) {
			i -= 1.0;
		}
		// The roots are stouter, since the body they stand behind hides all but their ends.
		float stout = burn < 0.0 ? 1.0 : 0.0;
		vec2 best = vec2(-9.0, 0.0);
		float i_best = i;
		for (float near = -1.0; near < 3.0; near += 1.0) {
			vec2 other = thorn(i + near, n_thorns, r, angle, stout);
			if (other.x > best.x) {
				best = other;
				i_best = i + near;
			}
		}
		if (burn < 0.0) {
			// All of them stand at their full reach from the first frame to the last, and light runs out along
			// them from what bursts to their points: it arrives as it goes off.
			float front = mix(body, radius, k);
			bool last = k >= LAST;
			vec3 hot = last ? GOLD_HOT : GOLD;
			// The points light one after another, from the ground to the crown, and the last as it goes off.
			float foot_at = min(ground, radius);
			bool gone = (foot_at + sin(point(i_best, n_thorns)) * radius) / (foot_at + radius) <= k;
			// Inside it is a low dark, and no light: what is filled and bright is what hurts.
			lay(c, SEAM.rgb, SHADE);
			// The dust it drives ahead of it, thrown from the body to the edge.
			float stream = turn * DUST;
			float grain = mod(floor(stream), DUST);
			float out_at = mix(body, radius, fract(chance(grain + 70.0) + k * 1.5));
			if (abs(r - out_at) < 0.75 && abs(fract(stream) - 0.5) * r * TAU / DUST < 0.75) {
				lay(c, WAITING, 0.9);
			}
			if (best.x > -1.0) {
				c = vec4(EARTH_DARK, 1.0);
			}
			if (best.x > 0.0) {
				c = vec4(best.y < -0.1 ? EARTH_LIT : EARTH, 1.0);
			}
			// The light that runs out along its side, and lies on its point.
			if (best.x > 0.0 && best.x < 1.0 && best.y < 0.0) {
				c = vec4(r < front ? hot : WAITING, 1.0);
			}
			if (best.x > 0.0 && radius - r < 5.0 + 3.0 * k) {
				c = vec4(gone ? hot : WAITING, 1.0);
			}
		} else {
			// The burst: glass driven out of the middle to where every root pointed, hot at the points from its
			// first frame, the one that harms and that a hit holds. What is between them is filled and torn.
			float front = radius;
			float torn = around(turn, n_thorns * 2.0, 5.0);
			float full = front * FILLED * (0.72 + 0.28 * torn);
			// It empties from the middle out, so what burst is seen through it.
			float hollow = front * mix(0.78, 0.5, burn);
			if (r < full && r > hollow) {
				lay(c, r > full - 2.0 ? PALE : MID, (r > full - 2.0 ? 0.4 : 0.1) + 0.4 * burn);
			}
			if (best.x > -1.0 && r > hollow) {
				c = vec4(NIGHT, 0.4 + 0.5 * burn);
			}
			if (best.x > 0.0 && r > hollow) {
				c = vec4(best.y < 0.1 ? BRIGHT : PALE, 0.45 + 0.55 * burn);
				if (best.y < -0.1 && r > front * 0.6 && burn > 0.3 || front - r < 7.0) {
					c = vec4(HOT, 0.45 + 0.55 * burn);
				}
			}
			// Its splinters thrown out between them, long and thin.
			float n = floor(radius * 1.15);
			float tooth = turn * n;
			float id = mod(floor(tooth), n);
			float across = abs(fract(tooth) - 0.5) * 2.0;
			float fly = front * (0.35 + 0.65 * chance(id + 33.0));
			if (chance(id + 90.0) > 0.6 && r < fly && r > fly - radius * 0.3 * burn && r > radius * 0.3 && across < 0.55 * min(1.0, (fly - r) / 7.0)) {
				lay(c, r > fly - 4.0 ? HOT : PALE, 0.35 + 0.65 * burn);
			}
		}
	}
	COLOR = c;
}
