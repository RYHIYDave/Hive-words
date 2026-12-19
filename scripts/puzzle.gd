class_name Puzzle
extends RefCounted
## One 7-letter puzzle: six outer letters, one required center letter, and the
## list of accepted words (built offline by tools/gen_puzzles.py).

const MIN_LEN := 3
const POOL_PATH := "res://data/puzzles.json"

var center: String = ""
var outer: Array[String] = []
var words: Dictionary = {}       # word -> true, for fast lookups
var pangrams: Dictionary = {}    # word -> true
var found_this_wave: Dictionary = {}


static func load_pool(path: String = POOL_PATH) -> Array:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Puzzle pool missing: %s" % path)
		return []
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Puzzle pool is not valid JSON")
		return []
	return parsed.get("puzzles", [])


static func from_dict(d: Dictionary) -> Puzzle:
	var p := Puzzle.new()
	p.center = String(d["center"]).to_upper()
	for ch in String(d["outer"]).to_upper():
		p.outer.append(ch)
	for w in d["words"]:
		p.words[String(w).to_upper()] = true
	for w in d.get("pangrams", []):
		p.pangrams[String(w).to_upper()] = true
	return p


static func random_from_pool(rng: RandomNumberGenerator, path: String = POOL_PATH) -> Puzzle:
	var pool := load_pool(path)
	if pool.is_empty():
		return null
	return from_dict(pool[rng.randi_range(0, pool.size() - 1)])


func letters() -> Array[String]:
	var all: Array[String] = [center]
	all.append_array(outer)
	return all


func shuffle_outer(rng: RandomNumberGenerator) -> void:
	for i in range(outer.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t := outer[i]
		outer[i] = outer[j]
		outer[j] = t


func is_pangram(word: String) -> bool:
	return pangrams.has(word.to_upper())


## Checks a word without recording it. Returns {ok: bool, reason: String}.
## Reasons: "short", "center", "letters", "unknown", "used".
func check(word: String) -> Dictionary:
	var w := word.to_upper()
	if w.length() < MIN_LEN:
		return {"ok": false, "reason": "short"}
	var allowed := letters()
	for ch in w:
		if not allowed.has(ch):
			return {"ok": false, "reason": "letters"}
	if not w.contains(center):
		return {"ok": false, "reason": "center"}
	if not words.has(w):
		return {"ok": false, "reason": "unknown"}
	if found_this_wave.has(w):
		return {"ok": false, "reason": "used"}
	return {"ok": true, "reason": ""}


## Checks and, if valid, marks the word as used for this wave.
func submit(word: String) -> Dictionary:
	var r := check(word)
	if r["ok"]:
		found_this_wave[word.to_upper()] = true
	return r


func reset_wave() -> void:
	found_this_wave.clear()


func remaining_words() -> Array:
	var out: Array = []
	for w in words.keys():
		if not found_this_wave.has(w):
			out.append(w)
	return out


## What a word builds, decided only by the word (design doc mapping table).
## Returns "comb", "worker", "soldier", "tower" or "queen".
static func kind_for(word: String, pangram: bool) -> String:
	if pangram:
		return "queen"
	var n := word.length()
	if n <= 3:
		return "comb"
	# Soldiers die when they sting, so the cheaper 4-letter words make them;
	# workers, who live on and make honey, take 5. Six makes a nurse bee.
	if n == 4:
		return "soldier"
	if n == 5:
		return "worker"
	if n == 6:
		return "nurse"
	# Seven plants a flower (a nectar source); eight or more builds a tower.
	if n == 7:
		return "flower"
	return "tower"


## Proposed drone rule: any word that uses a letter twice also gives a drone.
static func gives_drone(word: String) -> bool:
	var seen := {}
	for ch in word.to_upper():
		if seen.has(ch):
			return true
		seen[ch] = true
	return false
