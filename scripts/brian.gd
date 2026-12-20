class_name Brian
extends Control
## Beekeeper Brian: the ornery old tutorial guide. Shows one line at a time in
## a speech bubble with his portrait. Never pauses the game: tap to move on.

signal finished
signal line_shown(text: String)

const PORTRAIT := 138.0

var queue: Array = []
var label: RichTextLabel
var hint: Label
var showing := false
var mood := "grumpy"        # base mood: grumpy, pleased, alarmed
var blink := 0.0
var talk := 0.0
var linger := 0.0   # seconds a finished line has been up; it closes itself (David 12:53)
# Illustrated portraits (res://art/brian_<face>.png). When none load, the
# code-drawn face is used instead.
var portraits := {}
# Every face Brian has, and the base mood it belongs to. A line names either a
# specific face (so the picture matches what he's saying) or a base mood, in
# which case he picks one of that mood's faces he didn't just use.
const FACE_MOOD := {
	"grumpy": "grumpy", "skeptical": "grumpy", "stern": "grumpy", "eyeroll": "grumpy",
	"suspicious": "grumpy", "exasperated": "grumpy", "sigh": "grumpy", "angry": "grumpy",
	"determined": "grumpy", "sleepy": "grumpy", "thinking": "grumpy", "confused": "grumpy",
	"pleased": "pleased", "laughing": "pleased", "wink": "pleased", "proud": "pleased",
	"teaching": "pleased", "sly": "pleased", "excited": "pleased", "chuckle": "pleased",
	"impressed": "pleased", "warm": "pleased", "thumbsup": "pleased", "mischief": "pleased",
	"nostalgic": "pleased", "shrug": "pleased", "pointing": "pleased",
	"alarmed": "alarmed", "worried": "alarmed", "surprised": "alarmed", "sad": "alarmed",
	"nervous": "alarmed",
}
var face := "grumpy"
const CALMER := {
	"angry": "stern", "sleepy": "grumpy", "excited": "pleased", "laughing": "chuckle",
	"alarmed": "determined", "surprised": "suspicious", "pointing": "teaching",
	"exasperated": "sigh", "nervous": "worried",
}


var compact := false
var hold := false   # hidden while a full-screen panel (the hive) is open; lines wait


## Hide Brian while a panel is open; anything he has to say waits till it closes.
func set_hold(on: bool) -> void:
	hold = on
	visible = showing and not on


## A short strip version (smaller face, smaller text) for when the hive is
## open, so he sits under the hive panel instead of over its controls.
func set_compact(on: bool) -> void:
	compact = on
	size.y = 104.0 if on else 178.0
	var pw := _portrait_r() * 2.0 + 10.0
	var fs := 16 if on else 20
	label.position = Vector2(pw + 14, 8 if on else 14)
	label.size = Vector2(size.x - pw - 30, size.y - (24 if on else 40))
	label.add_theme_font_size_override("normal_font_size", fs)
	label.add_theme_font_size_override("bold_font_size", fs)
	hint.position = Vector2(size.x - 150, size.y - (20 if on else 26))
	queue_redraw()


func _portrait_r() -> float:
	return 46.0 if compact else 73.0


func _pick_face() -> void:
	if portraits.has(mood):
		face = mood
	else:
		var options: Array = FACE_MOOD.keys().filter(
			func(f): return FACE_MOOD[f] == mood and portraits.has(f) and f != face)
		face = options[randi() % options.size()] if not options.is_empty() else mood
	# David 16:18: some faces are too much; show a calmer one instead.
	face = CALMER.get(face, face)
	# The code-drawn fallback only knows the three base moods.
	mood = FACE_MOOD.get(mood, "grumpy")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	for m in FACE_MOOD:
		var path := "res://art/brian_%s.png" % m
		if ResourceLoader.exists(path):
			portraits[m] = load(path)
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
	_pick_face()
	label.visible_ratio = 0.0
	talk = 0.0
	linger = 0.0
	showing = true
	visible = not hold
	hint.text = ""
	line_shown.emit(label.text)


func _gui_input(ev: InputEvent) -> void:
	# Touches arrive as emulated mouse clicks (emulate_mouse_from_touch), so
	# only mouse events count. Handling both made every tap register twice.
	var tapped: bool = ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT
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
	elif showing:
		# Enough time to read it, then on to the next line or away.
		linger += delta
		if linger > 2.5 + label.get_total_character_count() * 0.035:
			_next()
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
	var r := _portrait_r()
	var bx := PORTRAIT * 0.55 if not compact else r + 4.0
	draw_style_box(sb, Rect2(Vector2(bx, 0), Vector2(size.x - bx, size.y)))
	# Round badge behind his portrait
	var bc := Vector2(bx, size.y * 0.5)
	draw_circle(bc, r + 4.0, Color(0.45, 0.3, 0.12))
	draw_circle(bc, r, Color(0.62, 0.82, 0.95))
	var tex: Texture2D = portraits.get(face, portraits.get(mood, portraits.get("grumpy")))
	if tex:
		draw_texture_rect(tex, Rect2(bc - Vector2(r, r), Vector2(r, r) * 2.0), false)
	else:
		_draw_brian(bc + Vector2(0, 8))


func _oval(center: Vector2, rx: float, ry: float, n: int = 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _draw_brian(c: Vector2) -> void:
	var skin := Color(0.96, 0.74, 0.64)
	var skin_shade := Color(0.86, 0.58, 0.5)
	var hair := Color(0.86, 0.85, 0.82)
	var hair_mid := Color(0.7, 0.69, 0.66)
	var hair_dark := Color(0.52, 0.5, 0.47)
	var shirt := Color(0.9, 0.89, 0.86)
	var shirt_dark := Color(0.72, 0.71, 0.68)
	var ink := Color(0.2, 0.12, 0.08)
	var wire := Color(0.58, 0.52, 0.44)
	var lip := Color(0.7, 0.36, 0.32)
	var f := c + Vector2(0, -4)   # face center

	# Shoulders in a heather-gray henley with an open three-button placket
	draw_colored_polygon(_oval(c + Vector2(0, 62), 50, 34), shirt)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-11, 26), c + Vector2(11, 26), c + Vector2(4, 50), c + Vector2(-4, 50)]), skin_shade)
	draw_line(c + Vector2(-13, 27), c + Vector2(-5, 52), shirt_dark, 2)
	draw_line(c + Vector2(13, 27), c + Vector2(5, 52), shirt_dark, 2)
	draw_arc(c + Vector2(0, 22), 17, 0.25, PI - 0.25, 16, shirt_dark, 2.5)  # ribbed collar
	for y in [40.0, 47.0, 54.0]:
		draw_circle(c + Vector2(-5 + (y - 40.0) * 0.05, y), 2.0, Color(0.62, 0.48, 0.28))
	draw_rect(Rect2(c + Vector2(16, 48), Vector2(14, 12)), shirt_dark, false, 1.5)  # chest pocket
	# Neck
	draw_colored_polygon(PackedVector2Array([f + Vector2(-12, 22), f + Vector2(12, 22), f + Vector2(11, 34), f + Vector2(-11, 34)]), skin_shade)

	# Ears, mostly under the hair
	draw_colored_polygon(_oval(f + Vector2(-30, 1), 6, 9, 14), skin_shade)
	draw_colored_polygon(_oval(f + Vector2(30, 1), 6, 9, 14), skin_shade)

	# Face: long oval with a softly squared jaw, clean-shaven
	var face := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		var x := cos(a) * 29.0
		var y := sin(a) * 35.0
		if y > 10.0:
			x *= 1.0 - (y - 10.0) / 95.0   # taper toward the chin
		face.append(f + Vector2(x, y))
	draw_colored_polygon(face, skin)
	# Rosy cheeks and smile lines
	draw_colored_polygon(_oval(f + Vector2(-17, 10), 7, 5), Color(0.96, 0.56, 0.5, 0.35))
	draw_colored_polygon(_oval(f + Vector2(17, 10), 7, 5), Color(0.96, 0.56, 0.5, 0.35))
	draw_arc(f + Vector2(-9, 13), 9, PI * 0.55, PI * 1.05, 8, skin_shade, 1.6)
	draw_arc(f + Vector2(9, 13), 9, -PI * 0.05, PI * 0.45, 8, skin_shade, 1.6)

	# Tousled gray hair: full on top, swept back, over the tops of the ears
	var mop := PackedVector2Array()
	for p in [Vector2(-31, -5), Vector2(-35, -11), Vector2(-35, -21), Vector2(-30, -30), Vector2(-22, -38),
			Vector2(-13, -42), Vector2(-4, -45), Vector2(4, -43), Vector2(12, -46), Vector2(20, -41),
			Vector2(27, -37), Vector2(33, -28), Vector2(36, -19), Vector2(35, -10), Vector2(31, -4),
			Vector2(29, -11), Vector2(27, -17), Vector2(20, -22), Vector2(10, -25), Vector2(0, -24),
			Vector2(-10, -26), Vector2(-20, -23), Vector2(-27, -17), Vector2(-29, -11)]:
		mop.append(f + p)
	draw_colored_polygon(mop, hair)
	var outline := mop.duplicate()
	outline.append(mop[0])
	draw_polyline(outline, hair_mid, 1.6, true)
	# Darker roots and strands for texture
	for l in [[Vector2(-26, -28), Vector2(-12, -36)], [Vector2(-14, -30), Vector2(2, -38)],
			[Vector2(0, -30), Vector2(14, -38)], [Vector2(12, -29), Vector2(26, -32)],
			[Vector2(-32, -16), Vector2(-25, -27)], [Vector2(32, -15), Vector2(27, -27)]]:
		draw_line(f + l[0], f + l[1], hair_dark, 1.4)
	# A tuft falling forward
	draw_colored_polygon(PackedVector2Array([f + Vector2(-8, -26), f + Vector2(2, -27), f + Vector2(-6, -18)]), hair)

	# Eyebrows: gray, scowling in the middle when grumpy
	var tilt: float = 3.5 if mood == "grumpy" else (-4.0 if mood == "alarmed" else -1.0)
	for sx in [-1.0, 1.0]:
		draw_line(f + Vector2(20.0 * sx, -14), f + Vector2(5.0 * sx, -14 + tilt), hair_dark, 3)

	# Eyes, crow's feet, and thin wire-rimmed glasses
	var closed := fmod(blink, 3.7) < 0.12
	for sx in [-1.0, 1.0]:
		var e: Vector2 = f + Vector2(12.0 * sx, -5)
		if closed or mood == "pleased":
			draw_arc(e + Vector2(0, 2), 4, PI + 0.4, TAU - 0.4, 8, ink, 2)   # smiling squint
		elif mood == "alarmed":
			draw_circle(e, 4, Color.WHITE)
			draw_circle(e, 2.2, ink)
		else:
			draw_colored_polygon(_oval(e, 3.6, 2.4, 12), Color.WHITE)
			draw_circle(e + Vector2(0, 0.3), 2.1, Color(0.3, 0.4, 0.45))
			draw_circle(e + Vector2(0, 0.3), 1.0, ink)
		for k in 2:
			draw_line(e + Vector2(8.0 * sx, -1 + k * 3), e + Vector2(12.0 * sx, -2 + k * 5), skin_shade, 1.2)
		# Lens: a rounded rectangle of thin wire
		var lens := PackedVector2Array()
		for i in 20:
			var a := TAU * i / 20.0
			var px := signf(cos(a)) * pow(absf(cos(a)), 0.5) * 9.5
			var py := signf(sin(a)) * pow(absf(sin(a)), 0.5) * 6.5
			lens.append(e + Vector2(px, py))
		draw_colored_polygon(lens, Color(1, 1, 1, 0.12))
		lens.append(lens[0])
		draw_polyline(lens, wire, 1.4, true)
		draw_line(e + Vector2(9.5 * sx, -2), f + Vector2(30.0 * sx, -4), wire, 1.3)  # temple arm
	draw_arc(f + Vector2(0, -4), 3.5, PI + 0.3, TAU - 0.3, 6, wire, 1.4)  # bridge

	# Nose: long, with a round tip
	draw_line(f + Vector2(-1, -4), f + Vector2(-2, 7), skin_shade, 2)
	draw_colored_polygon(_oval(f + Vector2(0, 9), 5, 4, 14), Color(0.94, 0.66, 0.58))
	draw_arc(f + Vector2(0, 10), 5, 0.2, PI - 0.2, 8, skin_shade, 1.6)

	# Mouth
	var talking := label != null and label.visible_ratio < 1.0 and int(talk * 10.0) % 2 == 0
	var m := f + Vector2(0, 19)
	if talking or mood == "alarmed":
		draw_colored_polygon(_oval(m, 6, 4.5, 14), Color(0.45, 0.16, 0.14))
		draw_rect(Rect2(m + Vector2(-4, -4), Vector2(8, 2)), Color(1, 1, 0.96))
	elif mood == "pleased":
		# The big toothy grin from the photo
		var pts := PackedVector2Array()
		for i in 11:
			var a := lerpf(0.1, PI - 0.1, i / 10.0)
			pts.append(m + Vector2(cos(a) * 12.0, sin(a) * 6.5 - 2.5))
		draw_colored_polygon(pts, Color(1, 1, 0.96))
		pts.append(pts[0])
		draw_polyline(pts, lip, 1.8, true)
	else:
		# Grumpy: a crooked half-smile, one corner up, one down
		draw_line(m + Vector2(-10, 1), m + Vector2(2, 1), lip, 2.4)
		draw_line(m + Vector2(2, 1), m + Vector2(10, -2), lip, 2.4)
	# Chin dimple
	draw_arc(f + Vector2(0, 30), 3, 0.3, PI - 0.3, 6, skin_shade, 1.2)

	# His bee, perched in his hair
	var b := f + Vector2(18, -44)
	draw_circle(b + Vector2(-2, -5), 3, Color(1, 1, 1, 0.85))
	draw_circle(b + Vector2(2, -5), 3, Color(1, 1, 1, 0.85))
	draw_colored_polygon(_oval(b, 6, 4.5, 14), Color(1, 0.8, 0.15))
	draw_line(b + Vector2(-1, -4), b + Vector2(-1, 4), ink, 1.5)
	draw_line(b + Vector2(2, -4), b + Vector2(2, 4), ink, 1.5)
