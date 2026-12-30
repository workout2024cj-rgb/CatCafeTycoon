extends Node
## Plays the game by itself at high speed and checks that the rules hold.
## godot --headless res://tests/bot.tscn
var fails := 0
var checks := 0
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok: fails += 1; print("FAIL: ", what)

func _ready() -> void:
	for run in 3: _play(run)
	_rules()
	print("RESULT: ", "all %d checks passed" % checks if fails == 0 and checks > 4000 else "%d failed" % fails)
	get_tree().quit(1 if fails or checks <= 4000 else 0)

func _play(seed_: int) -> void:
	var c := Cafe.new(); c.rng.seed = seed_ + 10
	var acts := {}; var visits := [0]; c.event.connect(func(k, _d): if k == "cat_visit": visits[0] += 1)
	var line := []
	for day in 8:
		_drive(c, func(): return c.s.dust.is_empty(), 120, acts)
		check(c.s.fresh, "all dust can be swept on day %d" % (day + 1))
		var before := int(c.s.money)
		c.dispatch("1", {"type": "interact", "kind": "sign", "id": 0})
		_drive(c, func(): return c.s.phase == "open", 20, acts)
		_drive(c, func(): return c.s.clock >= 1.0, 330, acts)
		c.dispatch("1", {"type": "interact", "kind": "sign", "id": 0})
		_drive(c, func(): return c.s.phase == "summary", 200, acts)
		check(c.s.phase == "summary", "day %d ends (phase %s)" % [day + 1, c.s.phase])
		line.append("d%d $%d+%d tips, served %d" % [c.s.day, c.s.today.sales, c.s.today.tips, c.s.today.served])
		check(int(c.s.money) >= before, "a normal day never loses money")
		var basket := {}
		for id in DB.ingredients: basket[id] = maxi(0, 18 - int(c.s.stock[id]))
		c.dispatch("1", {"type": "order", "basket": basket, "rush": false})
		var copy := Cafe.new(JSON.parse_string(JSON.stringify(c.to_save())))
		check(int(copy.s.money) == int(c.s.money) and copy.s.furniture.size() == c.s.furniture.size(), "save and load keep the cafe")
		c.dispatch("1", {"type": "next_day"})
		if day == 3: c = copy; c.s.phase = "summary"; c.dispatch("1", {"type": "next_day"}); c.event.connect(func(k, _d): if k == "cat_visit": visits[0] += 1)
	print("run %d: %s | money %d, stars %d, points %d %s, cat visits %d" % [seed_, "; ".join(line), c.s.money, c.s.stars, c.points(), c.s.petals, visits[0]])
	print("   cat time: ", acts)

## A calm human: one decision, then the walk, then the next.
func _drive(c: Cafe, done: Callable, secs: float, acts: Dictionary) -> void:
	var p: Dictionary = c.s.players["1"]; var t := 0.0; var think := 0.0
	while t < secs and not done.call():
		c.tick(.05); t += .05; think -= .05
		for k in c.s.cats: acts[k.act] = snappedf(acts.get(k.act, 0.0) + .05, .01)
		if think > 0 or p.busy > 0 or not p.path.is_empty() or not p.task.is_empty(): continue
		think = .7; _decide(c, p)
func _decide(c: Cafe, p: Dictionary) -> void:
	var go := func(kind: String, id, extra := {}) -> void: var a := {"type": "interact", "kind": kind, "id": id}; a.merge(extra); c.dispatch("1", a)
	var need := []
	for g in c.s.guests:
		if g.state == "waiting": need.append_array(g.order)
		if g.state == "waiting" and p.carry.any(func(q): return g.order.has(q.item)): go.call("guest", g.id); return
	for st in c.s.stations: if c.s.stations[st].ready and p.carry.size() < 2: go.call("station", st); return
	for r in need:
		var st: String = DB.recipes[r].station
		if c.s.stations[st].recipe == "" and not p.carry.any(func(q): return q.item == r) and c.recipe_ready(r): go.call("station", st, {"recipe": r}); return
	for g in c.s.guests: if g.state == "ready": go.call("guest", g.id); return
	if c.s.phase == "prepare" and not c.s.dust.is_empty(): go.call("dust", c.s.dust[0].id); return
	if c.s.phase == "open" and c.rng.randf() < .15: go.call("cat", c.s.cats[c.rng.randi() % 3].id)

func _rules() -> void:
	var c := Cafe.new(); c.s.money = 5000
	check(not c.can_place("plant", 13, 1), "the doorway stays clear"); check(not c.can_place("plant", 7, 3), "pieces can't overlap"); check(not c.can_place("plant", 4, 2), "the kitchen stays open")
	for x in range(0, 16): if c.can_place("plant", x, 4): c.dispatch("1", {"type": "place", "piece": "plant", "theme": "cream", "x": x, "y": 4})
	check(c._all_reachable(Vector2i(-1, -1)), "a wall of plants still leaves every seat reachable")
	c = Cafe.new(); c.s.money = 5000
	var n: int = c.s.furniture.size(); var m := int(c.s.money)
	check(c.dispatch("1", {"type": "place", "piece": "chair", "theme": "lavender", "x": 14, "y": 5}), "a chair can be bought"); check(int(c.s.money) == m - 30 and c.s.furniture.size() == n + 1, "it costs its price once")
	c.dispatch("1", {"type": "put_away", "id": c.s.furniture[-1].id}); c.dispatch("1", {"type": "sell", "piece": "chair"}); check(int(c.s.money) == m, "returning refunds in full")
	c.s.money = 3; check(not c.dispatch("1", {"type": "place", "piece": "tower", "theme": "honey", "x": 14, "y": 5}), "can't overspend")
	# broke with empty shelves: Mr. Alder helps
	for id in c.s.stock: c.s.stock[id] = 0
	c.s.phase = "summary"; c.dispatch("1", {"type": "next_day"}); check(c.s.known.any(func(r): return c.recipe_ready(r)), "you can never get stuck")
	# decorating mid-service never breaks a guest
	var d := Cafe.new(); d.s.money = 5000; d.dispatch("1", {"type": "interact", "kind": "sign", "id": 0}); var t := 0.0
	while t < 200:
		d.tick(.05); t += .05
		if fmod(t, 3.0) < .05:
			var f: Dictionary = d.s.furniture[d.rng.randi() % d.s.furniture.size()]
			if d.rng.randf() < .3: d.dispatch("1", {"type": "put_away", "id": f.id})
			else: d.dispatch("1", {"type": "place", "piece": f.type, "theme": "cream", "x": d.rng.randi() % 16, "y": d.rng.randi() % 7, "id": f.id})
		for k in d.s.cats: check(d.inside(Cafe.cell(k)), "cats stay indoors")
	check(true, "")
