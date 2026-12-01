class_name DamageNumber
extends Node2D
## A damage number (design bible 14, an option, off by default; pass 154): the
## damage a blow actually dealt pops up over what it struck, rises and fades.
## A foe's number is white, a heavy blow's (the finisher, a thrust, a Riposte)
## gold and twice the size, and the player's own losses are red (a poison
## tick's green, like the poisoned masks).
##
## Big enough to read in play (pass 654, bible 14): the pass 650 grade called the
## numbers small. A number draws at twice the font's size (a heavy blow's at three
## times), so its outline is two pixels thick too.
##
## After the impact, over the head (pass 686, bible 12.163): the pass 685 grade read
## the Spires hit frame as the hero, the spark, the beetle and the 2 piled in one
## 80 px spot. A number now stays hidden for its first `WAIT` of game time, so it is
## held through the hit-stop and the burst and the impact reads alone, and a foe's
## number stands on the foe's head (`over`), a little past it along the blow, not
## over its middle.
##
## The hero's own losses too (pass 687, bible 12.164): the pass 685 grade read the canopy
## bridge's hit frame as the red hero inside the mantis under a loud 24. His number stood
## 44 px over his feet, in his hair (the drawn hero tops out 47 px up), over the middle of
## the blow. It now stands over his drawn head (`Player.head_top`), past him along the
## knock, away from the foe that struck him; a tick of poison or a burn, which comes from
## no side, stands over the middle of his head.

const LIFE := 0.7
const RISE := 18.0
const FADE := 0.25
## Hidden for this long at the start of its life (game time, so a hit-stop holds it too):
## the burst's length (HitSpark.BURST_LIFE), so the number comes in as the burst goes.
const WAIT := 0.1
## A foe's number stands this far over the top of its box (its baseline; the outline is 2).
const CLEAR := 6.0
## And this far past the foe's middle along the blow, away from the hero and the smear.
const AHEAD := 8.0
const OUTLINE := Color(0.05, 0.04, 0.06)
const COLORS := {"hit": Color("ffffff"), "heavy": Color("ffd25a"), "hurt": Color("ff5a4a"), "poison": GameHud.POISONED}
## At the game's detail (pass 702, bible 12.179): the pass 700 grade called the canopy
## bridge's gold 14 chunky. Drawn in world pixels at three times the font, a heavy blow's
## number was 21 px of glyph in a 3 px black outline, as tall as the mantis it stood on.
## A number now draws in the half pixels every sprite is drawn in (GameCamera.DETAIL), so
## SIZES are in half pixels: a cut's glyph is 10.5 world px (3x the font), a heavy blow's
## 14 (4x), and the outline is OUTLINE_PX half pixels (1 world px), not a whole font texel.
const SIZES := {"hit": 33, "heavy": 44, "hurt": 33, "poison": 33}
const OUTLINE_PX := 2.0

var amount := 0
var kind := "hit"
## A colour of its own (a blow of fire, ice or lightning: DamageKind.COLORS).
var tint := Color(0, 0, 0, 0)
var _life := LIFE
var _drift := 0.0
## Numbers alternate a little left and right, so a flurry doesn't stack into one.
static var _side := 1.0


## Adds a number for `amount` to `parent` at global `at`, when the option is on.
## Returns it, or null when numbers are off (or there is nothing to show).
static func spawn(parent: Node, at: Vector2, amount_dealt: int, number_kind := "hit") -> DamageNumber:
	# Every blow that lands passes here, so boss practice counts them here.
	if amount_dealt > 0 and BossPractice.active():
		if number_kind in ["hit", "heavy"]:
			BossPractice.note("dealt", amount_dealt)
			BossPractice.note("landed")
		elif number_kind in ["hurt", "poison"]:
			BossPractice.note("taken", amount_dealt)
	if not Settings.damage_numbers or amount_dealt <= 0 or parent == null:
		return null
	var n := DamageNumber.new()
	n.amount = amount_dealt
	n.kind = number_kind
	_side = -_side
	n._drift = _side * 5.0
	parent.add_child(n)
	n.global_position = at
	return n


## Where a number goes: over the head of what was struck, whose middle is at `center_x`
## and whose top is at `top_y`, `AHEAD` along the blow `dir` (pass 686; a foe's box top,
## or the hero's drawn head, along his knock, since pass 687). No `dir`, no lean.
static func over(center_x: float, top_y: float, dir: Vector2) -> Vector2:
	return Vector2(center_x + signf(dir.x) * AHEAD, top_y - CLEAR)


## Whether it is drawn yet: not for its first `WAIT` (pass 686).
func shown() -> bool:
	return LIFE - _life >= WAIT


func _ready() -> void:
	z_index = 20
	scale = Vector2.ONE / GameCamera.DETAIL


func _process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	queue_redraw()


## How far it has risen: quick at first, settling (ease out). It rises once it shows.
func offset() -> Vector2:
	var t := clampf((LIFE - WAIT - _life) / (LIFE - WAIT), 0.0, 1.0)
	var k := 1.0 - (1.0 - t) * (1.0 - t)
	return Vector2(_drift * k, -RISE * k)


## The size it draws at: twice the font, a heavy blow's three times (SIZES).
func draw_size() -> int:
	return SIZES.get(kind, 22)


func _draw() -> void:
	if not shown():
		return
	var text := str(amount)
	var size := draw_size()
	var alpha := clampf(_life / FADE, 0.0, 1.0)
	var c: Color = tint if tint.a > 0.0 else COLORS.get(kind, Color.WHITE)
	c.a = alpha
	var o := OUTLINE
	o.a = alpha
	# The node is drawn at half scale, so its rise is doubled back into world pixels.
	var at := offset() * GameCamera.DETAIL + Vector2(-PixelFont.width(text, size) * 0.5, 0)
	PixelFont.draw(self, at, text, size, c, o, OUTLINE_PX)
