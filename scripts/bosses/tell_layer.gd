class_name TellLayer
extends Node2D
## Draws the outline of a blow to come behind the hero and the foes, so it never crosses his legs
## (pass 867, design bible 12.292). Standing water is drawn in front of them all and would dull the
## gold and mirror it, so in a flooded room only what stands behind the hero's own figure is drawn there,
## and the rest is drawn over the water. A child of whatever owns the blow, drawn in its space.

## Over the tide (`Tide`, z 1), and under a struck foe (`Enemy.STRUCK_Z`, 3).
const OVER_WATER_Z := 2
## How far past the hero's body his figure reaches: at rest, and with his cloak out behind him and his
## shield before him as he guards or moves. His hair is over him and his boots under him.
const REST := 7.0
const BACK := 21.0
const FRONT := 15.0
const OVER := 6.0
const UNDER := 2.0

## What is drawn now, as (rect, color), in the owner's space.
var parts := Callable()
## What is drawn over the water.
var over: Node2D
## The parts as they stand this frame, split once for the two layers that draw them: a line of spikes has
## thousands (pass 873).
var _now: Array = [[], []]
var _now_at := -1
## The parts last handed to each layer: the same array again is the same picture, and is not drawn again.
var _shown: Array = [null, null]


static func make(what: Callable) -> TellLayer:
	var l := TellLayer.new()
	l.parts = what
	return l


func _ready() -> void:
	z_as_relative = false
	z_index = TellMark.BEHIND
	over = Node2D.new()
	over.z_as_relative = false
	over.z_index = OVER_WATER_Z
	over.draw.connect(func() -> void: TellMark.paint(over, now()[1]))
	add_child(over)


func _process(_delta: float) -> void:
	var two := now()
	if not is_same(two[0], _shown[0]):
		queue_redraw()
	if not is_same(two[1], _shown[1]) and not (two[1].is_empty() and _shown[1] != null and _shown[1].is_empty()):
		over.queue_redraw()
	_shown = [two[0], two[1]]


func _draw() -> void:
	TellMark.paint(self, now()[0])


## `split()` for this frame, worked out once.
func now() -> Array:
	var f := Engine.get_process_frames()
	if f != _now_at:
		_now_at = f
		_now = split()
	return _now


## What is drawn behind the hero, and what over the water. Each part is in one of the two, once.
func split() -> Array:
	var all: Array = parts.call()
	var room := get_parent().get_parent() as Room
	if room == null or room.tide == null or room.tide.drained():
		return [all, []]
	var hero := get_tree().get_first_node_in_group("player") as Player
	if hero == null:
		return [[], all]
	var box := figure(hero)
	box.position -= global_position
	var behind := all.filter(func(p: Array) -> bool: return box.intersects(p[0]))
	return [behind, all.filter(func(p: Array) -> bool: return not box.intersects(p[0]))]


## The box the hero's drawn figure stands in now.
static func figure(hero: Player) -> Rect2:
	var out := hero.is_blocking or absf(hero.velocity.x) > 10.0
	var back := BACK if out else REST
	var front := FRONT if out else REST
	var right := hero.facing > 0
	return hero.body_rect().grow_individual(back if right else front, OVER, front if right else back, UNDER)
