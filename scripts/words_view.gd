class_name WordsView
extends Control
## Found-words list for the current letters, grouped by word length, with how
## many words of each length the puzzle has. Unfound words stay hidden: only
## their count shows.

signal closed

const PuzzleScript := preload("res://scripts/puzzle.gd")
const PANEL := Rect2(20, 90, 680, 1100)
const INK := Color(0.24, 0.13, 0.03)

var title: Label
var body: RichTextLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = Vector2(720, 1280)
	title = Label.new()
	title.position = Vector2(PANEL.position.x, PANEL.position.y + 14)
	title.size = Vector2(PANEL.size.x, 50)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", INK)
	add_child(title)
	body = RichTextLabel.new()
	body.position = Vector2(PANEL.position.x + 30, PANEL.position.y + 80)
	body.size = Vector2(PANEL.size.x - 60, PANEL.size.y - 80 - 110)
	body.bbcode_enabled = true
	body.scroll_active = true
	body.add_theme_font_size_override("normal_font_size", 22)
	body.add_theme_font_size_override("bold_font_size", 23)
	body.add_theme_color_override("default_color", INK)
	add_child(body)
	var b := Button.new()
	b.text = "Close"
	b.position = Vector2(170, PANEL.end.y - 90)
	b.size = Vector2(380, 66)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(func(): closed.emit())
	add_child(b)
	visible = false


## Fills the list from the puzzle's words and the ones found so far.
func show_for(puzzle: RefCounted) -> void:
	var total := {}
	var found := {}
	var pang_total := 0
	var pang_found := 0
	for w in puzzle.words.keys():
		var n: int = w.length()
		total[n] = total.get(n, 0) + 1
		if puzzle.pangrams.has(w):
			pang_total += 1
			if puzzle.found_this_wave.has(w):
				pang_found += 1
	for w in puzzle.found_this_wave.keys():
		var n: int = w.length()
		if not found.has(n):
			found[n] = []
		found[n].append(w)
	title.text = "Words: %d of %d found" % [puzzle.found_this_wave.size(), puzzle.words.size()]
	var lens := total.keys()
	lens.sort()
	var t := ""
	for n in lens:
		var got: Array = found.get(n, [])
		got.sort()
		var label := "%d letters" % n
		t += "[b]%s: %d of %d[/b]" % [label, got.size(), total[n]]
		if got.size() == total[n]:
			t += "  [color=#2e7d32]all found![/color]"
		t += "\n"
		if got.is_empty():
			t += "[color=#9a8466]none yet[/color]\n\n"
		else:
			var shown: Array = []
			for w in got:
				shown.append("[color=#b8860b]%s[/color]" % w if puzzle.pangrams.has(w) else w)
			t += ", ".join(shown) + "\n\n"
	t += "[b]Pangrams: %d of %d[/b] [color=#9a8466](all 7 letters, shown in gold)[/color]" % [pang_found, pang_total]
	body.text = t
	visible = true
	queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		accept_event()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.97, 0.88)
	sb.border_color = Color(0.72, 0.45, 0.08)
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(22)
	draw_style_box(sb, PANEL)
