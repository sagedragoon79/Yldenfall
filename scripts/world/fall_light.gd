class_name FallLight
extends Node2D
## The light a fall throws on the stone near it (design bible 12.234), a source
## for RoomLight: cool where water breaks into foam, warm where honey pours.

var glow_color := Color.WHITE
var glow_radius := 90.0
## What share of a lamp's light it gives.
var glow_share := 0.6


func _init(at := Vector2.ZERO, color := Color.WHITE, radius := 90.0, share := 0.6) -> void:
	position = at
	glow_color = color
	glow_radius = radius
	glow_share = share
	add_to_group(RoomLight.GROUP)
