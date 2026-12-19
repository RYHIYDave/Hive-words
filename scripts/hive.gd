class_name Hive
extends Node2D
## A wooden box hive on a fixed slot. Holds honey (health + currency) up to
## its comb cap, has structure, and owns the soldier target for re-hatching.

const D := preload("res://scripts/game_data.gd")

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


func _draw() -> void:
	if selected and alive:
		var r := 58.0 + sin(bob * 4.0) * 3.0
		draw_arc(Vector2(0, 6), r, 0, TAU, 48, Color(1, 0.95, 0.4, 0.9), 4.0)
	# Shadow
	draw_set_transform(Vector2(0, 30), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 46, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if not alive:
		draw_rect(Rect2(-36, 10, 72, 18), Color(0.35, 0.25, 0.18))
		draw_line(Vector2(-30, 8), Vector2(20, -6), Color(0.35, 0.25, 0.18), 6)
		draw_line(Vector2(-10, 4), Vector2(30, 14), Color(0.3, 0.2, 0.15), 5)
		return
	var wood := Color(0.86, 0.66, 0.38)
	var wood_dark := Color(0.62, 0.43, 0.22)
	if hit_flash > 0.0:
		wood = wood.lerp(Color(1, 0.4, 0.3), 0.6)
	# Stacked boxes ("supers"): one per 4 comb so the hive visibly grows.
	var boxes := clampi(1 + (comb - D.START_COMB) / 3, 1, 4)
	var h := 22.0
	var base_y := 26.0
	for i in boxes + 1:
		var y := base_y - (i + 1) * h
		draw_rect(Rect2(-36, y, 72, h - 2), wood)
		draw_rect(Rect2(-36, y, 72, h - 2), wood_dark, false, 2.0)
	var top := base_y - (boxes + 1) * h
	# Roof
	draw_rect(Rect2(-41, top - 10, 82, 10), Color(0.92, 0.9, 0.86))
	draw_rect(Rect2(-41, top - 10, 82, 10), Color(0.6, 0.58, 0.55), false, 2.0)
	# Entrance
	draw_rect(Rect2(-14, base_y - 8, 28, 6), Color(0.15, 0.1, 0.05))
	# Honey bar (gold) and structure bar (green), drawn under the hive.
	var bw := 76.0
	draw_rect(Rect2(-bw / 2, 34, bw, 7), Color(0, 0, 0, 0.45))
	draw_rect(Rect2(-bw / 2, 34, bw * clampf(honey / cap(), 0, 1), 7), Color(1, 0.75, 0.1))
	draw_rect(Rect2(-bw / 2, 43, bw, 5), Color(0, 0, 0, 0.45))
	draw_rect(Rect2(-bw / 2, 43, bw * clampf(structure / D.HIVE_STRUCTURE, 0, 1), 5), Color(0.4, 0.85, 0.4))
