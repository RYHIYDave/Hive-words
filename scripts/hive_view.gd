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
## The "find the queen" walkthrough finished (first hive visit).
signal quest_done
signal frame_moved

const D := preload("res://scripts/game_data.gd")
const Hive3DScript := preload("res://scripts/hive3d.gd")
const HONEY_ICON := preload("res://art/ui/honey.png")
const BEE_ICON := preload("res://art/bees/worker.png")
# Tabs show a crop of the real frame photo, plus an icon: a bee for brood
# (baby bees), a honey drop for honey. Flat brown/gold read badly (David).
const TAB_BROOD := preload("res://art/hive3d/frame_brood.png")
const TAB_HONEY := preload("res://art/hive3d/frame_honey_capped.png")
const TAB_SUPER := preload("res://art/hive3d/super_honey_capped.png")
const TAB_COMB := preload("res://art/hive3d/comb.png")
var fills := {}        # this hive's honey per frame, refreshed each draw
var tab_key := Vector2i(-1, -1)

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
# "Find the queen" (David): pull a brood frame, see brood, pollen, nectar and
# capped honey light up one at a time, then find the frame with the queen.
var bees_info := {}
var picks: Array = []          # split: frames chosen to go with the queen cell
var need := {"brood": 0, "honey": 0}
var qcell_at := Vector2i(-1, -1)
var quest := ""               # "", "pull_brood", "parts", "find_queen", "queen"
var quest_tab := Vector2i(-1, -1)
var quest_part := 0
var overlay: Control   # sits above the 3D view, for the walkthrough rings
const PARTS := [
	["Brood: baby bees", Vector2(0.5, 0.66), 80.0],
	["Pollen: bee bread", Vector2(0.6, 0.1), 40.0],
	["Nectar: not honey yet", Vector2(0.14, 0.3), 40.0],
	["Capped honey", Vector2(0.92, 0.07), 38.0],
]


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
	viewport.msaa_3d = Viewport.MSAA_DISABLED   # MSAA buffers cost iPhones memory (crash reports, Dec 20)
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
	back_button.text = "Put the frame back"
	done_button = _button(Vector2(170, by + 86), Vector2(380, 66), func(): closed.emit())
	done_button.text = "Close the hive"
	action_button = _button(Vector2(170, by + 86), Vector2(380, 66), _on_action)
	action_button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	action_button.add_theme_constant_override("icon_max_width", 28)
	overlay = Control.new()
	overlay.position = Vector2.ZERO
	overlay.size = size
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	overlay.draw.connect(_draw_quest)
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
	bees_info = bees
	title = name
	note.text = ""
	held = Vector2i(-1, -1)
	quest = ""
	quest_tab = Vector2i(-1, -1)
	picks = []
	qcell_at = Vector2i(-1, -1)
	visible = true
	_show_hold_buttons(false)
	model.build(h, bees)
	refresh()


## Slides the frame in your hands to another slot in its box (swapping with
## what's there): empty comb in by the brood, honey out to the edges (David 12:58).
func _move_held(to: int) -> void:
	var bi := held.x
	hive.move_frame(bi, held.y, to)
	moved_once = true
	rebuild()
	flash("Moved.")
	frame_moved.emit()


## Rebuilds the 3D hive after a box was added while it's open.
func rebuild() -> void:
	if hive == null:
		return
	model.build(hive, bees_info)
	held = Vector2i(-1, -1)
	action = ""
	note.text = ""
	_show_hold_buttons(false)
	refresh()


func flash(text: String) -> void:
	note.text = text


func refresh() -> void:
	if hive == null:
		return
	# One hint until the player has pulled a frame; no stats (David: too much text).
	if quest != "":
		_quest_hint()
	else:
		if not pulled_once:
			hint.text = "Slide along the tabs to pull a frame."
		elif held.x >= 0 and not turned_once:
			hint.text = "Drag the frame to see the other side"
		elif held.x >= 0 and not moved_once:
			hint.text = "Drag a tab to move the frame"
		else:
			hint.text = ""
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
			"harvest": action_button.text = "Harvest the frame (+$%d)" % harvest_cash()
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
	can_switch = false   # the bees decide what goes in a frame (David 12:24)
	use_button.visible = false
	back_button.position.x = 370.0 if can_switch else (720.0 - back_button.size.x) / 2.0
	back_button.visible = on
	action_button.visible = on and action != ""
	done_button.visible = not action_button.visible
	deep_button.visible = false   # boxes are bought in the shop
	super_button.visible = false


func _on_picked(bi: int, fi: int) -> void:
	held = Vector2i(bi, fi)
	if not turned_once and quest == "":
		# Show that it turns (David 14:44: rotating wasn't obvious).
		demo_t = 2.8
		get_tree().create_timer(0.5).timeout.connect(model.demo_spin)
	pulled_once = true
	_quest_picked(bi, fi)
	_show_hold_buttons(true)
	note.text = _describe(bi, fi) if quest == "" else ""
	refresh()


func _on_returned() -> void:
	held = Vector2i(-1, -1)
	action = ""
	_show_hold_buttons(false)
	if quest == "split_pick":
		_pick_buttons()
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
var turned_once := false
var demo_t := 0.0             # seconds left on the "drag to turn" arrows
var moving := false             # dragging the held frame's tab to a new slot
var moved_once := false
var turning := false            # dragging the held frame around
var turn_from := Vector2.ZERO
var turn_last := Vector2.ZERO
var clock := 0.0


func _process(delta: float) -> void:
	demo_t = maxf(demo_t - delta, 0.0)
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
	if ev is InputEventMouseMotion and turning:
		model.spin_by((ev.position.x - turn_last.x) * 0.012)
		turn_last = ev.position
		accept_event()
		return
	if turning and ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
		turning = false
		accept_event()
		if ev.position.distance_to(turn_from) < 14.0:
			model.tap(ev.position - VIEW.position)   # a plain tap puts it back
		else:
			model.settle()
			if not turned_once:
				turned_once = true
				refresh()
		return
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
		moving = t.x >= 0 and t == held and quest == ""
		if t.x >= 0:
			pressing = true
			scrub = t
			model.hover(t.x, t.y)
		elif _quest_tap():
			pass
		elif VIEW.has_point(pos) and quest != "split_pick" and model.inspected >= 0 and not model.busy:
			turning = true
			turn_from = pos
			turn_last = pos
		elif VIEW.has_point(pos) and quest != "split_pick":
			model.tap(pos - VIEW.position)
	elif pressing:
		pressing = false
		var t := _tab_at(pos)
		if t.x < 0:
			t = scrub
		model.hover(-1, -1)
		scrub = Vector2i(-1, -1)
		if moving:
			moving = false
			if t.x == held.x and t != held:
				_move_held(t.y)
			return
		if t.x >= 0:
			if quest == "split_pick":
				_toggle_pick(t)
			else:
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
	overlay.queue_redraw()


func _draw_tabs() -> void:
	fills = hive.frame_fills()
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
			tab_key = Vector2i(bi, fi)
			_draw_tab_face(r, f, hive.boxes[bi]["type"] == "deep", a == "" and not f.has("qcell"))
			var here := Vector2i(bi, fi)
			if here == quest_tab and quest in ["pull_brood", "find_queen", "split"] and here != held:
				draw_rect(r.grow(5), Color(1, 0.45, 0.0, 0.5 + 0.5 * pulse), false, 6.0)
			if quest == "split_pick":
				if picks.has(here):
					draw_rect(r.grow(5), Color(0.25, 0.75, 0.2), false, 6.0)
				elif here == qcell_at:
					draw_rect(r.grow(5), Color(0.25, 0.75, 0.2, 0.7), false, 4.0)
				elif _pickable(bi, fi) and _picked_count(f["use"]) < need[f["use"]]:
					draw_rect(r.grow(5), Color(1, 0.45, 0.0, 0.4 + 0.5 * pulse), false, 5.0)
			if moving and here == scrub and here.x == held.x and here != held:
				draw_rect(r.grow(5), Color(0.25, 0.75, 0.2), false, 6.0)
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
	if brood:
		draw_texture_rect_region(tex, r, src)
	else:
		# Empty comb, filled from the top as far as this frame's honey goes.
		var fill: float = fills.get(tab_key, 0.0)
		draw_texture_rect_region(TAB_COMB, r, Rect2(0, 0, 256, 256 / aspect))
		if fill > 0.0:
			var fr := Rect2(r.position, Vector2(r.size.x, r.size.y * fill))
			draw_texture_rect_region(tex, fr, Rect2(src.position, Vector2(src.size.x, src.size.y * fill)))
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


func start_quest() -> void:
	if model.queen_frame.x < 0:
		return
	# Any brood frame but the queen's, so finding her is its own step.
	quest_tab = model.queen_frame
	for bi in hive.boxes.size():
		for fi in hive.boxes[bi]["frames"].size():
			var f: Dictionary = hive.boxes[bi]["frames"][fi]
			if f["drawn"] and f["use"] == "brood" and Vector2i(bi, fi) != model.queen_frame:
				quest_tab = Vector2i(bi, fi)
	quest = "pull_brood"
	quest_part = 0
	_quest_hint()


func _on_action() -> void:
	if quest == "split_pick":
		frame_action.emit(qcell_at.x, qcell_at.y, "split_go")
		return
	if action == "split":
		_start_pick()
		return
	frame_action.emit(held.x, held.y, action)


## After "Split with this queen": she goes back in for a moment while you
## choose a few frames of brood and honey to send along (David 12:22).
func _start_pick() -> void:
	qcell_at = held
	picks = []
	var have := {"brood": 0, "honey": 0}
	for bi in hive.boxes.size():
		for fi in hive.boxes[bi]["frames"].size():
			if _pickable(bi, fi):
				have[hive.boxes[bi]["frames"][fi]["use"]] += 1
	need = {"brood": mini(D.SPLIT_BROOD_FRAMES - 1, have["brood"]), "honey": mini(D.SPLIT_HONEY_FRAMES, have["honey"])}
	quest = "split_pick"
	quest_tab = Vector2i(-1, -1)
	model.put_back()
	_quest_hint()
	_pick_buttons()


func _pickable(bi: int, fi: int) -> bool:
	var f: Dictionary = hive.boxes[bi]["frames"][fi]
	if not f["drawn"] or f.has("qcell") or Vector2i(bi, fi) == qcell_at:
		return false
	return f["use"] == "honey" or hive.boxes[bi]["type"] == "deep"


func _picked_count(use: String) -> int:
	var n := 0
	for p in picks:
		if hive.boxes[p.x]["frames"][p.y]["use"] == use:
			n += 1
	return n


func _toggle_pick(t: Vector2i) -> void:
	if not _pickable(t.x, t.y):
		return
	if picks.has(t):
		picks.erase(t)
	else:
		var use: String = hive.boxes[t.x]["frames"][t.y]["use"]
		if _picked_count(use) >= need[use]:
			return
		picks.append(t)
	_quest_hint()
	_pick_buttons()
	queue_redraw()


func _pick_buttons() -> void:
	var ok: bool = _picked_count("brood") >= int(need["brood"]) and _picked_count("honey") >= int(need["honey"])
	action_button.text = "Move them to a new stand"
	action_button.icon = null
	action_button.visible = ok
	done_button.visible = not ok
	back_button.visible = false
	use_button.visible = false


## Split walkthrough: the capped queen cell's frame glows until you pull it.
func start_split_quest() -> void:
	for bi in hive.boxes.size():
		for fi in hive.boxes[bi]["frames"].size():
			if hive.boxes[bi]["frames"][fi].get("qcell", "") == "capped":
				quest = "split"
				quest_tab = Vector2i(bi, fi)
				_quest_hint()
				return


func _quest_hint() -> void:
	match quest:
		"split": hint.text = "Take her to a new stand" if held == quest_tab else "Pull the queen cell frame"
		"split_pick":
			var b: int = need["brood"] - _picked_count("brood")
			var hn: int = need["honey"] - _picked_count("honey")
			var parts: Array = []
			if b > 0:
				parts.append("%d brood" % b)
			if hn > 0:
				parts.append("%d honey" % hn)
			hint.text = "Send %s with her" % " + ".join(parts) if parts else "Ready to move"
		"pull_brood": hint.text = "Pull the glowing frame"
		"parts": hint.text = "Tap to see more"
		"find_queen": hint.text = "Find the queen"
		"queen": hint.text = "The queen! She lays up to 2,000 eggs a day."
		_: hint.text = ""


## Moves the walkthrough on when a frame comes out.
func _quest_picked(bi: int, fi: int) -> void:
	var here := Vector2i(bi, fi)
	if quest == "pull_brood" and here == quest_tab:
		quest = "queen" if here == model.queen_frame else "parts"
		quest_part = 0
	elif quest == "find_queen" and here == model.queen_frame:
		quest = "queen"
		get_tree().create_timer(5.0).timeout.connect(_finish_quest)
	elif quest == "queen" and here == model.queen_frame:
		pass
	_quest_hint()


func _quest_tap() -> bool:
	if quest != "parts":
		return false
	quest_part += 1
	if quest_part >= PARTS.size():
		quest = "find_queen"
		quest_tab = model.queen_frame
	_quest_hint()
	return true


func _finish_quest() -> void:
	if quest == "":
		return
	quest = ""
	quest_tab = Vector2i(-1, -1)
	_quest_hint()
	quest_done.emit()


## Curved arrows and a finger-free "Drag" tag over the held frame while it
## shows off that it turns.
func _draw_turn_hint() -> void:
	if demo_t <= 0.0 or held.x < 0:
		return
	var o := overlay
	var a := clampf(demo_t * 2.0, 0.0, 1.0)
	var c := VIEW.position + VIEW.size * Vector2(0.5, 0.48)
	var col := Color(1, 0.55, 0.05, 0.95 * a)
	for side in [-1.0, 1.0]:
		var sd: float = side
		var from: float = PI * 0.5 - sd * 0.35
		var to: float = PI * 0.5 - sd * 1.15
		o.draw_arc(c + Vector2(0, -150), 250.0, from, to, 24, col, 9.0, true)
		var tip_ang: float = to
		var tip := c + Vector2(0, -150) + Vector2(cos(tip_ang), sin(tip_ang)) * 250.0
		var dir: Vector2 = Vector2(-sin(tip_ang), cos(tip_ang)) * -sd
		o.draw_colored_polygon(PackedVector2Array([tip + dir * 26.0, tip + dir.orthogonal() * 16.0, tip - dir.orthogonal() * 16.0]), col)
	var label := "Drag to turn the frame"
	var fs := 30
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 36
	var r := Rect2(c.x - w / 2, c.y + 150, w, 52)
	o.draw_rect(r, Color(0.35, 0.2, 0.05, 0.85 * a))
	o.draw_string(font, r.position + Vector2(18, 37), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.95, 0.8, a))


func _draw_quest() -> void:
	_draw_turn_hint()
	if quest == "" or hive == null or model.facing_back() or model.spin != roundf(model.spin / PI) * PI:
		return
	var o := overlay
	var pulse := 0.5 + 0.5 * sin(clock * 6.0)
	var spot := Vector2(-1, -1)
	var label := ""
	var rad := 50.0
	if quest == "parts" and held.x >= 0:
		var part: Array = PARTS[quest_part]
		spot = model.face_point(part[1])
		label = part[0]
		rad = part[2]
	elif quest == "queen":
		spot = model.queen_point()
		label = "Queen"
		rad = 40.0
	if spot.x < 0:
		return
	var c := VIEW.position + spot
	o.draw_arc(c, rad + 6.0 * pulse, 0, TAU, 48, Color(1, 0.45, 0.0, 0.9), 7.0, true)
	o.draw_arc(c, rad + 6.0 * pulse, 0, TAU, 48, Color(1, 1, 0.7, 0.6), 2.0, true)
	# A wax chip with the name, above the ring (below it near the top).
	var fs := 28
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 30
	var y := c.y - rad - 56 if c.y - rad - 56 > VIEW.position.y else c.y + rad + 10
	var r := Rect2(clampf(c.x - w / 2, VIEW.position.x, VIEW.end.x - w), y, w, 46)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.72, 0.15)
	sb.border_color = Color(0.55, 0.3, 0.05)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	o.draw_style_box(sb, r)
	o.draw_string(font, r.position + Vector2(15, 33), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
