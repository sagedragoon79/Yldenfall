shader_type canvas_item;
// The deep shade over bark (design bible 12.243): a plate of bark is in the dark or out of
// it, so the shade steps at the furrows and each step is a drawn recess, never a smudge.
// `field` is DeepShade's darkness, one texel to a cell; `cells` says which cells it is drawn
// on (0 none, 0.5 as the field lies, 1 by plates); `plates` holds the way from each world
// pixel of the bark drawing to the middle of its plate.

uniform sampler2D field : filter_linear;
uniform sampler2D cells : filter_nearest;
// The same cells, blended, so the two ways meet on no line.
uniform sampler2D soft : filter_linear;
uniform sampler2D plates : filter_nearest, repeat_enable;
uniform vec4 shade;
uniform float levels = 5.0;
uniform float tile = 16.0;
// The grid's corner in the room, world px.
uniform vec2 from;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 grid = vec2(textureSize(cells, 0)) * tile;
	float how = texture(cells, at / grid).r;
	vec2 px = floor(at) + 0.5;
	float here = texture(field, px / grid).r;
	vec2 to = floor(texture(plates, (px + from) / vec2(textureSize(plates, 0))).rg * 255.0 + 0.5) - 128.0;
	// A plate is never far darker or lighter than the ground it lies on, and the lit edge is left alone.
	float plate = clamp(texture(field, (px + to) / grid).r, here * 0.35, here * 2.0);
	float stepped = floor(min(plate, 1.0) * levels + 0.5) / levels;
	float by_plates = clamp(texture(soft, px / grid).r * 2.0 - 1.0, 0.0, 1.0);
	COLOR = vec4(shade.rgb, how < 0.25 ? 0.0 : shade.a * mix(here, stepped, by_plates));
}
