extends SceneTree
## Checks every map: painted ground exists, and each plant on it has art and a
## field guide entry. Run: godot --headless --path . -s tests/test_maps.gd

const D := preload("res://scripts/game_data.gd")
const Maps := preload("res://scripts/maps.gd")
const FlowerScript := preload("res://scripts/flower.gd")
const FieldScript := preload("res://scripts/field.gd")

var failures := 0
var checks := 0


func expect(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: ", what)


func _init() -> void:
	var ids := {}
	for m in Maps.LIST:
		var id: String = m["id"]
		expect(not ids.has(id), "map id %s is unique" % id)
		ids[id] = true
		expect(ResourceLoader.exists(m["bg"]), "%s: background %s exists" % [id, m["bg"]])
		expect(m["flowers"].size() > 0, "%s: has plants" % id)
		for k in m["flowers"]:
			expect(D.GUIDE.has(k), "%s: field guide entry for %s" % [id, k])
			var drawn: bool = k in FlowerScript.KINDS
			var painted: bool = FlowerScript.SPRITES.has(k) and FlowerScript.texture_for(k) != null
			expect(drawn or painted, "%s: %s is drawn in code or has art/plants/%s.png" % [id, k, k])
	expect(Maps.get_map("nope")["id"] == "meadow", "unknown map falls back to the meadow")
	expect(Maps.flowers_for(Maps.get_map("meadow")) == D.BLOOMS[D.SEASON], "the backyard grows what blooms this season")
	for season in D.BLOOMS:
		for k in D.BLOOMS[season]:
			expect(D.GUIDE.has(k) and (k in FlowerScript.KINDS or FlowerScript.SPRITES.has(k)), "%s bloom %s has art and a guide entry" % [season, k])

	# Switching maps deals that map's plants out over the flower spots.
	var f: Node2D = FieldScript.new()
	root.add_child(f)
	for m in Maps.LIST:
		f.set_map(m["id"])
		expect(f.map_id == m["id"], "set_map(%s)" % m["id"])
		expect(f.meadow_tex != null, "%s: ground texture loaded" % m["id"])
		var kinds: Array = Maps.flowers_for(m)
		expect(f.plant_kinds == kinds, "%s: planted flowers use the map's plants" % m["id"])
		for i in f.flowers.size():
			expect(f.flowers[i].kind == kinds[i % kinds.size()], "%s: flower %d kind" % [m["id"], i])
	f.free()

	print("Map tests: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
