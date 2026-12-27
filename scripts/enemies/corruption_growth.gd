class_name CorruptionGrowth
extends Node2D
## The stillglass grown through a corrupted foe of the Evercrown (design bible 8.9 and
## 12.236). Every species has its own growth, painted by `tools/art/glassgen.py` onto two
## sheets laid out as the foe's own: the shards, which stand behind the body, and the
## veins, chips and cast light that lie on it. The foe draws the shards itself, between
## its keyline and its body (`draw_shards`), and hands this node each frame it draws
## (`follow`), so the glass sits on the body in every pose, turned and squashed with it.
## It brightens on the Everbloom's heartbeat. A child of the Enemy.

## The stillglass's heartbeat (beats per second), shared with the Evercrown theme's tempo.
const BEAT := 1.25
## How bright the glass is between beats and at the top of one. There is no glow round
## it: a disc of light round each growth hid the body it grew from.
const REST := 0.88
const LIT := 1.15
## The shards are drawn in the foe's own light, which casts violet on them: this brings
## them back to the Everbloom's cyan. A foe with a cast of its own (`Enemy.corrupt_cast`)
## has that taken off them too, so the glass is one cyan in every foe.
const CYAN := Color(0.7, 1.3, 1.02)

## The frame the foe last drew, for the layer on its body.
var sheet := ""
var anim := ""
var frame := 0
var xform := Transform2D.IDENTITY
var alpha := 1.0

## Each foe's sheets once loaded: {its sheet: {"back", "front"}}, empty for a foe with none.
static var _sheets := {}

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta


## 0..1: a sharp beat that fades.
func pulse() -> float:
	var ph := fmod(_t * BEAT, 1.0)
	return maxf(0.0, 1.0 - ph * 4.0)


## What the glass is multiplied by now, at `a`.
func tint(a: float) -> Color:
	var k := lerpf(REST, LIT, pulse())
	return Color(k, k, k, a)


## Where the sheet that holds `part` ("back" or "front") of a foe's growth lies.
static func path_of(on: String, part: String) -> String:
	return "%s%s_glass_%s.png" % [Sheet.DIR, on, part]


## Whether the foe drawn from sheet `on` has a growth of its own.
static func grown(on: String) -> bool:
	return not sheets_of(on).is_empty()


static func sheets_of(on: String) -> Dictionary:
	if not _sheets.has(on):
		_sheets[on] = {}
		if ResourceLoader.exists(path_of(on, "back")) and ResourceLoader.exists(path_of(on, "front")):
			_sheets[on] = {"back": load(path_of(on, "back")), "front": load(path_of(on, "front"))}
	return _sheets[on]


## Draws the shards for frame `f` of `clip` on the foe, under the transform it has set.
func draw_shards(foe: CanvasItem, on: String, clip: String, f: int, a := 1.0) -> void:
	_draw_part(foe, on, clip, f, "back", tint(a) * glass_light(foe as Enemy))


## What the shards are multiplied by on `foe`, under its own cast.
static func glass_light(foe: Enemy) -> Color:
	if foe == null:
		return CYAN
	return CYAN * Enemy.CORRUPT_CAST / foe.corrupt_cast


## The foe has drawn frame `f` of `clip` under `by`, at `a`: what lies on the body goes with it.
func follow(on: String, clip: String, f: int, by: Transform2D, a := 1.0) -> void:
	sheet = on
	anim = clip
	frame = f
	xform = by
	alpha = a
	# It breaks up with the body it grew through.
	var foe := get_parent() as Enemy
	material = foe.material if foe != null and foe.dead else null
	queue_redraw()


func _draw() -> void:
	if sheet == "":
		return
	draw_set_transform_matrix(xform)
	_draw_part(self, sheet, anim, frame, "front", tint(alpha))


func _draw_part(ci: CanvasItem, on: String, clip: String, f: int, part: String, by: Color) -> void:
	if grown(on):
		ci.draw_texture_rect_region(sheets_of(on)[part], Sheet.dest_rect(on), Sheet.region(on, clip, f), by)
