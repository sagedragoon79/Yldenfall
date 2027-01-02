shader_type canvas_item;
render_mode unshaded;
// The storm Skyrend drives ahead of its stoop (design bible 12.278), painted in whole art
// pixels on the world's own grid. It starts at the talons, slants with the stoop to the knee,
// falls straight to the ground as wide as the roc, and is never wider than what lands. Until it
// stoops there is no wind: only the way it will come, dark, with cuts of gold down it (12.304). Where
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
// 1 for the strip behind the hero: the way the roc will come, dark, with the tells' gold down its
// two sides (pass 879, bible 12.304). 0 for the wind, the talons' charge and the claws.
uniform float lane_only = 0.0;
// The tell's gold, for time left and time run, and its dark seam (TellMark).
uniform vec4 gold_waiting = vec4(0.84, 0.62, 0.26, 1.0);
uniform vec4 gold = vec4(1.0, 0.82, 0.38, 1.0);
uniform vec4 gold_seam = vec4(0.1, 0.05, 0.08, 0.85);
const vec4 SHADE = vec4(0.071, 0.059, 0.098, 0.8);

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
		// The way it comes: down the slant from the talons to the knee, then straight down on the mark.
		// Everything is measured along it and square to it, so a shallow slant is as broad as a steep one.
		vec2 slant = knee - claw;
		float first = max(1.0, length(slant));
		vec2 way = slant / first;
		float whole = first + max(1.0, ground - knee.y);
		float t1 = clamp(dot(p - claw, way), 0.0, first);
		vec2 on1 = claw + way * t1;
		vec2 on2 = vec2(knee.x, max(p.y, knee.y));
		bool dropping = distance(p, on2) < distance(p, on1);
		float gone = dropping ? first + on2.y - knee.y : t1;
		float d = dropping ? p.x - knee.x : dot(p - claw, vec2(way.y, -way.x)) * (way.y < 0.0 ? -1.0 : 1.0);
		float off = dropping ? abs(d) : distance(p, on1);
		float low = gone / whole;
		// It leaves the talons as a point, and is as wide as the roc on the ground, never wider.
		float wide = mix(7.0, half_width, low * low * (3.0 - 2.0 * low)) * sqrt(clamp(gone / 22.0, 0.0, 1.0));
		if (gone > 0.0 && p.y < ground - 1.0 && off < wide && abs(p.x - knee.x) < max(half_width, abs(claw.x - knee.x))) {
			if (lane_only > 0.5) {
				// Dark down the middle and lighter at its sides, and darker as the tell runs out.
				float inner = floor(clamp((1.0 - off / wide) * 4.0, 0.0, 1.0) * 2.0 + 1.0 + (check ? 0.5 : 0.0)) / 3.0;
				c = vec4(SHADE.rgb, SHADE.a * min(inner, 1.0) * (0.7 + 0.3 * k));
				// Cuts of gold down the middle of it, each a talon's: thin where it starts, fat and then
				// pointed where it goes, and larger toward the ground. Dull where the time is still to
				// run, bright from the talons to the ground as it goes. Apart, they are no rope.
				float n = gone / 30.0;
				float id = floor(n);
				float u = (fract(n) - 0.1) / 0.72;
				float fat = mix(1.6, 3.4, low) * (u < 0.72 ? 0.15 + 0.85 * u / 0.72 : (1.0 - u) / 0.28);
				float o = abs(d - (chance(id + 7.0) - 0.5) * 4.0 - (u - 0.5) * 2.0);
				bool run_out = (id + 0.5) * 30.0 / whole < k;
				if (u > -0.06 && u < 1.06 && o < max(fat, 0.0) + 1.0) {
					c = gold_seam;
				}
				if (u > 0.0 && u < 1.0 && o < fat) {
					c = run_out ? gold : vec4(gold_waiting.rgb, 0.9);
				}
			}
			// The wind itself, only once it stoops: sheets of it, long strokes with a fat middle and
			// two thin ends. The edges carry most, so the width reads.
			float lane = floor((d / wide * 0.5 + 0.5) * 13.0);
			float across = (d / wide * 0.5 + 0.5) * 13.0 - lane - 0.5;
			float edge = abs(lane - 6.0) / 6.0;
			float speed = 1.6 + 1.2 * chance(lane + 3.0) + 1.5 * falling;
			float run = gone / (58.0 + 44.0 * chance(lane)) - clock * speed + chance(lane + 11.0) * 7.0;
			float id = floor(run) * 17.0 + lane;
			float along = (fract(run) - 0.5) / (0.18 + 0.22 * chance(id));
			bool there = chance(id + 5.0) < 0.3 + 0.3 * k + 0.35 * edge;
			float fat = 0.34 * (1.0 - along * along);
			if (falling > 0.5 && lane_only < 0.5 && there && abs(along) < 1.0 && abs(across) < fat) {
				bool heart = abs(across) < fat * 0.45 && along > -0.2;
				lay(c, heart ? PALE : WIND, (0.36 + 0.3 * k) * (0.45 + 0.55 * low) * (0.6 + 0.4 * edge) + 0.15 * falling);
			}
		}
		// The charge in its talons, the brightest thing in the tell.
		float r = distance(p, claw);
		float halo = 9.0 + 13.0 * k;
		if (lane_only < 0.5 && r < halo) {
			lay(c, falling > 0.5 ? STORM : gold.rgb, floor((1.0 - r / halo) * 4.0 + (check ? 0.5 : 0.0)) * (0.07 + 0.1 * k));
		}
	}

	// The claws scored in the stone: three to a foot, raking the way the roc faces as they go down.
	float depth = p.y - ground;
	if (lane_only < 0.5 && depth > -1.0 && depth < deep && p.x > west && p.x < east) {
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
					// The gold of what is to come, and the storm's own light once it has.
					c = vec4(cooling < 0.0 && falling < 0.5 ? mix(gold_waiting.rgb, gold.rgb, k) : STORM, lit);
				}
				if (o < w * 0.5 && t < 0.7 && (cooling >= 0.0 || falling > 0.5)) {
					c = vec4(HOT, lit);
				}
			}
		}
	}
	COLOR = c;
}
