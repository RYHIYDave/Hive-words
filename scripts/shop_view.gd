class_name ShopView
extends Control
## Build-phase shop: sell honey for cash, buy beekeeping supplies.
## Main owns the rules; this lists items and reports taps.

signal buy(id: String)
signal sell(amount: int)
signal closed

const D := preload("res://scripts/game_data.gd")
const PANEL := Rect2(20, 90, 680, 1100)
const INK := Color(0.24, 0.13, 0.03)

var cash_label: Label
var note: Label
var rows := {}          # id -> {"button": Button, "status": Label}
var sell_buttons: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = Vector2(720, 1280)
	var title := _label("Beekeeping supply shop", Vector2(PANEL.position.x, PANEL.position.y + 14), Vector2(PANEL.size.x, 50), 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cash_label = _label("", Vector2(PANEL.position.x, PANEL.position.y + 64), Vector2(PANEL.size.x, 34), 24)
	cash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cash_label.add_theme_color_override("font_color", Color(0.15, 0.45, 0.12))
	# Selling honey.
	var sx := PANEL.position.x + 30
	for amt in [10, 25]:
		var b := _button("Sell for $%d: %d" % [int(amt * D.HONEY_PRICE), amt], Vector2(sx, PANEL.position.y + 108), Vector2(300, 60))
		b.icon = preload("res://art/ui/honey.png")
		b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.add_theme_constant_override("icon_max_width", 28)
		b.pressed.connect(func(): sell.emit(amt))
		sell_buttons.append(b)
		sx += 320
	# Item list.
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(PANEL.position.x + 20, PANEL.position.y + 186)
	scroll.size = Vector2(PANEL.size.x - 40, PANEL.size.y - 186 - 150)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(PANEL.size.x - 60, 0)
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	for item in D.SHOP:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name := Label.new()
		name.text = "%s%s" % [item["name"], "  (whole bee yard)" if item["scope"] == "apiary" else ""]
		name.add_theme_font_size_override("font_size", 21)
		name.add_theme_color_override("font_color", INK)
		info.add_child(name)
		var desc := Label.new()
		desc.text = item["desc"]
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(440, 0)
		desc.add_theme_font_size_override("font_size", 16)
		desc.add_theme_color_override("font_color", Color(0.4, 0.28, 0.12))
		info.add_child(desc)
		row.add_child(info)
		var b := Button.new()
		b.custom_minimum_size = Vector2(130, 64)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 22)
		var id: String = item["id"]
		b.pressed.connect(func(): buy.emit(id))
		row.add_child(b)
		list.add_child(row)
		rows[id] = {"button": b, "price": item["price"]}
	note = _label("", Vector2(PANEL.position.x + 24, PANEL.end.y - 146), Vector2(PANEL.size.x - 48, 56), 18)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override("font_color", Color(0.6, 0.3, 0.02))
	var done := _button("Close the shop", Vector2(170, PANEL.end.y - 84), Vector2(380, 66))
	done.pressed.connect(func(): closed.emit())
	visible = false


func _label(t: String, pos: Vector2, sz: Vector2, fs: int) -> Label:
	var l := Label.new()
	l.text = t
	l.position = pos
	l.size = sz
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", INK)
	add_child(l)
	return l


func _button(t: String, pos: Vector2, sz: Vector2) -> Button:
	var b := Button.new()
	b.text = t
	b.position = pos
	b.size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 21)
	add_child(b)
	return b


func flash(t: String) -> void:
	note.text = t


## states: id -> "" (buyable), or a short reason it can't be bought.
func refresh(cash: int, spare_honey: int, states: Dictionary, hive_name: String) -> void:
	cash_label.text = "Cash $%d   ·   spare honey %d   ·   for %s" % [cash, spare_honey, hive_name]
	for i in sell_buttons.size():
		sell_buttons[i].disabled = spare_honey < [10, 25][i]
	for id in rows:
		var b: Button = rows[id]["button"]
		var why: String = states.get(id, "")
		if why == "":
			b.text = "$%d" % rows[id]["price"]
			b.disabled = cash < rows[id]["price"]
		else:
			b.text = why
			b.disabled = true


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.97, 0.88)
	sb.border_color = Color(0.72, 0.45, 0.08)
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(22)
	draw_style_box(sb, PANEL)
