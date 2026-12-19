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
var upgrades := {}           # shop items installed on this hive (ant_moat, ...)
var trap_timer := 0.0
var laying := 1.0           # how well her queen lays (1 = well mated); a slow layer re-hatches slower
var nurses := 0              # nurse bees (6-letter words): speed up and pay for re-hatching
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


## Lifts up to n drawn frames of this use out of the hive (for a split).
## Takes from the top box down, outer frames first. Returns how many.
func take_frames(use: String, n: int) -> int:
	var taken := 0
	for bi in range(boxes.size() - 1, -1, -1):
		var frames: Array = boxes[bi]["frames"]
		var order := _centre_out(frames.size())
		order.reverse()
		for fi in order:
			if taken >= n:
				return taken
			var f: Dictionary = frames[fi]
			if f["drawn"] and f["use"] == use:
				f["drawn"] = false
				taken += 1
	honey = minf(honey, cap())
	return taken


## A split's new hive: one deep holding the frames that were moved in,
## brood in the middle and honey either side.
func setup_split(brood: int, honey_frames: int) -> void:
	boxes = [_new_box("deep")]
	var order := _centre_out(D.FRAMES_PER_BOX)
	var k := 0
	for i in brood:
		boxes[0]["frames"][order[k]] = {"use": "brood", "drawn": true}
		k += 1
	for i in honey_frames:
		boxes[0]["frames"][order[k]] = {"use": "honey", "drawn": true}
		k += 1
	# Set the empty frames up the way bees would fill them.
	for j in range(k, order.size()):
		boxes[0]["frames"][order[j]]["use"] = "brood" if j < 4 else "honey"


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


## Nurses work the brood frames: one per drawn brood frame.
func nurse_cap() -> int:
	return maxi(1, drawn_frames("brood"))


## Seconds between soldier re-hatches during a wave; each nurse speeds it up.
func rehatch_interval() -> float:
	return D.REHATCH_INTERVAL / ((1.0 + D.NURSE_SPEEDUP * nurses) * laying)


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
		var c := wood if boxes[i]["type"] == "deep" else wood.lightened(0.1)
		if i % 2 == 1:
			c = c.darkened(0.06)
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
