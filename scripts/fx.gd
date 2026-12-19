class_name Fx
extends Node2D
## Short-lived visual effects: floating text, wax shots, a stung bee's halo.

var kind := "text"        # "text", "wax", "halo", "puff"
var text := ""
var color := Color.WHITE
var life := 1.0
var age := 0.0
var velocity := Vector2(0, -30)
var target: Node2D = null
var damage := 0.0
var font_size := 22


func _process(delta: float) -> void:
	age += delta
	if kind == "wax":
		if target == null or not is_instance_valid(target) or target.dead:
			queue_free()
			return
		position = position.move_toward(target.position, 520.0 * delta)
		if position.distance_to(target.position) < target.radius:
			target.hit(damage)
			queue_free()
			return
	else:
		position += velocity * delta
		if age >= life:
			queue_free()
			return
	queue_redraw()


func _draw() -> void:
	var a := clampf(1.0 - age / life, 0.0, 1.0)
	match kind:
		"text":
			var font := ThemeDB.fallback_font
			var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			draw_string_outline(font, Vector2(-size.x / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0, 0, 0, a * 0.7))
			draw_string(font, Vector2(-size.x / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(color, a))
		"wax":
			draw_circle(Vector2.ZERO, 5, Color(1, 0.85, 0.35))
			draw_circle(Vector2(-1, -1), 2, Color(1, 1, 0.8))
		"halo":
			draw_arc(Vector2(0, -9), 5, 0, TAU, 16, Color(1, 0.95, 0.5, a), 1.5)
			draw_set_transform(Vector2.ZERO, 0, Vector2(1.3, 1))
			draw_circle(Vector2.ZERO, 5, Color(1, 0.85, 0.3, a))
		"puff":
			for i in 5:
				var ang := TAU * i / 5.0
				draw_circle(Vector2(cos(ang), sin(ang)) * (6.0 + age * 30.0), 6.0 * a + 1.0, Color(0.95, 0.95, 0.9, a * 0.8))
