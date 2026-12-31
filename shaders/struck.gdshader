shader_type canvas_item;
// A struck foe's pop (design bible 12.261, 12.279). It is a silhouette lit by the blow, in two
// tones: white, and one shade of the foe's own hue. The shade lies down the side away from the
// blow and along the deepest lines of the drawing, inside the foe's dark rim. Until pass 854
// there were three tones, cut from the foe's paint, and a foe with much drawn on it (a knight, a
// hound) broke into a tangle of white and brown.
//
// `Enemy.struck_shaded` is the same rule: change both together.

// Away from the blow, in the sheet's texels: how deep the shade is, and which side it is on.
uniform vec2 reach = vec2(6.0, 4.0);
// The sheet's cell, in texels: the next cell's drawing is no part of this foe.
uniform vec2 cell = vec2(128.0, 128.0);
uniform vec4 shade : source_color = vec4(0.4, 0.2, 0.15, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.98, 0.93, 1.0);

// A line is paint under this share of the light of the paint round it, RIM texels or more in
// from the outline.
const float LINE = 0.62;
const float RIM = 3.0;
// How far apart the paint round a pixel is read, in texels.
const float WIDE = 3.0;
const vec3 LUMA = vec3(0.299, 0.587, 0.114);

// The paint at the texel `P` of the sheet, or nothing past the edge of the cell `at` is in.
// A macro: the engine won't take TEXTURE through a function into another.
#define PAINT(P) (floor((P) / cell) == floor(at / cell) ? texture(TEXTURE, ((P) + 0.5) * TEXTURE_PIXEL_SIZE) : vec4(0.0))

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	// The foe's dark rim is its mask in one dark color, and a plain rectangle has no sheet
	// under it (the engine's own few white texels): both stay as they are.
	if (1.0 / TEXTURE_PIXEL_SIZE.x > 16.0 && !(dot(own.rgb, LUMA) > 0.99 && dot(COLOR.rgb, LUMA) < 0.5)) {
		vec2 at = floor(UV / TEXTURE_PIXEL_SIZE);
		bool dark = PAINT(at + reach).a <= 0.5;
		bool inner = PAINT(at + vec2(RIM, 0.0)).a > 0.5 && PAINT(at - vec2(RIM, 0.0)).a > 0.5
			&& PAINT(at + vec2(0.0, RIM)).a > 0.5 && PAINT(at - vec2(0.0, RIM)).a > 0.5;
		if (!dark && inner) {
			// Its light here (3x3), and all round it (5x5, WIDE apart): x the sum, y the weight.
			vec2 near = vec2(0.0);
			vec2 round_it = vec2(0.0);
			for (int y = -2; y <= 2; y++) {
				for (int x = -2; x <= 2; x++) {
					vec2 d = vec2(float(x), float(y));
					vec4 t = PAINT(at + d * WIDE);
					round_it += vec2(dot(t.rgb, LUMA), 1.0) * t.a;
					if (abs(x) <= 1 && abs(y) <= 1) {
						t = PAINT(at + d);
						near += vec2(dot(t.rgb, LUMA), 1.0) * t.a;
					}
				}
			}
			dark = near.x * round_it.y < round_it.x * near.y * LINE;
		}
		COLOR.rgb = dark ? shade.rgb : hot.rgb;
	}
}
