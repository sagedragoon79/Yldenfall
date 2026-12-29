shader_type canvas_item;
// A fall of water or honey (design bible 12.234). FallBody hands it what
// FallSheet baked: strands and threads as steps on a ramp, and where each rope
// of the fall runs at every row. This only puts them together, one art pixel at
// a time, so every pixel is a tone of the ramp.

const int STEPS = 6;
const int PERIOD = 160;

uniform sampler2D sheet : filter_nearest;
uniform sampler2D threads_a : filter_nearest;
uniform sampler2D threads_b : filter_nearest;
uniform sampler2D spans : filter_nearest;
uniform sampler2D notches : filter_nearest;
uniform vec3 ramp[6] : source_color;
uniform vec3 tint = vec3(1.0);
uniform int ropes = 1;
uniform int width = 96;
// The whole fall's rows (art px), and the first one this node draws.
uniform int rows = 100;
uniform int from_row = 0;
// Whole art pixels the sheet and each layer of threads have fallen.
uniform ivec3 fallen = ivec3(0);
uniform float body_alpha = 1.0;
uniform float veil_alpha = 0.0;
// Honey lets light through: a bright core, and thin edges that glow and show what is behind.
uniform bool clear = false;
// Rows in shadow under the roof it comes out of, and rows that churn at its foot.
uniform int shaded = 0;
uniform int churn = 0;
// Over a lip fed from one side the water is thrown out and falls away: how far its
// crest has dropped by the far side (art px), and which side feeds it (0 west, 1 east).
uniform float crest = 0.0;
uniform int fed_from = 0;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

int wrap(int y) {
	return ((y % PERIOD) + PERIOD) % PERIOD;
}

int step_at(sampler2D tex, ivec2 at) {
	return int(texelFetch(tex, at, 0).r * 255.0 + 0.5);
}

void fragment() {
	ivec2 p = ivec2(floor(local * 2.0));
	p.x = clamp(p.x, 0, width - 1);
	p.y = clamp(p.y + from_row, 0, rows - 1);
	float out_at = (float(p.x) + 0.5) / float(width);
	if (fed_from == 1) {
		out_at = 1.0 - out_at;
	}
	if (float(p.y) < floor(crest * out_at * out_at)) {
		discard;
	}
	int run = wrap(p.y - fallen.x);
	int tone = step_at(sheet, ivec2(p.x, run));
	// The rope this pixel lies deepest in, and how far across it.
	float deep = 0.0;
	float across = 0.0;
	// The outermost edges of all the ropes in this row.
	float west = float(width);
	float east = 0.0;
	for (int i = 0; i < ropes; i++) {
		vec2 s = texelFetch(spans, ivec2(i, p.y), 0).rg;
		if (s.y - s.x < 1.0) {
			continue;
		}
		// The edge tears in notches that fall with the sheet; a thin string has shallow ones.
		float give = min(1.0, (s.y - s.x) / 48.0);
		float l = s.x + floor(float(step_at(notches, ivec2(i * 2, run))) * give + 0.5);
		float r = s.y - floor(float(step_at(notches, ivec2(i * 2 + 1, run))) * give + 0.5);
		float x = float(p.x) + 0.5;
		west = min(west, l);
		east = max(east, r);
		float d = min(x - l, r - x);
		if (d > deep) {
			deep = d;
			across = (x - l) / (r - l);
		}
	}
	float alpha = body_alpha;
	if (deep <= 0.0) {
		// Between the ropes: a thin veil, combed into threads.
		alpha = veil_alpha * (tone >= 3 ? 1.0 : 0.45);
		// Past the outermost ropes only loose threads fall, so its sides are ragged.
		float px = float(p.x) + 0.5;
		if (px < west || px > east) {
			alpha = tone >= 4 ? veil_alpha : 0.0;
		}
		tone = tone >= 3 ? 2 : 1;
	} else if (clear) {
		float core = abs(across - 0.42);
		tone = clamp(tone + (core < 0.16 ? 1 : 0), 2, 4);
		int bright = max(step_at(threads_a, ivec2(p.x, wrap(p.y - fallen.y))), step_at(threads_b, ivec2(p.x, wrap(p.y - fallen.z))));
		if (bright > 0 && core < 0.3) {
			tone = bright;
		}
		if (deep < 2.0) {
			tone = across < 0.5 ? 4 : 2;
			alpha *= 0.8;
		} else if (deep < 7.0) {
			tone = across < 0.5 ? 3 : 2;
			alpha *= 0.78;
		}
	} else {
		// Round: lit from the upper left, in shade on the right.
		if (across > 0.7) {
			tone -= 1;
		} else if (across > 0.12 && across < 0.4) {
			tone += 1;
		}
		tone = clamp(tone, 1, 4);
		int bright = max(step_at(threads_a, ivec2(p.x, wrap(p.y - fallen.y))), step_at(threads_b, ivec2(p.x, wrap(p.y - fallen.z))));
		if (bright > 0 && deep > 3.0) {
			tone = across > 0.7 ? 4 : bright;
		}
		if (deep < 2.0) {
			tone = across < 0.5 ? 3 : 1;
		}
		if (rows - p.y < churn && tone >= 3) {
			tone += 1;
		}
	}
	if (p.y < shaded) {
		tone -= p.y < shaded / 2 ? 3 : 1;
	}
	tone = clamp(tone, 1, STEPS);
	COLOR = vec4(ramp[tone - 1] * tint, alpha * COLOR.a);
}
