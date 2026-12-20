extends Node2D
## A ring that follows something on the field for a few seconds, with a short
## tag: shows the player what a word just made and what it's doing (David 14:44).

var target: Node2D
var text := ""
var life := 5.0
var t := 0.0
var font: Font


func _ready() -> void:
	font = ThemeDB.fallback_font
	z_index = 50


func _process(delta: float) -> void:
	t += delta
	if t > life or (target != null and not is_instance_valid(target)):
		queue_free()
		return
	if target != null:
		position = target.position
	queue_redraw()


func _draw() -> void:
	var a := clampf(minf(t * 4.0, (life - t) * 2.0), 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(t * 6.0)
	draw_arc(Vector2.ZERO, 26.0 + 4.0 * pulse, 0, TAU, 40, Color(1, 0.55, 0.05, 0.9 * a), 4.0, true)
	draw_arc(Vector2.ZERO, 26.0 + 4.0 * pulse, 0, TAU, 40, Color(1, 1, 0.75, 0.6 * a), 1.5, true)
	if text == "":
		return
	var fs := 20
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 20.0
	var r := Rect2(Vector2(-w / 2.0, -72.0), Vector2(w, 32.0))
	draw_rect(r, Color(0.35, 0.2, 0.05, 0.85 * a))
	draw_string(font, r.position + Vector2(10, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.95, 0.8, a))
