shader_type canvas_item;
// A struck foe's white pop (design bible 12.261). A flat white laid over it took its inner
// lines with it and left a pale lump. This is an impact frame instead: the foe's own paint in
// three hard tones, its darks as ink, its middles in its own hue, its lights as white, so
// the brightest thing in the picture still has a face. Its dark rim is ink and the lit edge
// is white already, so both pass through as they are.
//
// The tones are cut from broad masses (12.269): each pixel's luma is mostly the mean of the
// paint round it, so a small foe is three or four large shapes and not a scatter of pixels.
// `Enemy.struck_luma` is the same rule, for the cuts read off the sheet: change both together.

// The lumas between the ink and the middle tone, and between the middle and the white: read
// off each sheet (Enemy.struck_tones), so a dark foe has lights too.
uniform vec2 steps = vec2(0.2, 0.4);
uniform vec4 ink : source_color = vec4(0.07, 0.05, 0.09, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.98, 0.93, 1.0);
// The middle tone: the value it is lifted to, and the least saturation of a foe that has a hue.
uniform float mid_value : hint_range(0.0, 1.0) = 0.62;

// How much of a pixel's luma is its neighbors', and how far apart they are read, in texels.
const float MASS = 0.8;
const float REACH = 2.0;
const vec3 LUMA = vec3(0.299, 0.587, 0.114);

void fragment() {
	vec3 c = COLOR.rgb;
	vec4 own = texture(TEXTURE, UV);
	float sum = 0.0;
	float held = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec4 t = texture(TEXTURE, UV + vec2(float(x), float(y)) * REACH * TEXTURE_PIXEL_SIZE);
			sum += dot(t.rgb, LUMA) * t.a;
			held += t.a;
		}
	}
	// As a share of its own paint, so a tint laid on the drawing still counts.
	float mass = held > 0.0 ? sum / held / max(dot(own.rgb, LUMA), 0.004) : 1.0;
	float g = dot(c, LUMA) * mix(1.0, mass, MASS);
	float top = max(max(c.r, max(c.g, c.b)), 0.001);
	vec3 mid = c / top * mid_value;
	vec3 o = g < steps.x ? mix(ink.rgb, c, 0.35) : (g < steps.y ? mid : hot.rgb);
	COLOR = vec4(o, COLOR.a);
}
