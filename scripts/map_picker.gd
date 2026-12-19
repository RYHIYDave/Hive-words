class_name MapPicker
extends Control
## Start-of-run map choice: a 2-column grid of painted map thumbnails.
## Main swaps the field's map and restarts the run when one is picked.

signal picked(id: String)
signal closed

const Maps := preload("res://scripts/maps.gd")
const PANEL := Rect2(20, 60, 680, 1160)
const INK := Color(0.24, 0.13, 0.03)
const TILE := Vector2(310, 236)

var tiles := {}       # id -> Button
var textures := []    # keep thumbnails alive


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = Vector2(720, 1280)
	var title := Label.new()
	title.text = "Pick a place to keep bees"
	title.position = Vector2(PANEL.position.x, PANEL.position.y + 12)
	title.size = Vector2(PANEL.size.x, 50)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", INK)
	add_child(title)
	for i in Maps.LIST.size():
		var m: Dictionary = Maps.LIST[i]
		var pos := Vector2(PANEL.position.x + 22 + (i % 2) * (TILE.x + 16), PANEL.position.y + 72 + (i / 2) * (TILE.y + 14))
		var b := Button.new()
		b.position = pos
		b.size = TILE
		b.focus_mode = Control.FOCUS_NONE
		b.clip_contents = true
		var id: String = m["id"]
		b.pressed.connect(func(): picked.emit(id))
		add_child(b)
		tiles[id] = b
		var tr := TextureRect.new()
		tr.position = Vector2(6, 6)
		tr.size = Vector2(TILE.x - 12, TILE.y - 72)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists(m["bg"]):
			var tex: Texture2D = load(m["bg"])
			textures.append(tex)
			tr.texture = tex
		b.add_child(tr)
		var name := Label.new()
		name.text = m["name"]
		name.position = Vector2(8, TILE.y - 66)
		name.size = Vector2(TILE.x - 16, 26)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.add_theme_font_size_override("font_size", 21)
		name.add_theme_color_override("font_color", INK)
		name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(name)
		var place := Label.new()
		place.text = m["place"]
		# Wrap before sizing, or the label grows to fit one long line.
		place.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		place.position = Vector2(8, TILE.y - 40)
		place.size = Vector2(TILE.x - 16, 38)
		place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		place.max_lines_visible = 2
		place.add_theme_constant_override("line_spacing", -3)
		place.add_theme_font_size_override("font_size", 14)
		place.add_theme_color_override("font_color", Color(0.4, 0.28, 0.12))
		place.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(place)
	var done := Button.new()
	done.text = "Keep this map"
	done.position = Vector2(170, PANEL.end.y - 80)
	done.size = Vector2(380, 62)
	done.focus_mode = Control.FOCUS_NONE
	done.add_theme_font_size_override("font_size", 22)
	done.pressed.connect(func(): closed.emit())
	add_child(done)
	visible = false


## Outline the map in play.
func show_current(id: String) -> void:
	for k in tiles:
		var b: Button = tiles[k]
		b.modulate = Color.WHITE if k == id else Color(0.92, 0.92, 0.92)
		b.text = ""
	if tiles.has(id):
		tiles[id].modulate = Color(1.0, 0.95, 0.7)
	visible = true
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.97, 0.88)
	sb.border_color = Color(0.72, 0.45, 0.08)
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(22)
	draw_style_box(sb, PANEL)
	# Gold frame around the current map's tile.
	for k in tiles:
		var b: Button = tiles[k]
		if b.modulate == Color(1.0, 0.95, 0.7):
			var r := Rect2(b.position - Vector2(5, 5), b.size + Vector2(10, 10))
			draw_rect(r, Color(0.95, 0.68, 0.1), false, 5.0)
