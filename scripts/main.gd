extends Node
## Joins the pieces: input -> Cafe.dispatch -> events -> picture, sound and panels. Also saves.
const SAVE := "user://cafe.json"
const ME := "1"
var cafe: Cafe
var world := World.new()
var hud := Hud.new()
var playing := false
var _saved := {}
var _autosave := 0.0

func _ready() -> void:
	add_child(world); add_child(hud)
	_saved = _load()
	_start_cafe(_saved)
	hud.tips_on = not _saved.has("tips") or _saved.tips
	Sfx.on = _saved.get("sound", true)
	hud.act.connect(_act); hud.decor.connect(_decor); hud.begin.connect(_begin); world.tapped.connect(_act); world.decor_tapped.connect(_decor_tap)
	get_viewport().size_changed.connect(_fit); _fit()
	hud.show_title(not _saved.is_empty())

func _start_cafe(saved: Dictionary) -> void:
	cafe = Cafe.new(saved); cafe.event.connect(_on_event); world.cafe = cafe; hud.cafe = cafe; hud._shown_money = -1

func _begin(fresh: bool) -> void:
	Sfx.start(); Sfx.play("door")
	if fresh: _start_cafe({}); _save()
	playing = true; hud.show_game(true); _fit()

func _fit() -> void:
	var tall := get_window().size.y / maxf(1.0, DisplayServer.screen_get_scale())
	var zoom := 1.2 if tall < 500 else 1.0  # bigger words and buttons on phones
	if get_window().content_scale_factor != zoom: get_window().content_scale_factor = zoom
	var v := get_viewport().get_visible_rect().size
	if v.y > v.x and playing: hud.toast("Turn your phone sideways for a bigger cafe.")
	if world.decor: world.fit(Rect2(6, 66, v.x - 12, v.y - 292))
	elif v.x / v.y > 1.95: world.fit(Rect2(112, 4, v.x - 224, v.y - 8))
	else: world.fit(Rect2(6, 4, v.x - 122, v.y - 8))

func _process(dt: float) -> void:
	dt = minf(dt, .1)
	cafe.tick(dt)
	if not playing: return
	var steer := Vector2.ZERO
	if not hud.is_busy() and not world.decor:
		steer = Vector2(float(_key(KEY_D, KEY_RIGHT)) - float(_key(KEY_A, KEY_LEFT)), float(_key(KEY_S, KEY_DOWN)) - float(_key(KEY_W, KEY_UP)))
	cafe.dispatch(ME, {"type": "steer", "x": steer.x, "y": steer.y})
	_hints()
	_autosave += dt
	if _autosave > 15: _save()
func _key(a: Key, b: Key) -> bool: return Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b)

func _act(a: Dictionary) -> void:
	if not playing: return
	if a.type == "order":
		if cafe.dispatch(ME, a): hud.toast("Bought and shelved." if a.rush else "Ordered. It arrives tomorrow morning.", "in_milk"); _save()
		if cafe.s.phase == "summary": hud.show_summary.call_deferred()
		return
	if cafe.s.phase == "summary" and a.type != "next_day": return
	cafe.dispatch(ME, a)

func _on_event(kind: String, d: Dictionary) -> void:
	if not playing: return
	match kind:
		"toast": hud.toast(d.text)
		"sweep": Sfx.play("sweep"); world.float_up("sparkle", d.x, d.y + .8, 4)
		"opened": Sfx.play("ding"); hud.toast("Open! Someone will be along in a moment.")
		"closed": Sfx.play("ding", .8)
		"arrive": Sfx.play("door")
		"ready": Sfx.play("pop", 1.2)
		"ordered", "cup": Sfx.play("cup")
		"brew": Sfx.play("pour")
		"flourish": Sfx.play("ding", 1.25); hud.toast("A little flourish! They'll love it.", "sparkle")
		"item_ready": Sfx.play("ding")
		"choose_recipe": hud.show_recipe_choice(d.station)
		"open_pantry": hud.show_pantry()
		"served": Sfx.play("cup", .9); world.float_up("heart", d.x, d.y)
		"paid":
			Sfx.play("cash"); world.float_up("bill", d.x, d.y - .5); world.words("+" + Hud.cash(d.amount), d.x, d.y - .9); world.float_up("paw", d.x, d.y, 3); world.words("tip +" + Hud.cash(d.tip), d.x, d.y, Color("b8485f"), 5)
		"pet":
			Sfx.play("purr", DB.cats[d.id].voice, -3)
			if randf() < .5: Sfx.play("meow%d" % (randi() % 3), DB.cats[d.id].voice, -12)
			world.float_up("heart", d.x, d.y, 3)
		"cat_visit": world.float_up("heart", d.x, d.y, 2); Sfx.play("meow1", DB.cats[d.id].voice, -14)
		"curious": world.float_up("sparkle", d.x, d.y, 1)
		"friend": Sfx.play("star"); hud.toast(d.text, "heart"); _save()
		"star": Sfx.play("star"); hud.toast("%d stars! More guests will hear about your cafe." % int(d.stars), "star"); _save()
		"recipe": Sfx.play("star"); hud.toast("New recipe: %s!" % DB.recipes[d.id].name, "it_" + d.id)
		"placed": Sfx.play("place"); _save()
		"cash": Sfx.play("cash")
		"day_over": hud.show_summary(); _save()
		"morning": Sfx.play("door", .9); _save()

# ------------------------------------------------------------ Grandma's notes
func _hints() -> void:
	var s := cafe.s; var p: Dictionary = s.players[ME]; var text := ""; var hot := ""
	if int(s.day) <= 2 and hud.tips_on:
		if s.phase == "prepare":
			if s.dust.size() > 0 and (int(s.day) == 1): text = "Tap the dust to sweep it up. Skip it if you like!"; hot = "dust"
			else: text = "When you're ready, tap the sign by the door to open."; hot = "sign"
		elif s.phase == "open":
			var ready: Array = s.guests.filter(func(g): return g.state == "ready"); var waiting: Array = s.guests.filter(func(g): return g.state == "waiting")
			if not waiting.is_empty():
				var want := []
				for g in waiting: want.append_array(g.order)
				var have: Array = p.carry.filter(func(c): return want.has(c.item))
				if not have.is_empty(): text = "Now tap the guest to serve them."; hot = "guest"
				else:
					var st: String = DB.recipes[want[0]].station; var k: Dictionary = s.stations[st]
					if k.ready: text = "It's ready! Tap it to pick it up."
					elif k.recipe != "": text = "Tap it once more while it sparkles for a flourish and a bigger tip."
					else: text = "They'd like %s. Tap the %s." % [DB.recipes[want[0]].name.to_lower(), {"coffee": "coffee machine", "tea": "teapot", "stove": "stove", "oven": "oven"}[st]]
					hot = st
			elif not ready.is_empty(): text = "Someone's ready to order. Tap them."; hot = "guest"
			elif s.clock >= 1.0 or (int(s.day) == 1 and s.guests_left <= 0): text = "Evening already. Tap the sign to close, or stay a while."; hot = "sign"
			else: text = "A quiet moment. The cats like to be petted."
		elif s.phase == "closing": text = "Last guests. Tap the sign again to say goodnight now."
	elif s.phase == "open" and s.clock >= 1.0: text = "Evening already. Close whenever you like. No hurry."
	elif s.phase == "prepare" and not s.known.any(func(r): return cafe.recipe_ready(r)): text = "The shelves are bare. The pantry has a corner shop button."
	world.hot = hot if hud.tips_on else ""; hud.hint(text)

# ------------------------------------------------------------ decorating
func _decor(what: String, arg: String) -> void:
	var g := world.ghost
	match what:
		"start": world.decor = true; world.ghost = {}; hud.open_decor(); _fit()
		"done": world.decor = false; world.ghost = {}; hud.close_decor(); _fit()
		"cancel": world.ghost = {}
		"pick":
			var at := Vector2i(int(g.x), int(g.y)) if not g.is_empty() else Vector2i(7, 4)
			var best := Vector2i(-1, -1); var bd := 999.0
			for x in Cafe.W: for y in Cafe.H: if Vector2(at - Vector2i(x, y)).length() < bd and cafe.can_place(arg, x, y): best = Vector2i(x, y); bd = Vector2(at - best).length()
			if best.x < 0: best = at
			world.ghost = {"piece": arg, "theme": g.get("theme", "strawberry") if g.get("theme", "") != "worn" else "strawberry", "x": best.x, "y": best.y, "id": -1}
		"theme":
			g.theme = arg
			if DB.furniture[g.piece].get("fixed", false): cafe.dispatch(ME, {"type": "recolor", "id": g.id, "theme": arg}); world.ghost = {}
		"place":
			if cafe.dispatch(ME, {"type": "place", "piece": g.piece, "theme": g.theme, "x": int(g.x), "y": int(g.y), "id": g.id}): world.ghost = {}
		"store": cafe.dispatch(ME, {"type": "put_away", "id": g.id}); world.ghost = {}
		"sell": cafe.dispatch(ME, {"type": "sell", "piece": g.piece}); world.ghost = {}
	_check_ghost()
func _decor_tap(c: Vector2i) -> void:
	if not cafe.inside(c): return
	if world.ghost.is_empty():
		var f := cafe.piece_at(c)
		if f.is_empty(): f = cafe.piece_at(c, true)
		if not f.is_empty(): world.ghost = {"piece": f.type, "theme": f.theme, "x": int(f.x), "y": int(f.y), "id": int(f.id)}
	elif not DB.furniture[world.ghost.piece].get("fixed", false): world.ghost.x = c.x; world.ghost.y = c.y
	_check_ghost()
func _check_ghost() -> void:
	var g := world.ghost
	if not g.is_empty(): g.ok = cafe.can_place(g.piece, int(g.x), int(g.y), int(g.id)) or DB.furniture[g.piece].get("fixed", false)
	hud.decor_tools(g)

# ------------------------------------------------------------ saving (in the player's own browser)
func _save() -> void:
	_autosave = 0
	var d := cafe.to_save(); d.tips = hud.tips_on; d.sound = Sfx.on
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(d))
func _load() -> Dictionary:
	if not FileAccess.file_exists(SAVE): return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	return d if d is Dictionary else {}
