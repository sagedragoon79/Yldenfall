class_name KeyDoor
extends StaticBody2D
## A locked door (four tiles tall since pass 508, for the 2x hero). Walk into it holding the right key and it
## unlocks for good; without one it tells you what it needs. The key doors
## (design bible 3, "Key doors"), each with a mark of Yldenfall's own (pass 471:
## they had worn the card suits of the game this one began as): Copper (oak, an
## acorn; legend `J`), and, set by a `lock: x, y, kind` header line on a `J`,
## Silver (red lacquer, an Ylden leaf), Gold (blackened iron, the Reeve's crown),
## Thorn (elf-silver, a barbed thorn) and Glass (violet, a stillglass shard that
## glints). Key doors guard treasure, never the way on. "sky" is Vorrhallow's
## upper gate (pale shrine stone with a gold lightning glyph, legend `g`:
## Skyrend's Sky Key).
##
## Painted since pass 792 (design bible 12.214, tools/art/doors_and_clock.py): boards or
## slab, straps, a lock and a stone frame, with the mark on a plate of its own. The
## frame stands 5 px past the 16 px that block, on each side.

const SIZE := Vector2(16, 64)
const SHRINE := Color("c9c4d6")
const SKY := Color("b8a8ff")
## What each key is called in the game (pass 461): ids stay, names are the metal's.
const NAMES := {"copper": "Copper", "silver": "Silver", "gold": "Gold", "thorn": "Thorn", "glass": "Glass"}

## A key's name for the player: "copper" is "Copper".
static func label(kind: String) -> String:
	return String(NAMES.get(kind, kind.capitalize()))


## The key doors: their panel's color (the map marks a shut one in it) and their mark.
const DOORS := {
	"copper": {"panel": Color("8a5a34"), "mark": "acorn"},
	"silver": {"panel": Color("a8323e"), "mark": "leaf"},
	"gold": {"panel": Color("3a3848"), "mark": "crown"},
	"thorn": {"panel": Color("b8c4d8"), "mark": "thorn"},
	"glass": {"panel": Color("5a3a8a"), "mark": "shard"},
}

var kind := "copper"
var persist_id := ""

var _told := false


func _ready() -> void:
	collision_layer = Player.LAYER_WORLD
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = SIZE
	shape.shape = rect
	shape.position = Vector2(0, -SIZE.y * 0.5)
	add_child(shape)
	z_index = -1


func _physics_process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.dead:
		return
	if kind == "sky" or kind == "glass":
		queue_redraw()
	var touching := absf(p.global_position.x - global_position.x) < SIZE.x * 0.5 + 8.0 and absf(p.global_position.y - global_position.y) < 8.0
	if not touching:
		_told = false
		return
	if GameState.key_count(kind) > 0:
		open()
	elif not _told:
		_told = true
		GameState.toast.emit("A %s door. You need a %s Key." % [label(kind), label(kind)])
		Sfx.play("door_locked", 0.03)


func open() -> void:
	GameState.add_key(kind, -1)
	if persist_id != "":
		GameState.collect(persist_id)
	GameState.toast.emit("The %s Key turns." % label(kind))
	# The wards click, the bolt draws back, and a small chime (not the plain door creak).
	Sfx.play("key_turn", 0.03)
	var d := Dust.new()
	d.setup("debris")
	get_parent().add_child(d)
	d.global_position = global_position + Vector2(0, -SIZE.y * 0.5)
	queue_free()


func sheet() -> String:
	return "door_" + (kind if kind == "sky" or DOORS.has(kind) else "copper")


## The middle of the mark, in world pixels from the origin.
func mark_at() -> Vector2:
	var m: Array = Sheet.flag(sheet(), "mark", [0, 0])
	return Vector2(m[0], m[1])


func _draw() -> void:
	if kind == "sky":
		# The bolt breathes, faintly.
		Sheet.draw(self, sheet(), "shut", 0)
		var a := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
		SoftGlow.draw(self, mark_at(), 14.0, SKY, 0.15 + 0.2 * a)
		return
	Sheet.draw(self, sheet(), "shut", 0)
	if kind == "glass":
		# A glint that winks on the shard.
		var g := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005)
		var c := mark_at() + Vector2(-1.0, -2.0)
		draw_rect(Rect2(c - Vector2(0.5, 1.5), Vector2(1, 3)), Color(1, 1, 1, g))
		draw_rect(Rect2(c - Vector2(1.5, 0.5), Vector2(3, 1)), Color(1, 1, 1, g))
