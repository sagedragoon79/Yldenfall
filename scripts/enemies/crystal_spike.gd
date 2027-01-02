class_name CrystalSpike
extends Node2D
## One spike of a Crystal Dwarf's eruption: its own outline stands in the tell's gold
## where it will burst (bible 12.291), then a shard of stillglass stabs up for UP seconds
## and sinks again. It hurts anything standing over it while it is up, so a jump
## clears it. Unparryable. The origin is on the floor.

const WARN := 0.18
const UP := 0.45
const HEIGHT := 26.0
const WIDTH := 12.0
const DAMAGE := 12
## Its warning's halo: how far each step stands past the outline (px) and its alpha, the height of a row, and how
## much of its height is lit from the first frame.
const HALO: Array[Vector2] = [Vector2(14, 0.045), Vector2(11, 0.06), Vector2(8, 0.075), Vector2(5, 0.09), Vector2(2, 0.11)]
const HALO_ROW := 2.0
const HALO_FIRST := 0.35
## Its warning's light climbs in this many steps, and the warning is built again only at a step: the avatar lays
## up to 26 at once (pass 874).
const WARN_STEPS := 24
const LIGHT := Color("f0a0f0")
const MID := Color("c050c8")
const OUTLINE := Color("13101f")
## Each spike cracks up through the floor with a glassy ping (pass 246), so an
## eruption ticks along the floor toward you as the spikes rise.
## Two spikes that rise on the same frame (the Evil Heart's wave runs both ways)
## sound once.
const STAB_SOUND := "crystal_stab"

static var _stab_frame := -1

var delay := 0.0
## Marked from the moment it is cast, before its own warning (the Everbloom avatar's rain,
## pass 717), so a long line shows where it ends.
var marked := false
## How long its caster has shown it already (s), so its light climbs on from where it was.
var told := 0.0
var _t := 0.0
var _hit := false
var _told_cells: Array = []
var _told_key := Vector2(-1.0, 0.0)


func _ready() -> void:
	z_index = 1
	# Its warning stands behind the hero, and the spike itself comes up over him (bible 12.292).
	add_child(TellLayer.make(warning))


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
	if not waiting():
		queue_redraw()


func _draw() -> void:
	if not waiting():
		TellMark.paint(self, cells())


## How far to the side its tip leans: a few px, its own, so a line of them is no comb.
static func lean_at(at: float) -> float:
	return snappedf((TellStuff.chance(int(at)) - 0.5) * 5.0, TellStuff.ART)


func lean() -> float:
	return lean_at(global_position.x)


## How much of its warning has gone, `t` seconds after it was cast.
static func burnt(t: float, told_for: float, wait: float) -> float:
	return clampf((told_for + t) / (told_for + wait + WARN), 0.0, 1.0)


## The outline of the spike that will stand at world x `at`, drawn at `x`, `k` of its warning gone.
static func outline(at: float, x: float, k: float) -> Array:
	return TellStuff.shard_outline_parts(x, 0.0, HEIGHT, WIDTH - 2.0, lean_at(at), k)


## The floor it will burst from, heaving at its foot (pass 874, bible 12.299), and the stones it throws up into
## the spike's own shape.
static func heave(at: float, x: float, k: float, zone: String) -> Array:
	return TellStuff.heave_parts(x, 0.0, k, zone, int(at), HEIGHT * 0.7)


## The zone whose floor a node of a room stands on.
static func zone_of(n: Node) -> String:
	var room := n.get_parent() as Room
	return room.zone if room != null else ""


## The light its gold throws on the dark behind it (bible 12.298): HALO soft steps past the outline's own shape,
## drawn first, so the outline stays empty and no wider than the spike. It climbs as the gold does.
static func halo(at: float, x: float, k: float) -> Array:
	var out: Array = []
	var lit := HEIGHT * lerpf(HALO_FIRST, 1.0, clampf(k, 0.0, 1.0))
	var rows := ceili(HEIGHT / HALO_ROW)
	for step: Vector2 in HALO:
		for r in range(-int(step.x / HALO_ROW), rows):
			var up := HEIGHT - (r + 1) * HALO_ROW
			if up > lit + step.x:
				continue
			var s := clampf(float(r) / rows, 0.0, 1.0)
			var half := (WIDTH * 0.5 - 1.0) * minf(1.0, s * 1.5) + step.x * clampf(float(r + step.x / HALO_ROW + 1) / 4.0, 0.3, 1.0)
			out.append([Rect2(roundf(x + lean_at(at) * (1.0 - s) - half), -up - HALO_ROW, roundf(half * 2.0), HALO_ROW),
				Color(TellMark.GOLD, step.y * lerpf(0.6, 1.0, k))])
	return out


func waiting() -> bool:
	return _t < delay + WARN


## Its warning as it stands now; nothing once it stabs.
func warning() -> Array:
	return cells() if waiting() else []


## What is drawn of it now, as (rect, colour): cut glass in whole art pixels, with no disc of
## light behind it (pass 857, bible 12.282).
func cells() -> Array:
	var w := WIDTH * 0.5
	if waiting():
		if _t < delay and not marked:
			return []
		var k := burnt(_t, told, delay)
		var key := Vector2(floorf(k * WARN_STEPS), global_position.x)
		if key != _told_key:
			_told_key = key
			k = key.x / WARN_STEPS
			_told_cells = halo(global_position.x, 0.0, k) + outline(global_position.x, 0.0, k) + heave(global_position.x, 0.0, k, zone_of(self))
		return _told_cells
	if rise() * HEIGHT <= 0.5:
		return []
	# It comes up whole out of the ground, with a smaller splinter at its foot.
	var side := 1.0 if lean() <= 0.0 else -1.0
	var out := TellStuff.shard_parts(side * w * 0.55, 0.0, HEIGHT * 0.4, 4.0, side * 1.5, LIGHT, rise())
	out.append_array(TellStuff.shard_parts(0.0, 0.0, HEIGHT, WIDTH - 2.0, lean(), LIGHT.lerp(MID, 0.45), rise()))
	return out
