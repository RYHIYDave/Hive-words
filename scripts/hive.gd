class_name Hive
extends Node2D
## A Langstroth hive on a fixed slot: a stack of boxes (deeps at the bottom,
## honey supers on top), each holding frames. Drawn honey frames store honey
## (health + currency), drawn brood frames raise the colony's bee caps.

const D := preload("res://scripts/game_data.gd")
const IsoScript := preload("res://scripts/iso.gd")

var field: Node2D
var slot_index := 0
var honey := D.START_HONEY
var boxes: Array = []        # bottom to top: {"type": "deep"/"super", "frames": [{"use", "drawn"}]}
var structure := D.HIVE_STRUCTURE
var nectar := 0.0            # gathered during this wave, becomes honey at wave end
var soldier_target := 0      # soldiers earned by words; lost ones re-hatch for honey
var rehatch_timer := 0.0
var selected := false
var alive := true
var hit_flash := 0.0
var bob := 0.0


func _init() -> void:
	setup(D.START_DRAWN)


## Resets to a single deep with the given frame indexes drawn.
func setup(drawn: Array) -> void:
	boxes = [_new_box("deep")]
	for i in D.FRAMES_PER_BOX:
		boxes[0]["frames"][i]["use"] = D.START_FRAMES[i]
		boxes[0]["frames"][i]["drawn"] = drawn.has(i)


func _new_box(type: String) -> Dictionary:
	var frames: Array = []
	for i in D.FRAMES_PER_BOX:
		frames.append({"use": "honey", "drawn": false})
	return {"type": type, "frames": frames}


func count_boxes(type: String) -> int:
	var n := 0
	for b in boxes:
		if b["type"] == type:
			n += 1
	return n


func can_add(type: String) -> bool:
	return count_boxes(type) < (D.MAX_DEEPS if type == "deep" else D.MAX_SUPERS)


## Adds a box. Deeps go on top of the other deeps, under any supers.
func add_box(type: String) -> bool:
	if not can_add(type):
		return false
	if type == "deep":
		var box := _new_box("deep")
		for i in D.FRAMES_PER_BOX:
			box["frames"][i]["use"] = D.NEW_DEEP_FRAMES[i]
		boxes.insert(count_boxes("deep"), box)
	else:
		boxes.append(_new_box("super"))
	return true


## Counts drawn frames, optionally only those used for `use`.
func drawn_frames(use: String = "") -> int:
	var n := 0
	for b in boxes:
		for f in b["frames"]:
			if f["drawn"] and (use == "" or f["use"] == use):
				n += 1
	return n


func total_frames() -> int:
	return boxes.size() * D.FRAMES_PER_BOX


## Draws comb on the next empty frame: bottom box first, centre frames first
## (bees build outward from the middle). Returns [box, frame] or [] if full.
func draw_next_frame() -> Array:
	for bi in boxes.size():
		var frames: Array = boxes[bi]["frames"]
		for fi in _centre_out(frames.size()):
			if not frames[fi]["drawn"]:
				frames[fi]["drawn"] = true
				return [bi, fi]
	return []


static func _centre_out(n: int) -> Array:
	var out: Array = []
	var mid := (n - 1) / 2.0
	for i in n:
		out.append(i)
	out.sort_custom(func(a, b): return absf(a - mid) < absf(b - mid) or (absf(a - mid) == absf(b - mid) and a > b))
	return out


## Switches a deep frame between brood and honey. Supers are honey only.
## Returns honey lost if storage shrank below what the hive holds.
func toggle_frame(bi: int, fi: int) -> float:
	var box: Dictionary = boxes[bi]
	if box["type"] != "deep":
		return 0.0
	var f: Dictionary = box["frames"][fi]
	f["use"] = "honey" if f["use"] == "brood" else "brood"
	var lost := maxf(honey - cap(), 0.0)
	honey -= lost
	return lost


func cap() -> float:
	return drawn_frames("honey") * D.HONEY_PER_HONEY_FRAME + drawn_frames("brood") * D.HONEY_PER_BROOD_FRAME


func worker_cap() -> int:
	return D.BASE_WORKER_CAP + drawn_frames("brood")


func soldier_cap() -> int:
	return D.BASE_SOLDIER_CAP + drawn_frames("brood")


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


## Heights of the stacked boxes, bottom first: tall deeps, short supers.
func box_heights() -> Array:
	var out: Array = []
	for b in boxes:
		out.append(24.0 if b["type"] == "deep" else 14.0)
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
		var c := wood if boxes[i]["type"] == "deep" else wood.lightened(0.1)
		top = IsoScript.box(self, top, 66, heights[i], c if i % 2 == 0 else c.darkened(0.05), Color(0.5, 0.33, 0.15, 0.7))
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
