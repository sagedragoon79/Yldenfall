shader_type canvas_item;
render_mode unshaded;
// A ball of stillglass about to burst, and bursting (CrystalBlast, design bible 12.282), painted in
// whole art pixels on the world's own grid, in the tones of the core's lens. Nothing is painted
// past `radius`: what is lit is what hurts.

const float ART = 0.5;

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
			// The air it will fill, thickest at its skin.
			float s = r / radius;
			lay(c, MID, floor(s * s * 3.0 + dither) * (0.03 + 0.06 * k));
			// Its skin freezes over: splinters of glass grow inward from it, a few at first and
			// all of them as it goes off.
			float here = around(turn, 9.0, 3.0) * 0.6 + chance(id + 20.0) * 0.4;
			if (here > 0.72 - 0.8 * k) {
				float tall = (2.0 + radius * 0.19 * chance(id + 60.0)) * (0.35 + 0.65 * k);
				float in_from = (radius - r) / tall;
				if (in_from < 1.0 && across < 1.0 - in_from) {
					bool lit = fract(tooth) < 0.5;
					lay(c, lit ? (k > 0.55 ? BRIGHT : PALE) : MID, 0.5 + 0.45 * k);
				}
				if (radius - r < 0.8 + 1.6 * around(turn, 17.0, 41.0)) {
					lay(c, k > 0.55 ? BRIGHT : PALE, 0.6 + 0.4 * k);
				}
			}
			// Light drawn in to the middle, in short strokes.
			float lanes = floor(4.0 + radius * 0.16);
			float lane = floor(turn * lanes);
			float pull = fract(chance(lane + 7.0) + clock * 2.4);
			float d = r - radius * (0.95 - 0.55 * pull);
			float side = (fract(turn * lanes) - 0.2 - 0.6 * chance(lane + 50.0)) / lanes * TAU * r;
			if (abs(d) < radius * (0.04 + 0.05 * k) && abs(side) < 0.6) {
				lay(c, d < 0.0 ? BRIGHT : MID, (0.35 + 0.5 * k) * (1.0 - 0.4 * pull));
			}
		} else {
			// The burst: a hard front that runs out to the edge and is torn behind. It is hollow, so
			// what burst is seen through it, on the frame a hit holds too.
			float gone = 1.0 - burn;
			float front = radius * min(1.0, 0.7 + 1.2 * gone);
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
