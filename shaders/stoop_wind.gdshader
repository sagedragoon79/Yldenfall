shader_type canvas_item;
render_mode unshaded;
// The storm Skyrend drives ahead of its stoop (design bible 12.278), painted in whole art
// pixels on the world's own grid. It starts at the talons, slants with the stoop to the knee,
// falls straight to the ground as wide as the roc, and is never wider than what lands. Where
// it lands the talons' own three claws a foot are scored into the stone, in storm light.

// World pixels to an art pixel: the sprites' own grain.
const float ART = 0.5;

// Where the talons are, where the stoop turns straight down, and the ground it ends on (world px).
uniform vec2 claw = vec2(0.0);
uniform vec2 knee = vec2(0.0);
uniform float ground = 0.0;
// Half of the width that lands (Skyrend.body_size.x / 2).
uniform float half_width = 32.0;
// The ground that is really there under the mark, and how deep it is scored.
uniform float west = 0.0;
uniform float east = 0.0;
uniform float deep = 13.0;
// The way the claws rake as they go down, -1 or 1.
uniform float rake = 1.0;
// How far through the tell, 0 to 1 (1 through the stoop).
uniform float k = 0.0;
// 1 while it stoops.
uniform float falling = 0.0;
// What is left of the scars once it has landed, 1 to 0; under 0 before that.
uniform float cooling = -1.0;
// The roc's own clock, stepped, so the Stillstone holds the wind.
uniform float clock = 0.0;

const vec3 DUSK = vec3(0.361, 0.314, 0.561);  // the shade of its quills
const vec3 WIND = vec3(0.722, 0.659, 1.0);    // Skyrend.ARC
const vec3 PALE = vec3(0.847, 0.784, 0.941);  // Skyrend.PLUME
const vec3 STORM = vec3(0.973, 0.941, 0.690); // Skyrend.BOLT
const vec3 HOT = vec3(1.0, 0.984, 0.906);

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float chance(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

float wander(float x, float salt) {
	float i = floor(x);
	float f = fract(x);
	return mix(chance(i + salt), chance(i + 1.0 + salt), f * f * (3.0 - 2.0 * f));
}

// Lays `c` at strength `a` over what is there, the brighter of the two winning.
void lay(inout vec4 to, vec3 c, float a) {
	if (a > to.a) {
		to = vec4(c, a);
	}
}

void fragment() {
	vec2 cell = floor(at / ART);
	vec2 p = (cell + 0.5) * ART;
	bool check = mod(cell.x + cell.y, 2.0) < 1.0;
	vec4 c = vec4(0.0);

	if (cooling < 0.0) {
		// The wind: down the slant from the talons, then straight down on the mark.
		float drop = max(1.0, knee.y - claw.y);
		float s = clamp((p.y - claw.y) / drop, 0.0, 1.0);
		float middle = mix(claw.x, knee.x, s);
		float wide = mix(9.0, half_width, s * s * (3.0 - 2.0 * s));
		// It leaves the talons as a point, however low they are.
		wide *= sqrt(clamp((p.y - claw.y) / 22.0, 0.0, 1.0));
		float d = p.x - middle;
		float off = abs(d);
		if (p.y > claw.y && p.y < ground - 1.0 && off < wide) {
			// It thickens toward the ground, and as the tell runs out.
			float low = clamp((p.y - claw.y) / max(1.0, ground - claw.y), 0.0, 1.0);
			float veil = floor((0.25 + 0.75 * low) * (0.4 + 0.6 * off / wide) * 4.0 + (check ? 0.5 : 0.0));
			lay(c, WIND, veil * (0.03 + 0.045 * k));
			// Sheets of it, long strokes with a fat middle and two thin ends, falling faster as
			// the blow nears. The edges carry most, so the width reads.
			float lane = floor((d / wide * 0.5 + 0.5) * 13.0);
			float across = (d / wide * 0.5 + 0.5) * 13.0 - lane - 0.5;
			float edge = abs(lane - 6.0) / 6.0;
			float speed = 1.6 + 1.2 * chance(lane + 3.0) + 1.5 * falling;
			float run = p.y / (58.0 + 44.0 * chance(lane)) - clock * speed + chance(lane + 11.0) * 7.0;
			float id = floor(run) * 17.0 + lane;
			float along = (fract(run) - 0.5) / (0.18 + 0.22 * chance(id));
			bool there = chance(id + 5.0) < 0.3 + 0.3 * k + 0.35 * edge;
			float fat = 0.34 * (1.0 - along * along);
			if (there && abs(along) < 1.0 && abs(across) < fat) {
				bool heart = abs(across) < fat * 0.45 && along > -0.2;
				lay(c, heart ? PALE : WIND, (0.36 + 0.3 * k) * (0.45 + 0.55 * low) * (0.6 + 0.4 * edge) + 0.15 * falling);
			}
		}
		// The charge in its talons, the brightest thing in the tell.
		float r = distance(p, claw);
		float halo = 9.0 + 13.0 * k;
		if (r < halo) {
			lay(c, STORM, floor((1.0 - r / halo) * 4.0 + (check ? 0.5 : 0.0)) * (0.07 + 0.1 * k));
		}
	}

	// The claws scored in the stone: three to a foot, raking the way the roc faces as they go down.
	float depth = p.y - ground;
	if (depth > -1.0 && depth < deep && p.x > west && p.x < east) {
		float lit = cooling < 0.0 ? 0.45 + 0.55 * k : cooling;
		float grown = deep * (cooling < 0.0 ? 0.35 + 0.65 * smoothstep(0.0, 0.75, k) : 1.0);
		for (int i = 0; i < 6; i++) {
			float foot = i < 3 ? -1.0 : 1.0;
			float toe = float(i % 3) - 1.0;
			float tall = grown * (toe == 0.0 ? 1.0 : 0.72);
			if (depth < tall) {
				float t = max(0.0, depth) / tall;
				float x = knee.x + foot * half_width * 0.5 + toe * (8.0 - 2.0 * t * t) + rake * (5.0 * t * t - 2.0);
				x += (wander(depth / 3.0, float(i) * 9.0) - 0.5) * 1.6;
				float w = 2.6 * (1.0 - t) + 0.35;
				float o = abs(p.x - x);
				if (o < w + 1.0) {
					lay(c, DUSK, 0.75 * lit);
				}
				if (o < w) {
					c = vec4(STORM, lit);
				}
				if (o < w * 0.5 && t < 0.7) {
					c = vec4(HOT, lit);
				}
			}
		}
	}
	COLOR = c;
}
