extends SceneTree
## Unit tests for hive boxes and frames.
## Run: godot --headless --path . -s tests/test_hive.gd

const D := preload("res://scripts/game_data.gd")
const HiveScript := preload("res://scripts/hive.gd")

var failures := 0
var checks := 0


func expect(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: ", what)


func _init() -> void:
	var h: Node2D = HiveScript.new()
	# Starting hive: one deep, 2 brood + 3 honey drawn.
	expect(h.boxes.size() == 1 and h.boxes[0]["type"] == "deep", "starts with one deep")
	expect(h.total_frames() == D.FRAMES_PER_BOX, "one box of frames")
	expect(h.drawn_frames() == 5, "five frames drawn")
	expect(h.drawn_frames("brood") == 2, "two brood frames")
	expect(is_equal_approx(h.cap(), 40.0), "storage 40 (got %s)" % h.cap())
	expect(h.worker_cap() == 9 and h.soldier_cap() == 9, "bee caps 9/9")

	# Comb draws centre-out in the bottom box.
	var at: Array = h.draw_next_frame()
	expect(at.size() == 2 and at[0] == 0, "draws in the deep")
	expect(at[1] == 6 or at[1] == 0, "next frame is the nearest empty one to the middle (got %s)" % [at])
	while not h.draw_next_frame().is_empty():
		pass
	expect(h.drawn_frames() == D.FRAMES_PER_BOX, "fills every frame")
	expect(h.draw_next_frame().is_empty(), "full hive draws nothing")

	# No super yet: the bees keep honey in the brood box.
	h.honey = h.cap()
	expect(h.rebalance() == 0, "no super and no empty comb: nothing changes")

	# Boxes: deeps stack under supers, with limits.
	expect(h.add_box("super"), "add a super")
	expect(h.add_box("deep"), "add a second deep")
	expect(h.boxes[1]["type"] == "deep" and h.boxes[2]["type"] == "super", "deep goes under the super")
	expect(not h.add_box("deep"), "deep limit")
	expect(h.add_box("super") and not h.add_box("super"), "super limit")
	expect(h.total_frames() == 4 * D.FRAMES_PER_BOX, "four boxes of frames")
	at = h.draw_next_frame()
	expect(at[0] == 1, "new comb goes in the lower empty box first")
	# With drawn comb in a super, the bees move honey up and the queen lays
	# in the deep frames they freed; the outer two stay honey.
	var brood_before: int = h.drawn_frames("brood")
	h.honey = 0.0
	h.boxes[3]["frames"][0]["drawn"] = true
	var turned: int = h.rebalance()
	expect(turned > 0 and h.drawn_frames("brood") == brood_before + turned, "honey moves up, brood grows (%d)" % turned)
	expect(h.boxes[0]["frames"][0]["use"] == "honey" and h.boxes[0]["frames"][7]["use"] == "honey", "outer deep frames stay honey")
	var b2 := HiveScript.new()
	b2.add_box("super")
	b2.boxes[1]["frames"][3]["drawn"] = true
	b2.honey = b2.cap()
	expect(b2.rebalance() == 0, "a full hive can't move honey up until there's room")

	# Moving frames: a full honey frame keeps its honey when moved, and empty
	# comb moved in beside the brood gets laid in.
	var m := HiveScript.new()
	for fi in 8:
		m.boxes[0]["frames"][fi]["drawn"] = true
	m.boxes[0]["frames"][3]["use"] = "brood"
	m.boxes[0]["frames"][4]["use"] = "brood"
	for fi in [0, 1, 2, 5, 6, 7]:
		m.boxes[0]["frames"][fi]["use"] = "honey"
	m.honey = D.HONEY_PER_HONEY_FRAME * 2.0 + 2.0 * D.HONEY_PER_BROOD_FRAME * 0.5
	var f0: Dictionary = m.frame_fills()
	expect(f0.get(Vector2i(0, 5), 0.0) > 0.9 and f0.get(Vector2i(0, 7), 0.0) < 0.05, "honey fills beside the brood first")
	m.move_frame(0, 5, 7)
	var f1: Dictionary = m.frame_fills()
	expect(f1.get(Vector2i(0, 7), 0.0) > 0.9 and f1.get(Vector2i(0, 5), 0.0) < 0.05, "a moved frame keeps its honey")
	expect(m._open_nest() >= 1 and m.boxes[0]["frames"][5]["use"] == "brood", "the queen lays in empty comb next to brood")

	# A new swarm hive starts small.
	var s: Node2D = HiveScript.new()
	s.setup(D.NEW_HIVE_DRAWN)
	expect(s.drawn_frames() == 4 and s.drawn_frames("brood") == 2, "swarm hive: 2 brood + 2 honey")
	# Splits: frames lifted out of the parent go into the new hive.
	var p: Node2D = HiveScript.new()
	var before: int = p.drawn_frames()
	expect(p.take_frames("brood", 2) == 2, "split takes 2 brood frames")
	expect(p.take_frames("honey", 2) == 2, "split takes 2 honey frames")
	expect(p.drawn_frames() == before - 4, "parent loses the frames")
	expect(p.take_frames("brood", 5) == 0, "no brood left to take")
	var n: Node2D = HiveScript.new()
	n.setup_split(2, 2)
	expect(n.drawn_frames("brood") == 2 and n.drawn_frames("honey") == 2, "new hive gets the frames")
	expect(n.boxes[0]["frames"][3]["use"] == "brood" or n.boxes[0]["frames"][4]["use"] == "brood", "brood sits in the middle")
	var fast: float = n.rehatch_interval()
	n.laying = 0.4
	expect(n.rehatch_interval() > fast * 2.0, "a poorly mated queen re-hatches slower")
	# Queen cells: pangram jelly -> capped overnight -> swarm if left a day.
	var q: Node2D = HiveScript.new()
	var qa: Array = q.start_queen_cell()
	expect(not qa.is_empty() and q.boxes[qa[0]]["frames"][qa[1]]["use"] == "brood", "queen cell goes on a brood frame")
	expect(q.queen_cells()[0][2] == "jelly", "new queen cell is open, full of jelly")
	expect(q.age_queen_cells() == "capped" and q.queen_cells()[0][2] == "capped", "capped overnight")
	expect(q.cues().has("queen"), "capped cell shows a crown cue")
	var left_brood: int = q.drawn_frames("brood")
	q.take_frames("brood", 8)
	expect(q.drawn_frames("brood") == 1, "a split's extra brood never takes the queen-cell frame")
	var q2: Node2D = HiveScript.new()
	q2.start_queen_cell()
	q2.age_queen_cells()
	expect(q2.age_queen_cells() == "swarm" and q2.queen_cells().is_empty(), "left another day, the colony swarms")
	var q3: Node2D = HiveScript.new()
	var a3: Array = q3.start_queen_cell()
	var d3: int = q3.drawn_frames()
	q3.take_frame(a3[0], a3[1])
	expect(q3.drawn_frames() == d3 - 1 and q3.queen_cells().is_empty(), "split lifts the queen-cell frame out")
	h.free()
	s.free()
	p.free()
	n.free()
	q.free()
	q2.free()
	q3.free()

	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
