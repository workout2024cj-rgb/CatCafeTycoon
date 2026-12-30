extends Node
## Lets the bot play the real scene and saves pictures. Needs a display:
## xvfb-run godot --rendering-driver opengl3 res://tests/show.tscn -- /absolute/output/folder
var out := OS.get_cmdline_user_args()[0]
func _ready() -> void:
	var size := OS.get_cmdline_user_args()[1].split("x") if OS.get_cmdline_user_args().size() > 1 else PackedStringArray(["1280", "720"])
	get_window().size = Vector2i(int(size[0]), int(size[1]))
	var m = load("res://scripts/main.gd").new(); add_child(m); await get_tree().process_frame
	m.hud.close(); m._begin(true); m.set_process(false)
	var bot = load("res://tests/bot.gd").new(); var c: Cafe = m.cafe; var acts := {}; c.rng.seed = 5
	bot._drive(c, func(): return c.s.dust.is_empty(), 100, acts); c.dispatch("1", {"type": "interact", "kind": "sign", "id": 0})
	bot._drive(c, func(): return c.s.phase == "open" and c.s.clock > .3 and c.s.guests.any(func(g): return g.state == "waiting"), 200, acts)
	m._hints(); await _shot("b1_serving")
	bot._drive(c, func(): return c.s.clock >= 1.0, 300, acts); c.dispatch("1", {"type": "interact", "kind": "sign", "id": 0}); bot._drive(c, func(): return c.s.phase == "summary", 100, acts)
	await _shot("b2_summary"); m.hud.close(); c.dispatch("1", {"type": "order", "basket": {"beans": 20, "milk": 20, "tea": 10, "flour": 20, "sugar": 20, "butter": 20, "cocoa": 10}, "rush": false}); c.dispatch("1", {"type": "next_day"})
	c.s.money = 1320
	for q in [["chair", 6, 3, 6], ["chair", 8, 3, 7], ["bistro", 7, 3, 5], ["rug", 6, 4, -1], ["lamp", 5, 3, -1], ["lamp", 13, 5, -1], ["tower", 15, 4, -1], ["bookshelf", 8, 0, -1], ["plant", 5, 0, -1], ["plant", 11, 0, -1], ["post", 1, 4, -1], ["bed", 3, 6, -1]]:
		if q[3] >= 0: c.dispatch("1", {"type": "put_away", "id": q[3]})
	for q in [["chair", 6, 3], ["chair", 8, 3], ["bistro", 7, 3], ["rug", 6, 4], ["lamp", 5, 3], ["lamp", 13, 5], ["tower", 14, 4], ["bookshelf", 8, 0], ["plant", 5, 0], ["plant", 11, 0], ["post", 1, 4], ["bed", 3, 6]]:
		print(q, c.dispatch("1", {"type": "place", "piece": q[0], "theme": "strawberry" if q[1] % 2 else "lavender", "x": q[1], "y": q[2]}))
	m._decor("start", ""); m._decor("pick", "lamp"); await _shot("b3_decor"); m._decor("done", "")
	bot._drive(c, func(): return c.s.dust.is_empty(), 60, acts); c.dispatch("1", {"type": "interact", "kind": "sign", "id": 0})
	bot._drive(c, func(): return c.s.clock > .35 and c.s.guests.size() > 1, 200, acts); await _shot("b4_day2")
	bot._drive(c, func(): return c.s.clock > .93 and c.s.guests.any(func(g): return g.state in ["enjoying", "waiting"]), 300, acts); await _shot("b5_evening")
	m.hud.show_friends(true); await _shot("b6_cats"); m.hud.show_friends(false); await _shot("b7_guests"); m.hud.show_menu(); await _shot("b8_menu"); m.hud.show_pantry(); await _shot("b9_pantry"); m.hud.show_recipe_choice("coffee"); await _shot("b10_choice")
	get_tree().quit()
func _shot(n: String) -> void:
	get_child(0).world.bits.clear()
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + n + ".png")
