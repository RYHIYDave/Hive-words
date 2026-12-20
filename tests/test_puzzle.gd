extends SceneTree
## Unit tests for puzzle rules and word-to-unit mapping.
## Run: godot --headless --path . -s tests/test_puzzle.gd

var failures := 0
var checks := 0


func expect(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: ", what)


func _init() -> void:
	var p := Puzzle.from_dict({
		"center": "a", "outer": "bcdelr",
		"words": ["bad", "cab", "bread", "cradle", "barcelad", "able", "dab", "abba"],
		"pangrams": ["barcelad"],
	})
	expect(p.check("bad")["ok"], "valid word accepted")
	expect(p.check("BaD")["ok"], "case-insensitive")
	expect(p.check("ba")["reason"] == "short", "too short rejected")
	expect(p.check("bed")["reason"] == "center", "missing center rejected")
	expect(p.check("bat")["reason"] == "letters", "letter outside puzzle rejected")
	expect(p.check("bade")["reason"] == "unknown", "unknown word rejected")
	expect(p.submit("bad")["ok"], "submit ok")
	expect(p.submit("bad")["reason"] == "used", "same word twice in a wave rejected")
	p.reset_wave()
	expect(p.submit("bad")["ok"], "word works again after wave reset")
	expect(p.remaining_words().size() == 7, "remaining words excludes used")

	expect(Puzzle.kind_for("cab", false) == "young", "3 letters -> new bee (nurse today, guard tomorrow)")
	expect(Puzzle.kind_for("able", false) == "worker", "4 letters -> forager")
	expect(Puzzle.kind_for("bread", false) == "soldier", "5 letters -> guard now")
	expect(Puzzle.kind_for("cradle", false) == "comb", "6 letters -> comb")
	expect(Puzzle.kind_for("cradles", false) == "flower", "7 letters -> flower")
	expect(Puzzle.kind_for("cradling", false) == "propolis", "8 letters -> propolis seal")
	expect(Puzzle.kind_for("abcdefghi", false) == "alarm", "9 letters -> alarm call")
	expect(Puzzle.kind_for("abcdefghijk", false) == "heatball", "11 letters -> heat ball")
	expect(Puzzle.kind_for("barcelad", true) == "queen", "pangram -> queen, beats tower")
	expect(p.is_pangram("BARCELAD"), "pangram lookup")
	expect(Puzzle.gives_drone("abba"), "repeated letter gives drone")
	expect(not Puzzle.gives_drone("bread"), "no repeat, no drone")

	# Every shipped puzzle must be playable.
	var pool := Puzzle.load_pool()
	expect(pool.size() >= 50, "pool has puzzles (%d)" % pool.size())
	for d in pool:
		var q := Puzzle.from_dict(d)
		expect(q.outer.size() == 6 and not q.outer.has(q.center), "puzzle letters well formed")
		expect(q.pangrams.size() >= 1, "puzzle has a pangram")
		for w in q.words.keys():
			if not q.check(w)["ok"]:
				expect(false, "puzzle word %s valid for %s/%s" % [w, q.center, "".join(q.outer)])
				break

	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
