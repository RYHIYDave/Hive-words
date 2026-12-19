class_name Brian
extends Control
## Beekeeper Brian: the ornery old tutorial guide. Shows one line at a time in
## a speech bubble with his portrait. Never pauses the game: tap to move on.

signal finished

const PORTRAIT := 120.0

var queue: Array = []
var label: RichTextLabel
var hint: Label
var showing := false
var mood := "grumpy"        # grumpy, pleased, alarmed
var blink := 0.0
var talk := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	label = RichTextLabel.new()
	label.bbcode_enabled = true
	label.scroll_active = false
	label.fit_content = false
	label.position = Vector2(PORTRAIT + 30, 14)
	label.size = Vector2(size.x - PORTRAIT - 48, size.y - 40)
	label.add_theme_font_size_override("normal_font_size", 20)
	label.add_theme_font_size_override("bold_font_size", 20)
	label.add_theme_color_override("default_color", Color(0.22, 0.12, 0.03))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	hint = Label.new()
	hint.text = "tap to continue"
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.5, 0.38, 0.2))
	hint.position = Vector2(size.x - 150, size.y - 26)
	hint.size = Vector2(136, 20)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)
	visible = false


## Queue lines. Each entry is a String, or [String, mood].
func say(lines: Array, interrupt := false) -> void:
	if interrupt:
		queue.clear()
		showing = false
	for l in lines:
		queue.append(l)
	if not showing:
		_next()


func clear() -> void:
	queue.clear()
	showing = false
	visible = false


func _next() -> void:
	if queue.is_empty():
		showing = false
		visible = false
		finished.emit()
		return
	var l: Variant = queue.pop_front()
	if l is Array:
		label.text = l[0]
		mood = l[1]
	else:
		label.text = l
		mood = "grumpy"
	label.visible_ratio = 0.0
	talk = 0.0
	showing = true
	visible = true
	hint.text = "tap to continue" if queue.size() > 0 else "tap to close"


func _gui_input(ev: InputEvent) -> void:
	var tapped: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) \
		or (ev is InputEventScreenTouch and ev.pressed)
	if not tapped:
		return
	accept_event()
	if label.visible_ratio < 1.0:
		label.visible_ratio = 1.0
	else:
		_next()


func _process(delta: float) -> void:
	if not visible:
		return
	blink += delta
	if label.visible_ratio < 1.0:
		talk += delta
		var n := maxi(label.get_total_character_count(), 1)
		label.visible_ratio = minf(1.0, talk * 60.0 / n)
	queue_redraw()


func _draw() -> void:
	# Speech bubble
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.98, 0.9)
	sb.border_color = Color(0.45, 0.3, 0.12)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(18)
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 8
	draw_style_box(sb, Rect2(Vector2(PORTRAIT * 0.55, 0), Vector2(size.x - PORTRAIT * 0.55, size.y)))
	# Round badge behind his portrait
	var bc := Vector2(PORTRAIT * 0.55, size.y * 0.5)
	draw_circle(bc, 66, Color(0.45, 0.3, 0.12))
	draw_circle(bc, 62, Color(0.62, 0.82, 0.95))
	_draw_brian(bc + Vector2(0, 8))


func _draw_brian(c: Vector2) -> void:
	var skin := Color(0.96, 0.78, 0.64)
	var white := Color(0.97, 0.97, 0.95)
	var khaki := Color(0.86, 0.8, 0.62)
	var ink := Color(0.15, 0.1, 0.06)
	# Shoulders: white bee suit
	draw_circle(c + Vector2(0, 48), 30, white)
	draw_line(c + Vector2(-12, 34), c + Vector2(-12, 50), Color(0.8, 0.8, 0.78), 3)
	# Face
	draw_circle(c, 38, skin)
	# Big white beard
	var beard_edge := Color(0.78, 0.76, 0.72)
	for p in [Vector2(-22, 20), Vector2(-11, 30), Vector2(0, 34), Vector2(11, 30), Vector2(22, 20), Vector2(-30, 8), Vector2(30, 8)]:
		draw_circle(c + p, 17, beard_edge)
	for p in [Vector2(-22, 20), Vector2(-11, 30), Vector2(0, 34), Vector2(11, 30), Vector2(22, 20), Vector2(-30, 8), Vector2(30, 8)]:
		draw_circle(c + p, 16, white)
	# Mouth: a grumpy frown unless pleased
	var talking := label != null and label.visible_ratio < 1.0 and int(talk * 10.0) % 2 == 0
	if talking:
		draw_circle(c + Vector2(0, 16), 6, Color(0.45, 0.15, 0.12))
	elif mood == "pleased":
		draw_arc(c + Vector2(0, 10), 9, 0.3, PI - 0.3, 10, ink, 3)
	elif mood == "alarmed":
		draw_circle(c + Vector2(0, 16), 7, Color(0.45, 0.15, 0.12))
	else:
		draw_arc(c + Vector2(0, 22), 9, PI + 0.4, TAU - 0.4, 10, ink, 3)
	# Bushy mustache
	draw_circle(c + Vector2(-9, 8), 8, white)
	draw_circle(c + Vector2(9, 8), 8, white)
	# Nose
	draw_circle(c + Vector2(0, 0), 7, Color(0.93, 0.6, 0.52))
	# Eyes: squinty, or wide when alarmed; blink now and then
	var closed := fmod(blink, 3.7) < 0.12
	for sx in [-1.0, 1.0]:
		var e: Vector2 = c + Vector2(13.0 * sx, -10)
		if closed:
			draw_line(e + Vector2(-5, 0), e + Vector2(5, 0), ink, 2.5)
		elif mood == "alarmed":
			draw_circle(e, 5, Color.WHITE)
			draw_circle(e, 2.5, ink)
		else:
			draw_line(e + Vector2(-5, -1), e + Vector2(5, -1), ink, 2)
			draw_circle(e + Vector2(0, 1), 3, ink)
		# Bushy eyebrows, angled down in the middle when grumpy
		# Inner end low = grumpy scowl, high = alarmed.
		var tilt: float = 5.0 if mood == "grumpy" else (-5.0 if mood == "alarmed" else 0.0)
		draw_line(e + Vector2(10.0 * sx, -10), e + Vector2(-6.0 * sx, -10 + tilt), Color(0.6, 0.6, 0.58), 7)
		draw_line(e + Vector2(10.0 * sx, -10), e + Vector2(-6.0 * sx, -10 + tilt), white, 5)
	# Beekeeper hat: wide brim with a veil tucked up
	draw_rect(Rect2(c + Vector2(-60, -40), Vector2(120, 9)), khaki)
	draw_rect(Rect2(c + Vector2(-60, -40), Vector2(120, 9)), Color(0.6, 0.55, 0.4), false, 2)
	draw_rect(Rect2(c + Vector2(-30, -66), Vector2(60, 28)), khaki)
	draw_rect(Rect2(c + Vector2(-30, -66), Vector2(60, 28)), Color(0.6, 0.55, 0.4), false, 2)
	draw_rect(Rect2(c + Vector2(-30, -46), Vector2(60, 6)), Color(0.35, 0.25, 0.12))
	# Folded-up veil mesh on the brim
	for i in 9:
		var x := -52.0 + i * 13.0
		draw_line(c + Vector2(x, -31), c + Vector2(x + 6, -25), Color(0.3, 0.3, 0.3, 0.6), 1.5)
	# A bee resting on his hat
	var b := c + Vector2(22, -72)
	draw_circle(b, 5, Color(1, 0.8, 0.15))
	draw_line(b + Vector2(-1, -4), b + Vector2(-1, 4), ink, 1.5)
	draw_circle(b + Vector2(-2, -6), 3, Color(1, 1, 1, 0.8))
