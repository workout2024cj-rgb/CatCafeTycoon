class_name Cafe
extends RefCounted
## The whole cafe: state plus rules. It knows nothing about input, drawing or sound.
## Every player action enters through dispatch(); everything noteworthy leaves through `event`.
## `s` holds only plain JSON-friendly values, so a host can later save it or send it to friends.

signal event(kind: String, data: Dictionary)

const W := 16
const H := 7
const DOOR := Vector2i(13, 0)
const FRIDGE := Vector2i(4, 0)
const STATIONS := {"oven": Vector2i(0, 0), "stove": Vector2i(1, 0), "tea": Vector2i(2, 0), "coffee": Vector2i(3, 0)}
const SIDES := [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
const SAVE_VERSION := 1
## The keys kept between visits. Guests and orders belong to the moment.
const KEEP := ["version", "day", "money", "stock", "delivery", "furniture", "storage", "cat_friend", "visits", "petals",
	"known", "stars", "next_id", "dust", "boxes", "earned", "served_total", "shop_run_day", "tasted"]

var s := {}
var grid := AStarGrid2D.new()
var T: Dictionary = DB.tuning
var rng := RandomNumberGenerator.new()

# ---------------------------------------------------------------- setup and saving
func _init(saved := {}) -> void:
	rng.randomize()
	grid.region = Rect2i(0, 0, W, H)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	s = _fresh()
	if int(saved.get("version", 0)) == SAVE_VERSION:
		for k in KEEP:
			if saved.has(k): s[k] = saved[k]
	for id in DB.ingredients:
		if not s.stock.has(id): s.stock[id] = 0
	_rebuild_grid()
	_place_cats()
	if saved.is_empty(): _scatter_dust(int(T.first_day_dust))
	_learn_recipes()
	s.weather = "rain" if int(s.day) % 3 == 1 else "sun"

func _fresh() -> Dictionary:
	var d := {
		"version": SAVE_VERSION, "day": 1, "phase": "prepare", "clock": 0.0, "money": int(T.start_money),
		"stock": {}, "delivery": {}, "furniture": [], "storage": [], "next_id": 1, "dust": [], "boxes": [],
		"cat_friend": {}, "visits": {}, "petals": {"happy": 0.0, "cats": 0.0, "friends": 0.0, "decor": 0.0},
		"known": [], "stars": 1, "earned": 0, "served_total": 0, "shop_run_day": 0, "tasted": false, "weather": "rain",
		"guests": [], "cats": [], "stations": {}, "counter": [null, null, null, null], "fresh": false,
		"next_guest": 0.0, "guests_left": 0, "today": {}, "pet_today": {}, "yarn": null,
		"players": {"1": {"x": 8.5, "y": 5.0, "path": [], "dir": "down", "moving": false, "task": {}, "busy": 0.0, "carry": [], "steer": [0.0, 0.0]}}}
	for id in DB.ingredients: d.stock[id] = int(DB.ingredients[id].start)
	for st in STATIONS: d.stations[st] = {"recipe": "", "t": 0.0, "ready": false, "flourish": false}
	d.today = _new_today()
	var start := [["counter", "honey", 0, 2], ["counter", "honey", 1, 2], ["counter", "honey", 2, 2], ["counter", "honey", 3, 2],
		["table", "worn", 7, 3], ["stool", "worn", 6, 3], ["stool", "worn", 8, 3], ["table", "worn", 11, 3], ["stool", "worn", 10, 3], ["stool", "worn", 12, 3],
		["table", "worn", 9, 5], ["stool", "worn", 8, 5], ["stool", "worn", 10, 5],
		["bed", "worn", 0, 4], ["bed", "worn", 0, 6], ["bed", "worn", 2, 6], ["plant", "honey", 15, 6]]
	for f in start:
		d.furniture.append({"id": d.next_id, "type": f[0], "theme": f[1], "x": f[2], "y": f[3]})
		d.next_id += 1
	return d

func _new_today() -> Dictionary:
	return {"sales": 0, "tips": 0, "served": 0, "delighted": 0, "supplies": 0, "pets": 0, "moment": ""}

func to_save() -> Dictionary:
	var out := {}
	for k in KEEP: out[k] = s[k]
	return out.duplicate(true)

func _place_cats() -> void:
	s.cats = []
	var i := 0
	for id in DB.cats:
		if not s.cat_friend.has(id): s.cat_friend[id] = 0
		var at: Vector2i = [Vector2i(2, 5), Vector2i(6, 5), Vector2i(12, 5)][i % 3]
		s.cats.append({"id": id, "x": at.x + .5, "y": at.y + .5, "path": [], "dir": "right", "moving": false, "act": "sit", "t": 2.0 + i,
			"energy": rng.randf_range(.4, .9), "fun": rng.randf_range(.3, .7), "lonely": rng.randf_range(.3, .7), "lift": 0, "then": {}, "hold": 0.0})
		i += 1

# ---------------------------------------------------------------- grid helpers
func piece_at(c: Vector2i, floor_layer := false) -> Dictionary:
	for f in s.furniture:
		if (DB.furniture[f.type].kind == "rug") == floor_layer and _cells(f.type, int(f.x), int(f.y)).has(c): return f
	return {}
func piece(id: int) -> Dictionary:
	for f in s.furniture: if int(f.id) == id: return f
	return {}
func _cells(type: String, x: int, y: int) -> Array:
	var d: Dictionary = DB.furniture[type]
	var out := []
	for i in int(d.get("w", 1)): for j in int(d.get("h", 1)): out.append(Vector2i(x + i, y + j))
	return out
func _rebuild_grid() -> void:
	grid.fill_solid_region(grid.region, false)
	for st in STATIONS: grid.set_point_solid(STATIONS[st])
	grid.set_point_solid(FRIDGE)
	for f in s.furniture:
		if DB.furniture[f.type].kind != "rug": grid.set_point_solid(Vector2i(int(f.x), int(f.y)))
func inside(c: Vector2i) -> bool: return grid.region.has_point(c)
func is_free(c: Vector2i) -> bool: return inside(c) and not grid.is_point_solid(c)
static func cell(e: Dictionary) -> Vector2i: return Vector2i(int(floor(e.x)), int(floor(e.y)))

## A path that may start or finish on furniture (cats and guests hop onto it).
func _path(a: Vector2i, b: Vector2i) -> Array:
	if not inside(a) or not inside(b): return []
	var sa := grid.is_point_solid(a)
	var sb := grid.is_point_solid(b)
	grid.set_point_solid(a, false); grid.set_point_solid(b, false)
	var out := []
	for p in grid.get_id_path(a, b): out.append([p.x, p.y])
	if sb: grid.set_point_solid(b, true)
	if sa: grid.set_point_solid(a, true)
	return out
func _path_beside(a: Vector2i, target: Vector2i) -> Array:
	var best := []
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var c := target + Vector2i(dx, dy)
			if c == target or not is_free(c): continue
			var p := _path(a, c)
			if not p.is_empty() and (best.is_empty() or p.size() + .3 * absi(dx * dy) < best.size()): best = p
	return best
func seat_table(f: Dictionary) -> Dictionary:
	for d in SIDES:
		var t := piece_at(Vector2i(int(f.x), int(f.y)) + d)
		if not t.is_empty() and DB.furniture[t.type].kind == "table": return t
	return {}
func _random_free() -> Vector2i:
	for i in 40:
		var c := Vector2i(rng.randi_range(0, W - 1), rng.randi_range(2, H - 1))
		if is_free(c) and c != DOOR + Vector2i(0, 1): return c
	return Vector2i(5, 4)
func _scatter_dust(n: int) -> void:
	for i in n:
		var c := _random_free()
		if c.y > 0 and not s.dust.any(func(q): return int(q.x) == c.x and int(q.y) == c.y):
			s.dust.append({"id": s.next_id, "x": c.x, "y": c.y, "k": rng.randi() % 3}); s.next_id += 1

# ---------------------------------------------------------------- actions: the one way in
func dispatch(who: String, a: Dictionary) -> bool:
	var p: Dictionary = s.players[who]
	match a.type:
		"steer":
			p.steer = [a.x, a.y]
			if a.x != 0 or a.y != 0: p.path = []; p.task = {}
		"move":
			var c := Vector2i(clampi(int(a.x), 0, W - 1), clampi(int(a.y), 0, H - 1))
			var path := _path(cell(p), c) if is_free(c) else _path_beside(cell(p), c)
			if path.is_empty(): return false
			p.path = path; p.task = {}
		"interact": return _start_task(p, a)
		"next_day": return _next_day()
		"order": return _order(a.basket, a.rush)
		"place": return _place(a)
		"recolor":
			var f := piece(int(a.id))
			if f.is_empty() or not DB.themes.has(a.theme): return false
			f.theme = a.theme; _decor_points(); event.emit("placed", {})
		"put_away":
			var f := piece(int(a.id))
			if f.is_empty() or DB.furniture[f.type].get("fixed", false): return false
			_lift_occupants(f)
			s.furniture.erase(f); s.storage.append({"type": f.type, "theme": f.theme}); _rebuild_grid(); event.emit("placed", {})
		"sell":
			for i in s.storage.size():
				if s.storage[i].type == a.piece:
					s.storage.remove_at(i); s.money = int(s.money) + int(DB.furniture[a.piece].price); event.emit("cash", {}); return true
			return false
		_: return false
	return true

func _start_task(p: Dictionary, a: Dictionary) -> bool:
	var at := _task_cell(a)  # a tap while busy simply waits its turn
	if at.x < 0: return false
	var path := [] if _near(p, at, a.kind) else _path_beside(cell(p), at)
	if path.is_empty() and not _near(p, at, a.kind): return false
	p.path = path; p.task = a.duplicate()
	if a.kind == "cat": _cat(a.id).hold = 6.0
	return true
func _task_cell(a: Dictionary) -> Vector2i:
	match a.kind:
		"station": return STATIONS[a.id]
		"fridge": return FRIDGE
		"counter": return Vector2i(int(a.id), 2)
		"sign": return Vector2i(15, 0)
		"guest":
			var g := guest(int(a.id))
			if not g.is_empty(): return cell(g)
		"dust":
			for d in s.dust: if int(d.id) == int(a.id): return Vector2i(int(d.x), int(d.y))
		"cat":
			var c := _cat(a.id)
			if not c.is_empty(): return cell(c)
	return Vector2i(-1, -1)
func _near(p: Dictionary, at: Vector2i, kind: String) -> bool:
	var d := Vector2(p.x - at.x - .5, p.y - at.y - .5)
	return maxf(absf(d.x), absf(d.y)) < (1.3 if kind != "sign" else 1.6)
func guest(id: int) -> Dictionary:
	for g in s.guests: if int(g.id) == id: return g
	return {}
func _cat(id: String) -> Dictionary:
	for c in s.cats: if c.id == id: return c
	return {}

func _do_task(p: Dictionary) -> void:
	var a: Dictionary = p.task
	var at := _task_cell(a)
	if at.x < 0: p.task = {}; return
	if not _near(p, at, a.kind):  # cats wander; follow them a little
		p.path = _path_beside(cell(p), at)
		if p.path.is_empty() or a.kind != "cat": p.task = {}
		return
	p.task = {}
	_face(p, at.x + .5 - p.x, at.y + .5 - p.y)
	match a.kind:
		"dust":
			p.busy = float(T.sweep_seconds)
			for d in s.dust.duplicate():
				if Vector2(d.x - at.x, d.y - at.y).length() < 1.6: s.dust.erase(d)
			event.emit("sweep", {"x": at.x + .5, "y": at.y + .5})
			if s.dust.is_empty() and not s.fresh:
				s.fresh = true; event.emit("toast", {"text": "Fresh Start! Sparkling floors mean slightly better tips today."})
		"sign": _use_sign()
		"fridge": event.emit("open_pantry", {})
		"station": _use_station(p, a)
		"counter":
			var i := int(a.id)
			if s.counter[i] != null and p.carry.size() < int(T.carry_limit): p.carry.append(s.counter[i]); s.counter[i] = null
			elif s.counter[i] == null and not p.carry.is_empty(): s.counter[i] = p.carry.pop_back()
			event.emit("cup", {})
		"guest": _use_guest(p, guest(int(a.id)))
		"cat": _pet(p, _cat(a.id))

# ---------------------------------------------------------------- cooking
func recipe_ready(id: String) -> bool:
	var need: Dictionary = DB.recipes[id].needs
	for k in need: if int(s.stock[k]) < int(need[k]): return false
	return s.known.has(id)
func recipes_at(st: String) -> Array:
	return s.known.filter(func(r): return DB.recipes[r].station == st)
func _use_station(p: Dictionary, a: Dictionary) -> void:
	var st: Dictionary = s.stations[a.id]
	if st.ready:
		if p.carry.size() >= int(T.carry_limit): event.emit("toast", {"text": "Your hands are full. Serve someone, or set something on the counter."}); return
		p.carry.append({"item": st.recipe, "flourish": st.flourish})
		s.stations[a.id] = {"recipe": "", "t": 0.0, "ready": false, "flourish": false}
		event.emit("cup", {}); return
	if st.recipe != "":
		if not st.flourish and st.t > .35:
			st.flourish = true; event.emit("flourish", {"station": a.id})
		return
	var options := recipes_at(a.id)
	var pick: String = a.get("recipe", "")
	if pick == "":
		if options.size() > 1: event.emit("choose_recipe", {"station": a.id}); return
		if options.is_empty(): return
		pick = options[0]
	if not recipe_ready(pick):
		event.emit("toast", {"text": "Not enough ingredients for %s. The pantry can help." % DB.recipes[pick].name.to_lower()}); return
	for k in DB.recipes[pick].needs: s.stock[k] = int(s.stock[k]) - int(DB.recipes[pick].needs[k])
	s.stations[a.id] = {"recipe": pick, "t": 0.0, "ready": false, "flourish": false}
	event.emit("brew", {"station": a.id})

# ---------------------------------------------------------------- the day
func _use_sign() -> void:
	match s.phase:
		"prepare":
			s.phase = "open"; s.clock = 0.0; s.next_guest = float(T.first_guest_delay)
			s.guests_left = int(T.first_day_guests) if int(s.day) == 1 else int(T.guests_per_day[int(s.stars) - 1])
			event.emit("opened", {})
		"open":
			s.phase = "closing"
			for g in s.guests:
				if g.state in ["entering", "browsing", "ready"]: _leave(g)
			event.emit("closed", {})
			if s.guests.size() > 0: event.emit("toast", {"text": "Closed for today. The last guests will finish up. Tap the sign again to say goodnight now."})
		"closing": for g in s.guests: _leave(g)

func _end_day() -> void:
	s.phase = "summary"
	if s.today.moment == "": s.today.moment = "The kettle cooled, and three cats watched you lock the door."
	event.emit("day_over", {})

func _next_day() -> bool:
	if s.phase != "summary": return false
	s.day = int(s.day) + 1; s.phase = "prepare"; s.clock = 0.0; s.fresh = false; s.guests = []
	s.today = _new_today(); s.pet_today = {}; s.weather = "rain" if int(s.day) % 3 == 1 else "sun"
	_scatter_dust(rng.randi_range(int(T.daily_dust[0]), int(T.daily_dust[1])))
	if not s.delivery.is_empty():
		_stock_up(s.delivery); s.delivery = {}
		var c := _random_free(); s.boxes = [[c.x, c.y]]
		event.emit("toast", {"text": "Your delivery arrived. The empty box won't stay empty for long."})
	elif int(s.money) < 10 and not s.known.any(func(r): return recipe_ready(r)):
		var basket := {}
		for id in DB.ingredients: basket[id] = 6
		_stock_up(basket); event.emit("toast", {"text": "A basket from Mr. Alder: \"Your grandmother's tab. Don't argue.\""})
	_learn_recipes()
	event.emit("morning", {}); return true

func _learn_recipes() -> void:
	for id in DB.recipes:
		var u: Dictionary = DB.recipes[id].unlock
		if not s.known.has(id) and int(s.day) >= int(u.get("day", 1)) and int(s.stars) >= int(u.get("stars", 1)):
			s.known.append(id)
			if not u.is_empty(): event.emit("recipe", {"id": id})

func basket_cost(basket: Dictionary, rush: bool) -> int:
	var c := 0.0
	for id in basket: c += float(DB.ingredients[id].cost) * int(basket[id])
	return ceili(c * (float(T.corner_shop_markup) if rush else 1.0))
func _order(basket: Dictionary, rush: bool) -> bool:
	for id in basket: if not DB.ingredients.has(id) or int(basket[id]) < 0: return false
	var cost := basket_cost(basket, rush)
	if cost <= 0 or cost > int(s.money) or (rush and int(s.shop_run_day) == int(s.day)): return false
	s.money = int(s.money) - cost; s.today.supplies += cost
	if rush: s.shop_run_day = s.day; _stock_up(basket)
	else: for id in basket: s.delivery[id] = int(s.delivery.get(id, 0)) + int(basket[id])
	event.emit("cash", {}); return true
func _stock_up(b: Dictionary) -> void:
	for id in b: s.stock[id] = int(s.stock[id]) + int(b[id])

# ---------------------------------------------------------------- guests
func visits(who: String) -> int: return int(s.visits.get(who, 0))
func friend_level(who: String) -> int: return _level(visits(who), T.friend_visits)
func cat_level(id: String) -> int: return _level(int(s.cat_friend[id]), T.cat_friend_points)
static func _level(v: int, steps: Array) -> int:
	var l := 0
	for i in steps.size(): if v >= int(steps[i]): l = i
	return l

func _spawn_guest() -> bool:
	if not s.known.any(func(r): return recipe_ready(r)): return false
	var seats := []
	for f in s.furniture:
		if DB.furniture[f.type].kind == "seat" and not seat_table(f).is_empty() and not s.guests.any(func(g): return int(g.seat) == int(f.id)):
			if not _path(DOOR, Vector2i(int(f.x), int(f.y))).is_empty(): seats.append(f)
	if seats.is_empty(): return false
	var pool := []
	for id in DB.guests:
		if s.guests.any(func(g): return g.who == id): continue
		for i in (2 if DB.guests[id].has("walkin") else 3): pool.append(id)
	var who: String = "alder" if int(s.day) == 1 and visits("alder") == 0 and not s.guests.any(func(g): return g.who == "alder") else pool[rng.randi() % pool.size()]
	var seat: Dictionary = seats[rng.randi() % seats.size()]
	var g := {"id": s.next_id, "who": who, "x": DOOR.x + .5, "y": DOOR.y + .4, "path": _path(DOOR, Vector2i(int(seat.x), int(seat.y))), "dir": "down",
		"moving": true, "state": "entering", "t": 0.0, "wait": 0.0, "seat": int(seat.id), "order": [], "got": [], "total": 0, "tip": 0.0, "cats": [], "line": "", "line_t": 0.0}
	s.next_id += 1; s.guests.append(g); event.emit("arrive", {}); return true

func _choose_order(g: Dictionary) -> bool:
	var can: Array = s.known.filter(func(r): return recipe_ready(r))
	if can.is_empty(): return false
	var fav: String = DB.guests[g.who].get("favorite", "")
	var first: String = fav if can.has(fav) and rng.randf() < .75 else can[rng.randi() % can.size()]
	g.order = [first]
	if int(s.day) > 1 and rng.randf() < float(T.second_item_chance):
		var other: Array = can.filter(func(r): return (DB.recipes[r].station == "oven") != (DB.recipes[first].station == "oven"))
		if not other.is_empty(): g.order.append(other[rng.randi() % other.size()])
	return true

func _use_guest(p: Dictionary, g: Dictionary) -> void:
	match g.state:
		"ready":
			if not _choose_order(g):
				_say(g, "I'll just sit a moment, thank you."); g.state = "enjoying"; g.t = 10.0; return
			g.state = "waiting"; g.wait = 0.0
			var lines: Array = DB.guests[g.who].lines
			_say(g, lines[mini(friend_level(g.who), lines.size() - 1)])
			event.emit("ordered", {})
		"waiting":
			var gave := false
			for c in p.carry.duplicate():
				if g.order.has(c.item):
					p.carry.erase(c); g.order.erase(c.item); g.got.append(c.item); gave = true
					g.total += int(DB.recipes[c.item].price)
					if c.flourish: g.tip += float(T.tip_flourish)
					if DB.guests[g.who].get("favorite", "") == c.item: g.tip += float(T.tip_favorite)
			if not gave:
				event.emit("toast", {"text": "%s is waiting for %s." % [DB.guests[g.who].name, " and ".join(g.order.map(func(o): return DB.recipes[o].name.to_lower()))]}); return
			event.emit("served", {"x": g.x, "y": g.y})
			if g.order.is_empty():
				if g.wait < float(T.quick_order_seconds): g.tip += float(T.tip_quick)
				g.state = "enjoying"; g.t = rng.randf_range(T.enjoy_seconds[0], T.enjoy_seconds[1])
		"enjoying": _say(g, ["Mmm.", "This is just right.", "I could stay all day."][rng.randi() % 3])

func _say(g: Dictionary, text: String) -> void: g.line = text; g.line_t = 5.0

func cozy_bonus() -> float:
	var themes := {}; var plants := 0; var lights := 0; var cat_things := 0; var extras := 0
	for f in s.furniture:
		var k: String = DB.furniture[f.type].kind
		if f.theme != "worn" and k != "counter": themes[f.theme] = int(themes.get(f.theme, 0)) + 1
		plants += int(k == "plant"); lights += int(k == "light"); cat_things += int(k == "cat" and f.theme != "worn"); extras += int(k in ["rug", "decor"])
	var n := int(plants >= 2) + int(lights >= 2) + int(cat_things >= 2) + int(extras >= 2) + int(themes.size() >= 3 or themes.values().any(func(v): return v >= 5))
	return minf(n * float(T.cozy_step), float(T.cozy_cap))

func _pay(g: Dictionary) -> void:
	if g.total > 0:
		var seat := piece(int(g.seat)); var rate := float(T.tip_base) + float(g.tip) + friend_level(g.who) * float(T.tip_per_friend_level) + cozy_bonus()
		if not seat.is_empty():
			rate += float(DB.furniture[seat.type].tip); var t := seat_table(seat)
			if not t.is_empty(): rate += float(DB.furniture[t.type].tip)
		if s.fresh: rate += float(T.tip_fresh_start)
		var tip := maxi(1, roundi(g.total * rate))
		s.money = int(s.money) + int(g.total) + tip; s.earned = int(s.earned) + int(g.total) + tip
		s.today.sales += int(g.total); s.today.tips += tip; s.today.served += 1; s.served_total = int(s.served_total) + 1
		if g.cats.size() > 0 or g.wait < float(T.quick_order_seconds): s.today.delighted += 1
		var before := friend_level(g.who); s.visits[g.who] = visits(g.who) + 1
		event.emit("paid", {"x": g.x, "y": g.y, "amount": int(g.total), "tip": tip})
		if friend_level(g.who) > before and not DB.guests[g.who].has("walkin"):
			event.emit("friend", {"text": "%s is now a %s!" % [DB.guests[g.who].name, T.friend_names[friend_level(g.who)]]})
		_petal("happy", minf(100, float(s.petals.happy) + float(T.happy_per_guest)))
		var fr := 0
		for w in DB.guests: if not DB.guests[w].has("walkin"): fr += friend_level(w)
		_petal("friends", minf(100, fr * 2.5))
	_leave(g)
func _leave(g: Dictionary) -> void:
	if g.state == "leaving": return
	g.state = "leaving"; g.path = _path(cell(g), DOOR)

func _tick_guest(g: Dictionary, dt: float) -> void:
	g.line_t = maxf(0, g.line_t - dt)
	match g.state:
		"entering":
			if _step(g, float(T.walk_speed_guest), dt):
				var f := piece(int(g.seat))
				if f.is_empty() or seat_table(f).is_empty(): _leave(g); return
				var t := seat_table(f); _face(g, t.x - f.x, t.y - f.y)
				g.x = f.x + .5; g.y = f.y + .5; g.state = "browsing"; g.t = rng.randf_range(T.browse_seconds[0], T.browse_seconds[1])
		"browsing":
			g.t -= dt
			if g.t <= 0: g.state = "ready"; event.emit("ready", {})
		"waiting": g.wait += dt
		"enjoying":
			g.t -= dt
			if g.t <= 0: _pay(g)
		"leaving":
			if _step(g, float(T.walk_speed_guest), dt): g.state = "gone"

# ---------------------------------------------------------------- stars
func points() -> int:
	var n := 0.0
	for k in s.petals: n += float(s.petals[k])
	return int(n)
func _petal(k: String, v: float) -> void:
	s.petals[k] = maxf(float(s.petals[k]), v)  # best ever: never goes down
	while int(s.stars) < 5 and points() >= int(T.star_points[int(s.stars)]):
		s.stars = int(s.stars) + 1; event.emit("star", {"stars": s.stars}); _learn_recipes()
func _decor_points() -> void:
	var n := cozy_bonus() * 200
	for f in s.furniture: if f.theme != "worn" and not DB.furniture[f.type].get("fixed", false): n += 1.5
	_petal("decor", minf(100, n))

# ---------------------------------------------------------------- decorating
func can_place(type: String, x: int, y: int, ignore := -1) -> bool:
	var d: Dictionary = DB.furniture[type]
	var rug: bool = d.kind == "rug"
	for c in _cells(type, x, y):
		if not inside(c) or (c.y < 2 and c.x < 5) or c == Vector2i(4, 2): return false
		if not rug and (c == DOOR or c == DOOR + Vector2i(0, 1) or c == Vector2i(15, 0)): return false
		var there := piece_at(c, rug)
		if not there.is_empty() and int(there.id) != ignore: return false
	if rug: return true
	# keep every seat, station and door reachable
	var moved := piece(ignore); var old := Vector2i(int(moved.x), int(moved.y)) if not moved.is_empty() else Vector2i(-1, -1)
	if old.x >= 0: grid.set_point_solid(old, false)
	grid.set_point_solid(Vector2i(x, y))
	var ok := _all_reachable(old)
	_rebuild_grid()
	return ok
func _all_reachable(moved_from: Vector2i) -> bool:
	var seen := {DOOR: true}; var todo := [DOOR]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d in SIDES:
			var n: Vector2i = c + d
			if is_free(n) and not seen.has(n): seen[n] = true; todo.append(n)
	var need := [FRIDGE, Vector2i(15, 0) + Vector2i(0, 1)]; need.append_array(STATIONS.values())
	for f in s.furniture:
		var c := Vector2i(int(f.x), int(f.y))
		if DB.furniture[f.type].kind != "rug" and c != moved_from: need.append(c)
	for c in need: if not seen.has(c) and not SIDES.any(func(d): return seen.has(c + d)): return false
	return true

## a: {piece, theme, x, y, id?}. With an id it moves that piece; otherwise it uses storage first, then buys.
func _place(a: Dictionary) -> bool:
	var id := int(a.get("id", -1))
	if not DB.furniture.has(a.piece) or DB.furniture[a.piece].get("fixed", false) or not can_place(a.piece, a.x, a.y, id): return false
	if id >= 0:
		var f := piece(id)
		if f.is_empty(): return false
		if int(f.x) != a.x or int(f.y) != a.y: _lift_occupants(f)
		f.x = a.x; f.y = a.y; f.theme = a.theme
	else:
		var stored := -1
		for i in s.storage.size(): if s.storage[i].type == a.piece: stored = i
		if stored >= 0: s.storage.remove_at(stored)
		else:
			if int(DB.furniture[a.piece].price) > int(s.money): return false
			s.money = int(s.money) - int(DB.furniture[a.piece].price)
		s.furniture.append({"id": s.next_id, "type": a.piece, "theme": a.theme, "x": a.x, "y": a.y}); s.next_id += 1
		for c in s.cats:  # curious cats come to look at anything new
			if float(DB.cats[c.id].weights.explore) >= 1.5: c.then = {"act": "sniff", "x": a.x, "y": a.y}; c.t = minf(c.t, 1.0)
	_rebuild_grid()
	for p in s.players.values(): if not is_free(cell(p)): _nudge(p)
	for c in s.cats: if not is_free(cell(c)) and c.act != "nap": _nudge(c)
	s.dust = s.dust.filter(func(d): return is_free(Vector2i(int(d.x), int(d.y))))
	s.boxes = s.boxes.filter(func(b): return is_free(Vector2i(int(b[0]), int(b[1]))))
	_decor_points(); event.emit("placed", {}); return true
func _nudge(e: Dictionary) -> void:
	for r in range(1, 5):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				var c := cell(e) + Vector2i(dx, dy)
				if is_free(c): e.x = c.x + .5; e.y = c.y + .5; e.path = []; e["lift"] = 0; return
func _lift_occupants(f: Dictionary) -> void:
	for g in s.guests: if int(g.seat) == int(f.id): _say(g, "Oh! I'll be off, then. Lovely as always."); g.state = "enjoying"; g.t = minf(g.t, .5) if not g.got.is_empty() else .5
	for c in s.cats: if cell(c) == Vector2i(int(f.x), int(f.y)): c.act = "sit"; c.t = 1.0; c.lift = 0; _nudge(c)

# ---------------------------------------------------------------- cats
func _pet(p: Dictionary, c: Dictionary) -> void:
	p.busy = float(T.pet_seconds); c.hold = 2.2; c.path = []; c.moving = false; s.today.pets += 1
	var had := int(s.pet_today.get(c.id, 0)); var before := cat_level(c.id)
	if had < int(T.pet_friend_daily_max):
		s.pet_today[c.id] = had + int(T.pet_friend_gain); s.cat_friend[c.id] = int(s.cat_friend[c.id]) + int(T.pet_friend_gain)
	c.lonely = maxf(0, c.lonely - .5); event.emit("pet", {"id": c.id, "x": c.x, "y": c.y})
	if cat_level(c.id) > before: event.emit("friend", {"text": "%s: %s" % [DB.cats[c.id].name, T.cat_friend_names[cat_level(c.id)]]})
	var n := 0.0
	for id in s.cat_friend: n += int(s.cat_friend[id])
	_petal("cats", minf(100, n / 5.0))

func sunbeams() -> Array:
	var shift := int(lerpf(-1.0, 3.0, float(s.clock)))
	return [Vector2i(6 + shift, 1), Vector2i(10 + shift, 1), Vector2i(6 + shift, 2), Vector2i(10 + shift, 2)]

func _tick_cat(c: Dictionary, dt: float) -> void:
	var asleep: bool = c.act == "nap"
	c.energy = clampf(c.energy + dt * (.035 if asleep else -.007), 0, 1)
	c.fun = clampf(c.fun + dt * .011, 0, 1); c.lonely = clampf(c.lonely + dt * .01, 0, 1)
	if c.hold > 0: c.hold -= dt; c.moving = false; return
	if c.act == "walk":
		if _step(c, float(T.walk_speed_cat) * (1.8 if c.then.get("act", "") in ["play", "follow"] else 1.0), dt): _cat_arrive(c)
		return
	c.t -= dt
	if c.act == "play" and s.yarn != null:
		c.fun = maxf(0, c.fun - dt * .15)
		if rng.randf() < dt * .7:  # bat the yarn away and chase it
			var n := _random_free()
			if Vector2(n - cell(c)).length() < 4.5:
				s.yarn = [n.x + .5, n.y + .5]; _cat_go(c, n, "play", 5.0); return
	if c.t <= 0: _cat_decide(c)

func _cat_go(c: Dictionary, to: Vector2i, act: String, secs: float, extra := {}) -> bool:
	var p := _path(cell(c), to)
	if p.is_empty(): return false
	c.path = p; c.act = "walk"; c.lift = 0; c.then = {"act": act, "t": secs}; c.then.merge(extra); return true

func _cat_arrive(c: Dictionary) -> void:
	var th: Dictionary = c.then
	c.act = th.get("act", "sit"); c.t = float(th.get("t", 4.0)); c.lift = int(th.get("lift", 0)); c.then = {}
	if c.act == "visit":
		var g := guest(int(th.guest))
		if not g.is_empty() and g.state in ["browsing", "ready", "waiting", "enjoying"]:
			_face(c, g.x - c.x, 0); c.lonely = maxf(0, c.lonely - .6)
			if not g.cats.has(c.id):
				g.cats.append(c.id); g.tip += float(T.tip_cat_visit) * (1.5 if DB.guests[g.who].get("cat", "") == c.id else 1.0)
				event.emit("cat_visit", {"id": c.id, "x": g.x, "y": g.y})
				if g.line_t <= 0: _say(g, ["Hello, %s!", "Oh, %s, you found me.", "%s! My favorite."][2 if DB.guests[g.who].get("cat", "") == c.id else rng.randi() % 2] % DB.cats[c.id].name)
				s.today.moment = "%s sat with %s while the tea went cold." % [DB.cats[c.id].name, DB.guests[g.who].name if not DB.guests[g.who].has("walkin") else "a new visitor"]
		c.act = "sit"
	elif c.act == "box": s.today.moment = "A box arrived. %s moved in immediately." % DB.cats[c.id].name
	elif c.act == "nap":
		for o in s.cats:
			if o.id != c.id and o.act == "nap" and Vector2(cell(o) - cell(c)).length() < 1.6: s.today.moment = "%s and %s fell asleep in a pile." % [DB.cats[c.id].name, DB.cats[o.id].name]
	elif c.act == "play": s.yarn = [c.x + (.55 if c.dir == "right" else -.55), c.y + .1]
	elif c.act == "sniff": c.act = "sit"; event.emit("curious", {"x": c.x, "y": c.y})

func _taken(at: Vector2i, me: String) -> bool:
	return s.cats.any(func(o): return o.id != me and (cell(o) == at or (o.act == "walk" and not o.path.is_empty() and Vector2i(int(o.path[-1][0]), int(o.path[-1][1])) == at)))

## Score each idea from needs, personality and surroundings, then try the best ones in order.
func _cat_decide(c: Dictionary) -> void:
	if c.then.has("x"):
		var at := Vector2i(int(c.then.x), int(c.then.y)); var p := _path_beside(cell(c), at); c.then = {}
		if not p.is_empty(): _cat_go(c, Vector2i(int(p[-1][0]), int(p[-1][1])), "sniff", 4.0); return
	if c.act == "play": s.yarn = null
	if c.act == "nap" and c.energy > .6:
		c.act = "stretch"; c.t = 1.6; c.lift = 0
		if not is_free(cell(c)): _nudge(c)
		return
	var w: Dictionary = DB.cats[c.id].weights; var me: String = c.id; var ideas := []
	var add := func(kind: String, score: float) -> void: ideas.append([score * rng.randf_range(.6, 1.4), kind])
	add.call("nap", (1.0 - c.energy) * 1.5 * w.nap)
	if s.yarn == null: add.call("play", c.fun * w.play)
	add.call("follow", c.lonely * .8 * w.follow); add.call("explore", .4 * w.explore); add.call("groom", .4); add.call("loaf", .35); add.call("counter", .3 * w.counter)
	if s.boxes.size() > 0: add.call("box", .55 * w.box)
	if w.has("oven"): add.call("oven", .4 * w.oven)
	if s.guests.any(func(g): return g.state in ["browsing", "waiting", "enjoying"]): add.call("visit", (.35 + c.lonely) * w.visit)
	ideas.sort_custom(func(a, b): return a[0] > b[0])
	for idea in ideas:
		match idea[1]:
			"nap":
				var spots := []
				for f in s.furniture:
					if DB.furniture[f.type].get("nap", false): spots.append([Vector2i(int(f.x), int(f.y)), int(DB.furniture[f.type].lift)])
				if s.weather == "sun": for b in sunbeams(): if is_free(b): spots.append([b, 0])
				for o in s.cats:
					if o.id != me and o.act == "nap": for d in SIDES: if is_free(cell(o) + d): spots.append([cell(o) + d, 0])
				spots.shuffle()
				for sp in spots: if not _taken(sp[0], me) and _cat_go(c, sp[0], "nap", rng.randf_range(16, 30), {"lift": sp[1]}): return
			"play":
				var at := _random_free()
				if not _taken(at, me) and _cat_go(c, at, "play", 7.0): s.yarn = [at.x + .5, at.y + .5]; return
			"visit":
				var gs: Array = s.guests.filter(func(g): return g.state in ["browsing", "waiting", "enjoying"]); gs.shuffle()
				gs.sort_custom(func(a, b): return int(a.cats.has(me)) < int(b.cats.has(me)))
				for g in gs:
					for d in [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]:
						var at: Vector2i = cell(g) + d
						if is_free(at) and not _taken(at, me) and _cat_go(c, at, "visit", rng.randf_range(7, 12), {"guest": g.id}): return
			"follow":
				var pl: Dictionary = s.players["1"]; var path := _path_beside(cell(c), cell(pl))
				if not path.is_empty() and _cat_go(c, Vector2i(int(path[-1][0]), int(path[-1][1])), "sit", 3.0): c.lonely = maxf(0, c.lonely - .25); return
			"box":
				var at := Vector2i(int(s.boxes[0][0]), int(s.boxes[0][1]))
				if not _taken(at, me) and _cat_go(c, at, "box", rng.randf_range(14, 24)): return
			"counter":
				var at := Vector2i(rng.randi_range(0, 3), 2)
				if s.counter[at.x] == null and not _taken(at, me) and _cat_go(c, at, "loaf", rng.randf_range(10, 18), {"lift": 19}): return
			"oven": if not _taken(Vector2i(0, 1), me) and _cat_go(c, Vector2i(0, 1), "loaf", rng.randf_range(8, 16)): return
			"explore": 
				var at := _random_free()
				if not _taken(at, me) and _cat_go(c, at, "sit", rng.randf_range(3, 7)): return
			_:
				if c.lift > 0 or not is_free(cell(c)): continue
				c.act = idea[1]; c.t = rng.randf_range(4, 9); return
	c.t = 2.0

# ---------------------------------------------------------------- the clockwork
static func _face(e: Dictionary, dx: float, dy: float) -> void:
	if absf(dx) >= absf(dy) and dx != 0: e.dir = "right" if dx > 0 else "left"
	elif dy != 0: e.dir = "down" if dy > 0 else "up"
## Moves along e.path. Returns true once there is nowhere left to go.
func _step(e: Dictionary, speed: float, dt: float) -> bool:
	var left := speed * dt
	while left > 0 and not e.path.is_empty():
		var to := Vector2(e.path[0][0] + .5, e.path[0][1] + .5); var d := to - Vector2(e.x, e.y); var n := d.length()
		if n > .02: _face(e, d.x, d.y)
		if n <= left: e.x = to.x; e.y = to.y; e.path.pop_front(); left -= n
		else: e.x += d.x / n * left; e.y += d.y / n * left; left = 0
	e.moving = not e.path.is_empty(); return e.path.is_empty()

func _tick_player(p: Dictionary, dt: float) -> void:
	if p.busy > 0: p.busy -= dt; p.moving = false; return
	var v := Vector2(p.steer[0], p.steer[1])
	if v != Vector2.ZERO:
		v = v.normalized() * float(T.walk_speed_player) * dt; _face(p, v.x, v.y)
		if is_free(Vector2i(int(floor(p.x + v.x + signf(v.x) * .2)), int(floor(p.y)))): p.x += v.x
		if is_free(Vector2i(int(floor(p.x)), int(floor(p.y + v.y + signf(v.y) * .2)))): p.y += v.y
		p.moving = true; return
	if _step(p, float(T.walk_speed_player), dt) and not p.task.is_empty(): _do_task(p)

func tick(dt: float) -> void:
	for p in s.players.values(): _tick_player(p, dt)
	for c in s.cats: _tick_cat(c, dt)
	for id in s.stations:
		var st: Dictionary = s.stations[id]
		if st.recipe != "" and not st.ready:
			st.t += dt / float(DB.recipes[st.recipe].seconds)
			if st.t >= 1.0: st.ready = true; event.emit("item_ready", {"station": id})
	for g in s.guests: _tick_guest(g, dt)
	s.guests = s.guests.filter(func(g): return g.state != "gone")
	if s.phase == "open":
		s.clock = minf(1.0, s.clock + dt / float(T.day_seconds)); s.next_guest -= dt
		if s.next_guest <= 0:
			var lull: bool = s.clock >= 1.0 or s.guests_left <= 0
			if _spawn_guest():
				s.guests_left -= 1
				var gap: float = float(T.day_seconds) * .9 / maxf(1, T.first_day_guests if int(s.day) == 1 else T.guests_per_day[int(s.stars) - 1])
				s.next_guest = float(T.lull_guest_gap) if lull else gap * rng.randf_range(.6, 1.4)
			else: s.next_guest = 4.0
	elif s.phase == "closing" and s.guests.is_empty(): _end_day()
