class_name Hive
extends Node2D
## A wooden box hive on a fixed slot. Holds honey (health + currency) up to
## its comb cap, has structure, and owns the soldier target for re-hatching.

const D := preload("res://scripts/game_data.gd")
const IsoScript := preload("res://scripts/iso.gd")

var field: Node2D
var slot_index := 0
var honey := D.START_HONEY
var comb := D.START_COMB
var structure := D.HIVE_STRUCTURE
var nectar := 0.0            # gathered during this wave, becomes honey at wave end
var soldier_target := 0      # soldiers earned by words; lost ones re-hatch for honey
var rehatch_timer := 0.0
var selected := false
var alive := true
var hit_flash := 0.0
var bob := 0.0


func cap() -> float:
	return comb * D.HONEY_PER_COMB


func worker_cap() -> int:
	return D.BASE_WORKER_CAP + comb / 2


func soldier_cap() -> int:
	return D.BASE_SOLDIER_CAP + comb / 2


## Adds honey, returns how much was wasted because the comb was full.
func add_honey(amount: float) -> float:
	var room := maxf(cap() - honey, 0.0)
	var kept := minf(amount, room)
	honey += kept
	return amount - kept


## Takes up to `amount` honey. Returns what was actually taken.
func take_honey(amount: float) -> float:
	var t := minf(amount, honey)
	honey -= t
	return t


## Honey this hive can spend on shuffles/hints without breaking the safety floor.
func spendable() -> float:
	return maxf(honey - cap() * D.SAFETY_FLOOR, 0.0)


func damage(amount: float) -> void:
	if not alive:
		return
	structure -= amount
	hit_flash = 0.15
	if structure <= 0.0:
		structure = 0.0
		alive = false
		if field:
			field.on_hive_destroyed(self)


func repair(amount: float) -> void:
	structure = minf(structure + amount, D.HIVE_STRUCTURE)


func _process(delta: float) -> void:
	hit_flash = maxf(hit_flash - delta, 0.0)
	bob += delta
	queue_redraw()


## Heights of the stacked boxes, bottom first.
func box_heights() -> Array:
	var n := clampi(2 + (comb - D.START_COMB) / 3, 2, 5)
	var out: Array = []
	for i in n:
		out.append(20.0)
	return out


func _draw() -> void:
	var base := Vector2(0, 22)
	if selected and alive:
		IsoScript.ground_ellipse(self, base + Vector2(0, 4), 60.0 + sin(bob * 4.0) * 3.0, Color(1, 0.95, 0.4, 0.9), 4.0)
	# Soft shadow cast down-right by the sun in the upper left.
	IsoScript.ground_ellipse(self, base + Vector2(14, 10), 56, Color(0, 0, 0, 0.12))
	IsoScript.ground_ellipse(self, base + Vector2(8, 6), 44, Color(0, 0, 0, 0.14))
	# Cinder-block stand.
	IsoScript.cinder_block(self, base + Vector2(-18, -2), 30, 12)
	IsoScript.cinder_block(self, base + Vector2(18, 2), 30, 12)
	var top := base + Vector2(0, -12)
	if not alive:
		IsoScript.wood_box(self, top + Vector2(-8, 4), 60, 6, Color(0.4, 0.29, 0.2), 3)
		draw_line(top + Vector2(-30, -4), top + Vector2(20, -16), Color(0.35, 0.25, 0.18), 6)
		draw_line(top + Vector2(-10, -8), top + Vector2(30, 2), Color(0.3, 0.2, 0.15), 5)
		return
	var wood := Color(0.88, 0.67, 0.4)
	if hit_flash > 0.0:
		wood = wood.lerp(Color(1, 0.4, 0.3), 0.6)
	# Bottom board, with a landing board sticking out under the entrance.
	var bb := top
	top = IsoScript.wood_box(self, top, 72, 5, wood.darkened(0.25), 11)
	var lb0: Vector2 = IsoScript.left_pt(bb, 72, 5, 0.2, 1.0)
	var lb1: Vector2 = IsoScript.left_pt(bb, 72, 5, 0.8, 1.0)
	var out := Vector2(-9, 9)
	draw_colored_polygon(PackedVector2Array([lb0, lb1, lb1 + out, lb0 + out]), wood.darkened(0.1))
	draw_colored_polygon(PackedVector2Array([lb0 + out, lb1 + out, lb1 + out + Vector2(0, 3), lb0 + out + Vector2(0, 3)]), wood.darkened(0.4))
	var heights := box_heights()
	for i in heights.size():
		var c := wood if i % 2 == 0 else wood.darkened(0.06)
		var b0 := top
		top = IsoScript.wood_box(self, top, 66, heights[i], c, slot_index * 31 + i * 7)
		IsoScript.handhold(self, false, b0, 66, heights[i], c)
		IsoScript.handhold(self, true, b0, 66, heights[i], c)
		if i == 0:
			# Entrance reducer slot at the bottom of the first box.
			IsoScript.face_quad(self, false, b0, 66, heights[i], 0.3, 0.0, 0.7, 0.18, Color(0.1, 0.06, 0.03))
	# A few guard bees on the landing board.
	for k in 3:
		var bp := lb0.lerp(lb1, 0.25 + k * 0.25) + out * 0.5 + Vector2(sin(bob * 3.0 + k) * 2.0, 0)
		draw_circle(bp, 2.2, Color(0.95, 0.75, 0.15))
		draw_line(bp + Vector2(-1.5, 0), bp + Vector2(1.5, 0), Color(0.15, 0.1, 0.05), 1.0)
	# Telescoping metal lid with a brick on top, the way beekeepers weigh it down.
	var lid_top := IsoScript.box(self, top + Vector2(0, 2), 76, 10, Color(0.8, 0.82, 0.84), Color(0.45, 0.47, 0.5, 0.8))
	draw_line(lid_top + Vector2(-30, -1), lid_top + Vector2(-4, -14), Color(1, 1, 1, 0.55), 2.0)
	var brick := IsoScript.box(self, lid_top + Vector2(6, 2), 28, 7, Color(0.66, 0.3, 0.2))
	draw_line(brick + Vector2(-10, 0), brick + Vector2(6, -6), Color(0.5, 0.2, 0.12, 0.6), 1.0)
	# Honey bar (gold) and structure bar (green) under the hive.
	var bw := 76.0
	draw_rect(Rect2(-bw / 2, 46, bw, 7), Color(0, 0, 0, 0.45))
	draw_rect(Rect2(-bw / 2, 46, bw * clampf(honey / cap(), 0, 1), 7), Color(1, 0.75, 0.1))
	draw_rect(Rect2(-bw / 2, 55, bw, 5), Color(0, 0, 0, 0.45))
	draw_rect(Rect2(-bw / 2, 55, bw * clampf(structure / D.HIVE_STRUCTURE, 0, 1), 5), Color(0.4, 0.85, 0.4))
