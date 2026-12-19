class_name HiveView
extends Control
## Opened hive, in 3D: the boxes come apart into an exploded stack and you tap
## a frame to slide it out and look at it, bees, queen and all. Deep frames can
## be switched between brood and honey while you hold them.
## Main owns the rules (spending honey, Brian's tips); this only shows and
## reports taps.

signal frame_tapped(box: int, frame: int)
signal add_box(type: String)
signal closed

const D := preload("res://scripts/game_data.gd")
const Hive3DScript := preload("res://scripts/hive3d.gd")

const PANEL := Rect2(20, 100, 680, 1080)
const VIEW := Rect2(30, 236, 660, 640)
const INK := Color(0.24, 0.13, 0.03)

var hive: Node2D
var title := "Hive"
var font: Font
var info: Label
var hint: Label
var deep_button: Button
var super_button: Button
var use_button: Button
var back_button: Button
var done_button: Button
var note: Label
var viewport: SubViewport
var model: Node3D
var held := Vector2i(-1, -1)


func _ready() -> void:
	font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = Vector2(720, 1280)
	info = _label(PANEL.position + Vector2(24, 64), Vector2(PANEL.size.x - 48, 70), 20, INK)
	hint = _label(Vector2(PANEL.position.x + 24, VIEW.position.y - 6), Vector2(PANEL.size.x - 48, 30), 17, Color(0.45, 0.3, 0.12))
	hint.text = "Tap a box right over the frame you want. Tacks: brown = brood, gold = honey."
	var box := SubViewportContainer.new()
	box.position = VIEW.position
	box.size = VIEW.size
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	viewport = SubViewport.new()
	viewport.size = Vector2i(VIEW.size)
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	box.add_child(viewport)
	model = Hive3DScript.new()
	viewport.add_child(model)
	model.frame_picked.connect(_on_picked)
	model.frame_returned.connect(_on_returned)
	note = _label(Vector2(PANEL.position.x + 24, VIEW.end.y + 2), Vector2(PANEL.size.x - 48, 124), 17, Color(0.55, 0.28, 0.02))
	var by := PANEL.end.y - 170
	deep_button = _button(Vector2(44, by), Vector2(306, 70), func(): add_box.emit("deep"))
	super_button = _button(Vector2(370, by), Vector2(306, 70), func(): add_box.emit("super"))
	use_button = _button(Vector2(44, by), Vector2(306, 70), func(): frame_tapped.emit(held.x, held.y))
	back_button = _button(Vector2(370, by), Vector2(306, 70), func(): model.put_back())
	back_button.text = "Put it back"
	done_button = _button(Vector2(170, by + 86), Vector2(380, 66), func(): closed.emit())
	done_button.text = "Close the hive"
	_show_hold_buttons(false)
	visible = false


func _label(pos: Vector2, sz: Vector2, fs: int, c: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = sz
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	add_child(l)
	return l


func _button(pos: Vector2, sz: Vector2, cb: Callable) -> Button:
	var b := Button.new()
	b.position = pos
	b.size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 21)
	b.pressed.connect(cb)
	add_child(b)
	return b


## `bees` gives the colony's numbers: workers, soldiers, nurses, drones.
func open(h: Node2D, name: String, bees: Dictionary = {}) -> void:
	hive = h
	title = name
	note.text = ""
	held = Vector2i(-1, -1)
	visible = true
	_show_hold_buttons(false)
	model.build(h, bees)
	refresh()


func flash(text: String) -> void:
	note.text = text


func refresh() -> void:
	if hive == null:
		return
	info.text = "Holds %d honey (has %d). Room for %d foragers and %d guards.\nComb drawn on %d of %d frames." % [
		int(hive.cap()), int(hive.honey), hive.worker_cap(), hive.soldier_cap(),
		hive.drawn_frames(), hive.total_frames()]
	deep_button.text = "Buy a deep in the shop" if hive.can_add("deep") else "Deeps full"
	deep_button.disabled = not hive.can_add("deep")
	super_button.text = "Buy a super in the shop" if hive.can_add("super") else "Supers full"
	super_button.disabled = not hive.can_add("super")
	if held.x >= 0:
		var f: Dictionary = hive.boxes[held.x]["frames"][held.y]
		var deep: bool = hive.boxes[held.x]["type"] == "deep"
		use_button.disabled = not deep
		use_button.text = ("Make it a honey frame" if f["use"] == "brood" else "Make it a brood frame") if deep else "Supers: honey only"
		if f.has("qcell"):
			use_button.text = "Split with this queen" if f["qcell"] == "capped" else "Queen cell: wait"
	queue_redraw()


func _show_hold_buttons(on: bool) -> void:
	use_button.visible = on
	back_button.visible = on
	deep_button.visible = not on
	super_button.visible = not on


func _on_picked(bi: int, fi: int) -> void:
	held = Vector2i(bi, fi)
	_show_hold_buttons(true)
	note.text = _describe(bi, fi)
	refresh()


func _on_returned() -> void:
	held = Vector2i(-1, -1)
	_show_hold_buttons(false)
	note.text = ""
	refresh()


## What you're looking at on the frame in your hands.
func _describe(bi: int, fi: int) -> String:
	var f: Dictionary = hive.boxes[bi]["frames"][fi]
	var where := "%s, frame %d" % ["Deep" if hive.boxes[bi]["type"] == "deep" else "Super", fi + 1]
	var t := ""
	var face: String = model.frames[model.inspected]["face"] if model.inspected >= 0 else ""
	match face:
		"foundation":
			t = "Bare wax foundation. Spell 3-letter words and the bees will draw it into comb (for %s)." % f["use"]
		"brood":
			t = "A brood nest. Middle: CAPPED BROOD (tan caps, bees pupating). Ring: LARVAE (white grubs in jelly), then EGGS (tiny white rice grains). Then POLLEN (colored), and CAPPED HONEY (white caps) on top. Pale nurse bees feed the larvae."
		"brood_young":
			t = "Young brood: lots of EGGS (tiny white grains) and LARVAE (white grubs), little capped brood yet. This queen is still building up."
		"honey_capped":
			t = "CAPPED HONEY: white wax caps go on once bees fan the nectar down to honey. A band of shiny UNCAPPED NECTAR below is still drying."
		"nectar":
			t = "UNCAPPED NECTAR: shiny, wet cells. Bees fan it with their wings until it thickens into honey, then cap it."
		_:
			t = "Drawn comb, empty. Waiting for nectar."
	if f.has("qcell"):
		t = ("A capped QUEEN CELL hangs off the bottom, shaped like a peanut. A new queen is pupating inside. Split now, or tomorrow the colony swarms. " if f["qcell"] == "capped"
			else "A QUEEN CELL hangs off the bottom, open and full of royal jelly. The bees cap it overnight. ") + t
	if model.inspected_has_queen():
		t = "There's the queen! Long body, slow walk. She's laying at %d%%. " % int(round(hive.laying * 100)) + t
	return where + ": " + t


## Called after the held frame changes, to redo its look.
func frame_changed() -> void:
	if held.x >= 0:
		model.update_held()
		note.text = _describe(held.x, held.y)
	refresh()


func _gui_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	accept_event()
	var pos: Vector2 = ev.position
	if VIEW.has_point(pos):
		model.tap(pos - VIEW.position)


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
	draw_string(font, Vector2(PANEL.position.x, PANEL.position.y + 50), title,
		HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x, 34, INK)
