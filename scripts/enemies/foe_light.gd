class_name FoeLight
extends RefCounted
## A foe stands in its room's light (design bible 12.43). The pass 550 grade saw
## foes "more saturated and detailed than the muted rooms, so they look pasted
## in". Every foe in a zone's room draws through one shared material that mutes
## its colour a little and sinks its darks toward the zone's haze
## (`Backdrop.ZONE_HAZE`, the colour the room's own shadows recede into). Lights
## keep their value, and the hit flash, the tell and the death replace the
## material, so nothing a player reads in a fight is dimmed.
##
## One colour of a foe's own is left out of that (design bible 12.69). The pass
## 580 grade: foes are "dark on dark", and each wants "one saturated color". A
## foe's accent is a band of hue on its own sheet (the Rot Dwarf's orange cloth,
## the Grub Lump's cyan spots, the Iron Dwarf's bronze edges): pixels in the
## band, saturated and light enough to count, are not muted or sunk, and their
## saturation and value are lifted instead. Nothing is drawn that the sheet does
## not hold, so a foe with no such colour on its sheet has no accent.
##
## The body is lit by a fill (design bible 12.89). The pass 610 grade: foes
## "sink into dark rooms", one "a dark smudge". Measured on every sheet, half of
## a foe's pixels sat at or under the value of its room's shadows once sunk. A
## foe's mid tones (not its outline, not its lights) are raised by a gain and a
## touch of the zone's own light, so the body stands a step above the room's
## dark and the outline still closes it. This is a tone curve on the foe's own
## paint: nothing is drawn round the figure, so it is not a rim light.

const SHADER := preload("res://shaders/foe_light.gdshader")
## How far a foe's colour is pulled toward its own grey.
const MUTE := 0.2
## How far pure black sinks toward the haze; the pull falls off with the square
## of the darkness, so a mid tone moves a little and a light hardly at all.
const SINK := 0.55
## The darks sink toward the haze at this share of its value: the hue of the
## room's shadows, but never lighter than them, so an outline stays an outline
## (a foe must not melt into its backdrop: the Bark Knight on the Boughs' green).
const DEEP := 0.6
## Rec. 601 luma, as the shader weighs it.
const LUMA := Vector3(0.299, 0.587, 0.114)

## The fill: the gain on a mid tone, and how much of the zone's light is added.
const FILL_GAIN := 0.4
const FILL_ADD := 0.05
## The lumas (as painted) the fill rises over and falls over: nothing under
## FILL_LO (an outline), the whole fill from FILL_FULL to FILL_HOLD, nothing
## past FILL_END (a light keeps its value).
const FILL_LO := 0.06
const FILL_FULL := 0.2
const FILL_HOLD := 0.3
const FILL_END := 0.7

## The falloff past the edge of an accent's band (degrees of hue) and above its
## two floors, as the shader has them.
const BAND_SOFT := 12.0
const FLOOR_SOFT := 0.12
## Each foe's accent, by its script's name: the hue (degrees) and the band's
## half width, the least saturation and value a pixel needs to count, and how
## far its saturation and value rise toward 1. Tuned by eye on each idle frame
## at 3x over its zone's dark. A foe not here has none: the Lantern Ghost is
## meant to be faint (bible 7), the Crystal Dwarf carries a `FoeGlow`, and the
## Bog Puffcap, the Bark Knight and the Spring Eel have no such colour drawn.
const ACCENTS := {
	"blinkhop": [35.0, 20.0, 0.55, 0.5, 0.8, 0.5],  # its horn
	"hornet": [40.0, 20.0, 0.6, 0.5, 0.7, 0.5],  # its bands
	"rot_dwarf": [5.0, 20.0, 0.4, 0.2, 0.8, 0.55],  # his cloth
	"grub_lump": [165.0, 25.0, 0.3, 0.4, 0.8, 0.5],  # its fungus spots
	"sap_spitter": [165.0, 30.0, 0.3, 0.5, 0.8, 0.5],  # its fungus eyes
	"iron_dwarf": [28.0, 18.0, 0.45, 0.42, 0.8, 0.45],  # the bronze of his plate's edges
	"minecart_rider": [5.0, 20.0, 0.6, 0.35, 0.8, 0.5],  # his gloves and the cart's bands
	"gear_bat": [40.0, 20.0, 0.6, 0.6, 0.8, 0.5],  # its gear
	"silt_adder": [5.0, 20.0, 0.55, 0.35, 0.8, 0.5],  # its bands
	"drowned_dwarf": [5.0, 20.0, 0.6, 0.22, 0.8, 0.65],  # his rusted straps
	"marsh_hag": [110.0, 35.0, 0.3, 0.5, 0.8, 0.5],  # her lure's light
	"leaf_mantis": [35.0, 20.0, 0.6, 0.5, 0.8, 0.5],  # its eye
	"seed_bomber": [5.0, 20.0, 0.6, 0.35, 0.7, 0.45],  # its husk
	"mothling": [345.0, 25.0, 0.5, 0.4, 0.7, 0.45],  # its wings
	"storm_harpy": [255.0, 20.0, 0.4, 0.25, 0.6, 0.35],  # her violet plumage (12.161)
	"thunder_beetle": [35.0, 20.0, 0.6, 0.55, 0.7, 0.45],  # its shell's seams
	"spire_sentinel": [20.0, 30.0, 0.6, 0.35, 0.8, 0.5],  # his gilding
	"shade_knight": [160.0, 30.0, 0.38, 0.5, 0.8, 0.5],  # the lights of his plate
	"clockwork_hound": [35.0, 20.0, 0.62, 0.5, 0.7, 0.45],  # its brass
	"meteor_slug": [8.0, 22.0, 0.6, 0.45, 0.7, 0.45],  # the fire in its shell
	"thane_vorrund": [308.0, 22.0, 0.55, 0.45, 0.5, 0.4],  # the ends of his stillglass: the rest of it is under the floors (12.293)
	"gloamweaver": [38.0, 14.0, 0.72, 0.6, 0.6, 0.5],  # her eyes; her lanterns are paler, and left alone
	"drowned_warden": [184.0, 14.0, 0.5, 0.5, 0.6, 0.4],  # the spring's light: his eyes and his chest lamp
	"hag_matriarch": [72.0, 10.0, 0.5, 0.66, 0.6, 0.6],  # the great wisp in her staff
}

## Each foe's key (design bible 12.149): a gamma on its painted value and a
## scale on its saturation, applied before the room's light, so every foe's
## body sits at the cast's median value and saturation. The pass 670 grade saw
## the foes "in three styles"; measured, they were painted in different keys
## (the Thunder Beetle dark and saturated, the Hornet light). Written by
## `tools/art/cast_key.py`, which a test reruns against the sheets. A gamma
## leaves black and full value in place: the outline stays, a light stays.
## A foe not here is already on the key, or kept off it (the tool says why).
const KEYS := {
	"blinkhop": [1.30, 1.00],  # value 0.54, saturation 0.47 as painted
	"bog_puffcap": [1.27, 1.15],  # value 0.51, saturation 0.29 as painted
	"drowned_dwarf": [0.79, 1.15],  # value 0.35, saturation 0.31 as painted
	"gear_bat": [1.27, 1.00],  # value 0.51, saturation 0.40 as painted
	"grub_lump": [1.20, 0.80],  # value 0.49, saturation 0.57 as painted
	"iron_dwarf": [0.75, 1.00],  # value 0.27, saturation 0.45 as painted
	"mothling": [1.25, 1.00],  # value 0.51, saturation 0.48 as painted
	"rot_dwarf": [0.75, 1.15],  # value 0.30, saturation 0.22 as painted
	"sap_spitter": [1.00, 0.80],  # value 0.38, saturation 0.62 as painted
	"spire_sentinel": [1.30, 1.15],  # value 0.58, saturation 0.20 as painted
}

## The painted guardians in their rooms' light (design bible 12.217). The pass 794 grade: "a
## pasted sticker against the storm". Their paint is the master palette at full strength, and
## its pale tones pass the mute and the fill untouched. Each has a key (as in KEYS: a gamma
## and a saturation scale), and the zone's light is cast on it: every tone, the pale ones too,
## is multiplied this far toward the light's own hue. A fourth number is the share of the sink
## it takes (`sink_share`), where the haze is the one color it must not turn.
const GUARDIANS := {
	"skyrend": [1.35, 0.8, 0.5],  # 0.85 while the storm was brown and its light took off some of the blue (12.268)
	"snapcrown": [1.25, 0.9, 0.35],
	"drowned_warden": [1.35, 1.45, 0.4],  # on a sheet, not in parts (12.219): the fill took his verdigris to mint
	"gloamweaver": [1.45, 1.7, 0.5],  # on a sheet (12.220): the fill took her dark body back to the fog's grey
	"bark_captain": [1.15, 1.25, 0.4, 0.12],  # on a sheet: his dark bark sank to the leaves' own green (bible 8)
	"thane_vorrund": [1.35, 1.3, 0.25, 0.4],  # on two sheets: the fill took his robe and his glass to the grey of his beard (12.293)
	"clockwork_alpha": [1.4, 1.0, 0.45, 0.3],  # on a sheet: the haze took his brass to one flat tan, his own paint was loud orange (12.240)
	"everbloom_core": [1.2, 1.3, 0.2, 0.2],  # in parts: the fill took its wine to milk and its crystal to grey (12.301)
	"everbloom_heart": [1.2, 1.3, 0.2, 0.2],  # the same eye, torn loose (12.302)
}

## The small foes whose sheets carry a light of their own (design bible 12.226): a lit back
## and a dark underside, painted in by the importer's "planes". The fill raises the darks and
## leaves the lights, so at full strength it takes that shape away again, and the mute greys
## it. Each takes this share of the fill and of the mute, and has no key.
const OWN_LIGHT := {
	"clockwork_hound": [0.7, 0.3],
	"hornet": [0.7, 0.3],
	"minecart_rider": [0.7, 0.3],
	"thunder_beetle": [0.9, 0.3],
}

## The light over a small foe (design bible 12.258). The grades of passes 833 and 834 saw
## small foes "sunk in the scene": each body was one even value from helm to boot. Its top
## is raised and its feet lowered, by height, on its own paint. A mid tone moves most, so
## an outline stays black and a light does not burn out. Nothing is drawn round the
## figure: it is not a rim light (12.5). Guardians have lights of their own, and take none.
const OVER_TOP := 0.6
const OVER_FEET := 0.12
## The share of it a zone's foes take, where not the whole. The Boughs' air is pale (12.112)
## and a foe there reads dark on light: lifting its helm would sink it into the sky.
const OVER_SHARE := {"boughs": 0.2}

const GUARDIANS_DIR := "res://scripts/bosses/"

static var _materials := {}


## The material a foe in `zone` rests in, or null where there is no zone (the
## gym, a bare test scene): then it draws as painted. A foe named by `foe` (its
## script's name) that has an accent gets the zone's material with its accent;
## every other foe of the zone shares one.
static func material_for(zone: String, foe := "", tall := 0.0, feet := 0.0) -> ShaderMaterial:
	if not Backdrop.ZONE_HAZE.has(zone):
		return null
	var who := foe if ACCENTS.has(foe) or KEYS.has(foe) or GUARDIANS.has(foe) or OWN_LIGHT.has(foe) else ""
	var key := "%s/%s/%d/%d" % [zone, who, roundi(tall), roundi(feet)]
	if not _materials.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		var deep := deep_for(zone)
		mat.set_shader_parameter("haze", Vector3(deep.r, deep.g, deep.b))
		mat.set_shader_parameter("mute", mute_for(who))
		mat.set_shader_parameter("sink", SINK * sink_share(who))
		mat.set_shader_parameter("band_soft", BAND_SOFT)
		mat.set_shader_parameter("floor_soft", FLOOR_SOFT)
		var tint := fill_tint(zone)
		mat.set_shader_parameter("fill", Vector2(FILL_GAIN, FILL_ADD) * fill_share(who))
		mat.set_shader_parameter("fill_tint", Vector3(tint.r, tint.g, tint.b))
		mat.set_shader_parameter("fill_band", Vector4(FILL_LO, FILL_FULL, FILL_HOLD, FILL_END))
		if tall > 0.0:
			mat.set_shader_parameter("over", Vector4(tall, feet, OVER_TOP * over_share(zone), OVER_FEET))
		if KEYS.has(who) or GUARDIANS.has(who):
			var k: Array = KEYS[who] if KEYS.has(who) else GUARDIANS[who]
			mat.set_shader_parameter("key", Vector2(k[0], k[1]))
		if GUARDIANS.has(who):
			var by := cast_for(zone, who)
			mat.set_shader_parameter("cast", Vector3(by.r, by.g, by.b))
		if ACCENTS.has(who):
			var a: Array = ACCENTS[who]
			mat.set_shader_parameter("accent", Vector4(a[0], a[1], a[2], a[3]))
			mat.set_shader_parameter("lift", Vector2(a[4], a[5]))
		_materials[key] = mat
	return _materials[key]


## The material `foe` rests in where it stands: its zone's, with the light over it reaching
## from its feet to its height (12.258). A guardian takes none; it is told by where its
## script is kept, as it joins the "boss" group only once it is ready.
static func material_of(foe: Enemy) -> ShaderMaterial:
	var script: Script = foe.get_script()
	var tall := 0.0 if script != null and script.resource_path.begins_with(GUARDIANS_DIR) else foe.body_size.y
	return material_for(zone_of(foe), id_of(foe), tall, tall * 0.5 if foe.body_centered else 0.0)


## The name a foe's accent is listed under: its script's file name.
static func id_of(foe: Node) -> String:
	var script: Script = foe.get_script()
	return script.resource_path.get_file().get_basename() if script != null else ""


## How much of an accent pixel `c` is for `foe`: 0 none, 1 the whole lift.
static func accent_at(c: Color, foe: String) -> float:
	if not ACCENTS.has(foe):
		return 0.0
	var a: Array = ACCENTS[foe]
	var d := absf(fposmod(c.h * 360.0 - a[0] + 180.0, 360.0) - 180.0)
	return ((1.0 - smoothstep(a[1], a[1] + BAND_SOFT, d))
		* smoothstep(a[2], a[2] + FLOOR_SOFT, c.s)
		* smoothstep(a[3], a[3] + FLOOR_SOFT, c.v))


## An accent pixel at its whole lift.
static func lifted(c: Color, foe: String) -> Color:
	if not ACCENTS.has(foe):
		return c
	var a: Array = ACCENTS[foe]
	return Color.from_hsv(c.h, c.s + (1.0 - c.s) * a[4], c.v + (1.0 - c.v) * a[5], c.a)


## The colour a foe's darks sink toward in `zone`: its haze at DEEP of its value.
static func deep_for(zone: String) -> Color:
	var haze: Color = Backdrop.ZONE_HAZE[zone]
	return Color(haze.r * DEEP, haze.g * DEEP, haze.b * DEEP)


static func luma(c: Color) -> float:
	return c.r * LUMA.x + c.g * LUMA.y + c.b * LUMA.z


## How far `foe` is muted, and how much of the fill it takes: the whole, unless its sheet
## carries its own light (OWN_LIGHT).
static func mute_for(foe: String) -> float:
	return MUTE * float(OWN_LIGHT[foe][1]) if OWN_LIGHT.has(foe) else MUTE


static func sink_share(foe: String) -> float:
	return float(GUARDIANS[foe][3]) if GUARDIANS.has(foe) and (GUARDIANS[foe] as Array).size() > 3 else 1.0


static func fill_share(foe: String) -> float:
	return float(OWN_LIGHT[foe][0]) if OWN_LIGHT.has(foe) else 1.0


## How far a tone of luma `g` sinks toward the haze.
static func sink_at(g: float) -> float:
	return SINK * (1.0 - g) * (1.0 - g)


## How much of the fill a tone painted at luma `g` takes: 0 none, 1 the whole.
static func fill_at(g: float) -> float:
	return smoothstep(FILL_LO, FILL_FULL, g) * (1.0 - smoothstep(FILL_HOLD, FILL_END, g))


## The colour of a zone's fill: its haze at full value, halfway to white, so a
## foe is lit in the hue of its room and keeps its own.
static func fill_tint(zone: String) -> Color:
	var haze: Color = Backdrop.ZONE_HAZE[zone]
	var top := maxf(haze.r, maxf(haze.g, haze.b))
	return Color(haze.r / top, haze.g / top, haze.b / top).lerp(Color.WHITE, 0.5)


## What a guardian's every tone is multiplied by in `zone`: its light's hue, as far as
## GUARDIANS says. White for every other foe.
static func cast_for(zone: String, foe: String) -> Color:
	if not GUARDIANS.has(foe):
		return Color.WHITE
	return Color.WHITE.lerp(fill_tint(zone), GUARDIANS[foe][2])


## What the shader makes of `c` in `zone`: the same sum, for the tests.
static func lit(c: Color, zone: String, foe := "") -> Color:
	if not Backdrop.ZONE_HAZE.has(zone):
		return c
	var k := keyed(c, foe)
	var g := luma(k)
	var grey := Color(g, g, g, c.a)
	var muted := k.lerp(grey, mute_for(foe))
	var out := muted.lerp(deep_for(zone), sink_at(g) * sink_share(foe))
	var f := fill_at(g) * fill_share(foe)
	var tint := fill_tint(zone)
	out = Color(minf(out.r * (1.0 + FILL_GAIN * f) + FILL_ADD * f * tint.r, 1.0),
		minf(out.g * (1.0 + FILL_GAIN * f) + FILL_ADD * f * tint.g, 1.0),
		minf(out.b * (1.0 + FILL_GAIN * f) + FILL_ADD * f * tint.b, 1.0))
	var by := cast_for(zone, foe)
	out = Color(out.r * by.r, out.g * by.g, out.b * by.b)
	var w := accent_at(c, foe)
	if w > 0.0:
		out = out.lerp(lifted(c, foe), w)
	out.a = c.a
	return out


static func over_share(zone: String) -> float:
	return float(OVER_SHARE.get(zone, 1.0))


## `c` as the light over a small foe leaves it, `up` of the way from its feet (0) to its
## height (1): the shader's last sum, for the tests.
static func under_light(c: Color, up: float, zone := "") -> Color:
	var k := 1.0 + lerpf(-OVER_FEET, OVER_TOP * over_share(zone), smoothstep(0.0, 1.0, up)) * (1.0 - luma(c))
	return Color(minf(c.r * k, 1.0), minf(c.g * k, 1.0), minf(c.b * k, 1.0), c.a)


## `c` on the cast's key for `foe` (KEYS): its value to the key's gamma, its
## saturation scaled. Unchanged for a foe with no key.
static func keyed(c: Color, foe: String) -> Color:
	if not KEYS.has(foe) and not GUARDIANS.has(foe):
		return c
	var k: Array = KEYS[foe] if KEYS.has(foe) else GUARDIANS[foe]
	return Color.from_hsv(c.h, minf(c.s * k[1], 1.0), pow(c.v, k[0]), c.a)


## The zone of the room `node` stands in, or "" outside any room.
static func zone_of(node: Node) -> String:
	var n := node.get_parent()
	while n != null:
		if n is Room:
			return (n as Room).zone
		n = n.get_parent()
	return ""
