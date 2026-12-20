class_name Bee
extends Node2D
## Worker or soldier bee.
## Workers forage flowers during waves (nectar -> hive). Soldiers guard their
## hive and sting the first enemy that comes in range, then die.

const D := preload("res://scripts/game_data.gd")

var field: Node2D
var hive: Node2D
var role := "worker"            # "worker" or "soldier"
var state := "rest"
var hp := D.WORKER_HP
var mites := false
var carrying := 0.0
var target_flower: Node2D = null
var target_enemy: Node2D = null
var gather_left := 0.0
var orbit_angle := 0.0
var orbit_radius := 50.0
var orbit_speed := 1.6
var flap := 0.0
var dead := false


func _ready() -> void:
	orbit_angle = randf() * TAU
	orbit_radius = randf_range(42.0, 62.0) if role == "soldier" else randf_range(26.0, 40.0)
	orbit_speed = randf_range(1.2, 2.2) * (1 if randf() < 0.5 else -1)


func speed() -> float:
	var s := D.SOLDIER_SPEED if role == "soldier" else D.WORKER_SPEED
	return s * (0.6 if mites else 1.0)


func hurt(amount: float) -> void:
	if dead:
		return
	hp -= amount
	if hp <= 0.0:
		die(false)


func die(stung: bool) -> void:
	if dead:
		return
	dead = true
	if field:
		field.on_bee_died(self, stung)
	queue_free()


func _process(delta: float) -> void:
	flap += delta * 30.0
	if dead:
		return
	if hive == null or not is_instance_valid(hive) or not hive.alive:
		var h: Node2D = field.nearest_hive(position) if field else null
		if h == null:
			return
		hive = h
	if mites:
		hurt(D.VARROA_DRAIN * delta)
		if dead:
			return
	if role == "worker":
		_worker(delta)
	else:
		_soldier(delta)
	queue_redraw()


func _orbit(delta: float) -> void:
	orbit_angle += orbit_speed * delta
	var goal: Vector2 = hive.position + Vector2(cos(orbit_angle), sin(orbit_angle) * 0.55) * orbit_radius + Vector2(0, -10)
	position = position.move_toward(goal, speed() * delta)


func _worker(delta: float) -> void:
	var waving: bool = field.wave_active
	match state:
		"rest":
			_orbit(delta)
			if waving:
				target_flower = field.pick_flower(position)
				if target_flower:
					state = "to_flower"
		"to_flower":
			if not is_instance_valid(target_flower):
				state = "rest"
				return
			position = position.move_toward(target_flower.position + Vector2(0, -6), speed() * delta)
			if position.distance_to(target_flower.position + Vector2(0, -6)) < 2.0:
				state = "gather"
				gather_left = D.WORKER_GATHER_TIME
		"gather":
			gather_left -= delta
			position.x += sin(flap * 0.2) * 0.4
			if gather_left <= 0.0:
				carrying = target_flower.take() * D.NECTAR_PER_TRIP if is_instance_valid(target_flower) else 0.0
				if carrying > 0.0:
					field.on_foraged(target_flower)
				state = "to_hive"
		"to_hive":
			position = position.move_toward(hive.position, speed() * delta)
			if position.distance_to(hive.position) < 6.0:
				hive.nectar += carrying
				if carrying > 0.0 and field:
					field.on_nectar_delivered(hive, carrying)
				carrying = 0.0
				state = "rest"
				if waving:
					target_flower = field.pick_flower(position)
					state = "to_flower" if target_flower else "rest"
	if not waving and state != "rest" and state != "to_hive":
		state = "to_hive"


func _soldier(delta: float) -> void:
	if target_enemy != null and (not is_instance_valid(target_enemy) or target_enemy.dead):
		target_enemy = null
		state = "rest"
	if target_enemy == null:
		target_enemy = field.enemy_near(hive.position, D.SOLDIER_GUARD_RANGE, self)
		if target_enemy:
			state = "attack"
	if state == "attack" and target_enemy:
		position = position.move_toward(target_enemy.position, speed() * delta)
		if position.distance_to(target_enemy.position) < target_enemy.radius + 4.0:
			target_enemy.hit(D.SOLDIER_STING, self)
			die(true)
	else:
		_orbit(delta)


const TEX_BODY := preload("res://art/bees/worker_body.png")
var facing := 1.0
var _last_x := 0.0


func _draw() -> void:
	if absf(position.x - _last_x) > 0.05:
		facing = signf(position.x - _last_x)
	_last_x = position.x
	# Soldiers are the same honeybees: guard bees, a touch bigger and darker here
	# so you can tell them apart.
	var s := 0.19 if role == "worker" else 0.22
	var tint := Color(1, 1, 1) if role == "worker" else Color(0.92, 0.82, 0.74)
	if mites:
		tint = tint.lerp(Color(0.75, 0.55, 0.5), 0.35)
	var sz := TEX_BODY.get_size() * s
	# Ground shadow: bees fly, so it sits well below them.
	draw_set_transform(Vector2(3, 13), 0, Vector2(1, 0.5))
	draw_circle(Vector2.ZERO, sz.x * 0.3, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2(0, sin(flap * 0.35) * 1.2), 0, Vector2(facing, 1))
	draw_texture_rect(TEX_BODY, Rect2(-sz / 2, sz), false, tint)
	# Wings beat fast: a blurred stroke between the up and down positions,
	# plus the wing where it is now.
	var root := Vector2(sz.x * 0.08, -sz.y * 0.12)
	var beat := sin(flap * 2.2)
	for k in 2:
		var off := -0.35 * k
		for ghost in [-1.0, 1.0]:
			_wing(root, -2.2 + off + ghost * 0.75, sz.x * 0.5, Color(1, 1, 1, 0.12))
		_wing(root, -2.2 + off + beat * 0.75, sz.x * 0.5, Color(0.97, 0.98, 1, 0.6))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if carrying > 0.0:
		draw_circle(Vector2(-2 * facing, 5), 2.0, Color(1, 0.6, 0.1))
	if mites:
		draw_circle(Vector2(1, -2), 1.6, Color(0.55, 0.12, 0.05))
		draw_circle(Vector2(-3, 2), 1.4, Color(0.55, 0.12, 0.05))


## One wing: a thin ellipse from the thorax at angle `ang` (in the bee's own space).
func _wing(root: Vector2, ang: float, length: float, c: Color) -> void:
	var pts := PackedVector2Array()
	var dir := Vector2(cos(ang), sin(ang))
	var nrm := Vector2(-dir.y, dir.x)
	for i in 12:
		var t := TAU * i / 12.0
		pts.append(root + dir * (length * 0.5) * (1.0 + cos(t)) + nrm * (length * 0.22) * sin(t))
	draw_colored_polygon(pts, c)
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.45, 0.35, 0.25, c.a * 0.6), 0.6)
