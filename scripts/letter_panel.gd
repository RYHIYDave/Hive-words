class_name LetterPanel
extends Control
## The 7-hex honeycomb letter panel. Center letter is required.

signal letter_pressed(letter: String)

const R := 60.0          # hex radius
const GAP := 6.0

var center_letter := "A"
var outer_letters: Array[String] = []
var pressed_index := -1
var press_time := 0.0
var font: Font


func _ready() -> void:
	font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_letters(c: String, o: Array[String]) -> void:
	center_letter = c
	outer_letters = o.duplicate()
	queue_redraw()


func _hex_centers() -> Array:
	var c := size / 2.0
	var out: Array = [c]
	var d := sqrt(3.0) * R + GAP
	for i in 6:
		var a := deg_to_rad(-90.0 + 60.0 * i)
		out.append(c + Vector2(cos(a), sin(a)) * d)
	return out


func _letter_at(i: int) -> String:
	if i == 0:
		return center_letter
	return outer_letters[i - 1] if i - 1 < outer_letters.size() else ""


func _hex_points(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 6:
		var a := deg_to_rad(60.0 * i)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


func _gui_input(ev: InputEvent) -> void:
	# Touches arrive as emulated mouse clicks; don't also handle ScreenTouch.
	var pos := Vector2.INF
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		pos = ev.position
	if pos == Vector2.INF:
		return
	var centers := _hex_centers()
	for i in centers.size():
		if pos.distance_to(centers[i]) < R * 0.95:
			pressed_index = i
			press_time = 0.12
			letter_pressed.emit(_letter_at(i))
			accept_event()
			queue_redraw()
			return


func _process(delta: float) -> void:
	if press_time > 0.0:
		press_time -= delta
		if press_time <= 0.0:
			pressed_index = -1
		queue_redraw()


func _draw() -> void:
	var centers := _hex_centers()
	for i in centers.size():
		var c: Vector2 = centers[i]
		var r := R * (0.9 if i == pressed_index else 1.0)
		var fill := Color(0.98, 0.66, 0.12) if i == 0 else Color(1, 0.95, 0.82)
		var edge := Color(0.72, 0.42, 0.05) if i == 0 else Color(0.85, 0.7, 0.4)
		var pts := _hex_points(c, r)
		draw_colored_polygon(pts, fill)
		pts.append(pts[0])
		draw_polyline(pts, edge, 4.0, true)
		var l := _letter_at(i)
		var fs := 46
		var s := font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var tc := Color(0.25, 0.12, 0.02)
		draw_string(font, c + Vector2(-s.x / 2.0, fs * 0.36), l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tc)
