class_name HitStuff
extends RefCounted
## What a foe is made of, and what a blow throws out of it (design bible 12.283, pass 858).
## Every foe threw one amber spike, whatever it was, and the grades of passes 855 to 857 lost the
## amber ones in it. Brass throws straight sparks now, bark splinters, stone lumps, glass shards,
## and a soft body the torn spike of 12.271. Where the foe's own paint is warm the force is cold
## silver, or for bark the pale sapwood under it (`HitSpark.tones_for`).
##
## The pieces stay within the ray they are cut from (`HitSpark.burst_rays`), so the burst's
## place, reach and clear room are one rule for all of them.

const SOFT := "soft"
const METAL := "metal"
const WOOD := "wood"
const STONE := "stone"
const GLASS := "glass"

## Every foe and guardian, by its script's name.
const OF := {
	"bark_knight": WOOD, "blinkhop": SOFT, "bog_puffcap": SOFT, "clockwork_hound": METAL,
	"crystal_dwarf": GLASS, "drowned_dwarf": SOFT, "gear_bat": METAL, "grub_lump": SOFT,
	"hornet": SOFT, "iron_dwarf": METAL, "lantern_ghost": SOFT, "leaf_mantis": SOFT,
	"marsh_hag": SOFT, "meteor_seed": GLASS, "meteor_slug": STONE, "minecart_rider": METAL,
	"mothling": SOFT, "rot_dwarf": SOFT, "sap_spitter": WOOD, "seed_bomber": WOOD,
	"shade_knight": METAL, "silt_adder": SOFT, "spire_sentinel": STONE, "spring_eel": SOFT,
	"storm_harpy": SOFT, "thunder_beetle": SOFT,
	"bark_captain": WOOD, "clockwork_alpha": METAL, "drowned_warden": STONE, "durgan": METAL,
	"everbloom_avatar": GLASS, "everbloom_core": GLASS, "everbloom_heart": GLASS, "foreman": STONE,
	"gloamweaver": SOFT, "haar_wyrm": SOFT, "hag_matriarch": SOFT, "likeness": GLASS,
	"skyrend": SOFT, "snapcrown": SOFT, "thane_vorrund": METAL,
}

## Sparks off metal: [from, to (along the ray), turn off it (radians), half width]. A spark is
## thin at its tail and widest near its head. The first few are the large ray's, `SIDE` the small ones'.
const SPARKS := [[0.0, 0.62, 0.0, 0.3], [0.7, 1.04, 0.0, 0.2], [0.3, 0.86, 0.2, 0.2], [0.34, 0.76, -0.22, 0.22]]
const SPARKS_SIDE := [[0.1, 0.66, 0.0, 0.44], [0.8, 1.08, 0.0, 0.3]]
## A splinter's outline: [along, across], split at its end. Then the slivers broken off it:
## [along, across, length along the ray, turn].
const SPLINTER := [[0.0, -0.3], [0.1, -0.72], [0.56, -0.5], [0.96, -0.12], [0.66, 0.0], [0.8, 0.42], [0.46, 0.56], [0.06, 0.66], [0.12, 0.1]]
const SLIVERS := [[0.86, 0.95, 0.24, 0.5], [0.52, -1.25, 0.26, -0.42]]
## Lumps of stone: [along, across, size], and a lump's five corners at size 1.
const LUMPS := [[0.1, -0.1, 0.92], [0.36, 0.34, 0.68], [0.55, -0.5, 0.54], [0.76, 0.16, 0.42], [0.97, -0.24, 0.3]]
const LUMPS_SIDE := [[0.5, 0.0, 1.3], [0.95, 0.3, 0.8]]
const LUMP := [[-0.95, 0.1], [-0.35, -0.85], [0.6, -0.7], [1.0, 0.15], [0.1, 0.8]]
## Shards of glass: [from, to, across, turn, half width].
const SHARDS := [[0.0, 0.46, -0.1, 0.07, 0.62], [0.36, 0.8, 0.5, 0.12, 0.42], [0.42, 0.74, -0.7, -0.16, 0.36], [0.8, 1.04, 0.0, -0.05, 0.26]]
const SHARDS_SIDE := [[0.1, 0.9, 0.0, 0.0, 0.9]]


## What the thing a blade struck is made of: a foe by its script's name, a guardian's piece by
## its guardian's. Anything else is soft.
static func of(struck: Node) -> String:
	return OF.get(FoeLight.id_of(body(struck)), SOFT)


## The foe a struck thing belongs to: itself, or the guardian that moves it.
static func body(struck: Node) -> Node:
	var piece := struck as BossSegment
	return piece.boss if piece != null and piece.boss != null else struck


## What one ray of the burst is drawn as: [outline, hot] pairs, `hot` for a piece in the light tone.
## `large` is the one ray that goes straight along the blow. Empty for a soft body: its ray is
## the torn spike (`HitSpark.torn`).
static func pieces(stuff: String, from: Vector2, to: Vector2, half: float, large: bool) -> Array:
	var ray := to - from
	var v := ray.normalized()
	var n := Vector2(-v.y, v.x) * half
	var out := []
	match stuff:
		METAL:
			for s: Array in (SPARKS if large else SPARKS_SIDE):
				var way := ray.rotated(s[2])
				var a := from + way * float(s[0])
				var b := from + way * float(s[1])
				out.append([_spark(a, b, half * float(s[3])), false])
				out.append([_spark(a.lerp(b, 0.45), b, half * float(s[3]) * 0.5), true])
		WOOD:
			var body_of := PackedVector2Array()
			for p: Array in SPLINTER:
				body_of.append(from + ray * float(p[0]) + n * float(p[1]))
			out.append([body_of, false])
			var grain := PackedVector2Array([from + ray * 0.14 - n * 0.4, from + ray * 0.86 - n * 0.16, from + ray * 0.5 - n * 0.02])
			out.append([grain, true])
			for s: Array in (SLIVERS if large else []):
				var at := from + ray * float(s[0]) + n * float(s[1])
				var way := ray.rotated(s[3]) * float(s[2]) * 0.5
				out.append([_spark(at - way, at + way, half * 0.24), false])
		STONE:
			for s: Array in (LUMPS if large else LUMPS_SIDE):
				var at := from + ray * float(s[0]) + n * float(s[1])
				var r := half * float(s[2])
				var turn := v.angle() + float(s[0]) * 5.0
				out.append([lump(at, r, turn), false])
				# Its lit face is the upper one, whichever way it is thrown.
				out.append([lump(at - Vector2(0, r * 0.28), r * 0.5, turn), true])
		GLASS:
			for s: Array in (SHARDS if large else SHARDS_SIDE):
				var way := v.rotated(s[3])
				var a := from + ray * float(s[0]) + n * float(s[2])
				var b := a + way * ray.length() * (float(s[1]) - float(s[0]))
				var across := Vector2(-way.y, way.x) * half * float(s[4])
				var wide := a.lerp(b, 0.3)
				out.append([PackedVector2Array([a, wide - across, b, wide + across]), false])
				out.append([PackedVector2Array([a, wide - across, b]), true])
	return out


## A straight spark: a thin tail at `a`, widest three quarters on, a point at `b`.
static func _spark(a: Vector2, b: Vector2, half: float) -> PackedVector2Array:
	var n := (b - a).normalized().orthogonal() * half
	var head := a.lerp(b, 0.74)
	return PackedVector2Array([a, head - n, b, head + n])


## A lump of stone at `at`, `r` across each way.
static func lump(at: Vector2, r: float, turn: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in LUMP:
		out.append(at + Vector2(p[0], p[1]).rotated(turn) * r)
	return out


## One chip in the air (`HitChips`), pointing along `way`, `k` of its full size: a filing, a long
## splinter, a lump, a shard, or the plain kite of a soft body.
static func chip(stuff: String, at: Vector2, way: Vector2, k: float) -> PackedVector2Array:
	match stuff:
		METAL:
			return _spark(at - way * 4.5 * k, at + way * 4.5 * k, 1.0 * k)
		WOOD:
			return _spark(at - way * 6.5 * k, at + way * 6.5 * k, 1.6 * k)
		STONE:
			return lump(at, 3.2 * k, way.angle())
		GLASS:
			var across := way.orthogonal() * 2.4 * k
			return PackedVector2Array([at + way * 6.0 * k, at - way * 3.0 * k + across, at - way * 1.5 * k - across])
	return HitChips.splinter(at, way, k)
