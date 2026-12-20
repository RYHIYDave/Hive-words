extends Node
## Hive Words prototype: game flow and UI.
## Build phase (untimed): spell words, each word builds something.
## Wave phase: predators attack, the colony defends itself, workers forage.

const D := preload("res://scripts/game_data.gd")
const IsoScript := preload("res://scripts/iso.gd")
const PuzzleScript := preload("res://scripts/puzzle.gd")
const FieldScript := preload("res://scripts/field.gd")
const PanelScript := preload("res://scripts/letter_panel.gd")
const SfxScript := preload("res://scripts/sfx.gd")
const BrianScript := preload("res://scripts/brian.gd")
const HiveViewScript := preload("res://scripts/hive_view.gd")
const ShopViewScript := preload("res://scripts/shop_view.gd")
const WordsViewScript := preload("res://scripts/words_view.gd")
const L := preload("res://scripts/brian_lines.gd")
const PointerScript := preload("res://scripts/pointer.gd")
const FlyIconScript := preload("res://scripts/fly_icon.gd")
const SpotlightScript := preload("res://scripts/spotlight.gd")
const HiveGaugeScript := preload("res://scripts/hive_gauge.gd")
const SAVE_PATH := "user://hive_words.cfg"

const W := 720.0
const TOP_H := 80.0
const FIELD_Y := 80.0
const HONEY := Color(1, 0.76, 0.15)
const INK := Color(0.24, 0.13, 0.03)
const PANEL_BG := Color(0.99, 0.95, 0.85)

const QUIPS := {
	"short": ["Too short. Bees need at least 3 letters.", "Three letters minimum, little buzzer."],
	"center": ["Every word needs the center letter.", "Missing the golden middle letter!"],
	"letters": ["Only the letters on the comb, please.", "That letter isn't in this hive."],
	"unknown": ["Not a word, but a lovely sound.", "The bees have never heard that one.", "Bzzt. Not in our dictionary.", "Creative! Sadly, not a word."],
	"used": ["Already used today. That word comes back tomorrow.", "You spelled that one already this wave."],
}
const RULES := (
	"[b]Spell words to grow your colony.[/b] Every word must use the [color=#c77800]center letter[/color] and be 3+ letters long.\n\n"
	+ "3 letters: a [b]new bee[/b]. New bees nurse the brood (fallen guards re-hatch faster) and become guards the next morning\n"
	+ "4 letters: [b]forager[/b] (a worker who fetches nectar and makes honey)\n"
	+ "5 letters: a [b]guard bee[/b] right now (stings one predator, then dies)\n"
	+ "6 letters: [b]wax comb[/b] on an empty frame, for when the frames fill up\n"
	+ "7 letters: a [b]flower[/b] to plant. 8: a [b]propolis seal[/b] (no thieves today). 9-10: an [b]alarm call[/b]. 11+: a [b]heat ball[/b]\n"
	+ "Pangram (all 7 letters): a new [b]queen[/b]. Tap an empty stand to split the hive: she moves in with frames of brood and honey from the selected hive. Words with a repeated letter raise [b]drones[/b]: she mates with up to 3 of them, and the more she meets, the faster she lays.\n\n"
	+ "Your [b]bees[/b] are the hive's health: attackers kill bees, and a hive with no bees is lost. [b]Honey[/b] is their food (they eat every night) and your money. Lose every hive and the run is over. Survive 10 waves and the black bear to win.\n\n"
	+ "Tap a hive to choose where new bees go. Tap the hive again to look inside. At dawn the [b]Shop[/b] sells honey and buys boxes, medicine and gear."
)
const KIND_LABEL := {
	"comb": "Wax comb", "worker": "Forager bee", "soldier": "Guard bee", "flower": "Flower",
	"propolis": "Propolis seal", "alarm": "Alarm call", "heatball": "Heat ball", "queen": "Queen", "nurse": "Nurse bee", "young": "Young bee",
}

var rng := RandomNumberGenerator.new()
var puzzle: Puzzle
var pool: Array = []           # every puzzle in data/puzzles.json
var puzzle_i := 0
var used_puzzles := {}         # pool indexes used this run
var field: Node2D
var panel: Control
var sfx: Node

var phase := "build"          # build, wave, tally, over
var wave_index := 0           # index of the next/current wave in D.WAVES
var current := ""
var credit := {}              # half-credit from words spelled during waves
var queens := 0
var drones := 0
var nuc_coming := false     # a store-bought nuc waits for a stand
var split_from: Array = []   # [hive, box, frame] of the queen cell going into a split
var mailed_queens := 0   # shop queens arrive already mated
var words_total := 0
var words_this_wave := 0
var lost_bees := 0
var bees_raised := 0
var honey_stolen := 0.0
var nectar_this_wave := 0.0
var kills := 0
var unlocked := {}            # field guide ids
var guide_queue: Array = []   # new entries to show at the wave tally
var wobble := 0.0
var brian: Control
var tips_seen := {}         # Brian lines already said (saved between visits)
var build_words := 0

# UI
var ui: Control
var ui_theme: Theme
var honey_label: Label
var wave_label: Label
var sky: Control
var preview_icon: Control
var word_label: Label
var result_label: Label
## Honey paid for the word being built, refunded if the hive has no room.
var paid := 0.0
var fitted := {}
var hive_label: RichTextLabel
var hive_gauge: Control
var hive_card: PanelContainer
var recent_label: Label
## The hive card shows for a few seconds after tapping a hive, and while a
## word is being typed (to preview what it will change).
const CARD_SECS := 4.0
var card_time := 0.0
var recent: Array = []
var toast_label: Label
var alert_panel: PanelContainer
var alert_label: Label
var alert_time := 0.0
var bound_seen := {}         # hive -> was honey-bound last frame
var alert_seen := {}         # text -> msec last shown, so a group of ants is one alert
var toast_time := 0.0
var go_button: Button
var mite_button: Button
var boss_bar: ProgressBar
var overlay: PanelContainer
var overlay_title: Label
var overlay_body: RichTextLabel
var overlay_button: Button
var overlay_action := ""
var guide_button: Button
var shop_button: Button
var shop_view: Control
var words_view: Control
var words_button: Button
var enter_button: Button
var enter_badge: PanelContainer
var cash := 0
# The day cycle
var dawn_left := 0.0
var combo := 0
var last_word_ms := -100000
var pending_flowers := 0
var goals: Array = []          # [{id, text, need, have}]
var kills_today := 0
var best_len_today := 0
var best_combo_today := 0
var goal_label: Label
var goals_button: Button
var goals_time := 0.0        # seconds the goal list stays open after a tap
var overlay_alt: Button
var flash_rect: ColorRect
# First-run walkthrough: "" when off, else spell, soldier, hive, inhive, start, day.
var tut_step := ""
var pointer_was := false
var queen_quest := false   # next hive opening runs "find the queen"
var pointer: Control
var hive_view: Control


func _ready() -> void:
	rng.randomize()
	_build_theme()
	field = FieldScript.new()
	field.position = Vector2(0, FIELD_Y)
	add_child(field)
	field.event.connect(_on_field_event)
	sfx = SfxScript.new()
	add_child(sfx)
	_build_ui()
	_load_tips()
	if not _restore_run():
		new_run()
	_greet()


func _build_theme() -> void:
	var t := Theme.new()
	t.default_font_size = 22
	# Buttons are rounded beeswax with a darker lip, so they read as pressable.
	t.set_stylebox("normal", "Button", _tex_box("btn_wax", 6))
	t.set_stylebox("hover", "Button", _tex_box("btn_wax_hover", 6))
	t.set_stylebox("pressed", "Button", _tex_box("btn_wax_pressed", 2))
	t.set_stylebox("disabled", "Button", _tex_box("btn_wax_disabled", 4))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.42, 0.38))
	t.set_color("font_color", "Label", INK)
	t.set_color("default_color", "RichTextLabel", INK)
	ui_theme = t


## A nine-slice box from art/ui/<name>.png. `lip` is the darker bottom edge,
## kept out of the text area so labels sit in the middle of the face.
func _tex_box(name: String, lip: int) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://art/ui/%s.png" % name)
	s.set_texture_margin_all(24)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 4
	s.content_margin_bottom = 4 + lip
	return s


## Dark wooden sign buttons for things that sit on the meadow.
const SkyScript := preload("res://scripts/sky.gd")
const HONEY_ICON := preload("res://art/ui/honey.png")


## A honey-cost tag on a button's top corner: the number and the drop
## together in one pill, so "1" reads as a price (David 12:43).
func _cost_badge(b: Button, cost: String) -> PanelContainer:
	var pill := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.45, 0.25, 0.06)
	sb.border_color = Color(1, 0.85, 0.45)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 10
	sb.content_margin_right = 8
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	pill.add_theme_stylebox_override("panel", sb)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(row)
	var l := Label.new()
	l.name = "cost"
	l.text = cost
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color(1, 0.95, 0.8))
	row.add_child(l)
	var ic := TextureRect.new()
	ic.texture = HONEY_ICON
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(18, 24)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ic)
	b.add_child(pill)
	pill.reset_size()
	pill.position = Vector2(b.size.x - pill.size.x + 6, -12)
	return pill


func _set_badge(pill: PanelContainer, b: Button, cost: String) -> void:
	pill.visible = cost != ""
	if cost == "":
		return
	var l: Label = pill.find_child("cost", true, false)
	if l.text != cost:
		l.text = cost
		pill.reset_size()
		pill.position = Vector2(b.size.x - pill.size.x + 6, -12)


func _wood_button(b: Button) -> Button:
	b.add_theme_stylebox_override("normal", _tex_box("btn_wood", 5))
	b.add_theme_stylebox_override("hover", _tex_box("btn_wood", 5))
	b.add_theme_stylebox_override("pressed", _tex_box("btn_wood_pressed", 2))
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color(1, 0.9, 0.65))
	return b


func _tiled(tex: String, pos: Vector2, sz: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load("res://art/ui/%s.png" % tex)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_TILE
	r.position = pos
	r.size = sz
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(r)
	return r


func _label(text: String, pos: Vector2, sz: Vector2, fs: int, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = sz
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fs)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(l)
	return l


func _button(text: String, pos: Vector2, sz: Vector2, cb: Callable, fs := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fs)
	b.pressed.connect(cb)
	ui.add_child(b)
	return b


func _rect(pos: Vector2, sz: Vector2, c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = sz
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(r)
	return r


func _build_ui() -> void:
	# Controls only inherit a theme from a Control parent, so all UI hangs
	# off one full-screen root that ignores the mouse (field taps pass through).
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.theme = ui_theme
	ui.size = Vector2(W, 1280)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	# Top bar
	_tiled("wood_dark", Vector2(0, 0), Vector2(W, TOP_H))
	_rect(Vector2(0, TOP_H - 4), Vector2(W, 4), Color(0.16, 0.08, 0.02))
	var top_icon := TextureRect.new()
	top_icon.texture = HONEY_ICON
	top_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top_icon.position = Vector2(12, TOP_H / 2 - 20)
	top_icon.size = Vector2(40, 40)
	top_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(top_icon)
	honey_label = _label("", Vector2(56, 0), Vector2(260, TOP_H), 28)
	honey_label.add_theme_color_override("font_color", HONEY)
	wave_label = _label("", Vector2(230, 0), Vector2(290, TOP_H), 22, HORIZONTAL_ALIGNMENT_CENTER)
	# A window of sky between the Goals and Shop signs: the sun crosses it
	# over the day (David: show the time of day, no clock).
	sky = SkyScript.new()
	sky.position = Vector2(178, FIELD_Y + 12)
	sky.size = Vector2(W - 178 - 146, 50)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(sky)
	wave_label.add_theme_color_override("font_color", Color(1, 0.95, 0.85))
	guide_button = _button("Field guide", Vector2(540, 14), Vector2(166, 52), _open_guide, 20)
	boss_bar = ProgressBar.new()
	boss_bar.position = Vector2(140, FIELD_Y + 8)
	boss_bar.size = Vector2(440, 22)
	boss_bar.show_percentage = false
	boss_bar.visible = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.85, 0.2, 0.15)
	fill.set_corner_radius_all(6)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	bg.set_corner_radius_all(6)
	boss_bar.add_theme_stylebox_override("fill", fill)
	boss_bar.add_theme_stylebox_override("background", bg)
	ui.add_child(boss_bar)
	# Bottom area
	var by := FIELD_Y + FieldScript.SIZE.y
	_tiled("wood_white", Vector2(0, by), Vector2(W, 1280 - by))
	_rect(Vector2(0, by), Vector2(W, 6), Color(0.45, 0.27, 0.06))
	word_label = _label("", Vector2(16, by + 8), Vector2(W - 32, 60), 44, HORIZONTAL_ALIGNMENT_CENTER)
	preview_icon = FlyIconScript.new()
	preview_icon.position = Vector2(24, by + 6)
	preview_icon.visible = false
	ui.add_child(preview_icon)
	result_label = _label("", Vector2(16, by + 66), Vector2(W - 32, 40), 20, HORIZONTAL_ALIGNMENT_CENTER)
	# The last few words found, newest first.
	recent_label = _label("", Vector2(16, by + 104), Vector2(W - 190, 28), 19, HORIZONTAL_ALIGNMENT_LEFT)
	recent_label.add_theme_color_override("font_color", Color(0.55, 0.36, 0.08))
	# Big alerts right under the typed word, where the player is looking.
	alert_panel = PanelContainer.new()
	alert_panel.position = Vector2(16, by + 64)
	alert_panel.size = Vector2(W - 32, 66)
	alert_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	alert_label = Label.new()
	alert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	alert_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	alert_label.custom_minimum_size = Vector2(W - 56, 52)
	alert_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	alert_label.add_theme_font_size_override("font_size", 26)
	alert_label.add_theme_color_override("font_color", Color.WHITE)
	alert_panel.add_child(alert_label)
	alert_panel.visible = false
	panel = PanelScript.new()
	panel.position = Vector2(W / 2 - 170, by + 134)
	panel.size = Vector2(340, 330)
	panel.letter_pressed.connect(_on_letter)
	ui.add_child(panel)
	ui.add_child(alert_panel)
	var py := by + 170
	_button("Shuffle", Vector2(14, py), Vector2(170, 100), _shuffle, 24)
	_cost_badge(_button("Hint", Vector2(14, py + 116), Vector2(170, 100), _hint, 24), _num(D.HINT_COST))
	_button("Delete", Vector2(W - 184, py), Vector2(170, 100), _delete, 24)
	enter_button = _button("Enter", Vector2(W - 184, py + 116), Vector2(170, 100), _submit, 26)
	enter_badge = _cost_badge(enter_button, "")
	enter_badge.visible = false
	go_button = _button("Release the wave", Vector2(110, 1280 - 78), Vector2(500, 66), _start_wave, 28)
	mite_button = _button("Mite check (6 honey)", Vector2(170, FIELD_Y + 140), Vector2(380, 58), _mite_check, 22)
	mite_button.visible = false
	toast_label = _label("", Vector2(30, FIELD_Y + 40), Vector2(W - 60, 90), 24, HORIZONTAL_ALIGNMENT_CENTER)
	toast_label.add_theme_color_override("font_color", Color.WHITE)
	toast_label.add_theme_color_override("font_outline_color", Color(0.2, 0.1, 0))
	toast_label.add_theme_constant_override("outline_size", 8)
	hive_view = HiveViewScript.new()
	ui.add_child(hive_view)
	hive_view.frame_tapped.connect(_on_frame_tapped)
	hive_view.frame_action.connect(_on_frame_action)
	hive_view.add_box.connect(_on_add_box)
	hive_view.closed.connect(_close_hive)
	hive_view.quest_done.connect(_on_queen_found)
	shop_button = _wood_button(_button("Shop", Vector2(W - 134, FIELD_Y + 12), Vector2(120, 50), _open_shop, 20))
	shop_view = ShopViewScript.new()
	ui.add_child(shop_view)
	shop_view.buy.connect(_on_buy)
	shop_view.sell.connect(_on_sell)
	shop_view.closed.connect(_close_shop)
	words_button = _button("Words", Vector2(W - 160, FIELD_Y + FieldScript.SIZE.y + 100), Vector2(146, 36), _open_words, 17)
	words_view = WordsViewScript.new()
	ui.add_child(words_view)
	words_view.closed.connect(_close_words)
	# Selected hive's numbers, on a little card right by the hive.
	hive_card = PanelContainer.new()
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color(0.16, 0.09, 0.02, 0.78)
	cs.border_color = Color(1, 0.76, 0.15, 0.9)
	cs.set_border_width_all(2)
	cs.set_corner_radius_all(10)
	cs.set_content_margin_all(8)
	hive_card.add_theme_stylebox_override("panel", cs)
	hive_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hive_label = RichTextLabel.new()
	hive_label.bbcode_enabled = true
	hive_label.fit_content = true
	hive_label.scroll_active = false
	hive_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	hive_label.custom_minimum_size = Vector2(330, 0)
	hive_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hive_label.add_theme_font_size_override("normal_font_size", 16)
	hive_label.add_theme_font_size_override("bold_font_size", 16)
	hive_label.add_theme_color_override("default_color", Color(1, 0.95, 0.82))
	var card_box := VBoxContainer.new()
	card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_box.add_theme_constant_override("separation", 4)
	card_box.add_child(hive_label)
	hive_gauge = HiveGaugeScript.new()
	card_box.add_child(hive_gauge)
	hive_card.add_child(card_box)
	ui.add_child(hive_card)
	goals_button = _wood_button(_button("Goals", Vector2(14, FIELD_Y + 12), Vector2(150, 50), _toggle_goals, 18))
	goal_label = _label("", Vector2(14, FIELD_Y + 68), Vector2(420, 80), 18, HORIZONTAL_ALIGNMENT_LEFT)
	goal_label.add_theme_color_override("font_color", Color.WHITE)
	goal_label.add_theme_color_override("font_outline_color", Color(0.2, 0.1, 0))
	goal_label.add_theme_constant_override("outline_size", 6)
	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 0.95, 0.6, 0)
	flash_rect.position = Vector2(0, 0)
	flash_rect.size = Vector2(W, 1280)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brian = BrianScript.new()
	brian.position = Vector2(10, FIELD_Y + FieldScript.SIZE.y - 186)
	brian.size = Vector2(W - 20, 178)
	ui.add_child(brian)
	_build_overlay()


func _build_overlay() -> void:
	overlay = PanelContainer.new()
	overlay.position = Vector2(40, 150)
	overlay.size = Vector2(W - 80, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.97, 0.88)
	sb.border_color = Color(0.72, 0.45, 0.08)
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(22)
	sb.set_content_margin_all(26)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 14
	overlay.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	overlay.add_child(v)
	overlay_title = Label.new()
	overlay_title.add_theme_font_size_override("font_size", 36)
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(overlay_title)
	overlay_body = RichTextLabel.new()
	overlay_body.bbcode_enabled = true
	overlay_body.fit_content = true
	overlay_body.scroll_active = false
	overlay_body.custom_minimum_size = Vector2(W - 132, 0)
	overlay_body.add_theme_font_size_override("normal_font_size", 21)
	overlay_body.add_theme_font_size_override("bold_font_size", 21)
	overlay_body.add_theme_font_size_override("italics_font_size", 21)
	v.add_child(overlay_body)
	overlay_button = Button.new()
	overlay_button.custom_minimum_size = Vector2(0, 66)
	overlay_button.focus_mode = Control.FOCUS_NONE
	overlay_button.add_theme_font_size_override("font_size", 26)
	overlay_button.pressed.connect(_on_overlay_button)
	overlay_alt = Button.new()
	overlay_alt.custom_minimum_size = Vector2(0, 66)
	overlay_alt.focus_mode = Control.FOCUS_NONE
	overlay_alt.add_theme_font_size_override("font_size", 24)
	overlay_alt.pressed.connect(_on_overlay_alt)
	overlay_alt.visible = false
	v.add_child(overlay_alt)
	v.add_child(overlay_button)
	ui.add_child(overlay)
	overlay.visible = false
	ui.add_child(flash_rect)
	pointer = PointerScript.new()
	ui.add_child(pointer)


func _show_overlay(title: String, body: String, button: String, action: String) -> void:
	overlay_title.text = title
	overlay_body.text = body
	# Long pages (the field guide) scroll inside a fixed-height box.
	var long := body.length() > 900
	overlay_body.fit_content = not long
	overlay_body.scroll_active = long
	overlay_body.custom_minimum_size = Vector2(W - 132, 820 if long else 0)
	overlay_body.scroll_to_line(0)
	overlay_button.text = button
	overlay_action = action
	overlay_alt.visible = false
	overlay.size = Vector2(W - 80, 0)
	overlay.visible = true
	overlay.reset_size()
	overlay.position.y = maxf(90.0, (1280.0 - overlay.get_combined_minimum_size().y) / 2.0 - 60.0)


## Dusk: a trip to the bee supply store on the way home (David).
func _on_overlay_alt() -> void:
	overlay.visible = false
	_open_shop()


func _on_overlay_button() -> void:
	overlay.visible = false
	match overlay_action:
		"next_wave":
			_begin_build()
			if wave_index == 1:
				tip("wave_one_done", L.WAVE_ONE_DONE)
		"restart":
			new_run()
			_greet()
		_:
			pass


# --- Beekeeper Brian ---------------------------------------------------------------

func _load_tips() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		for id in cfg.get_value("brian", "seen", []):
			tips_seen[id] = true


func _save_tips() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("brian", "seen", tips_seen.keys())
	cfg.save(SAVE_PATH)


# --- Saved run ------------------------------------------------------------------
# iPhones sometimes reload the page under memory pressure (David, Dec 20), so
# each morning the run is saved and a reload picks up at that dawn.

var persist := OS.has_feature("web") or OS.has_feature("ios")   # tests turn this on by hand


func _save_run() -> void:
	if not persist:
		return
	var hives: Array = []
	for h in field.alive_hives():
		hives.append({"slot": h.slot_index, "boxes": h.boxes.duplicate(true), "honey": h.honey, "harm": h.harm,
			"soldiers": h.soldier_target, "young": h.young, "nurses": h.nurses, "laying": h.laying,
			"upgrades": h.upgrades.duplicate(), "heatballs": h.heatballs, "alarm": h.alarm, "mites": h.mites,
			"workers": field.bees_of(h, "worker")})
	var planted: Array = []
	for f in field.flowers.slice(field.FLOWER_SPOTS.size()):
		if is_instance_valid(f):
			planted.append([f.kind, f.position.x, f.position.y])
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("run", "data", {"day": wave_index, "cash": cash, "queens": queens, "drones": drones,
		"mailed": mailed_queens, "words": words_total, "kills": kills, "unlocked": unlocked.keys(),
		"used": used_puzzles.keys(), "puzzle": puzzle_i, "upgrades": field.upgrades.duplicate(),
		"mite_shield": field.mite_shield, "hives": hives, "planted": planted, "queen_quest": queen_quest})
	cfg.save(SAVE_PATH)


func _erase_run() -> void:
	if not persist:
		return
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK and cfg.has_section("run"):
		cfg.erase_section("run")
		cfg.save(SAVE_PATH)


## Picks up a saved run at the dawn it was saved. False if there's none.
func _restore_run() -> bool:
	if not persist:
		return false
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK or not cfg.has_section_key("run", "data"):
		return false
	var d: Dictionary = cfg.get_value("run", "data", {})
	if d.get("hives", []).is_empty() or int(d.get("day", 0)) >= D.WAVES.size():
		return false
	if pool.is_empty():
		pool = PuzzleScript.load_pool()
	field.reset_run()
	field.clear_colonies()
	for hd in d["hives"]:
		var h: Node2D = field.found_hive(int(hd["slot"]), 0.0)
		h.boxes = hd["boxes"]
		h.honey = float(hd["honey"])
		h.harm = float(hd["harm"])
		h.young = int(hd["young"])
		h.nurses = int(hd["nurses"])
		h.laying = float(hd["laying"])
		h.upgrades = hd["upgrades"]
		h.heatballs = int(hd["heatballs"])
		h.alarm = int(hd["alarm"])
		h.mites = bool(hd["mites"])
		h.soldier_target = int(hd["soldiers"])
		for i in h.soldier_target:
			field.spawn_bee(h, "soldier")
		for i in int(hd["workers"]):
			field.spawn_bee(h, "worker")
	for pf in d.get("planted", []):
		var f: Node2D = field.plant_flower(Vector2(pf[1], pf[2]))
		f.kind = pf[0]
	field.upgrades = d.get("upgrades", {})
	field.mite_shield = bool(d.get("mite_shield", false))
	field.select_hive(field.alive_hives()[0])
	used_puzzles.clear()
	for k in d.get("used", []):
		used_puzzles[int(k)] = true
	_use_puzzle(clampi(int(d.get("puzzle", 0)), 0, pool.size() - 1))
	wave_index = int(d["day"])
	cash = int(d.get("cash", 0))
	queens = int(d.get("queens", 0))
	drones = int(d.get("drones", 0))
	mailed_queens = int(d.get("mailed", 0))
	words_total = int(d.get("words", 0))
	kills = int(d.get("kills", 0))
	queen_quest = bool(d.get("queen_quest", false))
	unlocked = {}
	for k in d.get("unlocked", []):
		unlocked[k] = true
	guide_queue = []
	credit = {}
	current = ""
	build_words = 0
	pending_flowers = 0
	tips_seen["tutorial"] = true
	tips_seen["intro"] = true
	_reset_wave_stats()
	result_label.text = ""
	phase = "build"
	dawn_left = D.DAWN_TIME
	_pick_goals()
	_refresh_word()
	_refresh()
	alert("Welcome back. Day %d" % (wave_index + 1), "info", 3.0)
	return true


## Brian says `lines` the first time `id` comes up (ever, on this device).
func tip(id: String, lines: Array, interrupt := false) -> bool:
	if tips_seen.has(id):
		return false
	# Brian sticks to the walkthrough until it's done; other tips wait.
	if tut_step != "" and not interrupt:
		return false
	tips_seen[id] = true
	_save_tips()
	brian.say(lines, interrupt)
	return true


func _greet() -> void:
	if not tips_seen.has("tutorial"):
		var lines: Array = []
		if not tips_seen.has("intro"):
			tips_seen["intro"] = true
			lines = L.INTRO.slice(0, 3)
			_hand_over_hive()
		_tutorial("spell", lines)
		return
	if not tip("intro", L.INTRO, true):
		brian.say([L.RETURNING[rng.randi_range(0, L.RETURNING.size() - 1)]], true)


## Brian sets your first hive down in the meadow: it drops in and lands
## with a thump and a puff of dust.
func _hand_over_hive() -> void:
	if field.hives.is_empty() or field.hives[0] == null:
		return
	var h: Node2D = field.hives[0]
	var home: Vector2 = h.position
	# The yard starts empty; the hive drops in when Brian says "Here" (David 12:34).
	h.position = home - Vector2(0, 420)
	h.visible = false
	var dropped := [false]
	var drop := func(_t := ""):
		if dropped[0] or (_t != "" and not "first hive" in _t):
			return
		dropped[0] = true
		h.visible = true
		_drop_hive(h, home)
	brian.line_shown.connect(drop)
	brian.finished.connect(drop.bind(""), CONNECT_ONE_SHOT)


func _drop_hive(h: Node2D, home: Vector2) -> void:
	var t := create_tween()
	t.tween_interval(0.4)
	t.tween_property(h, "position", home, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func():
		field.puff(home + Vector2(0, 20))
		sfx.play("comb")
		_buzz(30))


# --- Walkthrough ------------------------------------------------------------------

## Brian walks a new player through the first morning, one step at a time,
## pointing at what to tap.
func _tutorial(step: String, before: Array = []) -> void:
	tut_step = step
	field.hold_spawns = step != "day"
	var lines: Array = before.duplicate()
	var panel_rect := Rect2(W / 2 - 60, FIELD_Y + FieldScript.SIZE.y + 134 + 105, 120, 120)
	match step:
		"spell":
			# A ring on the gold letter and a banner (David likes the banners;
			# the ghost-finger demo was cut).
			lines.append([L.TUT_SPELL, "teaching"])
			pointer.point_at(Rect2())
			panel.guide(_example(3))   # a free word, lit up letter by letter (David)
		"soldier":
			lines.append([L.TUT_SOLDIER, "impressed"])
			pointer.point_at(Rect2())
			panel.guide(_example(4))
		"hive":
			lines.append([L.TUT_HIVE, "pointing"])
			var hp: Vector2 = field.position + field.hives[0].position
			pointer.point_at(Rect2(hp - Vector2(50, 90), Vector2(100, 110)))
		"inhive":
			lines.append([L.TUT_INHIVE, "thinking"])
			pointer.point_at(Rect2())
		"day":
			lines.append([L.TUT_DAY, "determined"])
			pointer.point_at(Rect2())
		_:
			pointer.point_at(Rect2())
	brian.say(lines, true)


## Moves the walkthrough on when the player does what Brian asked.
func _tut_event(ev: String) -> void:
	if tut_step == "":
		return
	match [tut_step, ev]:
		["spell", "word"]:
			_tutorial("soldier")
		["soldier", "word"]:
			# Done for day 1. The hive, defense and longer words come later,
			# when they matter (David: too much, too fast).
			tut_step = ""
			field.hold_spawns = false
			pointer.point_at(Rect2())
			panel.guide("")
			for id in ["tutorial", "kind_young", "kind_worker", "release", "dawn_timer", "hive_open"]:
				tips_seen[id] = true
			_save_tips()
			brian.say([L.TUT_DONE], true)
		["hive", "open"]:
			_tutorial("inhive")
		["inhive", "close"]:
			_tutorial("day")
			tut_step = ""
			field.hold_spawns = false
			for id in ["tutorial", "kind_young", "kind_worker", "release", "dawn_timer"]:
				tips_seen[id] = true
			_save_tips()


## A word from today's letters of about n letters (used by tests/test_tutorial.gd).
func _example(n: int) -> String:
	var best := ""
	for w in puzzle.remaining_words():
		var ws := String(w)
		if puzzle.is_pangram(ws):
			continue
		if best == "" or absi(ws.length() - n) < absi(best.length() - n):
			best = ws
		if ws.length() == n:
			break
	return best


# --- Run flow ---------------------------------------------------------------------

## A fresh letter set from the pool, avoiding ones already used this run.
func _next_puzzle() -> void:
	if pool.is_empty():
		pool = PuzzleScript.load_pool()
	if used_puzzles.size() >= pool.size():
		used_puzzles.clear()
	var i := rng.randi_range(0, pool.size() - 1)
	while used_puzzles.has(i):
		i = (i + 1) % pool.size()
	_use_puzzle(i)


func _use_puzzle(i: int) -> void:
	puzzle_i = i
	used_puzzles[i] = true
	puzzle = PuzzleScript.from_dict(pool[i])
	panel.set_letters(puzzle.center, puzzle.outer)
	recent.clear()
	if recent_label:
		recent_label.text = ""
	current = ""


func new_run() -> void:
	_erase_run()
	used_puzzles.clear()
	_next_puzzle()
	field.reset_run()
	for i in 2:
		field.spawn_bee(field.hives[0], "worker")
	field.hives[0].soldier_target = 2
	for i in 2:
		field.spawn_bee(field.hives[0], "soldier")
	_debug_boxes()
	phase = "build"
	wave_index = 0
	current = ""
	credit = {}
	queens = 0
	drones = 0
	mailed_queens = 0
	words_total = 0
	kills = 0
	cash = 0
	unlocked = {}
	guide_queue = []
	build_words = 0
	pending_flowers = 0
	_reset_wave_stats()
	result_label.text = ""
	_pick_goals()
	# The first day starts right away: bees forage while Brian shows you around.
	dawn_left = 0.0
	phase = "build"
	_save_run()   # a reload on day 1 picks up here, past the walkthrough
	_start_wave()
	_refresh()


## Early-morning light for the build phase; full daylight once the bees fly.
const DAWN := Color(1.0, 0.82, 0.74)
var light_tween: Tween


func _set_light(_c: Color) -> void:
	pass   # the light now follows the sun every frame (_sunlight)


## Light through the day: rosy dawn, white noon, golden late afternoon, dusk.
const SUN_COLORS := [[0.0, Color(1.0, 0.74, 0.66)], [0.2, Color(1, 0.93, 0.86)], [0.45, Color(1.04, 1.04, 1.0)],
	[0.7, Color(1.0, 0.92, 0.72)], [0.88, Color(1.0, 0.8, 0.56)], [1.0, Color(0.88, 0.64, 0.56)]]


func _sunlight(delta: float) -> void:
	var p := 0.0
	if phase == "wave":
		p = field.day_progress()
	elif phase == "tally" or phase == "over":
		p = 1.0
	# Ease toward the target so the dusk-to-dawn jump is a fade, not a cut.
	IsoScript.sun_p = lerpf(IsoScript.sun_p, p, minf(1.0, delta * 2.0))
	var sp: float = IsoScript.sun_p
	var c: Color = SUN_COLORS[0][1]
	for i in SUN_COLORS.size() - 1:
		var a: Array = SUN_COLORS[i]
		var b: Array = SUN_COLORS[i + 1]
		if sp >= a[0] and sp <= b[0]:
			c = (a[1] as Color).lerp(b[1], (sp - a[0]) / (b[0] - a[0]))
	field.modulate = c


func _fit(l: Label, base: int, smallest: int) -> void:
	var key := l.get_instance_id()
	if fitted.get(key, "") == l.text:
		return
	fitted[key] = l.text
	var fs := base
	var font: Font = l.get_theme_font("font")
	while fs > smallest:
		var lines := font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.size.x, fs).y
		if lines <= l.size.y + 1.0:
			break
		fs -= 1
	l.add_theme_font_size_override("font_size", fs)


func _reset_wave_stats() -> void:
	kills_today = 0
	best_len_today = 0
	best_combo_today = 0
	combo = 0
	words_this_wave = 0
	lost_bees = 0
	bees_raised = 0
	honey_stolen = 0.0
	nectar_this_wave = 0.0


func _begin_build() -> void:
	phase = "build"
	wave_index += 1
	# Fresh letters every morning, free (David).
	_next_puzzle()
	result_label.text = "New letters!"
	_refresh_word()
	_reset_wave_stats()
	_start_dawn()
	_refresh()


## Early morning: a short, timed window for hive work and the shop.
func _start_dawn() -> void:
	dawn_left = D.DAWN_TIME
	_grow_young()
	_age_queen_cells()
	for h in field.alive_hives():
		h.rebalance()
	for h in field.alive_hives():
		h.sealed = false   # bees chew the propolis slit open again overnight
	if wave_index + 1 >= D.BEETLE_DAY:
		for h in field.alive_hives():
			if h.beetle_frames().is_empty() and randf() < D.BEETLE_CHANCE and h.add_beetles():
				_unlock("beetle")
				alert("Hive beetles in Hive %d!" % (h.slot_index + 1), "danger", 4.0)
				if tip("beetles", [L.BEETLES]):
					_point_hive(h)
	tip("dawn_timer", [L.DAWN_TIMER])
	var day := wave_index + 1
	if L.DAY_TIPS.has(day):
		tip("day_tip_%d" % day, [L.DAY_TIPS[day]], true)
	_set_light(DAWN)
	_pick_goals()
	_save_run()


const GOAL_POOL := ["words", "long", "kills", "combo", "nosteal", "bees"]


## Three small goals for the day, each worth cash at dusk.
func _pick_goals() -> void:
	goals.clear()
	var ids: Array = GOAL_POOL.duplicate()
	ids.shuffle()
	var day := wave_index + 1
	if D.WAVES[wave_index]["groups"].is_empty():
		ids = ids.filter(func(i): return i not in ["kills", "nosteal"])
	for id in ids.slice(0, 3):
		match id:
			"words":
				goals.append({"id": id, "text": "Find %d words" % (5 + day), "need": 5 + day, "have": 0})
			"long":
				goals.append({"id": id, "text": "Spell a %d-letter word" % (5 if day < 4 else 6), "need": 5 if day < 4 else 6, "have": 0})
			"kills":
				var n := 0
				for g in D.WAVES[wave_index]["groups"]:
					n += int(g[1])
				goals.append({"id": id, "text": "Stop %d critters" % maxi(n - 1, 1), "need": maxi(n - 1, 1), "have": 0})
			"combo":
				goals.append({"id": id, "text": "Hit a x3 combo", "need": 3, "have": 0})
			"nosteal":
				goals.append({"id": id, "text": "Lose no honey to thieves", "need": 1, "have": 1})
			"bees":
				goals.append({"id": id, "text": "Raise %d bees" % (3 + day / 2), "need": 3 + day / 2, "have": 0})
	_update_goals()


func _goal_progress(id: String, value: int, absolute := true) -> void:
	for g in goals:
		if g["id"] == id:
			g["have"] = value if absolute else g["have"] + value
	_update_goals()


func _update_goals() -> void:
	var parts: Array = []
	for g in goals:
		var done: bool = g["have"] >= g["need"]
		var prog := "" if done or g["need"] <= 1 or g["id"] in ["long", "combo"] else " %d/%d" % [g["have"], g["need"]]
		parts.append(("DONE  " if done and g["id"] != "nosteal" else "") + g["text"] + prog)
	goal_label.text = "\n".join(parts) if not goals.is_empty() else ""
	if goals_button:
		var done := goals.filter(func(g): return g["have"] >= g["need"]).size()
		goals_button.text = "Goals %d/%d" % [done, goals.size()]


func _start_wave() -> void:
	if phase != "build":
		return
	phase = "wave"
	if hive_view.visible:
		_close_hive()
	if shop_view.visible:
		_close_shop()
	if words_view.visible:
		_close_words()
	var early := int(dawn_left / D.EARLY_CASH_EVERY)
	if early > 0:
		cash += early
		field.float_text(Vector2(W / 2, 120), "Early start +$%d" % early, HONEY, 26)
	dawn_left = 0.0
	_tut_event("day")
	sfx.play("wave")
	_set_light(Color.WHITE)
	var wave: Dictionary = D.WAVES[wave_index]
	field.start_wave(wave, wave_index)
	# No preview of the day's critters (David): you find out when they show up.
	toast("The sun's up. Bees are flying!", 1.8)
	_refresh()


func _wave_cleared() -> void:
	if phase != "wave":
		return
	phase = "tally"
	mite_button.visible = false
	var colony: Dictionary = field.wave_end_colony()
	_unlock("honey")
	var last := wave_index >= D.WAVES.size() - 1
	# A short scoreboard (David: the old report was "a ton of nonsense").
	var icon := "[img=26]res://art/ui/honey.png[/img]"
	var made := int(colony["made"])
	var stolen := int(honey_stolen)
	var body := "[center][font_size=28]"
	body += "%d words      +%d %s" % [words_this_wave, made, icon]
	if stolen > 0:
		body += "  [color=#b04000]-%d stolen[/color]" % stolen
	body += "\n%d bees raised      %d lost" % [bees_raised, lost_bees]
	# Overnight the bees eat; honey is their food (David).
	body += "\nBees ate %d %s" % [int(round(colony["ate"])), icon]
	if colony["starved"] > 0:
		body += "  [color=#b04000]%d starved![/color]" % colony["starved"]
	body += "[/font_size]\n"
	_unlock("bees_eat")
	if colony["starved"] > 0:
		tip("starved", [L.STARVED], true)
	var won := 0
	for g in goals:
		var done: bool = g["have"] >= g["need"]
		if done:
			won += D.GOAL_CASH
		body += ("\n[color=#2a7a10][b]%s[/b][/color]" if done else "\n[color=#a89880][s]%s[/s][/color]") % g["text"]
	if won > 0:
		cash += won
		body += "\n[color=#2a7a10][b]+$%d[/b][/color]" % won
	goals.clear()
	_update_goals()
	var fresh := not guide_queue.is_empty()
	guide_queue.clear()
	_refresh()
	if last:
		sfx.play("win")
		body += "\n\n[font_size=28][b]Score: %d[/b][/font_size][/center]" % _score()
		body += "\n\n[i]Brian: %s[/i]" % L.WIN[0]
		brian.clear()
		_show_overlay("You beat the black bear!", body, "Play again", "restart")
		phase = "over"
		_erase_run()
		return
	if fresh:
		body += "\n[color=#8a5a10]New in the Field guide[/color]"
	body += "[/center]"
	_set_light(Color(0.95, 0.72, 0.62))
	_show_overlay("Dusk, day %d" % (wave_index + 1), body, "Sleep till dawn", "next_wave")
	overlay_alt.text = "Go to the store"
	overlay_alt.visible = true


func _score() -> int:
	return int(field.total_honey()) + words_total * 10 + (wave_index + 1) * 50


func _game_over() -> void:
	if phase == "over":
		return
	phase = "over"
	_erase_run()
	sfx.play("lose")
	mite_button.visible = false
	var body := "[center][font_size=28]Day %d      %d words\n[b]Score: %d[/b][/font_size][/center]" % [wave_index + 1, words_total, words_total * 10 + wave_index * 50]
	body += "\n\n[i]Brian: %s[/i]" % L.LOSE[0]
	brian.clear()
	_show_overlay("The hive has fallen", body, "Try again", "restart")


# --- Spelling ------------------------------------------------------------------

func _on_letter(l: String) -> void:
	if phase == "over" or overlay.visible:
		return
	if current.length() >= 19:
		return
	current += l
	sfx.play("tap")
	_buzz(12)
	_refresh_word()
	_pop(word_label, 1.08)


## A short vibration where the device allows it (Android browsers; iPhone
## Safari ignores web vibration).
func _buzz(ms: int) -> void:
	Input.vibrate_handheld(ms)


## A quick scale pop on a label, from its center.
func _pop(c: Control, amount: float, tint := Color.WHITE) -> void:
	c.pivot_offset = c.size / 2
	var t := create_tween()
	t.tween_property(c, "scale", Vector2(amount, amount), 0.06)
	t.tween_property(c, "scale", Vector2.ONE, 0.14)
	if tint != Color.WHITE:
		c.modulate = tint
		var m := create_tween()
		m.tween_property(c, "modulate", Color.WHITE, 0.45)


func _delete() -> void:
	if current.length() > 0:
		current = current.substr(0, current.length() - 1)
		_refresh_word()


## Free: it only moves the letters around (David 12:43).
func _shuffle() -> void:
	puzzle.shuffle_outer(rng)
	panel.set_letters(puzzle.center, puzzle.outer)


func _hint() -> void:
	var left := puzzle.remaining_words()
	if left.is_empty():
		result_label.text = "You found every word this wave!"
		return
	if not _spend(D.HINT_COST):
		return
	var w: String = left[rng.randi_range(0, left.size() - 1)]
	result_label.text = "Waggle dance: a %d-letter word starting with %s" % [w.length(), w[0]]


func _spend(cost: float) -> bool:
	var avail := 0.0
	for h in field.alive_hives():
		avail += h.spendable()
	if avail < cost:
		result_label.text = "Not enough spare honey (the last 10% of each hive is protected)."
		sfx.play("bad")
		return false
	var left := cost
	var hs: Array = field.alive_hives()
	hs.sort_custom(func(a, b): return a.spendable() > b.spendable())
	for h in hs:
		var t: float = minf(h.spendable(), left)
		h.take_honey(t)
		left -= t
		if left <= 0.0:
			break
	_refresh()
	return true


func _submit() -> void:
	if phase == "over" or phase == "tally" or current.is_empty():
		return
	var w := current
	current = ""
	paid = 0.0
	var r := puzzle.check(w)
	if r["ok"]:
		var cost := _word_cost(w)
		if cost > _spare_honey() + 0.001:
			result_label.text = "%s: needs %s honey to raise. Start the day so the bees can forage." % [w, _num(cost)]
			tip("broke", [L.OUT_OF_HONEY])
			sfx.play("bad")
			_refresh_word()
			return
		puzzle.submit(w)
		if cost > 0.0:
			_spend(cost)
			paid = cost
	if not r["ok"]:
		var opts: Array = QUIPS[r["reason"]]
		result_label.text = "%s: %s" % [w, opts[rng.randi_range(0, opts.size() - 1)]]
		wobble = 0.4
		_buzz(60)
		_pop(result_label, 1.0, Color(1, 0.55, 0.45))
		sfx.play("bad")
		_refresh_word()
		return
	words_total += 1
	words_this_wave += 1
	recent.push_front(w.to_upper())
	recent = recent.slice(0, 4)
	recent_label.text = "   ".join(recent)
	if phase == "build":
		build_words += 1
	var pangram := puzzle.is_pangram(w)
	var kind := PuzzleScript.kind_for(w, pangram)
	var msg := _build(kind, w)
	_buzz(35)
	recent_label.modulate = Color(1, 0.85, 0.2)
	_pop(recent_label, 1.15, Color(1.3, 1.1, 0.5))
	if kind != "flower":
		_fly_to_hive(kind, field.selected_hive())
	# Combos: quick words in a row give honey back.
	var now := Time.get_ticks_msec()
	combo = combo + 1 if now - last_word_ms <= int(D.COMBO_WINDOW * 1000.0 / maxf(Engine.time_scale, 1.0)) else 1
	combo = mini(combo, D.COMBO_MAX)
	last_word_ms = now
	best_combo_today = maxi(best_combo_today, combo)
	if combo >= 2:
		var h: Node2D = field.selected_hive()
		if h:
			h.add_honey(float(combo - 1))
			field.float_text(h.position + Vector2(0, -100), "Combo x%d  +%d honey" % [combo, combo - 1], Color(1, 0.9, 0.3), 22 + combo * 2)
		tip("combo", [L.COMBO])
	if pangram:
		cash += D.PANGRAM_CASH
		_jackpot()
		msg += "  +$%d" % D.PANGRAM_CASH
	best_len_today = maxi(best_len_today, w.length())
	_goal_progress("words", words_this_wave)
	_goal_progress("long", 1 if best_len_today >= _goal_need("long") else 0)
	_goal_progress("combo", best_combo_today)
	if kind in ["worker", "soldier", "nurse", "young"]:
		_unlock("age_jobs")
		_goal_progress("bees", 1, false)
		bees_raised += 1
	if PuzzleScript.gives_drone(w):
		drones += 1
		msg += "  +1 drone (repeated letter)"
		_try_mate()
	result_label.text = msg.strip_edges()
	_tut_event("word")
	if build_words >= 3 and wave_index == 0 and phase == "build":
		tip("release", [L.RELEASE_PROMPT])
	_refresh_word()
	_refresh()


func _goal_need(id: String) -> int:
	for g in goals:
		if g["id"] == id:
			return g["need"]
	return 99


## Pangram jackpot: the whole screen lights up.
func _jackpot() -> void:
	flash_rect.color.a = 0.75
	var t := create_tween()
	t.tween_property(flash_rect, "color:a", 0.0, 1.2)
	sfx.play("win")


## Honey a word costs: what it takes to raise those bees or that wax.
func _word_cost(w: String) -> float:
	if tut_step in ["spell", "soldier"]:
		return 0.0   # the walkthrough's words are on the house
	var kind := PuzzleScript.kind_for(w, puzzle.is_pangram(w))
	return float(D.WORD_COST.get(kind, 0.0))


func _num(x: float) -> String:
	return str(int(x)) if is_equal_approx(x, roundf(x)) else "%.1f" % x


## Creates what the word earned at the selected hive. Returns a status line.
func _build(kind: String, w: String) -> String:
	var h: Node2D = field.selected_hive()
	if h == null:
		return w
	var label := "%s (%d): " % [w, w.length()]
	sfx.play(kind)
	tip("kind_" + kind, [L.FIRST_KIND[kind]])
	var first: bool = not tips_seen.has("learn_" + kind)   # also during the walkthrough
	if first:
		tips_seen["learn_" + kind] = true
		_save_tips()
	if first and LEARN.has(kind):
		# First time: a banner saying what this length makes (David 14:44).
		alert(LEARN[kind], "info", 4.5)
	match kind:
		"comb":
			var at: Array = h.draw_next_frame()
			if at.is_empty():
				h.add_honey(paid)
				tip("frames_full", [L.FRAMES_FULL])
				return label + "every frame is drawn, honey refunded. Buy a box in the shop."
			if first:
				_spotlight(h, "More comb inside")
			_card_pop("comb", at)
			return ""
		"worker":
			if field.bees_of(h, "worker") >= h.worker_cap():
				return _overflow(h, paid)
			var fb: Node2D = field.spawn_bee(h, "worker")
			if first:
				_spotlight(fb, "Off to the flowers")
			_card_pop("worker")
			return ""
		"young":
			if h.honey_bound():
				h.add_honey(paid)
				if tip("honey_bound", [L.HONEY_BOUND]):
					_point_hive(h)
				return label + "honey-bound: the queen has no empty cells to lay in. Harvest a honey frame."
			if h.soldier_target + h.young >= h.soldier_cap():
				return _overflow(h, paid)
			h.young += 1
			if first:
				_spotlight(h, "New bee inside")
			_card_pop("young")
			return ""
		"soldier":
			if h.soldier_target >= h.soldier_cap():
				return _overflow(h, paid)
			h.soldier_target += 1
			var gb: Node2D = field.spawn_bee(h, "soldier")
			if first:
				_spotlight(gb, "Guarding the door")
			_card_pop("soldier")
			return ""
		"nurse":
			if h.nurses >= h.nurse_cap():
				return _overflow(h, paid)
			h.nurses += 1
			_unlock("nurse")
			_card_pop("nurse")
			return ""
		"flower":
			pending_flowers += 1
			toast("Tap the meadow to plant your flower.", 2.5)
			return label + "a flower to plant! Tap an open spot in the meadow."
		"propolis":
			h.sealed = true
			_unlock("propolis")
			field.float_text(h.position + Vector2(0, -80), "Sealed with propolis!", Color(0.95, 0.7, 0.35), 24)
			return ""
		"alarm":
			h.alarm = maxi(h.alarm, int(D.ALARM_STINGS.get(w.length(), 4)))
			_unlock("alarm")
			field.float_text(h.position + Vector2(0, -80), "Alarm call ready!", Color(1, 0.85, 0.3), 24)
			return ""
		"heatball":
			h.heatballs += 1
			_unlock("heatball")
			field.float_text(h.position + Vector2(0, -80), "Heat ball ready!", Color(1, 0.55, 0.2), 24)
			return ""
		"queen":
			# Royal jelly: the bees start raising a queen in a cell on a brood frame.
			_unlock("queen")
			_unlock("swarm")
			var at: Array = h.start_queen_cell()
			if at.is_empty():
				toast("Pangram! But there's no brood frame to raise a queen on.", 3.0)
				return label + "pangram! No brood frame for a queen cell yet."
			field.float_text(h.position + Vector2(0, -80), "PANGRAM! Royal jelly!", Color(1, 0.95, 0.4), 30)
			alert("Royal jelly! A queen cell", "info", 4.0)
			tip("qcell_start", [L.QCELL_START])
			_card_pop("comb", at)
			return ""
	return label


## Overnight, yesterday's young bees grow up and take guard duty.
func _grow_young() -> void:
	var grown := 0
	for h in field.alive_hives():
		var n: int = mini(h.young, h.soldier_cap() - h.soldier_target)
		for i in n:
			h.soldier_target += 1
			field.spawn_bee(h, "soldier")
		grown += h.young
		h.young = 0
	if grown > 0:
		tip("kind_soldier", [L.FIRST_KIND["soldier"]])
		toast("%d nurse bee%s grew up overnight and took guard duty." % [grown, "" if grown == 1 else "s"], 3.0)


func _toggle_goals() -> void:
	goals_time = 0.0 if goals_time > 0.0 else 5.0
	sfx.play("tap")
	_refresh()


## Overnight, queen cells get capped. A capped cell left another whole day
## hatches, and the old queen leaves with half the bees (a swarm).
func _age_queen_cells() -> void:
	for h in field.alive_hives():
		match h.age_queen_cells():
			"capped":
				alert("Queen cell capped in Hive %d! Split the hive today." % (h.slot_index + 1), "info", 4.5)
				tip("qcell_capped", [L.QCELL_CAPPED])
				_point_hive(h)
			"swarm":
				var leaving := int(ceil(field.bees_of(h, "worker") / 2.0))
				var gone := 0
				for b in field.bees.duplicate():
					if gone >= leaving:
						break
					if is_instance_valid(b) and b.hive == h and b.role == "worker":
						b.queue_free()
						field.bees.erase(b)
						gone += 1
				alert("Hive %d swarmed! %d foragers flew off." % [h.slot_index + 1, gone], "danger", 4.5)
				brian.say([L.SWARMED], true)


## Keeps the hive card up for a moment so the new bee or frame pops in on it.
func _card_pop(kind: String, at: Array = []) -> void:
	hive_gauge.pop(kind, at)
	card_time = maxf(card_time, 1.6)


## What each word length makes, said once in a banner the first time.
const LEARN := {
	"young": "3 letters: a new bee. Nurse today, guard tomorrow",
	"worker": "4 letters: a forager. She brings back nectar",
	"soldier": "5 letters: a guard. She stings critters",
	"comb": "6 letters: new comb. Room for honey and brood",
	"flower": "7 letters: a flower. Tap the meadow to plant the flower",
	"propolis": "8 letters: propolis. No thieves today",
	"alarm": "9-10 letters: alarm call. Stings the next critter",
	"heatball": "11+ letters: heat ball. Cooks the next critter",
	"queen": "Every letter: royal jelly. A queen cell starts",
}


## A ring that follows what a word made, with a short tag.
func _spotlight(target: Node2D, text: String) -> void:
	if target == null:
		return
	var s: Node2D = SpotlightScript.new()
	s.target = target
	s.text = text
	field.fx_layer.add_child(s)


## A bee word at a hive with no room for more bees isn't wasted: the bees
## bring in nectar instead, and the crowding shows it's time for a super or a
## split (David 13:00).
func _overflow(h: Node2D, paid: float) -> String:
	h.add_honey(paid + D.OVERFLOW_NECTAR)
	field.float_text(h.position + Vector2(0, -80), "+%s nectar" % _num(paid + D.OVERFLOW_NECTAR), Color(1, 0.85, 0.3), 24)
	_fly_to_hive("worker", h)
	alert("Hive's crowded. Give them room", "info", 3.5)
	return ""


## A new queen (pangram) lets the player split a hive into an empty slot.
func _try_mate() -> String:
	if queens <= 0 or field.swarm_ready:
		return ""
	if field.empty_slots().is_empty() or field.alive_hives().size() >= D.MAX_HIVES:
		queens -= 1
		var h: Node2D = field.selected_hive()
		if h:
			h.heatballs += 1
		return "No room for a new hive, so her bees stand ready to heat-ball an attacker."
	queens -= 1
	field.swarm_ready = true
	tip("swarm", [L.SWARM_READY])
	toast("New queen! Tap a glowing stand to split the hive.", 3.0)
	return "New queen. Tap a glowing stand to split the selected hive."


## Splitting a hive, the way beekeepers make new colonies: the new queen goes
## into an empty box along with frames of brood and honey (and the bees on
## them) lifted out of the selected hive.
func _place_swarm(slot: int) -> void:
	if nuc_coming:
		_place_nuc(slot)
		return
	var parent: Node2D = field.selected_hive()
	var from_cell: bool = not split_from.is_empty() and is_instance_valid(split_from[0]) and split_from[0].alive
	if from_cell:
		parent = split_from[0]
	var brood := 0
	var honey_frames := 0
	var start := 6.0
	var from_parent: Node2D = null
	if parent:
		var before_cap: float = parent.cap()
		var before_honey: float = parent.honey
		if from_cell:
			# The frame with the capped queen cell goes over, plus the brood and
			# honey frames the player picked to send along.
			parent.take_frame(split_from[1], split_from[2])
			brood = 1
			for at in split_from[3]:
				var use: String = parent.boxes[at.x]["frames"][at.y]["use"]
				parent.take_frame(at.x, at.y)
				if use == "brood":
					brood += 1
				else:
					honey_frames += 1
			from_parent = parent
		else:
			brood = parent.take_frames("brood", D.SPLIT_BROOD_FRAMES)
			honey_frames = parent.take_frames("honey", D.SPLIT_HONEY_FRAMES)
		# Honey on the moved frames goes with them.
		var moved_cap: float = before_cap - parent.cap()
		start = before_honey * moved_cap / maxf(before_cap, 1.0)
		parent.honey = minf(before_honey - start, parent.cap())
	# A split always needs some brood to raise bees from.
	brood = maxi(brood, 1)
	var h: Node2D = field.found_hive(slot, 0.0)
	h.setup_split(brood, honey_frames)
	h.honey = minf(maxf(start, 6.0), h.cap())
	h.soldier_target = 1
	field.spawn_bee(h, "soldier")
	if parent:
		# Bees on the moved frames come along: about half the workers and nurses.
		var moving := 0
		var want := int(ceil(field.bees_of(parent, "worker") / 2.0))
		for b in field.bees:
			if moving >= want:
				break
			if is_instance_valid(b) and b.hive == parent and b.role == "worker":
				b.hive = h
				moving += 1
		var nurses_moving: int = parent.nurses / 2
		parent.nurses -= nurses_moving
		h.nurses = nurses_moving
	if field.bees_of(h, "worker") == 0:
		field.spawn_bee(h, "worker")
	var mate_msg := _mating_flight(h)
	split_from = []
	field.swarm_ready = false
	field.select_hive(h)
	sfx.play("queen")
	alert("New hive!", "info", 3.5)
	toast(mate_msg, 3.0)
	if from_parent:
		# Show the frames going over, one by one.
		var kinds: Array = ["queen"]
		for i in brood - 1:
			kinds.append("brood")
		for i in honey_frames:
			kinds.append("honeyframe")
		for i in kinds.size():
			_fly_between(kinds[i], from_parent, h, 0.25 * i)
	tip("split_done", L.SPLIT_DONE, true)
	_try_mate()
	_refresh()


## A store-bought nuc: a little starter colony with a mated queen.
func _place_nuc(slot: int) -> void:
	nuc_coming = false
	field.swarm_ready = false
	var h: Node2D = field.found_hive(slot, 0.0)
	h.setup_split(D.NUC_BROOD_FRAMES, D.NUC_HONEY_FRAMES)
	h.honey = minf(D.NUC_HONEY, h.cap())
	h.laying = 1.0
	h.nurses = 1
	h.soldier_target = 1
	field.spawn_bee(h, "soldier")
	for i in 2:
		field.spawn_bee(h, "worker")
	field.select_hive(h)
	sfx.play("queen")
	alert("New hive!", "info", 3.5)
	tip("nuc", [L.NUC_PLACED])
	_refresh()


## The new queen's mating flight. Drones from repeated-letter words go with
## her; the more she meets, the faster she lays. A mail-order queen comes
## already mated.
func _mating_flight(h: Node2D) -> String:
	if mailed_queens > 0:
		mailed_queens -= 1
		h.laying = 1.0
		return "Your mail-order queen is already mated."
	var used: int = mini(drones, D.DRONES_FOR_MATING)
	drones -= used
	var q := float(used) / D.DRONES_FOR_MATING
	h.laying = lerpf(D.POOR_MATING_LAYING, 1.0, q)
	if used == 0:
		tip("no_drones", [L.NO_DRONES])
		return "No drones to mate with: she lays slowly."
	if used < D.DRONES_FOR_MATING:
		return "She mated with %d drone%s: laying at %d%%." % [used, "" if used == 1 else "s", int(round(h.laying * 100))]
	return "She mated with %d drones: laying at full speed." % used


## Test hook for screenshots: "?boxes" in the page address starts the run
## with a second deep and two supers. Has no effect otherwise.
func _debug_boxes() -> void:
	if not OS.has_feature("web"):
		return
	var q = JavaScriptBridge.eval("window.location.search", true)
	if typeof(q) == TYPE_STRING and "skiptut" in q:
		tips_seen["tutorial"] = true
		tips_seen["intro"] = true
	if typeof(q) == TYPE_STRING and "boxes" in q:
		var h: Node2D = field.hives[0]
		h.add_box("deep")
		h.add_box("super")
		h.add_box("super")
		for i in 10:
			h.draw_next_frame()
		h.nurses = 2
		h.honey = h.cap() * 0.5
	if typeof(q) == TYPE_STRING and "calm" in q:
		field.hold_spawns = true   # no critters, for screenshots
	if typeof(q) == TYPE_STRING and "queen" in q:
		queen_quest = true   # next hive opening runs "find the queen"
	if typeof(q) == TYPE_STRING and "dusk" in q:
		# Jump to the end-of-day report, for screenshots.
		get_tree().create_timer(1.5).timeout.connect(_wave_cleared)
	if typeof(q) == TYPE_STRING and "qcell" in q:
		# A capped queen cell, ready to split.
		field.hives[0].start_queen_cell()
		field.hives[0].age_queen_cells()


# --- Hive boxes and frames ----------------------------------------------------------

## Safe to open hives and shop: early morning, or daytime with no critters around.
func _calm() -> bool:
	return phase in ["build", "tally"] or (phase == "wave" and field.living_enemies() == 0)


func _open_hive() -> void:
	var h: Node2D = field.selected_hive()
	if h == null:
		return
	if not _calm():
		toast("Never open a hive mid-attack. Wait till the critters are gone.", 2.0)
		return
	hive_view.open(h, "Hive %d" % (h.slot_index + 1), {
		"workers": field.bees_of(h, "worker"), "soldiers": field.bees_of(h, "soldier"),
		"nurses": h.nurses, "drones": drones})
	# Brian steps out while the hive is open, so nothing covers it (David).
	brian.set_hold(true)
	if queen_quest:
		queen_quest = false
		hive_view.start_quest()
	else:
		hive_view.start_split_quest()
	pointer_was = pointer.visible
	pointer.visible = false
	sfx.play("tap")
	_unlock("langstroth")
	if tut_step == "hive":
		_tut_event("open")
	_refresh()


## After "find the queen", Brian hands over your first honey super (David 12:20).
func _on_queen_found() -> void:
	var h: Node2D = hive_view.hive
	if h == null or not h.alive or tips_seen.has("gift_super"):
		return
	if h.can_add("super"):
		h.add_box("super")
		hive_view.rebuild()
		sfx.play("queen")
	alert("Brian's gift: a honey super!", "info", 4.0)
	tips_seen["first_super"] = true
	tip("gift_super", L.GIFT_SUPER)


func _close_hive() -> void:
	hive_view.visible = false
	brian.set_hold(false)
	if hive_view.quest != "":
		queen_quest = true   # closed partway: pick it up next time
	pointer.visible = pointer_was and tut_step != ""
	_refresh()
	_tut_event("close")


## Frames aren't the beekeeper's to assign; the bees decide (David 12:24).
func _on_frame_tapped(_bi: int, _fi: int) -> void:
	pass


## The held frame's special job (see hive_view._action_for).
func _on_frame_action(bi: int, fi: int, kind: String) -> void:
	var h: Node2D = hive_view.hive
	if h == null or not h.alive:
		return
	match kind:
		"split_go":
			if field.empty_slots().is_empty() or field.alive_hives().size() >= D.MAX_HIVES:
				hive_view.flash("No empty stand for a new hive.")
				sfx.play("bad")
				return
			split_from = [h, bi, fi, hive_view.picks.duplicate()]
			field.select_hive(h)
			field.swarm_ready = true
			_close_hive()
			tip("swarm", [L.SWARM_READY])
			alert("Tap a glowing stand", "info", 4.0)
			return
		"harvest":
			var amount: float = minf(h.honey, D.HONEY_PER_HONEY_FRAME)
			var got: int = int(amount) * D.HARVEST_PRICE
			h.honey -= float(int(amount))
			cash += got
			sfx.play("comb")
			_unlock("harvest")
			tip("harvest", [L.HARVEST])
			hive_view.flash("Harvested! +$%d" % got)
			field.float_text(h.position + Vector2(0, -80), "+$%d" % got, Color(0.6, 1, 0.5), 26)
		"beetles":
			if h.honey < D.BEETLE_COST:
				hive_view.flash("Need %d honey for the beetle trap." % int(D.BEETLE_COST))
				sfx.play("bad")
				return
			h.honey -= D.BEETLE_COST
			h.boxes[bi]["frames"][fi].erase("pest")
			sfx.play("hit")
			hive_view.flash("Beetles squashed!")
		"mites":
			if h.honey < D.MITE_CHECK_COST:
				hive_view.flash("Need %d honey for a mite check." % int(D.MITE_CHECK_COST))
				sfx.play("bad")
				return
			h.honey -= D.MITE_CHECK_COST
			var n: int = field.clear_mites()
			h.mites = false
			sfx.play("comb")
			hive_view.flash("Mites treated on %d bees." % n)
	hive_view.frame_changed()
	_refresh()


## The hive view's box buttons take you to the shop, where boxes are sold.
func _on_add_box(_type: String) -> void:
	if hive_view.hive == null:
		return
	field.select_hive(hive_view.hive)
	_close_hive()
	_open_shop()
	shop_view.flash("Deeps and supers are at the top of the list.")


# --- Shop -------------------------------------------------------------------------

func _spare_honey() -> float:
	var t := 0.0
	for h in field.alive_hives():
		t += h.spendable()
	return t


func _open_shop() -> void:
	if not _calm():
		return
	shop_view.flash("")
	shop_view.visible = true
	_refresh_shop()
	sfx.play("tap")
	brian.position.y = 1280 - 200
	_refresh()
	tip("shop", [L.SHOP_OPEN], true)


func _close_shop() -> void:
	shop_view.visible = false
	brian.position.y = FIELD_Y + FieldScript.SIZE.y - 186
	_refresh()
	if phase == "tally":
		overlay.visible = true   # back to the dusk report


## Why an item can't be bought right now ("" = it can).
func _shop_state(id: String) -> String:
	var h: Node2D = field.selected_hive()
	match id:
		"deep", "super":
			if h == null or not h.can_add(id):
				return "Full"
		"sugar_syrup":
			if h == null or h.drawn_frames() >= h.total_frames():
				return "No frame"
		"pollen_patty":
			if h == null or (field.bees_of(h, "worker") >= h.worker_cap() and h.soldier_target >= h.soldier_cap()):
				return "Full"
		"entrance_reducer", "ant_moat", "wasp_trap":
			if h == null or h.upgrades.has(id):
				return "Installed"
		"mite_treatment":
			if field.mite_shield:
				return "Ready"
		"nuc":
			if field.swarm_ready:
				return "Waiting"
			if field.empty_slots().is_empty() or field.alive_hives().size() >= D.MAX_HIVES:
				return "No stand"
		"new_queen":
			if field.swarm_ready or queens > 0:
				return "Waiting"
			if field.empty_slots().is_empty():
				return "No stand"
		"bear_fence":
			if field.upgrades.has("bear_fence"):
				return "Installed"
	return ""


func _refresh_shop() -> void:
	var states := {}
	for item in D.SHOP:
		states[item["id"]] = _shop_state(item["id"])
	var h: Node2D = field.selected_hive()
	shop_view.refresh(cash, int(_spare_honey()), states, "Hive %d" % (h.slot_index + 1) if h else "no hive")
	_refresh()


func _on_sell(amount: int) -> void:
	if not _spend(float(amount)):
		shop_view.flash("Not enough spare honey (the last 10% of each hive is protected).")
		return
	cash += int(amount * D.HONEY_PRICE)
	sfx.play("comb")
	shop_view.flash("Sold %d honey at the farmers' market for $%d." % [amount, int(amount * D.HONEY_PRICE)])
	_refresh_shop()


func _on_buy(id: String) -> void:
	var item: Dictionary = {}
	for it in D.SHOP:
		if it["id"] == id:
			item = it
	if item.is_empty() or _shop_state(id) != "" or cash < item["price"]:
		return
	cash -= item["price"]
	var h: Node2D = field.selected_hive()
	var msg := "Bought %s." % item["name"]
	match id:
		"deep", "super":
			h.add_box(id)
			if id == "super":
				tip("first_super", [L.FIRST_SUPER])
				msg = "Honey super on Hive %d. Spell 3-letter words to draw its frames." % (h.slot_index + 1)
			else:
				msg = "Deep on Hive %d. Spell 3-letter words to draw its frames." % (h.slot_index + 1)
		"sugar_syrup":
			h.draw_next_frame()
			h.add_honey(D.SUGAR_SYRUP_HONEY)
			msg = "Sugar syrup: the bees drew a new frame of comb."
		"pollen_patty":
			if field.bees_of(h, "worker") < h.worker_cap():
				field.spawn_bee(h, "worker")
			if h.soldier_target < h.soldier_cap():
				h.soldier_target += 1
				field.spawn_bee(h, "soldier")
			msg = "Pollen patty: new bees are hatching."
		"entrance_reducer", "ant_moat", "wasp_trap":
			h.upgrades[id] = true
			msg = "%s installed on Hive %d." % [item["name"], h.slot_index + 1]
		"mite_treatment":
			var n: int = field.clear_mites()
			field.mite_shield = true
			msg = "Treated: mites cleared from %d workers, and none next wave." % n
		"new_queen":
			queens += 1
			mailed_queens += 1
			msg = _try_mate()
			_unlock("queen")
		"nuc":
			nuc_coming = true
			field.swarm_ready = true
			msg = "Your nuc's here. Tap a glowing stand."
		"bear_fence":
			field.upgrades["bear_fence"] = true
			msg = "Electric fence up around the bee yard. Let 'em try."
			tip("bear_fence", [L.BEAR_FENCE])
	sfx.play("worker")
	shop_view.flash(msg)
	_refresh_shop()


func _mite_check() -> void:
	if not _spend(D.MITE_CHECK_COST):
		return
	var n: int = field.clear_mites()
	toast("Mite check! Bees groomed off mites from %d workers." % n, 2.5)
	mite_button.visible = false


# --- Input ---------------------------------------------------------------------

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if shop_view.visible and not overlay.visible:
			if ev.keycode == KEY_ESCAPE:
				_close_shop()
			return
		if words_view.visible and not overlay.visible:
			if ev.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
				_close_words()
			return
		if hive_view.visible and not overlay.visible:
			if ev.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
				_close_hive()
			return
		if overlay.visible:
			if ev.keycode == KEY_ENTER or ev.keycode == KEY_KP_ENTER or ev.keycode == KEY_SPACE:
				_on_overlay_button()
			return
		var k: int = ev.keycode
		if k == KEY_BACKSPACE:
			_delete()
		elif k == KEY_ENTER or k == KEY_KP_ENTER:
			_submit()
		elif k == KEY_SPACE:
			_shuffle()
		elif k >= KEY_A and k <= KEY_Z:
			var ch := char(k)
			if ch == puzzle.center or puzzle.outer.has(ch):
				_on_letter(ch)
		return
	var pos := Vector2.INF
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		pos = ev.position
	if pos == Vector2.INF or overlay.visible or hive_view.visible or shop_view.visible or words_view.visible:
		return
	var fp: Vector2 = pos - field.position
	if fp.y < 0 or fp.y > FieldScript.SIZE.y:
		return
	if pending_flowers > 0 and field.can_plant(fp):
		pending_flowers -= 1
		var f: Node2D = field.plant_flower(fp)
		sfx.play("comb")
		_unlock(f.kind)
		result_label.text = "Planted %s. More nectar close to home." % String(f.kind).replace("_", " ")
		tip("planted", [L.PLANTED])
		return
	for i in FieldScript.SLOTS.size():
		var sp: Vector2 = FieldScript.SLOTS[i]
		if fp.distance_to(sp) < 60.0:
			var h: Node2D = field.hives[i]
			if h != null and h.alive:
				# First tap shows the hive's numbers; tap again (card up) to open it.
				if h == field.selected_hive() and card_time > 0.0 and _calm():
					card_time = 0.0
					_open_hive()
					return
				field.select_hive(h)
				card_time = CARD_SECS
				_refresh()
			elif field.swarm_ready:
				_place_swarm(i)
			return


# --- Events and refresh -------------------------------------------------------------

func _on_field_event(kind: String, data: Dictionary) -> void:
	match kind:
		"wave_cleared":
			_wave_cleared()
		"incoming":
			var en: String = D.ENEMIES[data["kind"]]["name"]
			var px: float = data["pos"].x
			var side := "the left" if px < FieldScript.SIZE.x * 0.33 else ("the right" if px > FieldScript.SIZE.x * 0.67 else "the top")
			var plural := en + ("s" if data["kind"] in ["ant", "yellowjacket"] else "")
			if data["kind"] == "bear":
				alert("The BEAR is coming from %s!" % side, "danger", 5.0)
			else:
				alert("%s coming from %s!" % [plural if data["kind"] in ["ant", "yellowjacket"] else "A " + en.to_lower(), side], "danger")
		"hive_destroyed":
			alert("Hive %d has fallen!" % (data["slot"] + 1), "danger")
			if data["left"] > 0:
				tip("hive_fallen", [L.HIVE_FALLEN])
			if data["left"] == 0:
				_game_over()
		"bee_died":
			lost_bees += 1
			if data["stung"]:
				_unlock("sting")
		"enemy_killed":
			kills += 1
			kills_today += 1
			_goal_progress("kills", kills_today)
			sfx.play("hit")
			_unlock(data["kind"])
			if data["boss"]:
				toast("The bear lumbers off, stung and sticky.", 2.5)
		"enemy_spawned":
			if hive_view.visible or shop_view.visible:
				if hive_view.visible:
					_close_hive()
				if shop_view.visible:
					_close_shop()
				toast("Trouble comin'! Closed up the hive.", 2.0)
			if L.FIRST_ENEMY.has(data["kind"]):
				tip("enemy_" + data["kind"], [L.FIRST_ENEMY[data["kind"]]], data["boss"])
			if data["boss"]:
				_unlock("bear")
		"enemy_escaped":
			honey_stolen += data["loot"]
		"honey_stolen":
			alert("Thieves took honey from Hive %d!" % (data["hive"] + 1), "danger")
			tip("first_steal", [L.FIRST_STEAL])
			_goal_progress("nosteal", 0)
		"alarm":
			tip("alarm_fired", [L.ALARM_FIRED])
		"heatball":
			tip("heat_fired", [L.HEAT_FIRED])
		"varroa_arrived":
			if tip("varroa", L.VARROA, true) and not field.alive_hives().is_empty():
				_point_hive(field.alive_hives()[0])
			_unlock("varroa")
			alert("Varroa mites! Check a brood frame.", "danger", 4.0)
		"mites_blocked":
			toast("The mite treatment worked: no varroa this wave.", 3.0)
		"nectar":
			nectar_this_wave += data["amount"]
		"foraged":
			_unlock(data["kind"])


func _unlock(id: String) -> void:
	if not D.GUIDE.has(id) or unlocked.has(id):
		return
	unlocked[id] = true
	guide_queue.append(id)


## A big banner under the typed word. "danger" is red, anything else amber.
func alert(t: String, kind := "info", secs := 3.5) -> void:
	var now := Time.get_ticks_msec()
	if now - int(alert_seen.get(t, -100000)) < 6000:
		return
	alert_seen[t] = now
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.72, 0.12, 0.06, 0.95) if kind == "danger" else Color(0.85, 0.52, 0.05, 0.95)
	sb.border_color = Color(1, 0.95, 0.8)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(6)
	alert_panel.add_theme_stylebox_override("panel", sb)
	alert_label.text = t
	alert_panel.visible = true
	alert_time = secs
	alert_panel.pivot_offset = alert_panel.size / 2
	alert_panel.scale = Vector2(1.15, 1.15)
	create_tween().tween_property(alert_panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	sfx.play("wave" if kind == "danger" else "bad")
	_buzz(120 if kind == "danger" else 60)


func toast(t: String, secs: float) -> void:
	toast_label.text = t
	toast_time = secs


func _open_guide() -> void:
	if phase == "wave":
		get_tree().paused = false
	var body := "[b]How to play[/b]\n" + RULES + "\n\n"
	var count := 0
	for id in D.GUIDE.keys():
		if unlocked.has(id):
			count += 1
			body += "[b]%s[/b]\n%s\n\n" % [D.GUIDE[id]["title"], D.GUIDE[id]["text"]]
		else:
			body += "[color=#9a8a70][b]???[/b] Not discovered yet.[/color]\n\n"
	_show_overlay("Field guide (%d/%d)" % [count, D.GUIDE.size()], body.strip_edges(), "Close", "close")


func _refresh_word() -> void:
	word_label.text = current if current != "" else " "
	panel.typed = current
	# Show what the word will make, as a picture beside it.
	var pk := _preview_kind()
	preview_icon.visible = pk != ""
	if pk != "":
		preview_icon.kind = pk
		preview_icon.queue_redraw()
	_color_word()
	_refresh()


## What the word being typed would make (a 7+ word using every letter
## would be a queen, if it's a real word).
func _preview_kind() -> String:
	if current.length() < 3 or not current.contains(puzzle.center):
		return ""
	var all := true
	for ch in puzzle.letters():
		if not current.contains(ch):
			all = false
	return PuzzleScript.kind_for(current, all and current.length() >= 7)


## A picture of what the word made flies from the word up to the hive.
func _fly_to_hive(kind: String, h: Node2D) -> void:
	if h == null:
		return
	var f: Control = FlyIconScript.new()
	f.kind = kind
	ui.add_child(f)
	var start := word_label.position + word_label.size / 2 - Vector2(32, 32)
	var end: Vector2 = field.position + h.position - Vector2(32, 70)
	f.position = start
	f.scale = Vector2(1.3, 1.3)
	var t := create_tween().set_parallel(true)
	t.tween_property(f, "position", end, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(f, "scale", Vector2(0.7, 0.7), 0.55)
	t.chain().tween_callback(func():
		f.queue_free()
		var p := create_tween()
		p.tween_property(h, "scale", Vector2(1.12, 1.12), 0.08)
		p.tween_property(h, "scale", Vector2.ONE, 0.18))


## A frame or the queen flying from one hive to another (a split).
func _fly_between(kind: String, a: Node2D, b: Node2D, delay: float) -> void:
	var f: Control = FlyIconScript.new()
	f.kind = kind
	f.modulate.a = 0.0
	ui.add_child(f)
	f.position = field.position + a.position - Vector2(32, 70)
	var end: Vector2 = field.position + b.position - Vector2(32, 70)
	var t := create_tween()
	t.tween_interval(delay)
	t.tween_property(f, "modulate:a", 1.0, 0.1)
	t.tween_property(f, "position", end, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func():
		f.queue_free()
		var p := create_tween()
		p.tween_property(b, "scale", Vector2(1.1, 1.1), 0.08)
		p.tween_property(b, "scale", Vector2.ONE, 0.15))


func _color_word() -> void:
	word_label.remove_theme_color_override("font_color")
	if current != "" and not current.contains(puzzle.center):
		word_label.add_theme_color_override("font_color", Color(0.55, 0.45, 0.35))


func _open_words() -> void:
	words_view.show_for(puzzle)
	sfx.play("tap")
	_refresh()


func _close_words() -> void:
	words_view.visible = false
	_refresh()


## Point at a hive for a few seconds (instead of explaining where to look).
func _point_hive(h: Node2D) -> void:
	if tut_step != "" or h == null:
		return
	var hp: Vector2 = field.position + h.position
	pointer.point_at(Rect2(hp - Vector2(50, 90), Vector2(100, 110)))
	get_tree().create_timer(6.0).timeout.connect(func():
		if tut_step == "":
			pointer.point_at(Rect2()))


## Where the sun is for the sky window: 0 sunrise, 1 sunset, more is night.
func _sky_t() -> float:
	match phase:
		"build":
			return -0.04 * dawn_left / maxf(D.DAWN_TIME, 0.01)
		"wave":
			return clampf(field.day_progress(), 0.0, 1.0)
		"tally":
			return 1.2
	return 0.0


func _refresh() -> void:
	if words_button and puzzle:
		words_button.text = "Words %d/%d" % [puzzle.found_this_wave.size(), puzzle.words.size()]
		words_button.visible = not (hive_view.visible or shop_view.visible or words_view.visible)
	honey_label.text = "%d    $%d" % [int(field.total_honey()), cash]
	wave_label.text = "%s, day %d / %d" % [D.SEASON, mini(wave_index + 1, D.WAVES.size()), D.WAVES.size()]
	sky.set_t(_sky_t())
	# No time-of-day words: the sky window shows it (David).
	var h: Node2D = field.selected_hive()
	if h:
		# While a word is being typed, show what Enter would change here.
		var pk := _preview_kind()
		var GOLD := "[color=#ffd23f][b]"
		var END := "[/b][/color]"
		hive_gauge.show_hive(h, {
			"soldier": [h.soldier_target, h.soldier_cap()],
			"worker": [field.bees_of(h, "worker"), h.worker_cap()],
			"young": [h.young + h.nurses, h.young + h.nurses + maxi(h.soldier_cap() - h.soldier_target - h.young, 0)],
		}, pk)
		var t := "[center]Hive %d" % (h.slot_index + 1)
		var what := {"flower": "+1 flower to plant", "propolis": "propolis: thieves can't get in today",
			"alarm": "alarm call: every bee hits the next attacker", "heatball": "heat ball: cooks the next attacker",
			"queen": "royal jelly: a queen cell"}
		if what.has(pk):
			t += "\n" + GOLD + what[pk] + END
		var extra: Array = []
		if h.sealed:
			extra.append("Sealed")
		if h.alarm > 0:
			extra.append("Alarm ready")
		if h.heatballs > 0:
			extra.append("Heat ball x%d" % h.heatballs)
		if drones > 0:
			extra.append("Drones %d" % drones)
		if queens > 0:
			extra.append("Queens %d" % queens)
		if not extra.is_empty():
			t += "\n" + "   ".join(extra)
		hive_label.text = t + "[/center]"
		hive_card.reset_size()
		var cp: Vector2 = field.position + h.position
		var sz := hive_card.get_combined_minimum_size()
		var y: float = cp.y + 44.0 if h.position.y < 400.0 else cp.y - 150.0 - sz.y
		hive_card.position = Vector2(clampf(cp.x - sz.x / 2.0, 8.0, W - 8.0 - sz.x), clampf(y, FIELD_Y + 70.0, FIELD_Y + FieldScript.SIZE.y - sz.y - 6.0))
	# The word's honey price sits on Enter, like Shuffle and Hint.
	if enter_button:
		var pc: float = D.WORD_COST.get(_preview_kind(), 0.0)
		_set_badge(enter_badge, enter_button, _num(pc) if pc > 0.0 else "")
	var want_card := card_time > 0.0 or _preview_kind() != ""
	hive_card.visible = want_card and h != null and not (hive_view.visible or shop_view.visible or words_view.visible)
	var busy := hive_view.visible or shop_view.visible or words_view.visible or overlay.visible
	# The day's goals show at dawn, or for a few seconds after tapping Goals.
	goal_label.visible = not busy and (phase == "build" or goals_time > 0.0)
	goals_button.visible = not busy and not goals.is_empty()
	go_button.visible = phase == "build"
	go_button.disabled = phase != "build"
	shop_button.visible = _calm() and not hive_view.visible and not shop_view.visible
	var early := int(dawn_left / D.EARLY_CASH_EVERY)
	go_button.text = ("Start the day now (+$%d)" % early if early > 0 else "Start the day") if phase == "build" else "Bees out foraging"


func _process(delta: float) -> void:
	if sky:
		sky.set_t(_sky_t())
	if alert_time > 0.0:
		alert_time -= delta
		if alert_time <= 0.0:
			alert_panel.visible = false
	if toast_time > 0.0:
		toast_time -= delta
		if toast_time <= 0.0:
			toast_label.text = ""
	if wobble > 0.0:
		wobble = maxf(wobble - delta, 0.0)
		result_label.position.x = 16 + sin(wobble * 60.0) * 10.0 * (wobble / 0.4)
	if phase == "build" and not overlay.visible and tut_step == "":
		dawn_left -= delta
		if dawn_left <= 0.0:
			dawn_left = 0.0
			_start_wave()
	if phase == "wave":
		# Mite checks happen inside the hive now; the hive shows a mite bubble.
		for h in field.alive_hives():
			h.mites = false
		for b in field.bees:
			if is_instance_valid(b) and b.mites and not b.dead and is_instance_valid(b.hive):
				b.hive.mites = true
		# Frames full of honey: say so once, loudly.
		for h in field.alive_hives():
			var bound: bool = h.honey_bound()
			if bound and not bound_seen.get(h, false):
				alert("Hive %d's frames are full! Harvest or add comb." % (h.slot_index + 1), "info", 4.0)
				# First time a hive fills: the "find the queen" walkthrough
				# (David), the player's first real look inside.
				if tip("find_queen", [L.QUEEN_QUEST], true):
					queen_quest = true
					_point_hive(h)
			bound_seen[h] = bound
		# Small hive beetle larvae spoil honey through the day.
		if not field.hold_spawns:
			for h in field.alive_hives():
				var nb: int = h.beetle_frames().size()
				if nb > 0:
					h.honey = maxf(h.honey - D.BEETLE_DRAIN * nb * delta, 0.0)
		var cap := 0.0
		for h in field.alive_hives():
			cap += h.cap()
		if cap > 0.0 and field.total_honey() < cap * 0.2:
			tip("low_honey", [L.LOW_HONEY])
		var b: Node2D = field.boss()
		boss_bar.visible = b != null
		if b:
			boss_bar.max_value = b.max_hp
			boss_bar.value = b.hp
	else:
		boss_bar.visible = false
	# Cheap enough to do every frame at this scale, and keeps counts live.
	if Engine.get_process_frames() % 6 == 0:
		_refresh()
	_sunlight(delta)
	if goals_time > 0.0:
		goals_time -= delta
		if goals_time <= 0.0:
			_refresh()
	if card_time > 0.0:
		card_time -= delta
		if card_time <= 0.0:
			_refresh()
	_fit(result_label, 20, 13)
	_fit(recent_label, 19, 13)
	_fit(toast_label, 24, 16)
	# Out of spare honey in the morning: nudge toward starting the day.
	if phase == "build" and go_button:
		var broke := _spare_honey() < 1.0
		go_button.modulate = Color(1, 1, 1).lerp(Color(1.25, 1.1, 0.7), (sin(Time.get_ticks_msec() / 220.0) * 0.5 + 0.5)) if broke else Color.WHITE
	elif go_button:
		go_button.modulate = Color.WHITE
