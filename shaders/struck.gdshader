shader_type canvas_item;
// A struck foe's pop (design bible 12.280). The foe keeps its own paint, lines and eyes, lifted
// as a flash of light lifts them, and only the edge the blow came from is white. Until pass 855
// it was filled: half a coat of white, then three hard tones, then two, and each hid the drawing.
//
// `Enemy.struck_lifted` and `Enemy.struck_lit` are the same rules: change both together.

// Toward the blow, in the sheet's texels: how wide the lit edge is.
uniform vec2 lit_from = vec2(3.0, -2.0);
// The sheet's cell, in texels: the next cell's drawing is no part of this foe.
uniform vec2 cell = vec2(128.0, 128.0);
// How far the paint is lifted: its darks by nearly `gain`, its lights by less, and never to white
// (a flat gain blew the pale foes out). The three channels go up together, so the hue stays.
uniform float gain = 2.3;
uniform vec4 hot : source_color = vec4(1.0, 0.98, 0.93, 1.0);
// The body has to go on this many widths of the edge behind it: a leg or a horn thinner than
// that keeps its paint, or it would be all white.
uniform float body = 2.5;

const vec3 LUMA = vec3(0.299, 0.587, 0.114);

// How solid the texel `P` of the sheet is, or nothing past the edge of the cell `at` is in.
// A macro: the engine won't take TEXTURE through a function into another.
#define SOLID(P) (floor((P) / cell) == floor(at / cell) ? texture(TEXTURE, ((P) + 0.5) * TEXTURE_PIXEL_SIZE).a : 0.0)

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	// The foe's rim and struck edge are its mask in one color, and a plain rectangle has no sheet
	// under it (the engine's own few white texels): both stay as they are.
	if (1.0 / TEXTURE_PIXEL_SIZE.x > 16.0 && dot(own.rgb, LUMA) <= 0.99) {
		vec2 at = floor(UV / TEXTURE_PIXEL_SIZE);
		COLOR.rgb *= gain / (1.0 + (gain - 1.0) * max(COLOR.r, max(COLOR.g, COLOR.b)));
		if (SOLID(at + lit_from) <= 0.5 && SOLID(at - lit_from * body) > 0.5) {
			COLOR.rgb = hot.rgb;
		}
	}
}
