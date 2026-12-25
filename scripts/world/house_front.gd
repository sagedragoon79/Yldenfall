class_name HouseFront
extends Node2D
## A townsperson's house, painted (design bible 12.213). Until pass 791 all
## fourteen houses in six towns were one round-topped shed drawn in code, with a door
## shorter than the people beside it. Each is its own sheet now, packed by
## tools/art/house_fronts.py: a "lit" row, and in Amberlee a "dark" one, boarded up
## until the Heartwood Spring is restored and the townsfolk come home.
## Scenery only. The origin is the bottom center, on the floor.
##
## The sheet's flags say where its door and its lit panes are, in world pixels
## from the origin.

const LIT := Color("f0c02e")
## A window's light in the air: how far past the pane it reaches, and how strong.
const GLOW_PAST := 15.0
const GLOW := 0.2

## What the largest lit window throws outside: how far it clears the Haar's fog,
## and the pool it lays on the ground and on the people by it. Less than a lamp post's.
const CLEARS := 58.0
const POOL := 76.0
## Its share of a lamp's light: at the full strength a white coat by a window burnt out.
const SHARE := 0.45

## Which house: assets/sprites/house_<look>.
var look := ""
## The world flag that lights the windows ("" for always lit).
var lit_flag := ""
var _t := 0.0


func _ready() -> void:
	z_index = -2
	if Sheet.has_anim(sheet(), "dark"):
		lit_flag = "spring:heartwood"
	if lit():
		var w := LitWindow.new()
		w.position = window().get_center()
		add_child(w)


func sheet() -> String:
	return "house_" + look


func lit() -> bool:
	return lit_flag == "" or GameState.flag(lit_flag)


## The door's opening, and the panes, in world pixels from the origin.
func door() -> Rect2:
	return _rect(Sheet.flag(sheet(), "door", []))


func panes() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for p: Array in Sheet.flag(sheet(), "panes", []):
		out.append(_rect(p))
	return out


## The largest pane, which lights the street.
func window() -> Rect2:
	var best := Rect2()
	for p: Rect2 in panes():
		if p.get_area() > best.get_area():
			best = p
	return best


func _rect(a: Array) -> Rect2:
	return Rect2(a[0], a[1], a[2], a[3])


func _process(delta: float) -> void:
	if lit():
		_t += delta
		queue_redraw()


func _draw() -> void:
	Sheet.draw(self, sheet(), "lit" if lit() else "dark", 0)
	if not lit():
		return
	for p: Rect2 in panes():
		# Each window burns by its own fire.
		var t := _t + p.position.x
		var flicker := 0.85 + 0.15 * sin(t * 7.0) * sin(t * 3.1)
		SoftGlow.draw(self, p.get_center(), maxf(p.size.x, p.size.y) * 0.5 + GLOW_PAST, LIT, GLOW * flicker)


## A lit window as the fog (group "light") and RoomLight know it.
class LitWindow extends Node2D:
	var light_radius := CLEARS
	var glow_color := LIT
	var glow_radius := POOL
	var glow_share := SHARE

	func _ready() -> void:
		add_to_group("light")
		add_to_group(RoomLight.GROUP)
