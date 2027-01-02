shader_type canvas_item;
render_mode unshaded;
// The core's lance and its tell (CoreBeam, design bible 12.277), painted in whole art pixels
// on the world's own grid however the line slants. Every tone is one of the core's lens
// (sky-2 to sky-7) at a stepped strength, so nothing in it is a smooth gradient.

// World pixels to an art pixel: the sprites' own grain.
const float ART = 0.5;

uniform vec2 dir = vec2(0.0, 1.0);
// How far it runs: to the face of the rock it lands on.
uniform float run = 1400.0;
// 1 when it lands on rock, 0 when it runs on out of sight.
uniform float lands = 1.0;
// How far to either side the tell's threads stand (CoreBeam.edge).
uniform float edge = 22.0;
// How far through the tell, 0 to 1.
uniform float k = 0.0;
// What is left of the lance, 1 as it fires to 0; under 0 while it is a tell.
uniform float burn = -1.0;
// The half width that burns (CoreBeam.WIDTH / 2) and the reach round it (CoreBeam.REACH).
uniform float half_width = 6.0;
uniform float reach = 12.0;
// The beam's own clock, stepped, so the Stillstone holds its light.
uniform float clock = 0.0;
// How far along it struck the hero, or under 0: it breaks on him there (pass 878, 12.303).
uniform float struck = -1.0;
// 1 for the strip behind the hero that only darkens the air about to burn (pass 878, 12.303).
uniform float dark = 0.0;
// The night it darkens to, and how much at most.
const vec4 SHADE = vec4(0.071, 0.059, 0.098, 0.72);

const vec3 NIGHT = vec3(0.169, 0.322, 0.471);   // sky-2
const vec3 MID = vec3(0.318, 0.647, 0.804);    // sky-4
const vec3 PALE = vec3(0.518, 0.796, 0.839);   // sky-5
const vec3 BRIGHT = vec3(0.710, 0.890, 0.882);  // sky-6
const vec3 HOT = vec3(0.886, 0.953, 0.937);    // sky-7

varying vec2 at;
varying flat vec2 eye;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	eye = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

float chance(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// A slow wander from 0 to 1 along `x`.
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

// Light breaking on what it meets at `p` from there: rays out to `grown`, each of its own length.
void breaks(inout vec4 c, vec2 p, float grown, float strong, float salt) {
	float pr = length(p);
	float ang = atan(p.y, p.x) / TAU + 0.5;
	ang += (wander(pr / 4.0, 3.0 + salt) - 0.5) * 0.09;
	float ray = ang * 9.0;
	float id = mod(floor(ray), 9.0);
	float arc = abs(fract(ray) - 0.5) / 9.0 * TAU * pr;
	float tall = grown * (0.45 + 0.55 * chance(id + 40.0 + salt));
	if (pr < tall && arc < 0.45 + 0.8 * (1.0 - pr / tall)) {
		lay(c, pr < tall * 0.5 ? BRIGHT : MID, (0.4 + 0.6 * strong) * (pr < tall * 0.75 ? 1.0 : 0.6));
	}
}

void fragment() {
	vec2 cell = floor(at / ART);
	vec2 q = (cell + 0.5) * ART - eye;
	float a = dot(q, dir);
	float d = dot(q, vec2(-dir.y, dir.x));
	float off = abs(d);
	float far = clamp(a / 520.0, 0.0, 1.0);
	bool check = mod(cell.x + cell.y, 2.0) < 1.0;
	float r = length(q);
	bool telling = burn < 0.0;
	vec4 c = vec4(0.0);

	if (dark > 0.5) {
		// Full dark down the middle and stepped out to the threads, from a little way out of the eye to the rock.
		if (a > 0.0 && a < run) {
			float wide = telling ? edge : reach;
			float deep = telling ? 0.6 + 0.4 * k : 1.0;
			float inner = floor(clamp((1.0 - off / wide) * 4.0, 0.0, 1.0) * 3.0 + (check ? 0.5 : 0.0)) / 3.0;
			float out_of_eye = floor(clamp((a - 16.0) / 24.0, 0.0, 1.0) * 4.0) / 4.0;
			c = vec4(SHADE.rgb, SHADE.a * deep * min(inner, 1.0) * out_of_eye);
		}
		COLOR = c;
	} else {
	// The light the eye throws round itself, on the flesh beside it.
	float halo = telling ? 14.0 + 34.0 * k : 58.0 * sqrt(max(burn, 0.0));
	if (r < halo) {
		float ring = floor((1.0 - r / halo) * 4.0 + (check ? 0.5 : 0.0));
		lay(c, MID, ring * (telling ? 0.05 + 0.05 * k : 0.12));
	}

	if (a > 0.0 && a < run) {
		if (telling) {
			// The air it will burn, brighter toward the middle and toward the end of the tell.
			if (off < edge) {
				float veil = floor((1.0 - off / edge) * 3.0 + (check ? 0.5 : 0.0)) + 1.0;
				lay(c, MID, veil * (0.035 + 0.075 * k) * (1.0 - 0.35 * far));
			}
			// A thread of light down each side, frayed at first and whole as it closes. It
			// wanders inward only: the tell is never wider than it says.
			float side = d < 0.0 ? 17.0 : 61.0;
			float line = edge - (1.0 + 5.0 * (1.0 - k)) * wander(a / 17.0 - clock * 1.5, side);
			float thick = 1.6 * wander(a / 13.0 - clock * 4.0, side + 5.0);
			if (off < line && off > line - thick) {
				float whole = wander(a / 19.0 - clock * 5.0, side + 9.0);
				if (whole > 0.55 - 0.5 * k) {
					lay(c, whole > 0.75 ? PALE : MID, 0.45 + 0.4 * k);
				}
			}
			// Motes drawn down it, each a short stroke along the line, falling in on the middle.
			float lane = a / 34.0 - clock * 5.0;
			float id = floor(lane);
			float where = fract(lane);
			float d0 = (chance(id) * 2.0 - 1.0) * edge * 0.65 * (1.0 - 0.5 * where);
			// A stroke with a fat middle and two thin ends.
			float along = (where - 0.45) / (0.08 + 0.12 * k);
			if (abs(along) < 1.0 && abs(d - d0) < 1.1 * (1.0 - along * along)) {
				lay(c, abs(along) < 0.4 ? HOT : PALE, 0.5 + 0.35 * k);
			}
			// The soft core: thick where it leaves the eye, soon drawn out to a thread.
			float core = mix(1.3, 0.5, far) * (0.3 + 0.7 * k) + 6.0 * k * exp(-a / 11.0);
			core *= 0.8 + 0.4 * wander(a / 21.0 - clock * 7.0, 90.0);
			// It stays dim and blue away from the eye: a warning never looks like the lance.
			if (off < core) {
				lay(c, a < 26.0 * k ? PALE : MID, 0.3 + 0.3 * k + 0.3 * k * exp(-a / 20.0));
			}
		} else {
			// The lance: a hot heart in three hard steps, its skin torn along its run.
			float left = mix(0.5, 1.0, sqrt(burn));
			float torn = wander(a / 11.0 - clock * 14.0, d < 0.0 ? 7.0 : 33.0);
			float throat = 7.0 * burn * exp(-a / 16.0);
			float skin = reach * left * (0.72 + 0.28 * torn) + throat;
			float strong = burn > 0.25 ? 1.0 : 0.7;
			if (off < skin) {
				lay(c, NIGHT, 0.9 * strong);
			}
			if (off < (half_width + 1.5) * left + throat) {
				lay(c, MID, 0.85 * strong);
			}
			if (off < half_width * left * (0.8 + 0.3 * torn) + throat * 0.7) {
				c = vec4(BRIGHT, strong);
			}
			if (off < half_width * 0.5 * left + throat * 0.5) {
				c = vec4(HOT, 1.0);
			}
		}
	}

	// Where it lands the rock takes the light: cracks run out from the place, and it glares.
	if (lands > 0.5) {
		vec2 p = q - dir * run;
		float pr = length(p);
		float strong = telling ? k : 0.4 + 0.6 * burn;
		float grown = telling ? 5.0 + 13.0 * k : 26.0;
		breaks(c, p, grown, strong, 0.0);
		float glare = telling ? 1.5 + 2.5 * k : 11.0 * sqrt(max(burn, 0.0)) * (0.75 + 0.35 * wander(atan(p.y, p.x) * 3.0 + 9.0, 50.0));
		if (pr < glare) {
			c = vec4(pr < glare * 0.55 ? HOT : BRIGHT, 0.5 + 0.5 * strong);
		}
	}

	// Where it struck the hero it breaks on him: a jagged crown of light, wider than the lance.
	if (struck >= 0.0 && !telling) {
		vec2 p = q - dir * struck;
		breaks(c, p, 30.0 * sqrt(burn), burn, 17.0);
		float pr = length(p);
		float crown = 15.0 * sqrt(burn) * (0.6 + 0.5 * wander(atan(p.y, p.x) * 4.0 + 13.0, 71.0));
		if (pr < crown) {
			c = vec4(pr < crown * 0.75 ? HOT : MID, 1.0);
		}
	}
	COLOR = c;
	}
}
