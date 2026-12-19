extends SceneTree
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
	expect(main.pointer.visible, "points at the letters")
	var w3: String = main._example(3)
	expect(w3.length() >= 3, "has an example word")
	_spell(main, w3)
	expect(main.tut_step == "soldier", "word -> soldier step, got " + main.tut_step)
	_spell(main, main._example(4))
	expect(main.tut_step == "hive", "word -> hive step")
	main._open_hive()
	expect(main.tut_step == "inhive", "open -> inhive")
	expect(main.phase == "wave", "the day is already running")
	expect(main.field.hold_spawns, "no attackers during the walkthrough")
	var clock: float = main.field.wave_clock
	await create_timer(0.3).timeout
	expect(main.field.wave_clock == clock, "the sun waits during the walkthrough")
	main._close_hive()
	expect(main.tut_step == "", "closing the hive ends the walkthrough")
	expect(not main.field.hold_spawns, "attackers come once it's done")
	expect(main.tips_seen.has("tutorial"), "walkthrough remembered")
	# Queen cell -> split: open the hive, tap the capped-cell frame, pick a stand.
	var h: Node2D = main.field.hives[0]
	var at: Array = h.start_queen_cell()
	h.age_queen_cells()
	var hives_before: int = main.field.alive_hives().size()
	main._open_hive()
	main._on_frame_tapped(at[0], at[1])
	expect(main.field.swarm_ready, "tapping a capped queen cell readies a split")
	expect(not main.hive_view.visible, "the hive closes so you can pick a stand")
	main._place_swarm(main.field.empty_slots()[0])
	expect(main.field.alive_hives().size() == hives_before + 1, "the split makes a new hive")
	expect(h.queen_cells().is_empty(), "the queen-cell frame moved to the new hive")
	print("%d failures" % fails)
	quit(1 if fails > 0 else 0)
