class_name Enemy
extends Node2D
## A predator. Open field: it beelines to its target with no lanes.
## Behaviors: raider (hunts bees, then the hive), thief (grabs honey and runs
## for the edge), eater (sits at the hive eating honey, then wood).

const D := preload("res://scripts/game_data.gd")

var field: Node2D
var kind := "yellowjacket"
var stats: Dictionary = {}
var hp := 1.0
var max_hp := 1.0
var radius := 10.0
var dead := false
var state := "approach"
var target_hive: Node2D = null
var target_bee: Node2D = null
var loot := 0.0
var flee_to := Vector2.ZERO
var bite_timer := 0.0
var hit_flash := 0.0
var anim := 0.0
var facing := 1.0


func setup(k: String) -> void:
	kind = k
	stats = D.ENEMIES[k]
	max_hp = stats["hp"]
	hp = max_hp
	radius = stats["radius"]


func is_boss() -> bool:
	return stats.get("boss", false)


func hit(amount: float, _source: Node = null) -> void:
	if dead:
		return
	hp -= amount
	hit_flash = 0.12
	if hp <= 0.0:
		dead = true
		if field:
			field.on_enemy_killed(self)
		queue_free()


func _move_to(p: Vector2, delta: float) -> bool:
	var spd: float = stats["speed"]
	if field and field.smoke_slow > 0.0:
		spd *= 0.5
	var before := position
	position = position.move_toward(p, spd * delta)
	if absf(position.x - before.x) > 0.01:
		facing = signf(position.x - before.x)
	return position.distance_to(p) < 3.0


func _valid_hive() -> bool:
	return target_hive != null and is_instance_valid(target_hive) and target_hive.alive


func _process(delta: float) -> void:
	anim += delta
	hit_flash = maxf(hit_flash - delta, 0.0)
	if dead or field == null:
		return
	match stats["behavior"]:
		"raider":
			_raider(delta)
		"thief":
			_thief(delta)
		"eater":
			_eater(delta)
	queue_redraw()


func _raider(delta: float) -> void:
	if target_bee != null and (not is_instance_valid(target_bee) or target_bee.dead):
		target_bee = null
	if target_bee == null:
		target_bee = field.bee_near(position, 420.0)
	if target_bee:
		if position.distance_to(target_bee.position) > radius + 3.0:
			_move_to(target_bee.position, delta)
		else:
			bite_timer -= delta
			if bite_timer <= 0.0:
				bite_timer = 0.5
				target_bee.hurt(stats["bite"])
		return
	if not _valid_hive():
		target_hive = field.nearest_hive(position)
		if target_hive == null:
			return
	if position.distance_to(target_hive.position) > 30.0:
		_move_to(target_hive.position, delta)
	else:
		target_hive.damage(stats["bite"] * 0.5 * delta)


func _thief(delta: float) -> void:
	if state == "flee":
		if _move_to(flee_to, delta):
			field.on_enemy_escaped(self)
			dead = true
			queue_free()
		return
	if not _valid_hive():
		target_hive = field.nearest_hive(position)
		if target_hive == null:
			return
	if position.distance_to(target_hive.position) > 26.0 + radius * 0.5:
		_move_to(target_hive.position, delta)
		return
	var want: float = stats["steal"]
	if target_hive.sealed:
		# Propolis has the entrance glued down to a slit: nothing to grab.
		state = "flee"
		flee_to = field.nearest_edge(position)
		return
	if kind == "ant" and target_hive.upgrades.has("ant_moat"):
		# The moat stops them at the hive legs: they give up and leave.
		state = "flee"
		flee_to = field.nearest_edge(position)
		return
	if target_hive.upgrades.has("entrance_reducer"):
		want *= 0.5
	loot = target_hive.take_honey(want)
	if loot < want:
		# Nothing left to take: they break in instead.
		target_hive.damage((want - loot) * 2.0)
	field.on_honey_stolen(self, target_hive, loot)
	state = "flee"
	flee_to = field.nearest_edge(position)


func _eater(delta: float) -> void:
	if not _valid_hive():
		target_hive = field.nearest_hive(position)
		if target_hive == null:
			return
		state = "approach"
	if state == "approach":
		if _move_to(target_hive.position + Vector2(-facing * (radius + 18.0), 8), delta) or position.distance_to(target_hive.position) < radius + 24.0:
			state = "eat"
		return
	var factor := 1.0
	if field.upgrades.has("bear_fence"):
		factor = D.FENCE_EAT_FACTOR
		hit(D.FENCE_SHOCK_DPS * delta)
		field.fence_zap(self)
		if dead:
			return
	var eat: float = stats["eat"] * delta * factor
	var got: float = target_hive.take_honey(eat)
	if got < eat:
		target_hive.damage((eat - got) * 2.0)
	var smash: float = stats.get("smash", 0.0) * factor
	if smash > 0.0:
		target_hive.damage(smash * delta)


func _draw() -> void:
	var flash := hit_flash > 0.0
	_draw_painted(flash)
	if hp < max_hp:
		var w := radius * 2.0
		draw_rect(Rect2(-w / 2, -radius - 12, w, 4), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(-w / 2, -radius - 12, w * hp / max_hp, 4), Color(0.95, 0.3, 0.25))
	if loot > 0.0 and state == "flee":
		draw_circle(Vector2(0, -radius - 2), 5, Color(1, 0.72, 0.1))


## Painted sprites (art/enemies), all facing right; width is set from the radius.
const ART := {
	"yellowjacket": preload("res://art/enemies/yellowjacket.png"),
	"ant": preload("res://art/enemies/ant.png"),
	"raccoon": preload("res://art/enemies/raccoon.png"),
	"opossum": preload("res://art/enemies/opossum.png"),
	"bear": preload("res://art/enemies/bear.png"),
}


func _draw_painted(flash: bool) -> void:
	var tex: Texture2D = ART.get(kind)
	if tex == null:
		return
	var flying: bool = D.ENEMIES[kind]["flying"]
	var w := radius * (2.8 if flying else 3.1)
	if kind == "ant":
		w = radius * 3.6
	var sz := tex.get_size() * (w / tex.get_width())
	var r := radius
	# Ground shadow (well below a flier).
	draw_set_transform(Vector2(0, r * 0.7 + (10.0 if flying else 0.0)), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, w * 0.4, Color(0, 0, 0, 0.2))
	# Walking: a little bob and rock. Flying: wing flutter.
	var bob := 0.0
	var rock := 0.0
	var sy := 1.0
	if flying:
		sy = 1.0 - 0.1 * absf(sin(anim * 35.0))
		bob = sin(anim * 6.0) * 1.5
	else:
		bob = -absf(sin(anim * 8.0)) * r * 0.08
		rock = sin(anim * 8.0) * 0.04
	var tint := Color(1, 1, 1) if not flash else Color(1, 0.45, 0.4)
	draw_set_transform(Vector2(0, bob), rock * facing, Vector2(facing, sy))
	draw_texture_rect(tex, Rect2(Vector2(-sz.x / 2, r * 0.7 - sz.y), sz), false, tint)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _draw_wasp(flash: bool) -> void:
	# Shadow on the ground, since it flies.
	draw_set_transform(Vector2(0, 16), 0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 7, Color(0, 0, 0, 0.2))
	var w := 0.5 + 0.5 * absf(sin(anim * 35.0))
	draw_set_transform(Vector2(0, -7), 0, Vector2(0.7, w))
	draw_circle(Vector2(-3, 0), 6, Color(0.85, 0.95, 1, 0.7))
	draw_circle(Vector2(4, 0), 6, Color(0.85, 0.95, 1, 0.7))
	draw_set_transform(Vector2.ZERO, 0, Vector2(1.6 * facing, 1))
	var y := Color(1, 0.88, 0.1) if not flash else Color(1, 0.5, 0.4)
	draw_circle(Vector2.ZERO, 6.5, y)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	for i in 3:
		var x := (-5.0 + i * 4.0) * facing
		draw_line(Vector2(x, -6), Vector2(x, 6), Color(0.08, 0.08, 0.08), 2.4)
	draw_circle(Vector2(11 * facing, -1), 4, Color(0.1, 0.1, 0.1))
	draw_line(Vector2(-11 * facing, 0), Vector2(-15 * facing, 1), Color(0.1, 0.1, 0.1), 1.5)


func _draw_ant(flash: bool) -> void:
	var c := Color(0.25, 0.12, 0.08) if not flash else Color(1, 0.4, 0.3)
	var leg := sin(anim * 18.0) * 2.0
	for i in 3:
		var x := (-3.0 + i * 3.0) * facing
		draw_line(Vector2(x, 0), Vector2(x - 2 + leg, 5), c, 1.2)
		draw_line(Vector2(x, 0), Vector2(x - 2 - leg, -5), c, 1.2)
	draw_circle(Vector2(-5 * facing, 0), 3.5, c)
	draw_circle(Vector2(0, 0), 2.5, c)
	draw_circle(Vector2(4.5 * facing, 0), 3, c)


func _draw_mammal(flash: bool, fur: Color, belly: Color, mask: bool, nose: Color) -> void:
	var r := radius
	var f := fur if not flash else fur.lerp(Color(1, 0.3, 0.2), 0.6)
	var step := sin(anim * 8.0) * r * 0.08
	# Shadow
	draw_set_transform(Vector2(0, r * 0.7), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, r * 1.1, Color(0, 0, 0, 0.2))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# Tail
	if kind == "raccoon":
		for i in 4:
			var tc := f if i % 2 == 0 else Color(0.15, 0.15, 0.17)
			draw_circle(Vector2(-facing * (r + 4 + i * 5), -2 - i * 2), r * 0.35, tc)
	elif kind == "opossum":
		draw_line(Vector2(-facing * r * 0.8, 0), Vector2(-facing * (r * 1.9), -r * 0.2), Color(0.95, 0.7, 0.72), 3)
	# Legs
	draw_rect(Rect2(-r * 0.6 + step, r * 0.3, r * 0.3, r * 0.5), f.darkened(0.25))
	draw_rect(Rect2(r * 0.3 - step, r * 0.3, r * 0.3, r * 0.5), f.darkened(0.25))
	# Body
	draw_set_transform(Vector2.ZERO, 0, Vector2(1.25, 0.9))
	draw_circle(Vector2.ZERO, r * 0.8, f)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# Head
	var hp_ := Vector2(facing * r * 0.85, -r * 0.35)
	draw_circle(hp_ + Vector2(-facing * r * 0.15, -r * 0.42), r * 0.2, f)  # ear
	draw_circle(hp_ + Vector2(facing * r * 0.2, -r * 0.45), r * 0.2, f)   # ear
	draw_circle(hp_, r * 0.48, f)
	draw_circle(hp_ + Vector2(facing * r * 0.28, r * 0.1), r * 0.25, belly)
	if mask:
		draw_rect(Rect2(hp_.x - r * 0.4, hp_.y - r * 0.15, r * 0.8, r * 0.22), Color(0.12, 0.12, 0.14))
	var eye := Color(1, 1, 1) if mask else Color(0.05, 0.05, 0.05)
	draw_circle(hp_ + Vector2(facing * r * 0.12, -r * 0.05), r * 0.07, eye)
	draw_circle(hp_ + Vector2(facing * r * 0.5, r * 0.08), r * 0.09, nose)
