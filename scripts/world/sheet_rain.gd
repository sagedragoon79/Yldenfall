class_name SheetRain
extends Node2D
## Trial (pass 498): Carillon's rain drawn from a PixelLab rain sheet instead of
## the code streak field in Motes, to weigh the two by eye. The sheet
## (assets/vfx/carillon_rain.png, 32 frames of 160x120 wind-slanted drops in three
## depths) is tiled screen-wide in two parallax layers at different scales, speeds
## and phases, so the 1 s loop and the 160 px tile never read as a repeat. It leans
## with the storm wind (the slant is baked, plus a slow horizontal drift) and thins
## to a drizzle once the Sky Spring is restored, matching Motes.SETTLES ("spring:sky").
##
## Whether Carillon uses this or the code rain is set in scenes by World: the trial
## flag --sheet-rain turns it on for a capture; SHIPPED holds the kept decision.

## The kept decision after the pass-498 trial: the PixelLab sheet is Carillon's rain.
## It reads as a driven storm with real depth, where the code streak field barely
## showed. The streak field (Motes zone "spires") stays as the fallback: set this
## false and World draws it again. --sheet-rain forces the sheet on for a capture.
const SHIPPED := true

const SHEET := "res://assets/vfx/carillon_rain.png"
const FRAME := Vector2i(160, 120)
const COLS := 6
const FRAMES := 32
const FPS := 30.0
const VIEW := Vector2(640, 360)

## The most a rain layer may cover what is behind it (design bible 12.71, pass 584).
## The rain falls in front of the play field, so every drop crosses the hero, the
## foes and their tells. At 0.85 the near layer was a screen of white dashes over the
## fight (the pass 580 grade: "noisy"); under this it is weather, and the figures
## keep the brightest marks in the room.
const MAX_ALPHA := 0.5

## Two layers: [scale, frame fps, phase (frames), alpha, wind drift px/s].
const LAYERS := [
	[2.0, 20.0, 16.0, 0.26, 10.0],   # far: big, slow, faint, drifts slowly
	[1.0, 30.0, 0.0, 0.46, 24.0],    # near: crisp, fast, drifts faster
]

## The storm comes in gusts and sheets (design bible 12.177, pass 700). The pass 695
## grade read the sky steps' rain as "uniform": one even field at one slant, the
## same at every moment. Now, every GUST_PERIOD seconds a gust swells and passes:
## the rain leans harder (the field is sheared by up to GUST_LEAN px across per px
## down, along its own slant), drives faster (GUST_DRIVE more wind) and fills in.
## Across the screen it falls in curtains (SHEET_*), heavier and lighter bands that
## travel with the wind, drawn as STRIP-wide columns of the sheet, each as strong
## as its curtain. Nothing is ever stronger than the layer's own alpha, so
## MAX_ALPHA still holds.
const GUST_PERIOD := 6.5
const GUST_LEAN := 0.14
const GUST_DRIVE := 2.0
## One curtain, from one heavy band to the next, world px.
const SHEET_WIDTH := 230.0
## The share of a layer's strength left between two curtains in the calm, and in
## a gust's height (the rain fills in as it blows).
const SHEET_FLOOR := 0.25
const GUST_FLOOR := 0.7
## How fast the curtains travel, world px/s, before the gust's drive.
const SHEET_SPEED := 30.0
## The width of one column of the sheet drawn at one strength, world px.
const STRIP := 16

## A guardian that aims calls `hush` on this group every frame (Skyrend's dive, pass 879, bible
## 12.304): the rain thins to HUSHED of itself over HUSH_TIME, and comes back as it stops asking.
const GROUP := "sheet_rain"
const HUSHED := 0.25
const HUSH_TIME := 0.15

var active := false
## How far the rain has thinned for a tell, 0 to 1, and whether one asked for it this frame.
var _hush := 0.0
var _asked := false
## How far each layer's field has slid with the wind, px (the gusts change its speed).
var _slip: Array[float] = [0.0, 0.0]
## How far the curtains have travelled, px.
var _sheet_x := 0.0
var _frames: Array[Texture2D] = []
var _t := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	z_index = 4
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_slice()


func set_active(on: bool) -> void:
	active = on
	_t = 0.0
	_slip = [0.0, 0.0]
	_sheet_x = 0.0
	queue_redraw()


## Thins the rain for this frame: a tell is being shown behind it.
func hush() -> void:
	_asked = true


## What a tell leaves of the rain's strength: 1 with none, HUSHED under one.
func hushed() -> float:
	return lerpf(1.0, HUSHED, _hush)


## How hard it rains now: 1.0 in the full storm, thinned to a drizzle once the Sky
## Spring breaks it (the same "spring:sky" flag that thins the code rain, Motes.SETTLES).
func density() -> float:
	return 0.35 if GameState.flag("spring:sky") else 1.0


## How far a gust has risen at time `t`: 0 in the calm, about 1 at its height. A
## slow swell every GUST_PERIOD seconds, sharpened so the calm outlasts the gust,
## with a flutter while it blows.
static func gust(t: float) -> float:
	var swell := pow(0.5 + 0.5 * sin(TAU * t / GUST_PERIOD), 3.0)
	return swell * (0.88 + 0.12 * sin(t * 5.3))


## How strong the rain falls at world x `x` once the curtains have travelled
## `travelled` px, with a gust at `g` (0 to 1): from the floor (SHEET_FLOOR, rising
## to GUST_FLOOR in a gust) to 1. Two widths of curtain beat against each other so
## no two bands look alike.
static func sheet(x: float, travelled: float, g: float) -> float:
	var u := (x + travelled) / SHEET_WIDTH
	var v := 0.6 * sin(TAU * u) + 0.4 * sin(TAU * u * 0.43 + 1.7)
	var heavy := smoothstep(-0.35, 0.65, v)
	return lerpf(lerpf(SHEET_FLOOR, GUST_FLOOR, g), 1.0, heavy)


## Cuts the sheet into its 32 frames once.
func _slice() -> void:
	var tex := load(SHEET) as Texture2D
	if tex == null:
		return
	var img := tex.get_image()
	for i in FRAMES:
		var cell := Vector2i(i % COLS, i / COLS) * FRAME
		var cut := img.get_region(Rect2i(cell, FRAME))
		_frames.append(ImageTexture.create_from_image(cut))


func _process(delta: float) -> void:
	if not active or _frames.is_empty():
		return
	_t += delta
	_hush = move_toward(_hush, 1.0 if _asked else 0.0, delta / HUSH_TIME)
	_asked = false
	var drive := 1.0 + GUST_DRIVE * gust(_t)
	for i in LAYERS.size():
		_slip[i] += delta * float(LAYERS[i][4]) * drive
	_sheet_x += delta * SHEET_SPEED * drive
	queue_redraw()


func _draw() -> void:
	if not active or _frames.is_empty():
		return
	var origin := _view_origin()
	var t := get_viewport().get_canvas_transform()
	var seen := get_viewport().get_visible_rect().size / t.get_scale()
	var dens := density() * hushed()
	var g := gust(_t)
	# The gust leans the whole field along its slant (down and to the left), about
	# the screen's middle row, so neither edge slides far.
	var lean := GUST_LEAN * g
	var mid := origin.y + seen.y * 0.5
	draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-lean, 1), Vector2(lean * mid, 0)))
	for li in LAYERS.size():
		var layer: Array = LAYERS[li]
		var scale: float = layer[0]
		var fps: float = layer[1]
		var phase: float = layer[2]
		var a: float = layer[3] * dens
		var frame: int = int(_t * fps + phase) % FRAMES
		var tex := _frames[frame]
		var tile := Vector2(FRAME) * scale
		# The field slides with the wind, wrapped by the tile width, so the far
		# layer's repeat seam is never still long enough to be seen.
		var slip := Vector2(fposmod(-_slip[li], tile.x), 0.0)
		# One spare column each side covers the lean.
		var cols := ceili(seen.x / tile.x) + 2
		var rows := ceili(seen.y / tile.y) + 1
		var strips := ceili(tile.x / STRIP)
		var src_w := float(FRAME.x) / strips
		for row in rows:
			for col in cols:
				var at := (origin + slip + Vector2(col, row) * tile).floor()
				at.x -= tile.x
				for k in strips:
					var x0 := at.x + k * STRIP
					var heavy := sheet(x0 + STRIP * 0.5, _sheet_x, g)
					draw_texture_rect_region(tex, Rect2(Vector2(x0, at.y), Vector2(STRIP, tile.y)),
						Rect2(k * src_w, 0.0, src_w, FRAME.y), Color(1, 1, 1, a * heavy))
	draw_set_transform_matrix(Transform2D.IDENTITY)


## The world position of the screen's top-left corner (as Motes computes it).
func _view_origin() -> Vector2:
	var t := get_viewport().get_canvas_transform()
	return -t.origin / t.get_scale()
