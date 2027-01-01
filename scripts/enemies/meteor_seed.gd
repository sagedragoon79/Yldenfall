class_name MeteorSeed
extends Enemy
## What a corrupted foe of the Evercrown leaves when it dies (design bible 8.9): the
## shard of stillglass that was growing in it hangs in the air and swells for
## TELL seconds, then bursts in a ball of cyan light (CrystalBlast) that hurts
## anything inside it. Unparryable. Strike it first (a slash or a pogo) and it
## cracks harmlessly, so pressing on is safer than backing off. The Stillstone
## holds it still. The origin is the seed's centre.

const TELL := 0.7
const BURST_TIME := 0.18
const RADIUS := 30.0
const DAMAGE := 10
const SIZE := 10.0
const LIGHT := Color("b8fff4")
const CYAN := Color("4ae0d8")
const DEEP := Color("1a6a78")
const OUTLINE := Color("13101f")

## True once a blow cracked it before it could burst.
var cracked := false
var _hit := false


func _init() -> void:
	max_hp = 1
	gold_min = 0
	gold_max = 0
	xp = 0
	contact_damage = 0
	body_size = Vector2(SIZE, SIZE)
	body_centered = true
	uses_gravity = false
	launchable = false
	knockback = 0.0


func _ready() -> void:
	super._ready()
	# It hangs in the air: walls don't hold it, and it doesn't shove the player.
	collision_mask = 0
	z_index = 2
	set_state("tell")
	Sfx.play("swell", 0.1, -6.0)
	add_child(CrystalBlast.make(RADIUS, TELL, BURST_TIME, 10000.0, SIZE * 0.5))


## The ring the burst covers.
func burst_rect() -> Rect2:
	return Rect2(global_position - Vector2(RADIUS, RADIUS), Vector2(RADIUS, RADIUS) * 2.0)


func _physics_process(delta: float) -> void:
	if TimeStop.active():
		queue_redraw()
		return
	super._physics_process(delta)


func _think(_delta: float) -> void:
	velocity = Vector2.ZERO
	match state:
		"tell":
			if state_time >= TELL:
				set_state("burst")
				collision_layer = 0  # too late to crack it now
				Sfx.play("break")
				Feel.add_trauma(0.15)
		"burst":
			if not _hit:
				var p := player()
				# A circle, not the square around it.
				if p != null and not p.dead and _touches(p.body_rect()):
					_hit = p.receive_attack(DAMAGE, self, false) != ""
			if state_time >= BURST_TIME:
				dead = true
				queue_free()


func _touches(r: Rect2) -> bool:
	var nearest := Vector2(clampf(global_position.x, r.position.x, r.end.x), clampf(global_position.y, r.position.y, r.end.y))
	return nearest.distance_to(global_position) <= RADIUS


## A blow cracks it before it bursts: no gold, no light, no harm.
func die() -> void:
	if dead:
		return
	dead = true
	cracked = true
	collision_layer = 0
	var d := Dust.new()
	d.setup("hit")
	get_parent().add_child(d)
	d.global_position = global_position
	Sfx.play("guard")
	queue_free()


func _draw() -> void:
	if state == "burst":
		return
	TellMark.paint(self, shard_cells(clampf(state_time / TELL, 0.0, 1.0), flashing()))


## The shard at `t` of its tell, a cut stone in whole art pixels: a lit face, a shaded one
## and a dark contour. It grows and brightens to the burst, and never flickers (12.282).
static func shard_cells(t: float, struck := false) -> Array:
	var out: Array = []
	var art := TellStuff.ART
	var wide := snappedf(SIZE * 0.5 * (0.8 + 0.5 * t), art)
	var tall := snappedf(wide * 1.5, art)
	var lit := CYAN.lerp(LIGHT, 0.4 + 0.6 * t)
	var shade := DEEP.lerp(CYAN, 0.25 + 0.75 * t)
	if struck:
		lit = LIGHT
		shade = LIGHT
	var y := -tall
	while y < tall:
		var half := maxf(art, snappedf(wide * (1.0 - absf(y + art * 0.5) / tall), art))
		out.append([Rect2(-half - art, y, half * 2.0 + art * 2.0, art), OUTLINE])
		out.append([Rect2(-half, y, half, art), lit])
		out.append([Rect2(0.0, y, half, art), shade])
		# The ridge between the faces, and a glint high on the lit one.
		out.append([Rect2(-art, y, art, art), LIGHT])
		if absf(y + tall * 0.35) < art * 2.0 and half > art * 4.0:
			out.append([Rect2(-half + art, y, art * 2.0, art), Color.WHITE])
		y += art
	return out
