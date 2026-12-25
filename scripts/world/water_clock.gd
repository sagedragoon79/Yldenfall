class_name WaterClock
extends Node2D
## The great water-clock of Thane Vorrund's throne hall (room prop `water_clock`,
## design bible 8.7 and 12.214): a glass column clasped in tarnished bronze under a
## stopped dial, full of flood-water since the day the king made his pact. While you
## fight him it drains with his life, so the hall's own clock shows how near
## the end is; once he is beaten it stands empty. Scenery only, painted
## (tools/art/doors_and_clock.py): the empty clock, and the same clock with its glass
## full, shown up to the waterline. The origin is the bottom center (it stands on the floor).

const SHEET := "water_clock"
const SURFACE := Color("b0e4dc")
const SURFACE_DARK := Color("2c7080")
const BUBBLE := Color("60b2b8")

const FLAG := "boss:thane_vorrund"
## How fast the shown level follows the real one (fraction per second).
const FOLLOW := 0.6

## The water level shown, 0 (empty) to 1 (full).
var level := 1.0
var _t := 0.0


func _ready() -> void:
	z_index = -2
	level = target_level()


## Full before the fight, his health fraction during it, empty once he is beaten.
func target_level() -> float:
	if GameState.flag(FLAG):
		return 0.0
	var b := get_tree().get_first_node_in_group("boss") if is_inside_tree() else null
	if b is ThaneVorrund and not (b as ThaneVorrund).is_queued_for_deletion():
		return (b as ThaneVorrund).health_fraction()
	return 1.0


func _process(delta: float) -> void:
	_t += delta
	level = move_toward(level, target_level(), FOLLOW * delta)
	queue_redraw()


## The glass, in world pixels from the origin.
func glass() -> Rect2:
	var g: Array = Sheet.flag(SHEET, "glass", [0, 0, 0, 0])
	return Rect2(g[0], g[1], g[2], g[3])


## The waterline's height above the foot of the glass, on the art's half-pixel grid.
func depth() -> float:
	return snappedf(glass().size.y * clampf(level, 0.0, 1.0), 0.5)


func _draw() -> void:
	Sheet.draw(self, SHEET, "empty", 0)
	var g := glass()
	var fill := depth()
	if fill <= 0.0:
		return
	var y := g.end.y - fill
	var at := (Vector2(g.position.x, y) - Sheet.dest_rect(SHEET).position) * 2.0
	Sheet.draw_part(self, SHEET, "full", 0, Rect2(at, Vector2(g.size.x, fill) * 2.0))
	# Bubbles climb the column, faster while it drains.
	var draining := level > target_level() + 0.001 or (level > 0.0 and level < 0.999)
	for i in 5:
		var up := fposmod(_t * (14.0 if draining else 4.0) + i * 23.0, g.size.y)
		if up < fill - 2.0:
			var x := g.get_center().x + snappedf(sin(_t * 1.5 + i * 2.1) * 2.0 + (i % 3 - 1) * 3.0, 0.5)
			draw_rect(Rect2(x, snappedf(g.end.y - up, 0.5) - 1.0, 1.0, 1.0), BUBBLE)
	if level < 0.999:
		# The surface, seen a little from above.
		draw_rect(Rect2(g.position.x, y, g.size.x, 0.5), SURFACE)
		draw_rect(Rect2(g.position.x + 1.0, y + 0.5, g.size.x - 2.0, 1.0), SURFACE_DARK)
		draw_rect(Rect2(g.position.x + 2.0, y + 1.5, g.size.x - 4.0, 0.5), SURFACE)
