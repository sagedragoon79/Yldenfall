class_name CrystalSpike
extends Node2D
## One spike of a Crystal Dwarf's eruption: the floor glows where it will burst
## for WARN seconds, then a shard of stillglass stabs up for UP seconds and
## sinks again. It hurts anything standing over it while it is up, so a jump
## clears it. Unparryable. The origin is on the floor.

const WARN := 0.18
const UP := 0.45
const HEIGHT := 26.0
const WIDTH := 12.0
const DAMAGE := 12
const LIGHT := Color("f0a0f0")
const MID := Color("c050c8")
const OUTLINE := Color("13101f")
## A marked spike's sliver of light before it comes (pass 717).
const MARK := Color("fff0ff")
const MARK_HEIGHT := 6.0
## Each spike cracks up through the floor with a glassy ping (pass 246), so an
## eruption ticks along the floor toward you as the spikes rise.
## Two spikes that rise on the same frame (the Evil Heart's wave runs both ways)
## sound once.
const STAB_SOUND := "crystal_stab"

static var _stab_frame := -1

var delay := 0.0
## Marked on the ground from the moment it is cast, before its own warning (the
## Everbloom avatar's rain, pass 717), so a long line shows where it ends.
var marked := false
var _t := 0.0
var _hit := false


func _ready() -> void:
	z_index = 1


## How far up the spike stands now (0..1).
func rise() -> float:
	var t := _t - delay - WARN
	if t < 0.0:
		return 0.0
	if t < 0.06:
		return t / 0.06
	if t > UP - 0.12:
		return clampf((UP - t) / 0.12, 0.0, 1.0)
	return 1.0


func hit_rect() -> Rect2:
	var h := HEIGHT * rise()
	return Rect2(global_position - Vector2(WIDTH * 0.5, h), Vector2(WIDTH, h))


func _physics_process(delta: float) -> void:
	if TimeStop.active():
		return  # held still by the Stillstone
	var was := _t
	_t += delta
	if was < delay + WARN and _t >= delay + WARN and Engine.get_physics_frames() != _stab_frame:
		_stab_frame = Engine.get_physics_frames()
		Sfx.play(STAB_SOUND, 0.08, -6.0)
	if _t >= delay + WARN + UP:
		queue_free()
		return
	if not _hit and rise() > 0.5:
		var p := get_tree().get_first_node_in_group("player") as Player
		if p != null and not p.dead and hit_rect().intersects(p.body_rect()):
			_hit = p.receive_attack(DAMAGE, self, false) != ""
	queue_redraw()


func _draw() -> void:
	TellMark.paint(self, cells())


## How far to the side its tip leans: a few px, its own, so a line of them is no comb.
func lean() -> float:
	return snappedf((TellStuff.chance(int(global_position.x)) - 0.5) * 5.0, TellStuff.ART)


## What is drawn of it now, as (rect, colour): cut glass in whole art pixels, with no disc of
## light behind it (pass 857, bible 12.282).
func cells() -> Array:
	var w := WIDTH * 0.5
	if _t < delay:
		if not marked:
			return []
		# A sliver of pale light standing out of the ground where it will come,
		# over a dark seam, so it reads on the Evercrown's own magenta floor.
		var k := 0.5 + 0.5 * sin(_t * 18.0 + delay * 9.0)
		var out: Array = [
			[Rect2(-w - 1.0, -2.0, WIDTH + 2.0, 3.0), Color(OUTLINE, 0.85)],
			[Rect2(-w, -1.0, WIDTH, 1.0), Color(MARK, 0.7 + 0.3 * k)]]
		out.append_array(TellStuff.shard_parts(0.0, -1.0, MARK_HEIGHT + 2.0 * k, 4.0, 0.0, Color(MARK, 0.75 + 0.25 * k)))
		return out
	if _t < delay + WARN:
		# The warning: the floor glows and cracks where it will burst.
		var k := (_t - delay) / WARN
		return [[Rect2(-w, -1.5, WIDTH, 1.5), Color(LIGHT, 0.4 + 0.5 * k)], [Rect2(-1.0, -3.0, 2.0, 3.0), Color(LIGHT, k)]]
	if rise() * HEIGHT <= 0.5:
		return []
	# It comes up whole out of the ground, with a smaller splinter at its foot.
	var side := 1.0 if lean() <= 0.0 else -1.0
	var out := TellStuff.shard_parts(side * w * 0.55, 0.0, HEIGHT * 0.4, 4.0, side * 1.5, LIGHT, rise())
	out.append_array(TellStuff.shard_parts(0.0, 0.0, HEIGHT, WIDTH - 2.0, lean(), LIGHT.lerp(MID, 0.45), rise()))
	return out
