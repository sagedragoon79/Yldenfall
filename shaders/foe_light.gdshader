shader_type canvas_item;
// A foe stands in its room's light (design bible 12.43): its colour is muted a
// little and its darks sink toward the zone's haze, the colour the room's own
// shadows recede into. Lights keep their value, so the foe still reads.
// One colour of its own is left out of that and lifted: its accent (12.69).
// Its mid tones are lit by a fill, so its body stands a step above the room's
// shadows while its outline stays sunk (12.89).
// First the foe is put on the cast's key (12.149): a gamma on its value and a
// scale on its saturation, so every foe's body sits in one value and chroma.
// FoeLight.lit is the same sum in GDScript, for the tests.

uniform vec3 haze = vec3(0.17, 0.15, 0.25);
uniform float mute : hint_range(0.0, 1.0) = 0.2;
uniform float sink : hint_range(0.0, 1.0) = 0.55;
// The accent: x its hue in degrees, y the band's half width in degrees, z the
// least saturation and w the least value a pixel needs to count. y of 0: none.
uniform vec4 accent = vec4(0.0);
// How far an accent pixel's saturation (x) and value (y) rise toward 1.
uniform vec2 lift = vec2(0.0);
// The falloffs past the band's edge (degrees) and over the two floors.
uniform float band_soft = 12.0;
uniform float floor_soft = 0.12;
// The fill: x the gain on a mid tone, y what is added of the tint. fill_band is
// the lumas the fill rises over (x to y) and falls over (z to w).
uniform vec2 fill = vec2(0.0);
uniform vec3 fill_tint = vec3(1.0);
uniform vec4 fill_band = vec4(0.06, 0.2, 0.3, 0.7);
// The key: x the gamma on value, y the scale on saturation. (1, 1): none.
uniform vec2 key = vec2(1.0);
// The room's light cast on a painted guardian (12.217): every tone is multiplied by it.
uniform vec3 cast = vec3(1.0);
// Deep water a guardian wades in (12.230): x its surface (world y), y how far under it he is
// lost, in steps of 2 px. y of 0: none.
uniform vec2 deep_water = vec2(0.0);
varying float world_y;
// The light of a landmark a guardian fights before (12.252): w how strong, rgb its color. It
// falls on his edge toward `rim_from` (world x) and on his top edges, `RIM_WIDE` px of his art deep.
uniform vec4 rim = vec4(0.0);
uniform float rim_from = 0.0;
const float RIM_WIDE = 2.0;
varying flat float foe_x;
// The light over a small foe (12.258), on its own paint: x its height in px (0: none), y how
// far under its origin its feet are, z how far its top is raised, w how far its feet are lowered.
uniform vec4 over = vec4(0.0);
varying flat float foe_y;

void vertex() {
	foe_x = MODEL_MATRIX[3].x;
	foe_y = MODEL_MATRIX[3].y;
	world_y = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}

vec3 to_hsv(vec3 c) {
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float d = mx - mn;
	float h = 0.0;
	if (d > 0.00001) {
		if (mx == c.r) {
			h = mod((c.g - c.b) / d, 6.0);
		} else if (mx == c.g) {
			h = (c.b - c.r) / d + 2.0;
		} else {
			h = (c.r - c.g) / d + 4.0;
		}
	}
	return vec3(h * 60.0, mx > 0.00001 ? d / mx : 0.0, mx);
}

vec3 from_hsv(vec3 hsv) {
	vec3 k = mod(vec3(5.0, 3.0, 1.0) + hsv.x / 60.0, 6.0);
	return hsv.z - hsv.z * hsv.y * clamp(min(k, 4.0 - k), 0.0, 1.0);
}

void fragment() {
	vec3 painted = COLOR.rgb;
	vec3 base = painted;
	if (key != vec2(1.0)) {
		vec3 kh = to_hsv(painted);
		base = from_hsv(vec3(kh.x, min(kh.y * key.y, 1.0), pow(kh.z, key.x)));
	}
	float g = dot(base, vec3(0.299, 0.587, 0.114));
	vec3 c = mix(base, vec3(g), mute);
	float w = sink * (1.0 - g) * (1.0 - g);
	c = mix(c, haze, w);
	float f = smoothstep(fill_band.x, fill_band.y, g) * (1.0 - smoothstep(fill_band.z, fill_band.w, g));
	c = min(c * (1.0 + fill.x * f) + fill.y * f * fill_tint, vec3(1.0));
	c *= cast;
	if (accent.y > 0.0) {
		vec3 hsv = to_hsv(painted);
		float d = abs(mod(hsv.x - accent.x + 180.0, 360.0) - 180.0);
		float a = (1.0 - smoothstep(accent.y, accent.y + band_soft, d))
			* smoothstep(accent.z, accent.z + floor_soft, hsv.y)
			* smoothstep(accent.w, accent.w + floor_soft, hsv.z);
		vec3 lifted = from_hsv(vec3(hsv.x, hsv.y + (1.0 - hsv.y) * lift.x, hsv.z + (1.0 - hsv.z) * lift.y));
		c = mix(c, lifted, a);
	}
	if (over.x > 0.0) {
		// A mid tone moves most: black stays an outline, and a light can't burn out.
		float up = smoothstep(0.0, 1.0, (foe_y + over.y - world_y) / over.x);
		float lum = dot(c, vec3(0.299, 0.587, 0.114));
		c = min(c * (1.0 + mix(-over.w, over.z, up) * (1.0 - lum)), vec3(1.0));
	}
	if (rim.w > 0.0) {
		// A step on the screen, in the sheet: it holds whichever way he is drawn.
		vec2 px = TEXTURE_PIXEL_SIZE * RIM_WIDE;
		vec2 across = sign(dFdx(UV)) * px;
		vec2 down = sign(dFdy(UV)) * px;
		float side = 1.0 - texture(TEXTURE, UV + across * sign(rim_from - foe_x)).a;
		float top = 1.0 - texture(TEXTURE, UV - down).a;
		float edge = clamp(side + top * 0.6, 0.0, 1.0);
		// It takes the outline on the lit side, and the paint inside it more as it is lighter.
		c = mix(c, max(c, rim.rgb * (0.45 + 0.75 * g)), edge * rim.w);
	}
	float seen = 1.0;
	if (deep_water.y > 0.0) {
		float under = max(floor((world_y - deep_water.x) / 2.0) * 2.0, 0.0);
		seen = clamp(1.0 - under / deep_water.y, 0.0, 1.0);
		seen *= seen;
	}
	COLOR = vec4(c, COLOR.a * seen);
}
