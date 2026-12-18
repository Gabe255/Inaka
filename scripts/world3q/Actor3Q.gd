## A walking person in the three-quarter world: layered sprite + small feet collider (independent of sprite size).
## Origin = feet. Moves with acceleration so starts/stops are smooth, never slippery.
class_name Actor3Q
extends CharacterBody2D

const WALK := 118.0
const JOG := 200.0
const ACCEL := 1450.0
const FRICTION := 1800.0

var walk_speed := WALK
var spr: LayeredSprite
var want := Vector2.ZERO        # desired direction (0..1 length)
var jogging := false
var target = null               # Vector2 for tap-to-move / scripted walks
var sitting := false
var busy := false
var interaction_left := 0.0

func setup(look: CharacterAppearance) -> Actor3Q:
	spr = LayeredSprite.new()
	spr.sort_as_actor = true
	add_child(spr)
	spr.set_appearance(look)
	var col := CollisionShape2D.new()
	var sh := CapsuleShape2D.new()
	sh.radius = 9; sh.height = 26
	col.shape = sh
	col.rotation = PI / 2
	col.position = Vector2(0, -4)
	add_child(col)
	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	for k in 16:
		var a := TAU * k / 16.0
		pts.append(Vector2(cos(a) * 19, sin(a) * 5.5))
	shadow.polygon = pts
	shadow.color = Color(0.08, 0.06, 0.16, 0.22)
	add_child(shadow)
	move_child(shadow,0)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	return self

func steer() -> Vector2:
	if target != null:
		var d: Vector2 = target - global_position
		if d.length() < 6.0:
			target = null
			return Vector2.ZERO
		return d.normalized()
	return want.limit_length(1.0)

func _physics_process(delta: float) -> void:
	if interaction_left>0:
		interaction_left = maxf(0,interaction_left-delta)
		if interaction_left==0 and spr.anim=="interact": spr.play("idle")
	if sitting or busy:
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)
		return
	var dir := steer()
	var top := JOG if jogging else walk_speed
	if dir.length() > 0.05:
		velocity = velocity.move_toward(dir * top, ACCEL * delta)
		spr.face(LayeredSprite.dir_from_vector(dir, spr.dir))
	else:
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)
	var before := global_position
	move_and_slide()
	if target != null and get_slide_collision_count() > 0 and global_position.distance_to(before) < 0.3:
		target = null   # blocked: give up instead of grinding against a wall
	# Measure the actual slide, so a blocked character rests even with input held.
	var distance := global_position.distance_to(before)
	var sp := distance / delta
	if sp > 150.0:
		spr.play("jog")
		spr.speed_scale = 1.0
	elif sp > 12.0:
		spr.play("walk")
		spr.speed_scale = clampf(sp / WALK, 0.6, 1.2)
	elif spr.anim in ["walk", "jog"]:
		spr.speed_scale = 1.0
		spr.play("idle")
	# Keep the original stride length so a slower walk also slows the foot cycle.
	spr.travel(distance,JOG if spr.anim=="jog" else WALK)

func sit(on: bool) -> void:
	sitting = on
	spr.play("sit" if on else "idle")

func do_interact() -> void:
	spr.play("interact")
	interaction_left = 0.45
