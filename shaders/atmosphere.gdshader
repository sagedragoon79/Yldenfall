shader_type canvas_item;
// Atmospheric perspective on a parallax background layer (design bible 12.5):
// the further-back a layer sits, the more its colour is pulled toward grey
// (desat) and toward the dark zone haze (fade), lowering its saturation and
// contrast so the lit gameplay layer stands clear of it. GPU-only, no per-frame
// CPU cost. The maths mirror Backdrop.haze_color() exactly, which the tests drive.

uniform float desat : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 0.0;
uniform vec3 haze : source_color = vec3(0.0);
// Valley mist (design bible 12.112): the fade deepens from `fade` to `mist` down
// the layer, between MIST_FROM and MIST_TO of its height. Equal to `fade` (the
// default, any negative value) leaves the layer one fade top to bottom.
uniform float mist = -1.0;
// A far bolt behind the layer (design bible 12.268): its light lies on what is already
// pale, so the break in the storm flares and the cloud over it stays dark.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
// A town's lit windows (design bible 12.273): the share of its own light a pane keeps
// through the haze. A pane is painted in exactly PANE (Backdrop.PANE).
uniform float pane : hint_range(0.0, 1.0) = 0.0;
const vec3 PANE = vec3(237.0, 206.0, 110.0) / 255.0;
const vec3 BOLT = vec3(0.44, 0.5, 0.58);
const float MIST_FROM = 0.3;
const float MIST_TO = 0.8;
// The mist's band is quantised to this many steps and dithered between them
// (design bible 12.184), so it reads as pixelled bands instead of a smooth wash:
// it was the one continuous gradient left on a backdrop once the layer art itself
// was put on the master palette. DeepShade.LEVELS and DeepShade.GRAIN in the art's
// own pixels at tilegen's density (D = 2), so a backdrop's bands and a room's
// shades share one step count and one Bayer cell (12.183).
const float MIST_LEVELS = 5.0;
const float GRAIN = 4.0;
// DeepShade._BAYER (12.38), the game's one ordered dither.
const float BAYER[16] = {
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
};

float bayer_at(vec2 art_px) {
	vec2 b = floor(art_px / GRAIN);
	int i = int(mod(b.y, 4.0)) * 4 + int(mod(b.x, 4.0));
	return (BAYER[i] + 0.5) / 16.0 - 0.5;
}

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	float lum = dot(col.rgb, vec3(0.299, 0.587, 0.114));
	vec3 rgb = mix(col.rgb, vec3(lum), desat);
	float f = fade;
	if (mist >= 0.0) {
		float t = smoothstep(MIST_FROM, MIST_TO, UV.y);
		float d = bayer_at(UV * vec2(textureSize(TEXTURE, 0)));
		t = clamp(floor(t * MIST_LEVELS + 0.5 + d), 0.0, MIST_LEVELS) / MIST_LEVELS;
		f = mix(fade, mist, t);
	}
	rgb = mix(rgb, haze, f);
	if (pane > 0.0 && distance(col.rgb, PANE) < 0.01) {
		rgb = mix(rgb, col.rgb, pane);
	}
	rgb += BOLT * lum * flash;
	COLOR = vec4(rgb, col.a);
}
