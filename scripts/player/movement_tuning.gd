class_name MovementTuning
extends Resource
## Every movement number from the design bible (section 6), in px and seconds at
## the 640x360 internal resolution. Tests assert against these values.

@export_group("Ground")
@export var run_speed := 165.0
@export var ground_accel := 1800.0
@export var ground_decel := 2600.0
@export var turn_multiplier := 1.6
## Analog walk into run (pass 183, bible 6.1): a stick tilted up to walk_tilt
## walks at walk_fraction of run_speed, the speed climbs with the tilt from
## there, and from run_tilt on it is a full run. Keys and the d-pad always run.
@export var walk_fraction := 0.4
@export var walk_tilt := 0.45
@export var run_tilt := 0.9
## A stick reads up or down only this many degrees or more from level (pass
## 368, bible 6.1): a thumb pushing sideways drifts a little up or down, and a
## drift past the deadzone had made a running jump drop through a platform,
## a slash a pogo, and a run past a door walk in. Keys and the d-pad, digital,
## are always as pressed, diagonals too.
@export var stick_vertical_angle := 35.0

@export_group("Jump")
@export var jump_height := 72.0
@export var jump_time_to_apex := 0.36
@export var fall_gravity_multiplier := 1.6
@export var jump_cut_multiplier := 0.45
@export var apex_threshold := 40.0
@export var apex_gravity_multiplier := 0.5
@export var max_fall_speed := 520.0
@export var max_fast_fall_speed := 620.0
@export var air_accel := 1400.0
@export var air_decel := 900.0
@export var coyote_time := 0.10
@export var jump_buffer_time := 0.12
@export var corner_correction_px := 6
@export var ledge_correction_px := 4
## Pass 139: a dash or fall that clips the top edge of an opening with the
## head is nudged down into it, up to this many px.
@export var head_correction_px := 4

@export_group("Wall")
@export var wall_slide_speed := 90.0
@export var wall_stick_time := 0.08
@export var wall_jump_x := 220.0
@export var wall_jump_y := 380.0
@export var wall_climb_jump_x := 120.0
@export var wall_jump_lock := 0.10
@export var wall_climb_jump_lock := 0.06
@export var wall_jump_blend := 0.10
@export var wall_coyote_time := 0.08

@export_group("Double jump")
@export var double_jump_height := 48.0

@export_group("Feather Fall")
## Feather Fall (skill, bible 6.10): with the double jump spent, holding Jump
## while falling eases the fall to glide_fall_speed, braking at glide_brake.
## Air control is unchanged, so a glide carries you as far as you can steer.
@export var glide_fall_speed := 60.0
@export var glide_brake := 1500.0

@export_group("Dash")
@export var dash_speed := 380.0
@export var dash_time := 0.15
@export var dash_invuln := 0.10
@export var air_dash_charges := 1
@export var ground_dash_cooldown := 0.25
## A dash pressed while it can't go yet (on the cooldown, or in the air with
## no charge) is held this long and fires the frame it can.
@export var dash_buffer_time := 0.10
## A ground dash snaps to the floor from this far (px), so it follows a slope
## down instead of sailing off it; a ledge deeper than this still drops away.
@export var ground_dash_snap := 10.0

@export_group("Pogo and attacks")
@export var pogo_bounce := 380.0
@export var pogo_bounce_held := 420.0
## The hit-stop a pogo lands with (bible 6.6), so each bounce reads as a strike.
@export var pogo_hitstop := 0.045
## A bounce-pod's launch (High Boughs): about 9 tiles of rise.
@export var pod_bounce := 600.0
@export var slash_active := 0.10
@export var down_strike_active := 0.14
@export var attack_cooldown := 0.28
@export var slash_recoil := 120.0

@export_group("Swimming")
## Deep water (the Sunken Spring, bible 6.8): the body floats up toward the
## surface, sinks while Down is held, and each jump press is a stroke upward.
## With the head above water a jump press is a full jump out.
@export var swim_speed_multiplier := 0.7
@export var swim_float := 50.0
@export var swim_sink := 120.0
@export var swim_drag := 520.0
@export var swim_stroke := 230.0

@export_group("Wind")
## A wind current in the High Boughs (bible 6.9): in the air inside one, the run
## target is shifted by wind_speed along the wind, so you can't make headway
## against it, and the current bears you level (velocity.y eases to 0 at
## wind_drag once you stop rising). Hold Down to drop out of it.
@export var wind_speed := 200.0
@export var wind_drag := 2400.0

@export_group("Sap")
## Amber sap (bible 6.12, the Heartwood' pools and a Sap Spitter's puddles):
## standing in it, the run is held to sap_speed of its pace and a ground jump
## leaves at sap_jump of its speed (about half the height). Nothing else is
## slowed: the double jump, wall jump and dash are the way out.
@export var sap_speed := 0.5
@export var sap_jump := 0.72

@export_group("Ladders")
## Ladders (bible 6.11, the original's own way up): Up grabs one, Up and Down
## climb at ladder_speed with no gravity, Jump leaves with a full jump, and a
## ladder can't be grabbed again for ladder_regrab after you leave it.
@export var ladder_speed := 90.0
@export var ladder_snap := 240.0
@export var ladder_regrab := 0.25

@export_group("Crouch")
## The crouch (bible 6.15): Down held on the ground drops the body to
## crouch_height (px; standing it is 54), so a blow above that passes over. A
## crouch holds still and only turns; crouch_creep_speed is the creep a body
## pinned under a roof too low to stand in moves at, so it is never stuck.
@export var crouch_height := 26.0
@export var crouch_creep_speed := 40.0

@export_group("Damage")
@export var hurt_invuln := 0.8

@export_group("Feel lab")
## The feel lab (Sean, 2026-12-01): off in the game's own numbers, on in `feel_lab()`.
## Above 0, air steering closes this share of the gap to the wanted speed each second
## as a damp (quick at first, slow to the last of it) in place of air_accel.
@export var air_sharpness := 0.0
## Above 0, a reversal at a run plays a turn for this long; the hero keeps facing
## the way he ran for turn_flip of it. Looks only: the run itself never waits.
@export var turn_time := 0.0
@export var turn_flip := 0.0
## Above 0, letting go at a run plays a braced stop for this long, or until you move.
@export var skid_time := 0.0
## Above 0, a landing plays a bend for this long at its lightest, three times it at
## its heaviest.
@export var land_time := 0.0
## Above 0, the sword is put away this long after the last swing, block, parry or
## riposte, and the hero runs, jumps and stands with empty hands (Sean, 2026-12-01).
@export var sheathe_time := 0.0
## How long the sword takes from his back to his fist, and from his fist to his
## back (looks only: a swing never waits for the draw).
@export var draw_time := 0.0
@export var sheathe_move := 0.0
## Above 0, a wall he catches holds him still this long before the slide begins.
@export var wall_cling_time := 0.0
## On, a wall gives one jump: he can't jump from it again until he lands or jumps
## from another wall, and it gives no air moves back, so one wall is never a ladder.
@export var wall_jump_once := false
## Above 0, the slide eases out of that hold over this long (cling_ease).
@export var wall_cling_ease := 0.0
## On, the rise changes from heavy to light gravity inside the frame it crosses
## apex_threshold, and a fall is always the light one (Belmont's Curse's two arcs).
@export var two_arc := false
## Above 0, the upward speed through a floor door from below, in place of World.RISE_SPEED.
@export var door_rise := 0.0
## Multiplies a blow's upward throw on dry land.
@export var knock_lift := 1.0


## The feel lab's numbers: a second tuning to play beside the game's own (F8, or
## `--feel=lab`). Its shape: the ground answers at once, a held jump floats through
## a wide top, a fall is slow enough to aim in, and the air commits you. Its held
## jump is no lower than the game's, so every room is still climbable.
static func feel_lab() -> MovementTuning:
	var t := MovementTuning.new()
	t.ground_accel = 100000.0
	t.ground_decel = 100000.0
	t.turn_multiplier = 1.0
	# A tap is 48 px; held, the float carries it to about 75.
	t.jump_height = 48.0
	t.jump_time_to_apex = 0.21
	t.jump_cut_multiplier = 1.0
	t.apex_threshold = 215.0
	t.apex_gravity_multiplier = 0.28
	t.fall_gravity_multiplier = 0.3
	t.max_fall_speed = 560.0
	t.air_sharpness = 8.0
	t.coyote_time = 0.08
	# The launches set as speeds, raised to keep their heights under the heavier rise.
	t.wall_jump_y = 425.0
	# A wall jump throws him well clear whatever he holds, and the wall is spent.
	t.wall_jump_x = 270.0
	t.wall_climb_jump_x = 270.0
	t.wall_jump_lock = 0.16
	t.wall_climb_jump_lock = 0.16
	t.wall_cling_time = 0.22
	t.wall_jump_once = true
	# Sean, 2026-12-01: "pogo could have a bit more bounce" (it was 425 and 465).
	# And 2026-12-08: 15% more height (it was 480 and 525), about 56 px, 95 held.
	t.pogo_bounce = 513.5
	t.pogo_bounce_held = 586.0
	t.pod_bounce = 790.0
	t.door_rise = 614.0
	t.turn_time = 0.14
	t.turn_flip = 0.07
	t.skid_time = 0.16
	t.land_time = 0.07
	t.sheathe_time = 2.0
	t.draw_time = 0.07
	t.sheathe_move = 0.25
	return t


## The lab's second setting (Sean, 2026-12-08): feel_lab() with Belmont's Curse's
## snappier jump and its wall slide, which eases out of the catch into a slow creep.
## The wall jump, pogo, pod, door and knock-back speeds are raised so each still
## reaches the first setting's height under the heavier rise.
static func feel_lab_b() -> MovementTuning:
	var t := feel_lab()
	# A 630.11 px/s launch against 4110.70 px/s^2, written as a height and a time.
	t.jump_time_to_apex = 630.11 / 4110.70
	t.jump_height = 630.11 * t.jump_time_to_apex / 2.0
	t.two_arc = true
	t.apex_threshold = 294.05
	t.apex_gravity_multiplier = 0.2667
	t.fall_gravity_multiplier = 0.2667
	t.max_fall_speed = 640.0
	t.max_fast_fall_speed = 760.0
	t.wall_cling_time = 0.17
	t.wall_cling_ease = 0.33
	t.wall_slide_speed = 38.0
	t.wall_jump_y = 573.0
	t.pogo_bounce = 715.0
	t.pogo_bounce_held = 770.0
	t.pod_bounce = 1086.0
	t.door_rise = 900.0
	t.knock_lift = 1.375
	return t


## The way out of the catch, from 0 to 1: a Hermite curve with both tangents at 2,
## so it leaves the hold gently and arrives at the slide gently.
static func cling_ease(t: float) -> float:
	var u := clampf(t, 0.0, 1.0)
	return clampf(2.0 * u * u * u - 3.0 * u * u + 2.0 * u, 0.0, 1.0)


var gravity: float:
	get: return 2.0 * jump_height / (jump_time_to_apex * jump_time_to_apex)

var jump_velocity: float:
	get: return 2.0 * jump_height / jump_time_to_apex

var double_jump_velocity: float:
	get: return sqrt(2.0 * gravity * double_jump_height)


## The share of run_speed a stick tilted this far (0 to 1) asks for.
func speed_fraction(tilt: float) -> float:
	if tilt >= run_tilt:
		return 1.0
	if tilt <= walk_tilt:
		return walk_fraction
	return lerpf(walk_fraction, 1.0, (tilt - walk_tilt) / (run_tilt - walk_tilt))
