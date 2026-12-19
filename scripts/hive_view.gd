class_name HiveView
extends Control
## Opened hive: the box stack drawn top (supers) to bottom (deeps), each box
## showing its frames. Tap a deep frame to switch it between brood and honey.
## Main owns the rules (spending honey, Brian's tips); this only draws and
## reports taps.

signal frame_tapped(box: int, frame: int)
signal add_box(type: String)
signal closed

const D := preload("res://scripts/game_data.gd")

const PANEL := Rect2(20, 100, 680, 1080)
const FRAME_W := 64.0
const FRAME_GAP := 8.0
const DEEP_H := 110.0
const SUPER_H := 70.0
const BOX_GAP := 14.0
const STACK_TOP := 292.0

const WOOD := Color(0.86, 0.66, 0.38)
const WOOD_DARK := Color(0.55, 0.37, 0.18)
const WAX := Color(0.98, 0.93, 0.74)
const HONEY := Color(1.0, 0.72, 0.1)
const HONEY_CAP := Color(1.0, 0.88, 0.5)
const BROOD := Color(0.78, 0.55, 0.3)
const INK := Color(0.24, 0.13, 0.03)

var hive: Node2D
var title := "Hive"
var font: Font
var info: Label
var deep_button: Button
var super_button: Button
var done_button: Button
var note: Label
var frame_rects: Array = []     # [Rect2, box, frame]


func _ready() -> void:
	font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = Vector2(720, 1280)
	info = Label.new()
	info.position = PANEL.position + Vector2(24, 70)
	info.size = Vector2(PANEL.size.x - 48, 70)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 20)
	info.add_theme_color_override("font_color", INK)
	add_child(info)
	note = Label.new()
	note.position = Vector2(PANEL.position.x + 24, PANEL.end.y - 232)
	note.size = Vector2(PANEL.size.x - 48, 56)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 19)
	note.add_theme_color_override("font_color", Color(0.6, 0.3, 0.02))
	add_child(note)
	var by := PANEL.end.y - 170
	deep_button = _button(Vector2(44, by), Vector2(306, 70), func(): add_box.emit("deep"))
	super_button = _button(Vector2(370, by), Vector2(306, 70), func(): add_box.emit("super"))
	done_button = _button(Vector2(170, by + 86), Vector2(380, 66), func(): closed.emit())
	done_button.text = "Close the hive"
	visible = false


func _button(pos: Vector2, sz: Vector2, cb: Callable) -> Button:
	var b := Button.new()
	b.position = pos
	b.size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 21)
	b.pressed.connect(cb)
	add_child(b)
	return b


func open(h: Node2D, name: String) -> void:
	hive = h
	title = name
	note.text = ""
	visible = true
	refresh()


func flash(text: String) -> void:
	note.text = text


func refresh() -> void:
	if hive == null:
		return
	info.text = "Holds %d honey (has %d). Room for %d workers and %d soldiers.\nComb drawn on %d of %d frames." % [
		int(hive.cap()), int(hive.honey), hive.worker_cap(), hive.soldier_cap(),
		hive.drawn_frames(), hive.total_frames()]
	deep_button.text = "Add a deep (%d honey)" % int(D.DEEP_COST) if hive.can_add("deep") else "Deeps full"
	deep_button.disabled = not hive.can_add("deep")
	super_button.text = "Add a super (%d honey)" % int(D.SUPER_COST) if hive.can_add("super") else "Supers full"
	super_button.disabled = not hive.can_add("super")
	queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	var pos := Vector2.INF
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		pos = ev.position
	if pos == Vector2.INF:
		return
	accept_event()
	for fr in frame_rects:
		if (fr[0] as Rect2).grow(3).has_point(pos):
			frame_tapped.emit(fr[1], fr[2])
			return


func _stack_layout() -> Array:
	# Boxes listed top of the screen first (top of the hive first).
	var out: Array = []
	var y := STACK_TOP
	var bw := D.FRAMES_PER_BOX * (FRAME_W + FRAME_GAP) + FRAME_GAP + 16
	var x := (720.0 - bw) / 2.0
	for bi in range(hive.boxes.size() - 1, -1, -1):
		var deep: bool = hive.boxes[bi]["type"] == "deep"
		var h := DEEP_H if deep else SUPER_H
		out.append([bi, Rect2(x, y, bw, h)])
		y += h + BOX_GAP
		# The queen excluder sits between the top deep and the first super.
		if not deep and bi - 1 >= 0 and hive.boxes[bi - 1]["type"] == "deep":
			out.append([-1, Rect2(x, y - BOX_GAP + 1, bw, BOX_GAP - 2)])
	return out


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
	if hive == null:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.97, 0.88)
	sb.border_color = Color(0.72, 0.45, 0.08)
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(22)
	draw_style_box(sb, PANEL)
	draw_string(font, Vector2(PANEL.position.x, PANEL.position.y + 52), title,
		HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x, 34, INK)
	draw_string(font, Vector2(PANEL.position.x, STACK_TOP - 18),
		"Tap a deep frame to switch brood and honey.", HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x, 18, Color(0.45, 0.3, 0.12))
	frame_rects.clear()
	var honey_fill := clampf(hive.honey / maxf(hive.cap(), 1.0), 0.0, 1.0)
	var bottom := 0.0
	for entry in _stack_layout():
		var bi: int = entry[0]
		var r: Rect2 = entry[1]
		bottom = r.end.y
		if bi < 0:
			_draw_excluder(r)
			continue
		var box: Dictionary = hive.boxes[bi]
		var deep: bool = box["type"] == "deep"
		draw_rect(r, WOOD.darkened(0.05) if deep else WOOD.lightened(0.1))
		draw_rect(r, WOOD_DARK, false, 3.0)
		# Box name runs up the left side.
		draw_set_transform(Vector2(r.position.x - 8, r.end.y), -PI / 2.0, Vector2.ONE)
		draw_string(font, Vector2.ZERO, "Deep" if deep else "Super", HORIZONTAL_ALIGNMENT_CENTER, r.size.y, 17, WOOD_DARK)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		for fi in box["frames"].size():
			var f: Dictionary = box["frames"][fi]
			var fr := Rect2(r.position.x + 8 + FRAME_GAP + fi * (FRAME_W + FRAME_GAP), r.position.y + 8, FRAME_W, r.size.y - 16)
			frame_rects.append([fr, bi, fi])
			_draw_frame(fr, f, honey_fill)
	# Legend under the stack.
	var ly := bottom + 26
	var lx := 120.0
	for item in [[HONEY, "Honey"], [BROOD, "Brood"], [WAX, "Empty: spell 3 letters"]]:
		draw_rect(Rect2(lx, ly - 14, 18, 18), item[0])
		draw_rect(Rect2(lx, ly - 14, 18, 18), WOOD_DARK, false, 1.5)
		draw_string(font, Vector2(lx + 26, ly + 1), item[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
		lx += 26 + font.get_string_size(item[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 30
	if hive.count_boxes("super") > 0:
		draw_string(font, Vector2(PANEL.position.x, ly + 30),
			"The gray grate is a queen excluder: the queen can't fit through, so supers hold only honey.",
			HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x, 15, Color(0.4, 0.4, 0.45))


func _draw_frame(fr: Rect2, f: Dictionary, honey_fill: float) -> void:
	# Wooden top bar and wax foundation.
	draw_rect(Rect2(fr.position.x - 3, fr.position.y - 4, fr.size.x + 6, 7), WOOD_DARK)
	var inner := fr.grow(-3)
	if not f["drawn"]:
		draw_rect(inner, WAX)
		_hex_texture(inner, Color(0.85, 0.75, 0.5, 0.5))
		var tag := "brood" if f["use"] == "brood" else "honey"
		var c := BROOD if f["use"] == "brood" else HONEY
		draw_string(font, Vector2(inner.position.x, inner.get_center().y + 6), tag,
			HORIZONTAL_ALIGNMENT_CENTER, inner.size.x, 14, c.darkened(0.2))
	elif f["use"] == "brood":
		draw_rect(inner, WAX.darkened(0.08))
		# Brood in the middle, a band of honey across the top, like a real frame.
		var arc := Rect2(inner.position, Vector2(inner.size.x, inner.size.y * 0.22))
		draw_rect(arc, HONEY_CAP)
		var c := inner.get_center() + Vector2(0, inner.size.y * 0.1)
		draw_set_transform(c, 0, Vector2(inner.size.x * 0.42, inner.size.y * 0.33))
		draw_circle(Vector2.ZERO, 1.0, BROOD)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		_hex_texture(inner, Color(0.45, 0.28, 0.1, 0.35))
	else:
		draw_rect(inner, WAX.darkened(0.04))
		var h := inner.size.y * honey_fill
		var hr := Rect2(inner.position.x, inner.end.y - h, inner.size.x, h)
		draw_rect(hr, HONEY)
		# Capped honey at the top of the fill.
		if h > 8:
			draw_rect(Rect2(hr.position, Vector2(hr.size.x, minf(10.0, h * 0.25))), HONEY_CAP)
		_hex_texture(inner, Color(0.6, 0.4, 0.05, 0.3))
	draw_rect(fr, WOOD_DARK, false, 2.0)


func _hex_texture(r: Rect2, c: Color) -> void:
	var step := 11.0
	var row := 0
	var y := r.position.y + 6
	while y < r.end.y - 3:
		var x := r.position.x + 6 + (step / 2.0 if row % 2 == 1 else 0.0)
		while x < r.end.x - 3:
			draw_arc(Vector2(x, y), 4.0, 0, TAU, 6, c, 1.0)
			x += step
		y += step * 0.87
		row += 1


func _draw_excluder(r: Rect2) -> void:
	draw_rect(r, Color(0.75, 0.75, 0.78))
	var x := r.position.x + 4
	while x < r.end.x:
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(0.45, 0.45, 0.5), 1.5)
		x += 7
