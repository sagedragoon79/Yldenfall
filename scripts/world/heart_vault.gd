class_name HeartVault
extends Node2D
## The Everbloom's heart hangs in a chamber of three bays (room prop `heart_vault`, design bible
## 12.308): two stems as thick as the hero is wide stand on spread roots and part into the roots
## that run along the vault, and one of the three buds that hold the springs' light (HeartLight)
## hangs in each bay. The far vessels behind them fall back into a haze.
##
## The flowers light it. A shut bud lets a little light out (`SEEP`); an open one floods its own bay,
## on the air, on the stems and on the vault, and it all stands back with the bud while the Heart
## winds up a blow. So the chamber grows lighter as the fight goes the hero's way.
##
## Painted: `tools/art/heart_vault.py` packs it, each part with no light on it and its light alone.
## Scenery only. The origin is the floor at the chamber's middle, `AXIS` to the prop tile's right.
## The stems stand behind everything that is played; the vault's roots lie over the ceiling's own
## edge, which was a ruled line, and under every actor.

const ART: Texture2D = preload("res://assets/scenery/heart_vault.png")
const DENSITY := 2.0
const AXIS := 8
## World px: the picture's width, its two parts' heights, and how far over the floor each one's top lies.
const WIDE := 960.0
const STEMS := 288.0
const VAULT := 104.0
const VAULT_TOP := 316.0
## The chamber inside its walls, over the floor.
const ROOM := Vector2(928, 272)
## The bays part where the stems stand, from the middle (`heart_vault.STEMS`).
const PARTS: Array[float] = [-WIDE * 0.5, -139.0, 139.0, WIDE * 0.5]
## The haze between the stems and the far vessels: night-1's dark, and how much of it.
const HAZE := Color("1c1426")
const HAZE_SHARE := 0.5
## The light on the air round a flower: sky-2, as the Veins' is, how strong, how far, in how many steps.
const AIR := Color("2b5278")
const AIR_PEAK := 0.8
const AIR_REACH := Vector2i(138, 190)
const LEVELS := 14
const BLOCK := 2
## How much of its light a shut bud lets out, how strong the light on the flesh is at most, and how
## much of it all is left while a blow is coming.
const SEEP := 0.25
const ON_FLESH := 1.0
const HUSHED := 0.75
## Its light changes in this many steps.
const STEPS := 24.0

static var _air: ImageTexture

var vault: Node2D
var _levels: Array[float] = [SEEP, SEEP, SEEP]


func _ready() -> void:
	z_index = -2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vault = Node2D.new()
	vault.name = "Vault"
	vault.z_as_relative = false
	vault.z_index = 0
	vault.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vault.draw.connect(_draw_vault)
	add_child(vault)


func _process(_delta: float) -> void:
	var now := levels()
	if now != _levels:
		_levels = now
		queue_redraw()
		vault.queue_redraw()


## How strong the light in each bay is now, 0 to 1.
func levels() -> Array[float]:
	var out: Array[float] = [SEEP, SEEP, SEEP]
	for l: HeartLight in get_tree().get_nodes_in_group(HeartLight.GROUP):
		var i := bay(l.global_position.x - global_position.x - AXIS)
		out[i] = roundf(HeartVault.level(l.poured(), l.hushed()) * STEPS) / STEPS
	return out


## The light of a bud that has poured out `poured` of it and stands back by `hushed`.
static func level(poured: float, hushed: float) -> float:
	return lerpf(SEEP, 1.0, poured) * lerpf(1.0, HUSHED, hushed)


## Which bay lies `x` px from the chamber's middle.
static func bay(x: float) -> int:
	return 0 if x < PARTS[1] else (1 if x < PARTS[2] else 2)


## Bay `i`'s share of a picture whose top lies `top` over the floor: where it is drawn, from the origin.
static func part(i: int, top: float, tall: float) -> Rect2:
	return Rect2(AXIS + PARTS[i], -top, PARTS[i + 1] - PARTS[i], tall)


## Where in the texture `at` lies, in the row of pictures that starts `row` px down and is drawn from `top`.
static func cell(at: Rect2, top: float, row: float) -> Rect2:
	return Rect2((at.position - Vector2(AXIS - WIDE * 0.5, -top) + Vector2(0, row)) * DENSITY, at.size * DENSITY)


## The light on the air, `to` px from a flower's mouth: 0 to 1, in clean steps.
static func air(to: Vector2) -> float:
	var far := (to / Vector2(AIR_REACH)).length()
	return floorf(pow(maxf(0.0, 1.0 - far), 1.5) * LEVELS + 0.5) / LEVELS


static func air_texture() -> ImageTexture:
	if _air == null:
		var img := Image.create(AIR_REACH.x * 2, AIR_REACH.y * 2, false, Image.FORMAT_RGBA8)
		for y in range(0, img.get_height(), BLOCK):
			for x in range(0, img.get_width(), BLOCK):
				var a := air(Vector2(x + 1, y + 1) - Vector2(AIR_REACH))
				if a > 0.0:
					img.fill_rect(Rect2i(x, y, BLOCK, BLOCK), Color(1, 1, 1, a))
		_air = ImageTexture.create_from_image(img)
	return _air


## Where bay `i`'s flower has its mouth, from the origin (EvilHeart.begin hangs them).
static func mouth(i: int) -> Vector2:
	return Vector2(AXIS + ROOM.x * (0.3 * (i - 1)), HeartLight.MOUTH.y + 20.0 - ROOM.y)


func _draw() -> void:
	draw_rect(Rect2(AXIS - ROOM.x * 0.5, -ROOM.y, ROOM.x, ROOM.y), Color(HAZE, HAZE_SHARE))
	for i in 3:
		draw_texture(air_texture(), mouth(i) - Vector2(AIR_REACH), Color(AIR, AIR_PEAK * _levels[i]))
	_draw_part(self, STEMS, STEMS, 0.0)


func _draw_vault() -> void:
	_draw_part(vault, VAULT_TOP, VAULT, STEMS * 2.0)


func _draw_part(on: Node2D, top: float, tall: float, row: float) -> void:
	for i in 3:
		var at := part(i, top, tall)
		on.draw_texture_rect_region(ART, at, cell(at, top, row))
		on.draw_texture_rect_region(ART, at, cell(at, top, row + tall), Color(1, 1, 1, ON_FLESH * _levels[i]))
