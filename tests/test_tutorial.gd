extends SceneTree

const D := preload("res://scripts/game_data.gd")
## Walks Brian's first-morning walkthrough headless: each step moves on when
## the player does what he asked.
## Run: godot --headless --path . -s tests/test_tutorial.gd

var fails := 0


func expect(c: bool, what: String) -> void:
	if not c:
		fails += 1
		printerr("FAIL: " + what)


func _spell(main: Node, w: String) -> void:
	for ch in w:
		main._on_letter(ch)
	main._submit()


func _init() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.tips_seen.clear()
	main.new_run()
	main._greet()
	expect(main.tut_step == "spell", "starts on spell")
	expect(main.panel.guide_word.length() == 3, "lights up a free 3-letter word")
	var w3: String = main._example(3)
	expect(w3.length() >= 3, "has an example word")
	_spell(main, w3)
	expect(main.tut_step == "soldier", "word -> soldier step, got " + main.tut_step)
	expect(main.phase == "wave", "the day is already running")
	expect(main.field.hold_spawns, "the sun waits during the walkthrough")
	var clock: float = main.field.wave_clock
	await create_timer(0.3).timeout
	expect(main.field.wave_clock == clock, "the sun waits during the walkthrough")
	_spell(main, main._example(4))
	expect(main.tut_step == "", "two words end the walkthrough")
	expect(main.tips_seen.has("learn_young") and main.tips_seen.has("learn_worker"), "first 3- and 4-letter words explain themselves")
	expect(not main.field.hold_spawns, "the day runs once it's done")
	expect(main.field.spawn_queue.is_empty(), "no critters on day 1")
	expect(main.tips_seen.has("tutorial"), "walkthrough remembered")
	# Queen cell -> split: open the hive, tap the capped-cell frame, pick a stand.
	var h: Node2D = main.field.hives[0]
	var at: Array = h.start_queen_cell()
	h.age_queen_cells()
	var hives_before: int = main.field.alive_hives().size()
	main._open_hive()
	expect(main.hive_view.quest == "split", "a capped queen cell starts the split walkthrough")
	main.hive_view.held = Vector2i(at[0], at[1])
	main.hive_view.action = "split"
	main.hive_view._on_action()
	expect(main.hive_view.quest == "split_pick", "splitting asks which frames go along")
	for bi in h.boxes.size():
		for fi in h.boxes[bi]["frames"].size():
			main.hive_view._toggle_pick(Vector2i(bi, fi))
	var sent: int = main.hive_view.picks.size()
	expect(sent >= 1 and sent <= 3, "a few brood and honey frames picked (%d)" % sent)
	var drawn_before: int = h.drawn_frames()
	main.hive_view._on_action()
	expect(main.field.swarm_ready, "moving the frames readies a split")
	expect(not main.hive_view.visible, "the hive closes so you can pick a stand")
	main._place_swarm(main.field.empty_slots()[0])
	expect(main.field.alive_hives().size() == hives_before + 1, "the split makes a new hive")
	expect(h.queen_cells().is_empty(), "the queen-cell frame moved to the new hive")
	expect(h.drawn_frames() == drawn_before - 1 - sent, "the picked frames left the old hive")
	# A store-bought nuc lands on an empty stand.
	if not main.field.empty_slots().is_empty():
		var n_before: int = main.field.alive_hives().size()
		main.cash = 200
		main._on_buy("nuc")
		expect(main.field.swarm_ready and main.nuc_coming, "a nuc waits for a stand")
		main._place_swarm(main.field.empty_slots()[0])
		expect(main.field.alive_hives().size() == n_before + 1, "the nuc makes a new hive")
	# Harvest: a full hive sells a capped frame for cash; honey-bound blocks new bees.
	var hh: Node2D = main.field.hives[0]
	for i in 4:
		hh.draw_next_frame()
	for bi in hh.boxes.size():
		for f in hh.boxes[bi]["frames"]:
			if f["drawn"] and not f.has("qcell"):
				f["use"] = "honey"
	hh.honey = hh.cap()
	expect(hh.honey_bound() and hh.cues().has("honey"), "a full hive is honey-bound and shows a jar")
	var cash0: int = main.cash
	main.field.select_hive(hh)
	main._open_hive()
	var hf: Array = []
	for bi in hh.boxes.size():
		for fi in hh.boxes[bi]["frames"].size():
			if hf.is_empty() and hh.can_harvest(bi, fi):
				hf = [bi, fi]
	expect(not hf.is_empty(), "a capped honey frame can be harvested")
	main._on_frame_action(hf[0], hf[1], "harvest")
	expect(main.cash > cash0 and not hh.honey_bound(), "harvest pays cash and frees room")
	# Beetles: squash them from the frame.
	expect(hh.add_beetles() and hh.cues().has("beetles"), "beetles move in and show a bug")
	var bf: Array = hh.beetle_frames()[0]
	main._on_frame_action(bf[0], bf[1], "beetles")
	expect(hh.beetle_frames().is_empty(), "squashed")
	main._close_hive()
	# "Find the queen": first hive visit walks through a brood frame, then her.
	main.queen_quest = true
	main.field.select_hive(main.field.hives[0])
	for fi in [2, 3]:   # the split above took this hive's brood; give it some back
		main.field.hives[0].boxes[0]["frames"][fi]["drawn"] = true
		main.field.hives[0].boxes[0]["frames"][fi]["use"] = "brood"
	main._open_hive()
	var hv: Control = main.hive_view
	expect(hv.quest == "pull_brood", "opening the hive starts find-the-queen, got %s qf=%s vis=%s" % [hv.quest, hv.model.queen_frame, hv.visible])
	if hv.quest == "pull_brood":
		hv._on_picked(hv.quest_tab.x, hv.quest_tab.y)
		var qn: bool = hv.quest_tab == hv.model.queen_frame
		expect(hv.quest == ("queen" if qn else "parts"), "pulling the glowing frame shows its parts")
		if not qn:
			for i in hv.PARTS.size():
				hv._quest_tap()
			expect(hv.quest == "find_queen", "after the parts: find the queen")
			hv._on_picked(hv.model.queen_frame.x, hv.model.queen_frame.y)
			expect(hv.quest == "queen", "her frame shows the queen")
		var boxes_before: int = main.field.hives[0].boxes.size()
		hv._finish_quest()
		expect(hv.quest == "", "walkthrough done")
		expect(main.field.hives[0].boxes.size() == boxes_before + 1, "Brian hands over a super after the queen")
	main._close_hive()
	# A saved dawn comes back after a reload (iPhones reload under memory pressure).
	main.persist = true
	main.wave_index = 2
	main.cash = 37
	var sh: Node2D = main.field.hives[0]
	var frames_before: int = sh.drawn_frames()
	var soldiers_before: int = sh.soldier_target
	main._save_run()
	main.cash = 0
	main.wave_index = 0
	expect(main._restore_run(), "a saved run restores")
	var rh: Node2D = main.field.hives[0]
	expect(main.wave_index == 2 and main.cash == 37, "day and cash come back")
	expect(rh.drawn_frames() == frames_before and rh.soldier_target == soldiers_before, "the hive comes back as it was")
	expect(main.phase == "build", "it picks up at dawn")
	main._erase_run()
	expect(not main._restore_run(), "a finished run leaves nothing to restore")
	main.persist = false
	# Long-word defenses fire when an attacker comes near the hive.
	var dh: Node2D = main.field.hives[0]
	main.field._spawn("raccoon", "left", dh.position + Vector2(60, 0))
	dh.alarm = 4
	main.field._defenses()
	expect(dh.alarm == 0, "the alarm call fires at a nearby raccoon")
	expect(main.field.enemies.all(func(e): return not is_instance_valid(e) or e.dead), "4 stings each drop a raccoon")
	main.field._spawn("opossum", "left", dh.position + Vector2(60, 0))
	dh.heatballs = 1
	main.field._defenses()
	expect(dh.heatballs == 0, "a heat ball cooks the opossum")
	dh.sealed = true
	# The colony is the hive's health; honey is food.
	var ch: Node2D = main.field.hives[0]
	var pop0: int = ch.population()
	ch.damage(D.BEE_LIFE)
	expect(ch.population() == pop0 - 1, "harm costs a bee, got %d from %d" % [ch.population(), pop0])
	ch.honey = 0.0
	ch.nectar = 0.0
	ch.young += 30   # more mouths than the overnight bonus honey can feed
	var pop1: int = ch.population()
	var night: Dictionary = main.field.wave_end_colony()
	expect(night["starved"] > 0, "an empty hive starves bees overnight")
	expect(ch.population() < pop1 + night["hatched"], "starving costs bees")
	ch.damage(D.BEE_LIFE * 500.0)
	await process_frame
	expect(not ch.alive, "a hive with no bees is lost")
	print("%d failures" % fails)
	quit(1 if fails > 0 else 0)
