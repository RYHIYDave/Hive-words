class_name Tower
extends Node2D
## Wax Cannon: the prototype's one special tower, earned by 7+ letter words.
## More long words level it up.

const D := preload("res://scripts/game_data.gd")

var field: Node2D
var hive: Node2D
var level := 1
var cooldown := 0.0
var aim := Vector2.RIGHT
var recoil := 0.0


func damage() -> float:
	return D.TOWER_DAMAGE + (level - 1) * D.TOWER_DAMAGE_PER_LEVEL


func _process(delta: float) -> void:
	recoil = maxf(recoil - delta * 4.0, 0.0)
	queue_redraw()
	if hive == null or not is_instance_valid(hive) or not hive.alive:
		return
	cooldown -= delta
	if cooldown > 0.0 or not field.wave_active:
		return
	var e: Node2D = field.enemy_near(position, D.TOWER_RANGE, null)
	if e == null:
		return
	aim = (e.position - position).normalized()
	cooldown = D.TOWER_FIRE_INTERVAL
	recoil = 1.0
	field.fire_wax(position + aim * 16.0, e, damage())


func _draw() -> void:
	var alive_hive: bool = hive != null and is_instance_valid(hive) and hive.alive
	draw_set_transform(Vector2(0, 12), 0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 16, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# Hexagonal wax base
	var pts := PackedVector2Array()
	for i in 6:
		var a := TAU * i / 6.0 + PI / 6.0
		pts.append(Vector2(cos(a) * 14.0, sin(a) * 7.0))
	var wax := Color(0.98, 0.86, 0.45) if alive_hive else Color(0.6, 0.55, 0.45)
	# Extruded side so the base reads as a short wax pillar.
	var side := PackedVector2Array()
	for p in pts:
		side.append(p + Vector2(0, 9))
	for i in 6:
		var j := (i + 1) % 6
		if pts[i].y + pts[j].y > 0.0:
			draw_colored_polygon(PackedVector2Array([pts[i], pts[j], side[j], side[i]]), wax.darkened(0.25 if pts[i].x + pts[j].x > 0.0 else 0.12))
	draw_colored_polygon(pts, wax)
	pts.append(pts[0])
	draw_polyline(pts, Color(0.7, 0.5, 0.15), 2.0)
	var tip := aim * (16.0 - recoil * 5.0)
	draw_line(Vector2.ZERO, tip, Color(0.55, 0.35, 0.12), 6.0)
	draw_circle(Vector2.ZERO, 6, Color(0.8, 0.55, 0.15))
	for i in level - 1:
		draw_circle(Vector2(-8 + i * 6, 14), 2.0, Color(1, 0.95, 0.5))
