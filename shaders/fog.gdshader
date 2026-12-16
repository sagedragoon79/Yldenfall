shader_type canvas_item;
// The Mist's fog (design bible 3.2): a grey-green murk over the room with clear
// pockets around the player and every light. Fog.visibility_at mirrors the
// falloff on the CPU, so keep the two in step.
//
// Pass 549 (bible 12.40): the grades called the pockets "perfect blue circles"
// in "hard concentric rings". Each pocket's rim now wavers with a slow noise of
// its own (POCKET_WAVER of the radius, never at the centre, which the CPU
// mirror keeps), and the clearing steps between four levels through a 4 x 4
// ordered dither in 2-pixel blocks rather than snapping to rings.
//
// Pass 738 (bible 12.182): the fifth grade running called the Haar overlay out:
// "lanterns cast circular blobs over the art instead of lighting it, and the
// marsh road is a uniform grey-green fog". Two answers here. A lamp now hangs a
// warm halo in the murk it clears (GLOW_*), brightest at the flame and gone
// before the pocket's rim, so its light lies on the thatch, the post and the
// planks instead of punching a cold hole. And the murk is no longer one wash:
// it pools along the floor and thins with height (POOL_*), and drifts in banks
// a room wide, both stepped through the same dither as everything else.

const int MAX_LIGHTS = 48;

uniform vec4 fog_color : source_color = vec4(0.47, 0.53, 0.48, 1.0);
uniform vec4 deep_color : source_color = vec4(0.07, 0.09, 0.09, 1.0);
uniform float density = 0.82;
// 1 while the Haar Wyrm lives: the fog is his steam, warm and rising (bible
// 3.2). 0 once the Haar Spring runs: a thin cool mist that drifts sideways.
uniform float steam = 0.0;
uniform vec4 warm_color : source_color = vec4(0.66, 0.60, 0.50, 1.0);
// The colour a lamp's own light burns in the fog around it.
uniform vec4 lamp_color : source_color = vec4(1.0, 0.84, 0.58, 1.0);
uniform int light_count = 0;
// x, y in world pixels; z is the clear radius.
uniform vec3 lights[MAX_LIGHTS];
// Lights from this index on are lamps, which light what they clear. Before it
// is the player's own sight, which clears the murk without lighting anything.
uniform int glow_from = 0;
// The room's floor in world pixels: the fog is thickest along it.
uniform float floor_y = 0.0;

// Tileable random lattice (Fog.drift_texture); sampled with linear filtering it
// is value noise for a texture fetch, far cheaper than hashing per fragment.
uniform sampler2D drift_tex : repeat_enable, filter_linear;

// World position of the fog texture's top-left pixel: the fog is drawn one
// texel per world pixel in its own small viewport (see Fog) and scaled up.
uniform vec2 origin = vec2(0.0);

varying vec2 world_pos;

// How far a pocket's rim wavers in and out, as a fraction of its radius.
const float POCKET_WAVER = 0.18;
// The share of a pocket's radius a lamp's halo reaches, and the most of the lit
// art it lays its warmth over. Mirrored by Fog.lamp_glow_at.
const float GLOW_CORE = 0.75;
const float GLOW_ALPHA = 0.3;
// The fog pools: it keeps all its thickness along the floor and POOL_LIFT of it
// POOL_SPAN px above. Mirrored by Fog.pool_at.
const float POOL_SPAN = 200.0;
const float POOL_LIFT = 0.86;
// The 4 x 4 ordered dither, 0 to 15.
const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void vertex() {
	world_pos = origin + VERTEX;
}

void fragment() {
	// Snap to world pixels so the fog stays pixel art.
	vec2 p = floor(world_pos);
	float clear = 0.0;
	float lamp = 0.0;
	for (int i = 0; i < MAX_LIGHTS; i++) {
		if (i >= light_count) {
			break;
		}
		vec2 dv = p - lights[i].xy;
		float r = lights[i].z;
		float d2 = dot(dv, dv);
		// Most lights are far from most fragments: skip the sqrt and smoothstep.
		if (d2 < r * r) {
			// The rim wavers: noise read along the pocket's own direction from
			// its light (and seeded by where the light is), drifting slowly.
			float d = sqrt(d2);
			vec2 dir = dv / max(d, 1.0);
			float w = texture(drift_tex, (dir * 3.0 + lights[i].xy * 0.071 + vec2(TIME * 0.05, 0.0)) / 64.0).r;
			float rr = r * (1.0 - POCKET_WAVER * w);
			clear = max(clear, 1.0 - smoothstep(rr * 0.45, rr, d));
			// A lamp burns its own halo inside the pocket it clears.
			if (i >= glow_from) {
				float gr = rr * GLOW_CORE;
				lamp = max(lamp, 1.0 - smoothstep(gr * 0.3, gr, d));
			}
		}
	}
	// Four steps, dithered between in 2-pixel blocks, never a smooth gradient
	// and never hard rings.
	ivec2 cell = ivec2(mod(floor(p / 2.0), 4.0));
	float thresh = (BAYER[cell.y * 4 + cell.x] + 0.5) / 16.0;
	clear = floor(clear * 3.0 + thresh) / 3.0;
	lamp = floor(lamp * 3.0 + thresh) / 3.0;
	// Steam climbs (the pattern scrolls up); a cooled mist slides sideways.
	vec2 slow = mix(vec2(TIME * 0.15, TIME * 0.05), vec2(TIME * 0.03, TIME * 0.24), steam);
	vec2 fast = mix(vec2(-TIME * 0.3, 0.0), vec2(TIME * 0.05, TIME * 0.5), steam);
	float drift = texture(drift_tex, (p / 40.0 + slow) / 64.0).r * 0.6
		+ texture(drift_tex, (p / 13.0 + fast) / 64.0).r * 0.4;
	// Banks a room wide, travelling with the murk: where the fog is heaped and
	// where it has thinned, so no two stretches of road are the same wash.
	float bank = texture(drift_tex, (p / 150.0 + slow * 0.5) / 64.0).r;
	// Rising wisps: tall thin threads of paler steam, stepped through the same
	// dither so they stay pixel art.
	float wisp = texture(drift_tex, (vec2(p.x / 7.0, p.y / 44.0 + TIME * 0.55)) / 64.0).r;
	wisp = floor(smoothstep(0.58, 0.9, wisp) * 2.0 + thresh) / 2.0 * steam;
	// It lies heaviest on the ground and thins into the open air above.
	float pool = mix(1.0, POOL_LIFT, smoothstep(0.0, POOL_SPAN, floor_y - p.y));
	float body = min(1.0, 0.76 + 0.14 * drift + 0.20 * bank);
	float thick = density * (1.0 - clear) * body * pool;
	vec3 col = mix(fog_color.rgb, deep_color.rgb, 0.46 + 0.18 * drift + 0.22 * bank);
	col = mix(col, warm_color.rgb, 0.16 * steam + 0.3 * wisp);
	// The halo: the lamp's warmth through the murk around it, and a wash of its
	// light over the art it has cleared, so the lantern lights what it stands by.
	col = mix(col, lamp_color.rgb, lamp * 0.8);
	thick = max(thick, lamp * GLOW_ALPHA * density);
	COLOR = vec4(col, thick);
}
