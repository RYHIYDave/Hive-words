class_name Field
extends Node2D
## The battlefield (one of the maps in maps.gd): ground, flowers, hive slots, and every
## unit on it. Owns the wave simulation; reports events to the game.

signal event(kind: String, data: Dictionary)

const D := preload("res://scripts/game_data.gd")
const HiveScript := preload("res://scripts/hive.gd")
const BeeScript := preload("res://scripts/bee.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const TowerScript := preload("res://scripts/tower.gd")
const FlowerScript := preload("res://scripts/flower.gd")
const FxScript := preload("res://scripts/fx.gd")
const IsoScript := preload("res://scripts/iso.gd")
const Maps := preload("res://scripts/maps.gd")

const SIZE := Vector2(720, 660)
# Fixed, hand-placed hive slots. Slot 0 is the starting hive.
const SLOTS := [Vector2(360, 330), Vector2(150, 175), Vector2(570, 175), Vector2(360, 560)]
const FLOWER_SPOTS := [
	Vector2(80, 330), Vector2(640, 330), Vector2(265, 128), Vector2(470, 112),
	Vector2(230, 450), Vector2(500, 460), Vector2(110, 560), Vector2(610, 570),
	Vector2(260, 270), Vector2(460, 250), Vector2(45, 150), Vector2(660, 110),
]

var rng := RandomNumberGenerator.new()
var hives: Array = []          # index = slot; null when empty
var flowers: Array = []
var bees: Array = []
var enemies: Array = []
var towers: Array = []
var wave_active := false
var smoke_slow := 0.0
var upgrades := {}              # apiary-wide shop items (bear_fence, ...)
var mite_shield := false         # mite treatment: next varroa arrival does nothing
var zap_timer := 0.0
var swarm_ready := false        # a mated queen is waiting for the player to pick a slot
var spawn_queue: Array = []     # [{time, kind, edge, pos}]
var wave_clock := 0.0
var day_length := 60.0          # the day (wave) ends after this, once attackers are gone
## While true (Brian's walkthrough) the day stands still: bees forage and
## make honey, but no attackers come and the sun doesn't move.
var hold_spawns := false
var planted := 0                # flowers planted by the player this run
## Plants the player can put down, in order. A map sets this to its own
## real honey plants (Maps.flowers_for(map)).
var plant_kinds: Array = D.BLOOMS[D.SEASON]
var hp_scale := 1.0
var varroa_timer := 0.0
var varroa_active := false
var units_layer: Node2D
var fx_layer: Node2D
var grass: Array = []
var meadow_tex: Texture2D       # the current map's painted ground
var map_id := "meadow"
var ground_node: Node2D


func _ready() -> void:
	rng.randomize()
	hives.resize(SLOTS.size())
	# The isometric lawn never changes, so it lives on its own node that is
	# drawn once, behind the field's per-frame drawing.
	var ground := Node2D.new()
	ground.show_behind_parent = true
	ground.draw.connect(_draw_ground.bind(ground))
	add_child(ground)
	ground_node = ground
	units_layer = Node2D.new()
	units_layer.y_sort_enabled = true
	add_child(units_layer)
	fx_layer = Node2D.new()
	add_child(fx_layer)
	for i in FLOWER_SPOTS.size():
		var f: Node2D = FlowerScript.new()
		f.position = FLOWER_SPOTS[i]
		f.scale = Vector2(1.35, 1.35)
		units_layer.add_child(f)
		flowers.append(f)
	set_map(map_id)
	for i in 140:
		grass.append([Vector2(rng.randf() * SIZE.x, rng.randf() * SIZE.y), rng.randf_range(0.6, 1.2)])


## Switch to another map: new painted ground and that place's plants.
func set_map(id: String) -> void:
	var m: Dictionary = Maps.get_map(id)
	map_id = m["id"]
	meadow_tex = null
	if ResourceLoader.exists(m["bg"]):
		meadow_tex = load(m["bg"])
	var kinds: Array = Maps.flowers_for(m)
	plant_kinds = kinds   # flowers the player plants are this map's plants too
	for i in flowers.size():
		flowers[i].kind = kinds[i % kinds.size()]
		flowers[i].nectar = flowers[i].MAX_NECTAR
		flowers[i].queue_redraw()
	if ground_node:
		ground_node.queue_redraw()


func reset_run() -> void:
	# Flowers the player planted go; the meadow's own stay.
	flowers = flowers.slice(0, FLOWER_SPOTS.size())
	planted = 0
	for n in units_layer.get_children():
		if not (n in flowers):
			n.queue_free()
	for n in fx_layer.get_children():
		n.queue_free()
	hives.clear()
	hives.resize(SLOTS.size())
	bees.clear()
	enemies.clear()
	towers.clear()
	spawn_queue.clear()
	wave_active = false
	hold_spawns = false
	swarm_ready = false
	upgrades = {}
	mite_shield = false
	varroa_active = false
	for f in flowers:
		f.nectar = f.MAX_NECTAR
	found_hive(0, D.START_HONEY, D.START_DRAWN)
	for role in D.START_BEES:
		for i in D.START_BEES[role]:
			spawn_bee(hives[0], role)
	select_hive(hives[0])


# --- Queries -------------------------------------------------------------------

func alive_hives() -> Array:
	return hives.filter(func(h): return h != null and h.alive)


func nearest_hive(p: Vector2) -> Node2D:
	var best: Node2D = null
	var bd := INF
	for h in alive_hives():
		var d := p.distance_squared_to(h.position)
		if d < bd:
			bd = d
			best = h
	return best


func selected_hive() -> Node2D:
	for h in alive_hives():
		if h.selected:
			return h
	var a := alive_hives()
	return a[0] if a.size() > 0 else null


func bees_of(h: Node2D, role: String) -> int:
	var n := 0
	for b in bees:
		if is_instance_valid(b) and not b.dead and b.hive == h and b.role == role:
			n += 1
	return n


func towers_of(h: Node2D) -> Array:
	return towers.filter(func(t): return is_instance_valid(t) and t.hive == h)


func total_honey() -> float:
	var s := 0.0
	for h in alive_hives():
		s += h.honey
	return s


func enemy_near(p: Vector2, r: float, seeker: Node2D) -> Node2D:
	# Soldiers spread out: prefer enemies no other soldier is already chasing.
	var best: Node2D = null
	var bd := r * r
	for e in enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		var d := p.distance_squared_to(e.position)
		if d >= bd:
			continue
		if seeker != null and _chasers(e) * 30.0 >= e.hp:
			continue
		bd = d
		best = e
	return best


func _chasers(e: Node2D) -> int:
	var n := 0
	for b in bees:
		if is_instance_valid(b) and b.role == "soldier" and b.target_enemy == e:
			n += 1
	return n


func bee_near(p: Vector2, r: float) -> Node2D:
	var best: Node2D = null
	var bd := r * r
	for b in bees:
		if not is_instance_valid(b) or b.dead:
			continue
		var d := p.distance_squared_to(b.position)
		if d < bd:
			bd = d
			best = b
	return best


func pick_flower(p: Vector2) -> Node2D:
	var best: Node2D = null
	var bs := -INF
	for f in flowers:
		if f.nectar < 1.0:
			continue
		var score: float = f.nectar * 60.0 - p.distance_to(f.position) + rng.randf() * 80.0
		if score > bs:
			bs = score
			best = f
	return best


## Day progress 0..1 (the sun's path across the sky).
func day_progress() -> float:
	return clampf(wave_clock / maxf(day_length, 1.0), 0.0, 1.0)


## Can a flower be planted at p (field coordinates)?
func can_plant(p: Vector2) -> bool:
	if p.x < 30 or p.x > SIZE.x - 30 or p.y < 60 or p.y > SIZE.y - 20:
		return false
	for s in SLOTS:
		if p.distance_to(s) < 70.0:
			return false
	for f in flowers:
		if p.distance_to(f.position) < 44.0:
			return false
	return true


## Plants a real honey plant the player earned with a 7-letter word.
func plant_flower(p: Vector2) -> Node2D:
	var f: Node2D = FlowerScript.new()
	f.position = p
	f.kind = plant_kinds[planted % plant_kinds.size()]
	f.scale = Vector2(1.35, 1.35)
	units_layer.add_child(f)
	flowers.append(f)
	planted += 1
	puff(p)
	return f


func nearest_edge(p: Vector2) -> Vector2:
	var opts := [Vector2(-40, p.y), Vector2(SIZE.x + 40, p.y), Vector2(p.x, -40)]
	var best: Vector2 = opts[0]
	for o in opts:
		if p.distance_squared_to(o) < p.distance_squared_to(best):
			best = o
	return best


func empty_slots() -> Array:
	var out: Array = []
	for i in SLOTS.size():
		if hives[i] == null or not hives[i].alive:
			out.append(i)
	return out


# --- Building ------------------------------------------------------------------

func found_hive(slot: int, honey: float, drawn: Array = D.NEW_HIVE_DRAWN) -> Node2D:
	if hives[slot] != null and is_instance_valid(hives[slot]):
		hives[slot].queue_free()
	var h: Node2D = HiveScript.new()
	h.field = self
	h.slot_index = slot
	h.position = SLOTS[slot]
	h.setup(drawn)
	h.honey = minf(honey, h.cap())
	units_layer.add_child(h)
	hives[slot] = h
	return h


func select_hive(h: Node2D) -> void:
	for o in alive_hives():
		o.selected = (o == h)


func spawn_bee(h: Node2D, role: String) -> Node2D:
	var b: Node2D = BeeScript.new()
	b.field = self
	b.hive = h
	b.role = role
	b.position = h.position + Vector2(rng.randf_range(-10, 10), -10)
	units_layer.add_child(b)
	bees.append(b)
	return b


func add_tower(h: Node2D) -> Dictionary:
	var mine := towers_of(h)
	if mine.size() < D.TOWERS_PER_HIVE:
		var t: Node2D = TowerScript.new()
		t.field = self
		t.hive = h
		var side := -1.0 if mine.size() == 0 else 1.0
		t.position = h.position + Vector2(side * 62, 22)
		units_layer.add_child(t)
		towers.append(t)
		return {"new": true, "level": 1}
	var low: Node2D = mine[0]
	for t in mine:
		if t.level < low.level:
			low = t
	low.level += 1
	return {"new": false, "level": low.level}


func fire_wax(from: Vector2, target: Node2D, dmg: float) -> void:
	var f: Node2D = FxScript.new()
	f.kind = "wax"
	f.position = from
	f.target = target
	f.damage = dmg
	fx_layer.add_child(f)


func float_text(p: Vector2, t: String, c: Color = Color.WHITE, size: int = 22) -> void:
	var f: Node2D = FxScript.new()
	f.kind = "text"
	f.text = t
	f.color = c
	f.font_size = size
	f.position = p
	f.life = 1.4
	fx_layer.add_child(f)


func puff(p: Vector2) -> void:
	var f: Node2D = FxScript.new()
	f.kind = "puff"
	f.position = p
	f.life = 0.5
	f.velocity = Vector2.ZERO
	fx_layer.add_child(f)


# --- Waves ---------------------------------------------------------------------

func start_wave(wave: Dictionary, index: int = 0) -> void:
	hp_scale = 1.0 + D.HP_GROWTH * index
	spawn_queue.clear()
	var entries: Array = []
	for g in wave["groups"]:
		var kind: String = g[0]
		for i in int(g[1]):
			entries.append({"kind": kind, "edge": g[2]})
	entries.shuffle()
	# Bosses enter after the first few attackers.
	var n := entries.size()
	day_length = D.DAY_MIN
	var window: float = D.DAY_MIN * D.DAY_SPAWN_FRACTION - D.FIRST_SPAWN
	for i in n:
		var e: Dictionary = entries[i]
		e["pos"] = _spawn_point(e["edge"])
		# Everyone gets a warning marker first, so attacks are seen coming.
		var t: float = D.FIRST_SPAWN + window * float(i) / maxf(n - 1, 1)
		if D.ENEMIES[e["kind"]].get("boss", false):
			t = D.FIRST_SPAWN + 10.0
		e["time"] = t + rng.randf_range(0.0, 1.5)
		spawn_queue.append(e)
	spawn_queue.sort_custom(func(a, b): return a["time"] < b["time"])
	wave_clock = 0.0
	wave_active = true
	varroa_active = wave.get("hazard", "") == "varroa" and not mite_shield
	if mite_shield and wave.get("hazard", "") == "varroa":
		event.emit("mites_blocked", {})
	mite_shield = false
	varroa_timer = 6.0


func _spawn_point(edge: String) -> Vector2:
	if edge == "any":
		edge = ["left", "right", "top"][rng.randi_range(0, 2)]
	match edge:
		"left":
			return Vector2(-30, rng.randf_range(40, 480))
		"right":
			return Vector2(SIZE.x + 30, rng.randf_range(40, 480))
		_:
			return Vector2(rng.randf_range(60, SIZE.x - 60), -30)


func _spawn(kind: String, edge: String, at: Vector2 = Vector2.INF) -> void:
	var p := _spawn_point(edge) if at == Vector2.INF else at
	if kind == "ant":
		for i in D.ANT_COLUMN_SIZE:
			_spawn_one("ant", p + Vector2(rng.randf_range(-6, 6), 0) - (Vector2(360, 330) - p).normalized() * i * 14.0)
	else:
		_spawn_one(kind, p)


func _spawn_one(kind: String, p: Vector2) -> void:
	var e: Node2D = EnemyScript.new()
	e.field = self
	e.setup(kind)
	e.max_hp *= hp_scale
	e.hp = e.max_hp
	e.position = p
	units_layer.add_child(e)
	enemies.append(e)
	event.emit("enemy_spawned", {"kind": kind, "boss": e.is_boss()})


func living_enemies() -> int:
	var n := 0
	for e in enemies:
		if is_instance_valid(e) and not e.dead:
			n += 1
	return n


func boss() -> Node2D:
	for e in enemies:
		if is_instance_valid(e) and not e.dead and e.is_boss():
			return e
	return null


func _process(delta: float) -> void:
	queue_redraw()
	if not wave_active:
		return
	if not hold_spawns:
		wave_clock += delta
	# Tell the player a little before each attacker arrives (one alert per group).
	for s in spawn_queue:
		if s["time"] - wave_clock > D.WARN_TIME:
			break
		if not s.get("warned", false) and not hold_spawns:
			s["warned"] = true
			event.emit("incoming", {"kind": s["kind"], "pos": s.get("pos", Vector2.ZERO)})
	while not hold_spawns and spawn_queue.size() > 0 and spawn_queue[0]["time"] <= wave_clock:
		var s: Dictionary = spawn_queue.pop_front()
		_spawn(s["kind"], s["edge"], s.get("pos", Vector2.INF))
	for f in flowers:
		f.regrow(delta)
	_rehatch(delta)
	_traps(delta)
	_defenses()
	if varroa_active:
		varroa_timer -= delta
		if varroa_timer <= 0.0:
			varroa_timer = D.VARROA_SPREAD_INTERVAL
			_varroa_tick()
	enemies = enemies.filter(func(e): return is_instance_valid(e) and not e.dead)
	bees = bees.filter(func(b): return is_instance_valid(b) and not b.dead)
	if not hold_spawns and spawn_queue.is_empty() and enemies.is_empty() and wave_clock >= day_length:
		wave_active = false
		event.emit("wave_cleared", {})


## Alarm calls and heat balls wait at their hive until an attacker comes close.
func _defenses() -> void:
	for h in alive_hives():
		if h.alarm <= 0 and h.heatballs <= 0:
			continue
		var near: Array = enemies.filter(func(e): return is_instance_valid(e) and not e.dead \
			and e.position.distance_to(h.position) < D.ALARM_RANGE)
		if near.is_empty():
			continue
		if h.alarm > 0:
			var stings: int = h.alarm
			h.alarm = 0
			float_text(h.position + Vector2(0, -110), "ALARM CALL!", Color(1, 0.85, 0.3), 28)
			event.emit("alarm", {"hive": h})
			for e in near:
				e.hit(D.SOLDIER_STING * stings)
		elif h.heatballs > 0:
			h.heatballs -= 1
			var e: Node2D = near[0]
			for o in near:
				if o.position.distance_to(h.position) < e.position.distance_to(h.position):
					e = o
			float_text(e.position + Vector2(0, -40), "HEAT BALL!", Color(1, 0.5, 0.2), 28)
			event.emit("heatball", {"hive": h})
			e.hit(D.HEATBALL_BOSS if e.is_boss() else e.hp + 1.0)


func _rehatch(delta: float) -> void:
	for h in alive_hives():
		var have := bees_of(h, "soldier")
		if have >= h.soldier_target:
			h.rehatch_timer = 0.0
			continue
		h.rehatch_timer += delta
		if h.rehatch_timer >= h.rehatch_interval() and h.spendable() >= D.REHATCH_COST:
			h.rehatch_timer = 0.0
			h.take_honey(D.REHATCH_COST)
			spawn_bee(h, "soldier")
			float_text(h.position + Vector2(0, -60), "Guard hatched", Color(1, 0.8, 0.4), 16)


## Mites arrive on the first tick (infest some workers), then spread worker to worker.
func _varroa_tick() -> void:
	var workers := bees.filter(func(b): return is_instance_valid(b) and b.role == "worker" and not b.dead)
	if workers.is_empty():
		return
	var infested := workers.filter(func(b): return b.mites)
	if infested.is_empty():
		var n := maxi(1, int(ceil(workers.size() * D.VARROA_INITIAL_FRACTION)))
		workers.shuffle()
		for i in mini(n, workers.size()):
			workers[i].mites = true
		event.emit("varroa_arrived", {"count": n})
		return
	var clean := workers.filter(func(b): return not b.mites)
	if clean.size() > 0:
		clean[rng.randi_range(0, clean.size() - 1)].mites = true


func mite_count() -> int:
	var n := 0
	for b in bees:
		if is_instance_valid(b) and b.mites and not b.dead:
			n += 1
	return n


func clear_mites() -> int:
	var n := 0
	for b in bees:
		if is_instance_valid(b) and b.mites:
			b.mites = false
			n += 1
	varroa_active = false
	return n


# --- Callbacks from units ---------------------------------------------------------

func on_hive_destroyed(h: Node2D) -> void:
	for t in towers_of(h):
		t.queue_free()
	towers = towers.filter(func(t): return is_instance_valid(t) and t.hive != h)
	h.selected = false
	if selected_hive() != null:
		select_hive(selected_hive())
	event.emit("hive_destroyed", {"slot": h.slot_index, "left": alive_hives().size()})


func on_bee_died(b: Node2D, stung: bool) -> void:
	if stung:
		var f: Node2D = FxScript.new()
		f.kind = "halo"
		f.position = b.position
		f.velocity = Vector2(0, -40)
		f.life = 1.2
		fx_layer.add_child(f)
	event.emit("bee_died", {"role": b.role, "stung": stung, "mites": b.mites})
	if is_instance_valid(b.hive) and b.hive.alive:
		b.hive.check_colony()


func on_enemy_killed(e: Node2D) -> void:
	puff(e.position)
	if e.loot > 0.0:
		var h := nearest_hive(e.position)
		if h:
			var wasted: float = h.add_honey(e.loot)
			float_text(e.position, "+%d honey back" % int(e.loot - wasted), Color(1, 0.85, 0.3), 18)
	event.emit("enemy_killed", {"kind": e.kind, "boss": e.is_boss()})


func on_enemy_escaped(e: Node2D) -> void:
	event.emit("enemy_escaped", {"kind": e.kind, "loot": e.loot})


func on_honey_stolen(e: Node2D, h: Node2D, amount: float) -> void:
	if amount > 0.0:
		float_text(h.position + Vector2(0, -50), "-%d" % int(ceil(amount)), Color(1, 0.5, 0.3), 18)
		event.emit("honey_stolen", {"amount": amount, "kind": e.kind, "hive": h.slot_index})


## Sparks and a crackle when a predator hits the electric fence.
func fence_zap(e: Node2D) -> void:
	if zap_timer > 0.0:
		return
	zap_timer = 0.35
	float_text(e.position + Vector2(0, -30), "ZAP!", Color(1, 1, 0.4), 22)


## Yellowjacket traps by hives catch wasps that come close.
func _traps(delta: float) -> void:
	zap_timer = maxf(zap_timer - delta, 0.0)
	for h in alive_hives():
		if not h.upgrades.has("wasp_trap"):
			continue
		h.trap_timer += delta
		if h.trap_timer < D.WASP_TRAP_INTERVAL:
			continue
		for e in enemies:
			if is_instance_valid(e) and not e.dead and e.kind == "yellowjacket" and e.position.distance_to(h.position) < D.WASP_TRAP_RANGE:
				h.trap_timer = 0.0
				float_text(e.position + Vector2(0, -20), "Trapped!", Color(1, 0.9, 0.5), 18)
				e.hit(e.hp + 1.0)
				break


func on_foraged(f: Node2D) -> void:
	event.emit("foraged", {"kind": f.kind})


func on_nectar_delivered(h: Node2D, amount: float) -> void:
	event.emit("nectar", {"amount": amount})


## End of wave: nectar is processed into honey (excess is wasted if comb is
## full) and workers repair the hive.
func wave_end_colony() -> Dictionary:
	var made := 0.0
	var wasted := 0.0
	var ate := 0.0
	var starved := 0
	var hatched := 0
	for h in alive_hives():
		var amount: float = h.nectar + D.WAVE_END_BONUS_HONEY
		h.nectar = 0.0
		var w: float = h.add_honey(amount)
		made += amount - w
		wasted += w
		# Overnight the colony eats. Short on honey, bees starve.
		var need: float = h.population() * D.FOOD_PER_BEE
		var got: float = h.take_honey(need)
		ate += got
		var hungry := int(ceil((need - got) / D.FOOD_PER_BEE - 0.001))
		for i in hungry:
			if h.lose_bee():
				starved += 1
		h.check_colony()
		if not h.alive:
			continue
		# Between waves nurses raise one fallen soldier each for free, then the
		# hive pays honey for the rest.
		for n in h.nurses:
			if bees_of(h, "soldier") >= h.soldier_target:
				break
			spawn_bee(h, "soldier")
			hatched += 1
		while bees_of(h, "soldier") < h.soldier_target and h.spendable() >= D.REHATCH_COST:
			h.take_honey(D.REHATCH_COST)
			spawn_bee(h, "soldier")
			hatched += 1
	return {"made": made, "wasted": wasted, "ate": ate, "starved": starved, "hatched": hatched}


# --- Drawing ---------------------------------------------------------------------

func _draw_ground(g: Node2D) -> void:
	# Painted isometric ground for the current map (set_map keeps a reference
	# to it: a texture loaded only inside the draw call is freed right after
	# it, and the ground renders blank). The drawn grid is the fallback.
	if meadow_tex:
		g.draw_texture_rect(meadow_tex, Rect2(Vector2.ZERO, SIZE), false)
		return
	g.draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.47, 0.7, 0.33))
	# Mown-lawn diamonds on a 2:1 isometric grid.
	var t: Vector2 = IsoScript.TILE
	var n := int(ceil((SIZE.x + SIZE.y * 2.0) / t.x)) + 2
	for u in range(-n, n):
		for v in range(-n, n):
			var c := Vector2((u - v) * t.x / 2.0, (u + v) * t.y / 2.0)
			if c.x < -t.x or c.x > SIZE.x + t.x or c.y < -t.y or c.y > SIZE.y + t.y:
				continue
			var col := Color(0.56, 0.79, 0.39) if (u + v) % 2 == 0 else Color(0.5, 0.74, 0.35)
			var poly: PackedVector2Array = IsoScript.diamond(c, t.x)
			g.draw_colored_polygon(poly, col)
			g.draw_polyline(PackedVector2Array([poly[3], poly[0], poly[1]]), Color(0.62, 0.84, 0.45, 0.5), 1.0)
	for gr in grass:
		var p: Vector2 = gr[0]
		var sc: float = gr[1]
		g.draw_line(p, p + Vector2(-2, -7) * sc, Color(0.36, 0.6, 0.26), 1.5)
		g.draw_line(p, p + Vector2(2, -6) * sc, Color(0.4, 0.64, 0.28), 1.5)
	# A hedge along the back edge gives the lawn a horizon.
	var x := -20.0
	var i := 0
	while x < SIZE.x + 40:
		IsoScript.box(g, Vector2(x, 14 + (i % 2) * 4), 56, 22 + (i % 3) * 5, Color(0.28, 0.5, 0.22))
		x += 34
		i += 1


func _draw() -> void:
	# Empty hive slots: cinder-block stands. They glow when a queen can swarm there.
	var glow := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 200.0)
	for i in SLOTS.size():
		if hives[i] != null and hives[i].alive:
			continue
		var p: Vector2 = SLOTS[i] + Vector2(0, 20)
		IsoScript.ground_ellipse(self, p + Vector2(0, 6), 52, Color(0, 0, 0, 0.15))
		if swarm_ready:
			IsoScript.ground_ellipse(self, p, 58 + glow * 6.0, Color(1, 0.92, 0.3, 0.9), 4.0)
		IsoScript.cinder_block(self, p + Vector2(-18, -2), 30, 12)
		IsoScript.cinder_block(self, p + Vector2(18, 2), 30, 12)
	_draw_warnings()


## Pulsing markers where attackers are about to come in.
func _draw_warnings() -> void:
	if not wave_active:
		return
	var font: Font = ThemeDB.fallback_font
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 120.0)
	var shown := {}
	for s in spawn_queue:
		var dt: float = s["time"] - wave_clock
		if dt > D.WARN_TIME:
			break
		if not s.has("pos"):
			continue
		var p: Vector2 = (s["pos"] as Vector2).clamp(Vector2(26, 26), SIZE - Vector2(26, 26))
		var key := Vector2i(p / 40.0)
		if shown.has(key):
			continue
		shown[key] = true
		var big: bool = D.ENEMIES[s["kind"]].get("boss", false)
		var r := (26.0 if big else 18.0) + pulse * 4.0
		draw_circle(p, r, Color(0.85, 0.12, 0.08, 0.55 + 0.35 * pulse))
		draw_arc(p, r, 0, TAU, 28, Color(1, 0.95, 0.8), 3.0)
		draw_string(font, p + Vector2(-6, 9), "!", HORIZONTAL_ALIGNMENT_CENTER, -1, 26, Color.WHITE)

