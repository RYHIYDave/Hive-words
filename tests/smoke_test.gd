extends SceneTree
## Plays a full run headless at high speed: spells words, releases every wave,
## and checks the game reaches a win or loss without script errors.
## Run: godot --headless --path . -s tests/smoke_test.gd

var main: Node
var frames := 0
var waves_seen := 0
var last_phase := ""
var word_clock := 0.0


func _init() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	Engine.time_scale = 8.0
	process_frame.connect(_tick)


func _spell(n: int) -> void:
	var words: Array = main.puzzle.remaining_words()
	words.shuffle()
	for i in mini(n, words.size()):
		for ch in String(words[i]):
			main._on_letter(ch)
		main._submit()


## A simple keeper: when a hive's frames are all drawn, buy a box (a
## second deep first, then supers) in the shop, like a player would.
func _manage_hives() -> void:
	for h in main.field.alive_hives():
		if h.drawn_frames() < h.total_frames():
			continue
		main.field.select_hive(h)
		var id: String = "deep" if h.can_add("deep") else "super"
		if not h.can_add(id):
			continue
		var price: int = 0
		for it in preload("res://scripts/game_data.gd").SHOP:
			if it["id"] == id:
				price = it["price"]
		main._open_shop()
		if main.cash < price:
			main._on_sell(price - main.cash)
		main._on_buy(id)
		main._close_shop()


func _plant() -> void:
	var tries := 0
	while main.pending_flowers > 0 and tries < 200:
		tries += 1
		var p := Vector2(randf_range(40, 680), randf_range(80, 620))
		if main.field.can_plant(p):
			main.pending_flowers -= 1
			main.field.plant_flower(p)


func _tick() -> void:
	frames += 1
	if main.overlay.visible and main.phase != "over":
		main._on_overlay_button()
	if main.phase == "build":
		var st := []
		for h in main.field.alive_hives():
			st.append("[h%d f%d/%d honey %d/%d bees %d w%d s%d]" % [h.slot_index, h.drawn_frames(), h.total_frames(), h.honey, h.cap(), h.population(), main.field.bees_of(h, "worker"), main.field.bees_of(h, "soldier")])
		print("before wave %d: %s" % [main.wave_index + 1, " ".join(st)])
		_manage_hives()
		_spell(int(OS.get_environment("SMOKE_WORDS")) if OS.get_environment("SMOKE_WORDS") != "" else 12)
		# Also try a swarm if a queen is ready.
		if main.field.swarm_ready:
			var slots: Array = main.field.empty_slots()
			if slots.size() > 0:
				main._place_swarm(slots[0])
		_plant()
		main._start_wave()
		waves_seen += 1
	var pace := float(OS.get_environment("SMOKE_PACE")) if OS.get_environment("SMOKE_PACE") != "" else 0.0
	if pace > 0.0 and main.phase == "wave":
		# Human pace: one word every `pace` seconds of game time.
		word_clock += main.get_process_delta_time()
		if word_clock >= pace:
			word_clock -= pace
			_spell(1)
			_plant()
	elif main.phase == "wave" and frames % 90 == 0:
		# Keep spelling through the day, like a player would.
		_spell(int(OS.get_environment("SMOKE_DAY_WORDS")) if OS.get_environment("SMOKE_DAY_WORDS") != "" else 1)
		_plant()
	if main.phase != last_phase:
		print("frame %d: phase %s, wave %d, honey %d, hives %d" % [frames, main.phase, main.wave_index + 1, int(main.field.total_honey()), main.field.alive_hives().size()])
		last_phase = main.phase
	if main.phase == "over":
		print("RESULT: %s after %d waves, %d words" % [main.overlay_title.text, waves_seen, main.words_total])
		quit(0)
	elif frames > 60 * 60 * 20:  # days are 150s now
		printerr("FAIL: run did not finish")
		quit(1)
