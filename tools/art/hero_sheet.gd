extends Node2D
## Art review: every frame of the 128 px hero's clips with his sword drawn through the
## fist, one row per clip, so a fist point that slips off the hand shows at a glance.
## Usage: <godot> --path . res://tools/art/hero_sheet.tscn -- --out=OUT.png [--only=idle,walk] [--scale=3]

const CELL := Vector2(96, 84)
const FEET := Vector2(48, 74)


func _ready() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var kv := arg.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var only: PackedStringArray = String(args.get("only", "")).split(",", false)
	var k := float(args.get("scale", "3"))
	var name := PlayerVisual.HERO_SHEET
	var anims: Array = []
	for anim: String in Sheet.get_sheet(name).animations:
		if only.is_empty() or anim in only:
			anims.append(anim)
	var cols := 1
	for anim: String in anims:
		cols = maxi(cols, (Sheet.get_sheet(name).animations[anim].frames as Array).size())
	var size := Vector2i(int(CELL.x * cols), int(CELL.y * anims.size()))
	var view := SubViewport.new()
	view.size = Vector2i(Vector2(size) * k)
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.canvas_transform = Transform2D().scaled(Vector2(k, k))
	var stage := Frames.new()
	stage.anims = anims
	stage.sheet_name = name
	stage.size = Vector2(size)
	view.add_child(stage)
	add_child(view)
	for i in 6:
		await get_tree().process_frame
	view.get_texture().get_image().save_png(String(args.get("out", "user://hero_sheet.png")))
	get_tree().quit()


class Frames extends Node2D:
	var anims: Array = []
	var sheet_name := ""
	var size := Vector2.ZERO

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.36, 0.38, 0.42))
		for r in anims.size():
			var anim: String = anims[r]
			for f in (Sheet.get_sheet(sheet_name).animations[anim].frames as Array).size():
				var at := Vector2(f * CELL.x, r * CELL.y) + FEET
				draw_set_transform(at)
				Sheet.draw(self, sheet_name, anim, f)
				var info := Sheet.info(sheet_name, anim, f)
				if info.has("blade"):
					HeroSword.draw(self, Vector2(info.hand[0], info.hand[1]), deg_to_rad(float(info.blade)))
				draw_set_transform(Vector2.ZERO)
			PixelFont.draw(self, Vector2(3, r * CELL.y + 3), anim, 8, Color.WHITE)
