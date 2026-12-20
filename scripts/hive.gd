class_name Hive
extends Node2D
## A Langstroth hive on a fixed slot: a stack of boxes (deeps at the bottom,
## honey supers on top), each holding frames. Drawn honey frames store honey
## (the colony's food, and the player's currency), drawn brood frames raise the colony's bee caps.

const D := preload("res://scripts/game_data.gd")
const IsoScript := preload("res://scripts/iso.gd")

var field: Node2D
var slot_index := 0
var honey := D.START_HONEY
var boxes: Array = []        # bottom to top: {"type": "deep"/"super", "frames": [{"use", "drawn"}]}
var harm := 0.0   # damage taken toward the next bee lost
var nectar := 0.0            # gathered during this wave, becomes honey at wave end
var soldier_target := 0      # soldiers earned by words; lost ones re-hatch for honey
var sealed := false          # propolis seal (8-letter word): thieves can't get in today
var alarm := 0               # stings each attacker near the hive takes when an alarm call fires
var heatballs := 0           # heat balls waiting for an attacker
var mites := false           # set by main: some of this hive's bees carry varroa
var young := 0               # nurse bees: hatched from eggs at dawn, become guards and foragers the next dawn
var eggs := D.QUEEN_DAILY_EGGS   # eggs (real count) in the brood cells; they hatch at dawn
var upgrades := {}           # shop items installed on this hive (ant_moat, ...)
var trap_timer := 0.0
var laying := 1.0           # how well her queen lays (1 = well mated); a slow layer re-hatches slower
var nurses := 0              # nurse bees (5-letter words): speed up and pay for re-hatching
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
			if f["drawn"] and f["use"] == use and not f.has("qcell"):
				f["drawn"] = false
				taken += 1
	honey = minf(honey, cap())
	return taken


## Queen cells. A pangram puts royal jelly in a cell on a brood frame
## ("jelly"); by the next dawn the bees have capped it ("capped") and it can
## go into a split. Left another day, the colony swarms instead.
## Returns the frame used, or [] if there's no drawn brood frame for it.
func start_queen_cell() -> Array:
	for bi in boxes.size():
		if boxes[bi]["type"] != "deep":
			continue
		var frames: Array = boxes[bi]["frames"]
		for fi in _centre_out(frames.size()):
			var f: Dictionary = frames[fi]
			if f["drawn"] and f["use"] == "brood" and not f.has("qcell"):
				f["qcell"] = "jelly"
				return [bi, fi]
	return []


## [box, frame, state] for each queen cell in the hive.
func queen_cells() -> Array:
	var out: Array = []
	for bi in boxes.size():
		for fi in boxes[bi]["frames"].size():
			var f: Dictionary = boxes[bi]["frames"][fi]
			if f.has("qcell"):
				out.append([bi, fi, f["qcell"]])
	return out


## Overnight: jelly cells get capped, and capped cells left a whole day
## make the colony swarm. Returns "capped", "swarm" or "".
func age_queen_cells() -> String:
	var what := ""
	for c in queen_cells():
		var f: Dictionary = boxes[c[0]]["frames"][c[1]]
		if c[2] == "jelly":
			f["qcell"] = "capped"
			what = "capped" if what == "" else what
		elif c[2] == "capped":
			f.erase("qcell")
			what = "swarm"
	return what


## Lifts one frame out (for a split), queen cell and all.
func take_frame(bi: int, fi: int) -> void:
	var f: Dictionary = boxes[bi]["frames"][fi]
	f["drawn"] = false
	f.erase("qcell")
	honey = minf(honey, cap())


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
				rebalance()
				return [bi, fi]
	return []


static func _centre_out(n: int) -> Array:
	var out: Array = []
	var mid := (n - 1) / 2.0
	for i in n:
		out.append(i)
	out.sort_custom(func(a, b): return absf(a - mid) < absf(b - mid) or (absf(a - mid) == absf(b - mid) and a > b))
	return out


## The bees decide what each frame holds, not the beekeeper (David 12:24).
## Once a super has drawn comb, they move honey up out of the brood box,
## one frame at a time (as long as the honey still fits), and the queen
## lays in the frames they cleared. The outer two frames of a deep stay honey.
## Returns how many frames turned to brood.
## Swaps two frames in a box: the beekeeper arranging, not deciding.
func move_frame(bi: int, from: int, to: int) -> void:
	var fr: Array = boxes[bi]["frames"]
	var f: Dictionary = fr[from]
	fr[from] = fr[to]
	fr[to] = f


## Opening up the brood nest: drawn comb with no honey in it, right beside
## brood in a deep, gets laid in by the queen. Bees keep honey to the edges.
func _open_nest() -> int:
	var turned := 0
	var fills := frame_fills()
	for bi in boxes.size():
		if boxes[bi]["type"] != "deep":
			continue
		var fr: Array = boxes[bi]["frames"]
		var was_brood: Array = fr.map(func(x): return x["drawn"] and x["use"] == "brood")
		for fi in range(1, fr.size() - 1):   # the outer two stay honey
			var f: Dictionary = fr[fi]
			if not f["drawn"] or f["use"] != "honey" or fills.get(Vector2i(bi, fi), 0.0) > 0.1:
				continue
			var by_brood: bool = was_brood[fi - 1] or was_brood[fi + 1]
			if by_brood and honey <= cap() - (D.HONEY_PER_HONEY_FRAME - D.HONEY_PER_BROOD_FRAME):
				f["use"] = "brood"
				turned += 1
	return turned


func rebalance() -> int:
	var turned := _open_nest()
	while true:
		var super_room := 0
		for b in boxes:
			if b["type"] == "super":
				for f in b["frames"]:
					if f["drawn"]:
						super_room += 1
		if super_room == 0:
			return turned
		var pick := Vector2i(-1, -1)
		for bi in boxes.size():
			if boxes[bi]["type"] != "deep" or pick.x >= 0:
				continue
			var fr: Array = boxes[bi]["frames"]
			for fi in _centre_out(fr.size()):
				if fi == 0 or fi == fr.size() - 1:
					continue
				if fr[fi]["drawn"] and fr[fi]["use"] == "honey":
					pick = Vector2i(bi, fi)
					break
		if pick.x < 0:
			return turned
		# Only if the honey still fits once this frame holds brood instead.
		if honey > cap() - (D.HONEY_PER_HONEY_FRAME - D.HONEY_PER_BROOD_FRAME):
			return turned
		boxes[pick.x]["frames"][pick.y]["use"] = "brood"
		turned += 1
	return turned


## How full each honey frame is, 0..1. Bees fill honey frames one at a
## time: brood-box honey frames first, then supers, each box from the middle
## out (David: frames should look different as they fill).
func frame_fills() -> Dictionary:
	# Each frame keeps its place in the filling order ("rank") when the
	# beekeeper moves it, so a full frame moved to the edge stays full and an
	# empty one moved to the middle stays empty (David 12:58).
	var order: Array = []
	for bi in boxes.size():
		var fr: Array = boxes[bi]["frames"]
		var mid := (fr.size() - 1) / 2.0
		for fi in fr.size():
			if not fr[fi].has("rank"):
				var sup := 1 if boxes[bi]["type"] == "super" else 0
				fr[fi]["rank"] = sup * 10000 + bi * 100 + absf(fi - mid) * 10.0 + fi * 0.01
			if fr[fi]["drawn"] and fr[fi]["use"] == "honey":
				order.append(Vector2i(bi, fi))
	order.sort_custom(func(a, b): return boxes[a.x]["frames"][a.y]["rank"] < boxes[b.x]["frames"][b.y]["rank"])
	# Brood frames hold a little honey too (the arch over the brood);
	# the rest goes into honey frames.
	var left := maxf(honey - drawn_frames("brood") * D.HONEY_PER_BROOD_FRAME * 0.5, 0.0)
	var out := {}
	for k in order:
		var f := clampf(left / D.HONEY_PER_HONEY_FRAME, 0.0, 1.0)
		out[k] = f
		left -= f * D.HONEY_PER_HONEY_FRAME
	return out


## Empty brood cells the queen can lay in. A honey-bound hive has none.
func egg_room() -> int:
	if honey_bound():
		return 0
	return maxi(drawn_frames("brood") * D.CELLS_PER_BROOD_FRAME - eggs, 0)


## Lays up to n eggs. Returns how many fit.
func lay(n: int) -> int:
	var k := mini(n, egg_room())
	eggs += k
	return k


func cap() -> float:
	return drawn_frames("honey") * D.HONEY_PER_HONEY_FRAME + drawn_frames("brood") * D.HONEY_PER_BROOD_FRAME


func worker_cap() -> int:
	return D.BASE_WORKER_CAP + 2 * drawn_frames("brood")


## Nurses work the brood frames: one per drawn brood frame.
func nurse_cap() -> int:
	return maxi(1, drawn_frames("brood"))


## Seconds between soldier re-hatches during a wave; each nurse speeds it up.
func rehatch_interval() -> float:
	return D.REHATCH_INTERVAL / ((1.0 + D.NURSE_SPEEDUP * (nurses + young)) * laying * (0.5 if honey_bound() else 1.0))


func soldier_cap() -> int:
	return D.BASE_SOLDIER_CAP + 2 * drawn_frames("brood")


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


## Every bee in the colony: guards, foragers, and the new bees and nurses
## at home. This is the hive's health.
func population() -> int:
	var n := young + nurses
	if field:
		n += field.bees_of(self, "soldier") + field.bees_of(self, "worker")
	return n


## Attackers hurt the colony: every BEE_LIFE of harm costs a bee.
func damage(amount: float) -> void:
	if not alive:
		return
	harm += amount
	hit_flash = 0.15
	while harm >= D.BEE_LIFE:
		harm -= D.BEE_LIFE
		if not lose_bee():
			break
	check_colony()


## One bee dies: new bees and nurses first (they're inside), then
## foragers, then guards. False if there was no one left.
func lose_bee() -> bool:
	if young > 0:
		young -= 1
		return true
	if nurses > 0:
		nurses -= 1
		return true
	if field:
		for role in ["worker", "soldier"]:
			for bee in field.bees:
				if is_instance_valid(bee) and not bee.dead and bee.hive == self and bee.role == role:
					bee.die(false)
					return true
	return false


## A hive with no bees left is lost.
func check_colony() -> void:
	if alive and population() <= 0:
		alive = false
		if field:
			field.on_hive_destroyed(self)


func _process(delta: float) -> void:
	hit_flash = maxf(hit_flash - delta, 0.0)
	bob += delta
	queue_redraw()


## So full of honey the queen has no empty cells to lay in.
func honey_bound() -> bool:
	return honey >= cap() * D.HONEY_BOUND


## Capped honey can be harvested once the honey frames look capped.
func can_harvest(bi: int, fi: int) -> bool:
	var f: Dictionary = boxes[bi]["frames"][fi]
	# Never take their last honey frame: the bees have to eat too.
	return f["drawn"] and f["use"] == "honey" and drawn_frames("honey") >= 2 \
		and honey >= cap() * 0.55 and honey >= D.HONEY_PER_HONEY_FRAME


## Frames with small hive beetles in them.
func beetle_frames() -> Array:
	var out: Array = []
	for bi in boxes.size():
		for fi in boxes[bi]["frames"].size():
			if boxes[bi]["frames"][fi].get("pest", "") == "beetles":
				out.append([bi, fi])
	return out


## Beetles move into a drawn honey frame. Returns false if there's none.
func add_beetles() -> bool:
	var spots: Array = []
	for bi in boxes.size():
		for fi in boxes[bi]["frames"].size():
			var f: Dictionary = boxes[bi]["frames"][fi]
			if f["drawn"] and f["use"] == "honey" and not f.has("pest"):
				spots.append([bi, fi])
	if spots.is_empty():
		return false
	var s: Array = spots[randi() % spots.size()]
	boxes[s[0]]["frames"][s[1]]["pest"] = "beetles"
	return true


## Little bubbles over the hive that say "open me, something's going on".
func cues() -> Array:
	var out: Array = []
	for c in queen_cells():
		if c[2] == "capped":
			out.append("queen")
			break
	if mites:
		out.append("mites")
	if not beetle_frames().is_empty():
		out.append("beetles")
	if honey_bound():
		out.append("honey")
	return out


func _draw_cues(at: Vector2) -> void:
	var list := cues()
	var x0 := at.x - (list.size() - 1) * 22.0
	for i in list.size():
		var c := Vector2(x0 + i * 44.0, at.y + sin(bob * 3.0 + i) * 3.0)
		draw_circle(c + Vector2(0, 2), 19.0, Color(0, 0, 0, 0.3))
		draw_circle(c, 19.0, Color(1, 0.97, 0.85))
		draw_arc(c, 19.0, 0, TAU, 24, Color(0.72, 0.45, 0.08), 2.5)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-6, 19), c + Vector2(6, 19), c + Vector2(0, 26)]), Color(1, 0.97, 0.85))
		match list[i]:
			"queen":
				var gold := Color(1, 0.78, 0.15)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-11, 7), c + Vector2(-12, -7), c + Vector2(-5, 0),
					c + Vector2(0, -10), c + Vector2(5, 0), c + Vector2(12, -7), c + Vector2(11, 7)]), gold)
				draw_rect(Rect2(c + Vector2(-11, 5), Vector2(22, 4)), Color(0.8, 0.5, 0.05))
			"mites":
				# A worker with red mites on her back.
				draw_circle(c, 9.0, Color(0.9, 0.7, 0.2))
				draw_line(c + Vector2(-9, 0), c + Vector2(9, 0), Color(0.25, 0.15, 0.05), 3.0)
				draw_circle(c + Vector2(-4, -5), 3.5, Color(0.75, 0.1, 0.05))
				draw_circle(c + Vector2(5, 3), 3.5, Color(0.75, 0.1, 0.05))
			"beetles":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -11), c + Vector2(7, -4), c + Vector2(7, 8), c + Vector2(0, 11), c + Vector2(-7, 8), c + Vector2(-7, -4)]), Color(0.18, 0.12, 0.08))
				draw_line(c + Vector2(0, -6), c + Vector2(0, 10), Color(0.4, 0.3, 0.2), 1.5)
				for k in [-1.0, 1.0]:
					draw_line(c + Vector2(6 * k, -2), c + Vector2(12 * k, -6), Color(0.18, 0.12, 0.08), 2.0)
					draw_line(c + Vector2(6 * k, 5), c + Vector2(12 * k, 9), Color(0.18, 0.12, 0.08), 2.0)
			"honey":
				# A full honey jar: time to harvest.
				draw_rect(Rect2(c + Vector2(-9, -6), Vector2(18, 17)), Color(1, 0.7, 0.1))
				draw_rect(Rect2(c + Vector2(-10, -11), Vector2(20, 6)), Color(0.85, 0.55, 0.2))
				draw_line(c + Vector2(-5, -2), c + Vector2(-5, 7), Color(1, 0.9, 0.6), 2.0)


## Heights of the stacked boxes, bottom first: tall deeps, short supers.
func box_heights() -> Array:
	var out: Array = []
	for b in boxes:
		out.append(24.0 if b["type"] == "deep" else 14.0)
	return out


## Painted parts: texture, anchor (ox, oy) in game px, box height h, full height.
const HIVE_ART := {
	"base": {"tex": preload("res://art/hive/base.png"), "ox": 37.62, "oy": 19.54, "h": 43.0},
	"deep": {"tex": preload("res://art/hive/deep.png"), "ox": 37.88, "oy": 43.69, "h": 26.4},
	"super": {"tex": preload("res://art/hive/super.png"), "ox": 33.0, "oy": 36.43, "h": 17.82},
	"lid": {"tex": preload("res://art/hive/lid.png"), "ox": 35.51, "oy": 44.35, "h": 0.0},
}


func _draw_part(part: String, anchor: Vector2, tint: Color) -> void:
	var a: Dictionary = HIVE_ART[part]
	var tex: Texture2D = a["tex"]
	var sz := tex.get_size() * 0.5
	draw_texture_rect(tex, Rect2(anchor - Vector2(a["ox"], a["oy"]), sz), false, tint)


func _draw() -> void:
	var base := Vector2(0, 22)
	if selected and alive:
		IsoScript.ground_ellipse(self, base + Vector2(0, 4), 60.0 + sin(bob * 4.0) * 3.0, Color(1, 0.95, 0.4, 0.9), 4.0)
	# Shadow follows the sun across the day.
	IsoScript.box_shadow(self, base + Vector2(0, 4), 84, 60.0 + 24.0 * boxes.size(), 0.55)
	var top := base + Vector2(0, -12)
	if not alive:
		IsoScript.cinder_block(self, base + Vector2(-18, -2), 30, 12)
		IsoScript.cinder_block(self, base + Vector2(18, 2), 30, 12)
		IsoScript.wood_box(self, top + Vector2(-8, 4), 60, 6, Color(0.4, 0.29, 0.2), 3)
		draw_line(top + Vector2(-30, -4), top + Vector2(20, -16), Color(0.35, 0.25, 0.18), 6)
		draw_line(top + Vector2(-10, -8), top + Vector2(30, 2), Color(0.3, 0.2, 0.15), 5)
		return
	# Painted hive parts (art/hive, cut from one painting at 2x): the base
	# (cinder blocks, bottom board, landing bees), then each box, then the lid.
	# Each part's anchor is the front corner of the seam it sits on.
	var tint := Color(1, 1, 1)
	if hit_flash > 0.0:
		tint = Color(1, 0.55, 0.5)
	var p := base + Vector2(0, 14) - Vector2(0, HIVE_ART["base"]["h"] - HIVE_ART["base"]["oy"])
	_draw_part("base", p, tint)
	for i in boxes.size():
		var t: String = boxes[i]["type"]
		var c := tint if i % 2 == 0 else tint.darkened(0.05)
		_draw_part(t, p, c)
		p.y -= HIVE_ART[t]["h"]
	_draw_part("lid", p, tint)
	_draw_cues(p + Vector2(0, -40))
	# Honey bar (gold) and colony bar (green: bees vs. room for them) under the hive.
	var bw := 76.0
	draw_rect(Rect2(-bw / 2, 46, bw, 7), Color(0, 0, 0, 0.45))
	draw_rect(Rect2(-bw / 2, 46, bw * clampf(honey / cap(), 0, 1), 7), Color(1, 0.75, 0.1))
	draw_rect(Rect2(-bw / 2, 55, bw, 5), Color(0, 0, 0, 0.45))
	var room: int = maxi(worker_cap() + soldier_cap(), 1)
	draw_rect(Rect2(-bw / 2, 55, bw * clampf(float(population()) / room, 0, 1), 5), Color(0.4, 0.85, 0.4))
