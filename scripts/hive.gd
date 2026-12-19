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
	IsoScript.ground_ellipse(self, base + Vector2(6, 8), 50, Color(0, 0, 0, 0.18))
	# Cinder-block stand.
	IsoScript.box(self, base + Vector2(-20, 0), 34, 10, Color(0.62, 0.6, 0.56))
	IsoScript.box(self, base + Vector2(20, 0), 34, 10, Color(0.62, 0.6, 0.56))
	var top := base + Vector2(0, -10)
	if not alive:
		IsoScript.box(self, top + Vector2(-8, 4), 60, 6, Color(0.35, 0.25, 0.18))
		draw_line(top + Vector2(-30, -4), top + Vector2(20, -16), Color(0.35, 0.25, 0.18), 6)
		draw_line(top + Vector2(-10, -8), top + Vector2(30, 2), Color(0.3, 0.2, 0.15), 5)
		return
	var wood := Color(0.9, 0.68, 0.38)
	if hit_flash > 0.0:
		wood = wood.lerp(Color(1, 0.4, 0.3), 0.6)
	# Bottom board with the entrance slot on the front-left face.
	top = IsoScript.box(self, top, 70, 5, wood.darkened(0.2))
	var heights := box_heights()
	for i in heights.size():
		var bottom := top
		top = IsoScript.box(self, top, 66, heights[i], wood if i % 2 == 0 else wood.darkened(0.05), Color(0.5, 0.33, 0.15, 0.7))
		# Hand-holds cut into each box's side.
		draw_line(bottom + Vector2(-22, 2 - heights[i] * 0.55), bottom + Vector2(-12, 7 - heights[i] * 0.55), Color(0.45, 0.3, 0.12), 3)
		draw_line(bottom + Vector2(12, 7 - heights[i] * 0.55), bottom + Vector2(22, 2 - heights[i] * 0.55), Color(0.4, 0.26, 0.1), 3)
	var entrance := base + Vector2(0, -10 - 5)
	draw_colored_polygon(PackedVector2Array([entrance + Vector2(-26, 2), entrance + Vector2(-8, 11), entrance + Vector2(-8, 7), entrance + Vector2(-26, -2)]), Color(0.15, 0.1, 0.05))
	# Telescoping white lid.
	IsoScript.box(self, top, 74, 8, Color(0.93, 0.92, 0.88), Color(0.6, 0.58, 0.55, 0.8))
	# Honey bar (gold) and structure bar (green) under the hive.
	var bw := 76.0
	draw_rect(Rect2(-bw / 2, 46, bw, 7), Color(0, 0, 0, 0.45))
	draw_rect(Rect2(-bw / 2, 46, bw * clampf(honey / cap(), 0, 1), 7), Color(1, 0.75, 0.1))
	draw_rect(Rect2(-bw / 2, 55, bw, 5), Color(0, 0, 0, 0.45))
	draw_rect(Rect2(-bw / 2, 55, bw * clampf(structure / D.HIVE_STRUCTURE, 0, 1), 5), Color(0.4, 0.85, 0.4))
