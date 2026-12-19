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
	main._close_hive()
	expect(main.tut_step == "start", "close -> start")
	var left: float = main.dawn_left
	await create_timer(0.3).timeout
	expect(main.dawn_left == left, "dawn clock waits during the walkthrough")
	main._start_wave()
	expect(main.tut_step == "", "day ends the walkthrough")
	expect(main.tips_seen.has("tutorial"), "walkthrough remembered")
	print("%d failures" % fails)
	quit(1 if fails > 0 else 0)
