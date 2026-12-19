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
	var skin := Color(0.97, 0.76, 0.66)
	var skin_shade := Color(0.9, 0.64, 0.55)
	var hair := Color(0.82, 0.81, 0.78)
	var hair_dark := Color(0.62, 0.61, 0.58)
	var shirt := Color(0.9, 0.89, 0.86)
	var shirt_dark := Color(0.74, 0.73, 0.7)
	var ink := Color(0.15, 0.1, 0.06)
	var wire := Color(0.55, 0.5, 0.45)
	# Heather-gray henley: shoulders, a placket, three buttons, a chest pocket
	draw_set_transform(c + Vector2(0, 56), 0, Vector2(1.35, 1))
	draw_circle(Vector2.ZERO, 34, shirt)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	draw_line(c + Vector2(-14, 28), c + Vector2(-8, 34), shirt_dark, 2)
	draw_line(c + Vector2(14, 28), c + Vector2(8, 34), shirt_dark, 2)
	draw_rect(Rect2(c + Vector2(-3, 32), Vector2(6, 22)), shirt_dark, false, 1.5)
	for y in [37.0, 43.0, 49.0]:
		draw_circle(c + Vector2(0, y), 1.8, Color(0.6, 0.48, 0.3))
	draw_rect(Rect2(c + Vector2(12, 44), Vector2(12, 10)), shirt_dark, false, 1.5)
	# Neck
	draw_rect(Rect2(c + Vector2(-9, 20), Vector2(18, 12)), skin_shade)
	# Ears
	draw_circle(c + Vector2(-33, 2), 7, skin_shade)
	draw_circle(c + Vector2(33, 2), 7, skin_shade)
	# Face: clean-shaven, a little long
	draw_set_transform(c, 0, Vector2(1.0, 1.12))
	draw_circle(Vector2.ZERO, 32, skin)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# Rosy cheeks
	draw_circle(c + Vector2(-18, 10), 6, Color(0.98, 0.58, 0.52, 0.32))
	draw_circle(c + Vector2(18, 10), 6, Color(0.98, 0.58, 0.52, 0.32))
	# Tousled gray hair: one swept-back mop with a ragged top edge, short over the ears
	var top := PackedVector2Array()
	var spikes := [Vector2(-33, -6), Vector2(-34, -18), Vector2(-29, -27), Vector2(-24, -33), Vector2(-17, -38),
		Vector2(-10, -37), Vector2(-4, -42), Vector2(3, -39), Vector2(10, -43), Vector2(16, -38), Vector2(23, -38),
		Vector2(27, -31), Vector2(33, -26), Vector2(34, -15), Vector2(32, -5)]
	for p in spikes:
		top.append(c + p)
	# Hairline back across the forehead, a little higher at the temples
	for p in [Vector2(27, -12), Vector2(22, -21), Vector2(12, -24), Vector2(2, -23), Vector2(-9, -25), Vector2(-20, -21), Vector2(-27, -12)]:
		top.append(c + p)
	draw_colored_polygon(top, hair)
	top.append(top[0])
	draw_polyline(top, hair_dark, 2.0, true)
	# Comb lines and a couple of loose strands
	for l in [[Vector2(-20, -30), Vector2(-8, -33)], [Vector2(-4, -29), Vector2(10, -35)], [Vector2(12, -28), Vector2(24, -31)]]:
		draw_line(c + l[0], c + l[1], hair_dark, 1.5)
	draw_line(c + Vector2(-6, -24), c + Vector2(-11, -17), hair, 3)
	draw_line(c + Vector2(6, -24), c + Vector2(4, -18), hair, 2.5)
	# Eyebrows: gray, low in the middle when grumpy
	var tilt: float = 4.0 if mood == "grumpy" else (-4.0 if mood == "alarmed" else 0.0)
	for sx in [-1.0, 1.0]:
		draw_line(c + Vector2(19.0 * sx, -15), c + Vector2(6.0 * sx, -15 + tilt), hair_dark, 3)
	# Eyes behind thin wire-rimmed glasses
	var closed := fmod(blink, 3.7) < 0.12
	for sx in [-1.0, 1.0]:
		var e: Vector2 = c + Vector2(12.0 * sx, -5)
		if closed:
			draw_line(e + Vector2(-4, 0), e + Vector2(4, 0), ink, 2)
		elif mood == "alarmed":
			draw_circle(e, 4, Color.WHITE)
			draw_circle(e, 2.2, ink)
		else:
			draw_circle(e, 2.6, ink)
			if mood == "pleased":  # smiling eyes crinkle
				draw_arc(e + Vector2(0, 3), 4, PI + 0.3, TAU - 0.3, 8, skin_shade, 2)
		var lens := Rect2(e + Vector2(-9, -6), Vector2(18, 12))
		draw_rect(lens, Color(1, 1, 1, 0.12))
		draw_rect(lens, wire, false, 1.6)
		draw_line(e + Vector2(9.0 * sx, -3), c + Vector2(31.0 * sx, -4), wire, 1.5)  # temple arm
	draw_line(c + Vector2(-3, -6), c + Vector2(3, -6), wire, 1.6)  # bridge
	# Nose
	draw_line(c + Vector2(1, -2), c + Vector2(3, 8), skin_shade, 2.5)
	draw_arc(c + Vector2(0, 8), 4, 0.2, PI - 0.2, 8, skin_shade, 2)
	# Mouth
	var talking := label != null and label.visible_ratio < 1.0 and int(talk * 10.0) % 2 == 0
	var m := c + Vector2(0, 19)
	if talking or mood == "alarmed":
		draw_set_transform(m, 0, Vector2(1.3, 0.8))
		draw_circle(Vector2.ZERO, 5, Color(0.5, 0.18, 0.15))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	elif mood == "pleased":
		# Big toothy grin like the photo
		var pts := PackedVector2Array()
		for i in 9:
			var a := lerpf(0.15, PI - 0.15, i / 8.0)
			pts.append(m + Vector2(cos(a) * 11.0, sin(a) * 6.0 - 2.0))
		draw_colored_polygon(pts, Color(1, 1, 0.97))
		pts.append(pts[0])
		draw_polyline(pts, Color(0.55, 0.25, 0.2), 1.8)
	else:
		# Grumpy: a lopsided smirk, one side turned down
		draw_line(m + Vector2(-10, 1), m + Vector2(4, 0), Color(0.55, 0.25, 0.2), 2.5)
		draw_line(m + Vector2(4, 0), m + Vector2(10, -3), Color(0.55, 0.25, 0.2), 2.5)
	# His bee, perched in his hair
	var b := c + Vector2(16, -38)
	draw_circle(b + Vector2(-2, -5), 3, Color(1, 1, 1, 0.85))
	draw_circle(b + Vector2(2, -5), 3, Color(1, 1, 1, 0.85))
	draw_circle(b, 5, Color(1, 0.8, 0.15))
	draw_line(b + Vector2(-1, -4), b + Vector2(-1, 4), ink, 1.5)
	draw_line(b + Vector2(2, -4), b + Vector2(2, 4), ink, 1.5)
