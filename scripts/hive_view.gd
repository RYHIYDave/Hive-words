class_name HiveView
extends Control
## Opened hive, in 3D: the boxes come apart into an exploded stack and you tap
## a frame to slide it out and look at it, bees, queen and all. Deep frames can
## be switched between brood and honey while you hold them.
## Main owns the rules (spending honey, Brian's tips); this only shows and
## reports taps.

signal frame_tapped(box: int, frame: int)
## The held frame's special job: "split", "harvest", "mites" or "beetles".
signal frame_action(box: int, frame: int, kind: String)
signal add_box(type: String)
signal closed

const D := preload("res://scripts/game_data.gd")
const Hive3DScript := preload("res://scripts/hive3d.gd")
const HONEY_ICON := preload("res://art/ui/honey.png")
const BEE_ICON := preload("res://art/bees/worker.png")
# Tabs show a crop of the real frame photo, plus an icon: a bee for brood
# (baby bees), a honey drop for honey. Flat brown/gold read badly (David).
const TAB_BROOD := preload("res://art/hive3d/frame_brood.png")
const TAB_HONEY := preload("res://art/hive3d/frame_honey_capped.png")
const TAB_SUPER := preload("res://art/hive3d/super_honey_capped.png")

const PANEL := Rect2(20, 92, 680, 1074)
const VIEW := Rect2(30, 236, 660, 500)
# Big frame tabs under the 3D hive: one row per box (top box on top), one tab
# per frame. Slide a finger along them and let go to pull that frame.
const TABS := Rect2(30, 744, 660, 132)
const INK := Color(0.24, 0.13, 0.03)

var hive: Node2D
var title := "Hive"
var font: Font
var hint: Label
var deep_button: Button
var super_button: Button
var use_button: Button
var action_button: Button
var action := ""
var back_button: Button
var done_button: Button
var note: Label
var viewport: SubViewport
var model: Node3D
var held := Vector2i(-1, -1)
var pulled_once := false


func _ready() -> void:
	font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = Vector2(720, 1280)
	hint = _label(Vector2(PANEL.position.x + 24, PANEL.position.y + 70), Vector2(PANEL.size.x - 48, 34), 20, Color(0.45, 0.3, 0.12))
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
	note = _label(Vector2(PANEL.position.x + 24, TABS.end.y + 2), Vector2(PANEL.size.x - 48, 108), 20, Color(0.55, 0.28, 0.02))
	var by := PANEL.end.y - 170
	deep_button = _button(Vector2(44, by), Vector2(306, 70), func(): add_box.emit("deep"))
	super_button = _button(Vector2(370, by), Vector2(306, 70), func(): add_box.emit("super"))
	use_button = _button(Vector2(44, by), Vector2(306, 70), func(): frame_tapped.emit(held.x, held.y))
	back_button = _button(Vector2(370, by), Vector2(306, 70), func(): model.put_back())
	back_button.text = "Put it back"
	done_button = _button(Vector2(170, by + 86), Vector2(380, 66), func(): closed.emit())
	done_button.text = "Close the hive"
	action_button = _button(Vector2(170, by + 86), Vector2(380, 66), func(): frame_action.emit(held.x, held.y, action))
	action_button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	action_button.add_theme_constant_override("icon_max_width", 28)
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
	# One hint until the player has pulled a frame; no stats (David: too much text).
	hint.text = "" if pulled_once else "Slide along the tabs to pull a frame."
	deep_button.text = "Buy a deep in the shop" if hive.can_add("deep") else "Deeps full"
	deep_button.disabled = not hive.can_add("deep")
	super_button.text = "Buy a super in the shop" if hive.can_add("super") else "Supers full"
	super_button.disabled = not hive.can_add("super")
	if held.x >= 0:
		var f: Dictionary = hive.boxes[held.x]["frames"][held.y]
		var deep: bool = hive.boxes[held.x]["type"] == "deep"
		use_button.text = "Make it honey" if f["use"] == "brood" else "Make it brood"
		action = _action_for(held.x, held.y)
		match action:
			"split": action_button.text = "Split with this queen"
			"beetles": action_button.text = "Squash the beetles %d" % int(D.BEETLE_COST)
			"mites": action_button.text = "Mite check %d" % int(D.MITE_CHECK_COST)
			"harvest": action_button.text = "Harvest it (+$%d)" % harvest_cash()
		action_button.icon = HONEY_ICON if action in ["beetles", "mites"] else null
		_show_hold_buttons(true)
	queue_redraw()


## What the frame in your hands needs, if anything. Most urgent first.
func _action_for(bi: int, fi: int) -> String:
	var f: Dictionary = hive.boxes[bi]["frames"][fi]
	if f.get("qcell", "") == "capped":
		return "split"
	if f.get("pest", "") == "beetles":
		return "beetles"
	if hive.mites and f["drawn"] and f["use"] == "brood":
		return "mites"
	if hive.can_harvest(bi, fi):
		return "harvest"
	return ""


## Cash a harvested frame brings: its share of honey at the harvest price.
func harvest_cash() -> int:
	return int(minf(hive.honey, D.HONEY_PER_HONEY_FRAME)) * D.HARVEST_PRICE


func _show_hold_buttons(on: bool) -> void:
	var can_switch := false
	if on and held.x >= 0:
		can_switch = hive.boxes[held.x]["type"] == "deep" and not hive.boxes[held.x]["frames"][held.y].has("qcell")
	use_button.visible = on and can_switch
	back_button.position.x = 370.0 if can_switch else (720.0 - back_button.size.x) / 2.0
	back_button.visible = on
	action_button.visible = on and action != ""
	done_button.visible = not action_button.visible
	deep_button.visible = false   # boxes are bought in the shop
	super_button.visible = false


func _on_picked(bi: int, fi: int) -> void:
	held = Vector2i(bi, fi)
	pulled_once = true
	_show_hold_buttons(true)
	note.text = _describe(bi, fi)
	refresh()


func _on_returned() -> void:
	held = Vector2i(-1, -1)
	action = ""
	_show_hold_buttons(false)
	note.text = ""
	refresh()


## What you're looking at on the frame in your hands: one short line,
## the most important thing first.
func _describe(bi: int, fi: int) -> String:
	var f: Dictionary = hive.boxes[bi]["frames"][fi]
	if f.has("qcell"):
		return "Capped queen cell! Split now, or they swarm tomorrow." if f["qcell"] == "capped" else "Queen cell, full of royal jelly. Capped by morning."
	if f.get("pest", "") == "beetles":
		return "Small hive beetles! They spoil the honey."
	if hive.mites and f["use"] == "brood" and f["drawn"]:
		return "Varroa mites: red dots on the bees."
	if model.inspected_has_queen():
		return "There's the queen! Long body, slow walk."
	var face: String = model.frames[model.inspected]["face"] if model.inspected >= 0 else ""
	match face:
		"foundation": return "Bare foundation. Bees still need to draw comb."
		"brood": return "Brood: capped pupae, larvae and eggs."
		"brood_young": return "Young brood: eggs and larvae."
		"honey_capped": return "Capped honey."
		"nectar": return "Nectar, still drying into honey."
	return "Empty comb, waiting for nectar."


## Called after the held frame changes, to redo its look.
func frame_changed() -> void:
	if held.x >= 0:
		model.update_held()
		note.text = _describe(held.x, held.y)
	refresh()


var scrub := Vector2i(-1, -1)   # tab under the finger while sliding
var pressing := false
var clock := 0.0


func _process(delta: float) -> void:
	if visible:
		clock += delta
		queue_redraw()


## Box and frame of the tab at this point, or (-1, -1).
func _tab_at(pos: Vector2) -> Vector2i:
	if hive == null or not TABS.grow(6).has_point(pos):
		return Vector2i(-1, -1)
	var nb: int = hive.boxes.size()
	var row_h := TABS.size.y / nb
	var row := clampi(int((pos.y - TABS.position.y) / row_h), 0, nb - 1)
	var bi := nb - 1 - row
	var n: int = hive.boxes[bi]["frames"].size()
	var fi := clampi(int((pos.x - TABS.position.x) / (TABS.size.x / n)), 0, n - 1)
	return Vector2i(bi, fi)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and pressing:
		var t := _tab_at(ev.position)
		if t != scrub and t.x >= 0:
			scrub = t
			model.hover(t.x, t.y)
		accept_event()
		return
	if not (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	accept_event()
	var pos: Vector2 = ev.position
	if ev.pressed:
		var t := _tab_at(pos)
		if t.x >= 0:
			pressing = true
			scrub = t
			model.hover(t.x, t.y)
		elif VIEW.has_point(pos):
			model.tap(pos - VIEW.position)
	elif pressing:
		pressing = false
		var t := _tab_at(pos)
		if t.x < 0:
			t = scrub
		model.hover(-1, -1)
		scrub = Vector2i(-1, -1)
		if t.x >= 0:
			model.pick(t.x, t.y)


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
	_draw_tabs()


func _draw_tabs() -> void:
	var nb: int = hive.boxes.size()
	var row_h := TABS.size.y / nb
	var pulse := 0.5 + 0.5 * sin(clock * 6.0)
	for row in nb:
		var bi := nb - 1 - row
		var frames: Array = hive.boxes[bi]["frames"]
		var n := frames.size()
		var w := TABS.size.x / n
		for fi in n:
			var f: Dictionary = frames[fi]
			var r := Rect2(TABS.position.x + fi * w + 3, TABS.position.y + row * row_h + 3, w - 6, row_h - 6)
			var a := _action_for(bi, fi)
			if a == "harvest" and not hive.honey_bound():
				a = ""
			if a != "" or f.has("qcell"):
				draw_rect(r.grow(3), Color(1, 0.85, 0.2, 0.35 + 0.5 * pulse), false, 4.0)
			_draw_tab_face(r, f, hive.boxes[bi]["type"] == "deep", a == "" and not f.has("qcell"))
			var here := Vector2i(bi, fi)
			if here == scrub or here == held:
				draw_rect(r.grow(2), INK, false, 3.0)
			var c := r.get_center()
			var s := minf(r.size.y * 0.32, 14.0)
			if f.has("qcell"):
				var gold := Color(1, 0.9, 0.3) if f["qcell"] == "capped" else Color(1, 1, 1, 0.8)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-s, s * 0.6), c + Vector2(-s, -s * 0.6), c + Vector2(-s * 0.45, 0),
					c + Vector2(0, -s * 0.9), c + Vector2(s * 0.45, 0), c + Vector2(s, -s * 0.6), c + Vector2(s, s * 0.6)]), gold)
			elif a == "beetles":
				draw_circle(c, s * 0.6, Color(0.15, 0.1, 0.06))
				for k in [-1.0, 1.0]:
					draw_line(c + Vector2(s * 0.5 * k, 0), c + Vector2(s * k, -s * 0.5), Color(0.15, 0.1, 0.06), 2.0)
					draw_line(c + Vector2(s * 0.5 * k, s * 0.2), c + Vector2(s * k, s * 0.6), Color(0.15, 0.1, 0.06), 2.0)
			elif a == "mites":
				for o in [Vector2(-0.4, -0.3), Vector2(0.4, 0.1), Vector2(-0.1, 0.5)]:
					draw_circle(c + o * s, s * 0.28, Color(0.8, 0.1, 0.05))
			elif a == "harvest":
				draw_rect(Rect2(c + Vector2(-s * 0.55, -s * 0.4), Vector2(s * 1.1, s * 1.1)), Color(1, 0.95, 0.8))
				draw_rect(Rect2(c + Vector2(-s * 0.65, -s * 0.75), Vector2(s * 1.3, s * 0.4)), Color(0.85, 0.55, 0.2))


## A tab: the frame's photo (center crop) with a brood or honey icon.
## Bare foundation is a pale empty slot.
func _draw_tab_face(r: Rect2, f: Dictionary, deep: bool, show_icon: bool) -> void:
	if not f["drawn"]:
		draw_rect(r, Color(0.96, 0.92, 0.82))
		draw_rect(r, Color(0.7, 0.6, 0.45), false, 2.0)
		return
	var brood: bool = f["use"] == "brood"
	var tex: Texture2D = TAB_BROOD if brood else (TAB_HONEY if deep else TAB_SUPER)
	var ts := tex.get_size()
	# Crop the middle of the photo to the tab's shape.
	var aspect := r.size.x / r.size.y
	var src_h := ts.y * 0.55
	var src := Rect2(ts.x / 2 - src_h * aspect / 2, ts.y / 2 - src_h / 2, src_h * aspect, src_h)
	draw_texture_rect_region(tex, r, src)
	draw_rect(r, Color(0.45, 0.28, 0.08), false, 2.0)
	if not show_icon:
		return
	var icon: Texture2D = BEE_ICON if brood else HONEY_ICON
	var s := minf(r.size.y - 6, 26.0)
	var isz := icon.get_size()
	var w := s * isz.x / isz.y
	var c := r.get_center()
	draw_circle(c, s * 0.62, Color(1, 0.98, 0.9, 0.85))
	draw_texture_rect(icon, Rect2(c - Vector2(w, s) / 2, Vector2(w, s)), false)
