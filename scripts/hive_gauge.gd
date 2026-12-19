extends Control
## The picture half of the hive card: a row of bee icons for each job (filled
## = bees you have, faint outline = room for more), the hive's frames, and a
## honey bar. While a word is typed, the slot it would fill glows; after Enter
## the new bee or frame pops in, so you see exactly what the word did.

const TEX := {
	"worker": preload("res://art/bees/top_forager.png"),
	"soldier": preload("res://art/bees/top_worker2.png"),
	"nurse": preload("res://art/bees/top_nurse.png"),
	"young": preload("res://art/bees/top_nurse2.png"),
}
const ROWS := [["soldier", "Guards"], ["worker", "Foragers"], ["nurse", "Nurses"]]
const ROW_H := 32.0
const LABEL_W := 84.0
const ICON := 30.0
const BROOD := Color(0.55, 0.33, 0.12)
const HONEY := Color(1.0, 0.76, 0.18)
const GLOW := Color(1.0, 0.85, 0.25)

var hive: Node2D
var counts := {}          # kind -> [have, cap]
var preview := ""          # kind the word being typed would make
var pop_kind := ""         # kind that was just made
var pop_t := 0.0           # seconds left on the pop
var pop_at: Array = []     # [box, frame] of a frame that was just drawn
var clock := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(330, ROW_H * 3 + 52)


## Called whenever the card refreshes.
func show_hive(h: Node2D, c: Dictionary, pk: String) -> void:
	hive = h
	counts = c
	preview = pk
	queue_redraw()


func pop(kind: String, at: Array = []) -> void:
	pop_kind = kind
	pop_at = at
	pop_t = 0.8
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	clock += delta
	if pop_t > 0.0:
		pop_t = maxf(pop_t - delta, 0.0)
	if pop_t > 0.0 or preview != "":
		queue_redraw()


func _draw() -> void:
	if hive == null:
		return
	var font := get_theme_default_font()
	var pulse := 0.5 + 0.5 * sin(clock * 7.0)
	var y := 0.0
	for row in ROWS:
		var kind: String = row[0]
		var row_c: Array = counts.get(kind, [0, 0])
		var have: int = row_c[0]
		var cap: int = row_c[1]
		# Guards row also holds young bees, who become guards in the morning.
		var young: int = row_c[2] if row_c.size() > 2 else 0
		var grow := kind == "soldier"
		var lit := preview == kind or (pop_t > 0.0 and pop_kind == kind) \
			or (grow and (preview == "young" or (pop_t > 0.0 and pop_kind == "young")))
		draw_string(font, Vector2(0, y + 20), row[1], HORIZONTAL_ALIGNMENT_LEFT, LABEL_W, 15,
			GLOW if lit else Color(1, 0.95, 0.82))
		var n := maxi(cap, have + young)
		var step := minf(ICON + 2.0, (size.x - LABEL_W) / maxf(n, 1))
		for i in n:
			var c := Vector2(LABEL_W + step * i + step / 2.0, y + ROW_H / 2.0)
			var is_young := grow and i >= have and i < have + young
			var filled := i < have or is_young
			var scale := 0.7 if is_young else 1.0
			var glow := 0.0
			var tex_kind := kind
			var next := have + young if grow else have
			if (preview == kind or (grow and preview == "young")) and i == next and next < cap:
				glow = 0.5 + 0.5 * pulse          # the slot this word would fill
				if preview == "young":
					tex_kind = "young"
					scale = 0.7
			var pk := "young" if is_young else kind
			if pop_t > 0.0 and pop_kind == pk and i == (have + young if is_young else have) - 1:
				var k := pop_t / 0.8
				scale *= 1.0 + 0.8 * k
				glow = k
			if is_young:
				tex_kind = "young"
			if glow > 0.0:
				draw_circle(c, ICON * 0.62 * scale, Color(GLOW, 0.45 * glow))
			if filled or glow > 0.0:
				var t: Texture2D = TEX[tex_kind]
				var s := ICON * scale / maxf(t.get_width(), t.get_height())
				var sz := Vector2(t.get_width(), t.get_height()) * s
				draw_texture_rect(t, Rect2(c - sz / 2.0, sz), false,
					Color(1, 1, 1, 1.0 if filled else 0.55))
			else:
				draw_arc(c, ICON * 0.36, 0, TAU, 20, Color(1, 0.9, 0.7, 0.35), 1.5)
		if (preview == kind or (grow and preview == "young")) and (have + (young if grow else 0)) >= cap:
			draw_string(font, Vector2(size.x - 60, y + 20), "full", HORIZONTAL_ALIGNMENT_RIGHT, 58, 13, Color(1, 0.6, 0.5))
		y += ROW_H
	# Frames: one little bar per frame, bottom box first.
	var comb_lit := preview == "comb" or (pop_t > 0.0 and pop_kind == "comb")
	draw_string(font, Vector2(0, y + 20), "Frames", HORIZONTAL_ALIGNMENT_LEFT, LABEL_W, 15,
		GLOW if comb_lit else Color(1, 0.95, 0.82))
	var frames: Array = []
	for bi in hive.boxes.size():
		var fs: Array = hive.boxes[bi]["frames"]
		for fi in fs.size():
			frames.append([bi, fi, fs[fi]])
	var gap := 5.0
	var fw := minf(9.0, (size.x - LABEL_W - gap * (hive.boxes.size() - 1)) / maxf(frames.size(), 1) - 2.0)
	# The frame a comb word would draw: same order as hive.draw_next_frame().
	var next_empty := -1
	var base := 0
	for bi in hive.boxes.size():
		var fs: Array = hive.boxes[bi]["frames"]
		for fi in hive._centre_out(fs.size()):
			if not fs[fi]["drawn"]:
				next_empty = base + fi
				break
		if next_empty >= 0:
			break
		base += fs.size()
	var x := LABEL_W
	var prev_box := 0
	for i in frames.size():
		var bi: int = frames[i][0]
		var f: Dictionary = frames[i][2]
		if bi != prev_box:
			x += gap
			prev_box = bi
		var r := Rect2(x, y + 5, fw, ROW_H - 8)
		if f["drawn"]:
			draw_rect(r, BROOD if f["use"] == "brood" else HONEY)
		else:
			draw_rect(r, Color(1, 0.9, 0.7, 0.35), false, 1.0)
		if preview == "comb" and i == next_empty:
			draw_rect(r.grow(2), Color(GLOW, 0.4 + 0.5 * pulse), false, 2.0)
			draw_rect(r, Color(GLOW, 0.35 * pulse))
		if pop_t > 0.0 and pop_kind == "comb" and pop_at == [bi, frames[i][1]]:
			var k := pop_t / 0.8
			draw_rect(r.grow(2.0 + 4.0 * k), Color(GLOW, 0.8 * k), false, 2.0)
		x += fw + 2.0
	if preview == "comb" and next_empty < 0:
		draw_string(font, Vector2(size.x - 60, y + 20), "full", HORIZONTAL_ALIGNMENT_RIGHT, 58, 13, Color(1, 0.6, 0.5))
	y += ROW_H
	# Honey bar.
	var cap_h: float = hive.cap()
	var frac := clampf(hive.honey / maxf(cap_h, 1.0), 0.0, 1.0)
	var bar := Rect2(LABEL_W, y + 4, size.x - LABEL_W, 14)
	draw_string(font, Vector2(0, y + 16), "Honey", HORIZONTAL_ALIGNMENT_LEFT, LABEL_W, 15, Color(1, 0.95, 0.82))
	draw_rect(bar, Color(0, 0, 0, 0.35))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), HONEY)
	draw_rect(bar, Color(1, 0.9, 0.6, 0.6), false, 1.0)
