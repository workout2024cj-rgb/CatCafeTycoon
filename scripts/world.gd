class_name World
extends Node2D
## Draws the cafe and turns taps into requests. It reads the state but never changes it.
signal tapped(action: Dictionary)
signal decor_tapped(cell: Vector2i)

const TILE := 24
const ORIGIN := Vector2(8, 60)
const SIZE := Vector2(400, 236)
const LINE := Color("5a3a3c")
const CAT := {"walk": [0, 1, 0, 2], "nap": [6, 7], "sit": [3, 4], "loaf": [8], "groom": [9, 10], "play": [11, 12], "stretch": [13], "box": [3, 4]}
var cafe: Cafe
var time := 0.0
var bits := []          # floating hearts, bills, words
var decor := false
var ghost := {}         # {piece, theme, x, y, id, ok}
var hot := ""           # what the current hint points at
var font: Font = load("res://assets/fonts/Jersey15.ttf")
var _tint := CanvasModulate.new()
var _glow := Node2D.new()
var _hold := false
var _hold_t := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_tint); add_child(_glow)
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = m; _glow.draw.connect(_draw_glow); _glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func fit(area: Rect2) -> void:
	var k := minf(area.size.x / SIZE.x, area.size.y / SIZE.y)
	scale = Vector2(k, k); position = (area.position + (area.size - SIZE * k) / 2).round()

func px(x: float, y: float) -> Vector2: return ORIGIN + Vector2(x, y) * TILE

# ------------------------------------------------------------ input
func _unhandled_input(e: InputEvent) -> void:
	if cafe == null: return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if not e.pressed: _hold = false; return
		var m: Vector2 = (e.position - position) / scale.x
		var c := Vector2i(((m - ORIGIN) / TILE).floor())
		if decor:
			decor_tapped.emit(c); return
		var hit := _hit(m)
		if hit.is_empty():
			_hold = true; _hold_t = .25
			if c.y >= 0 and c.y < Cafe.H: tapped.emit({"type": "move", "x": c.x, "y": c.y}); bits.append({"tex": "paw", "p": m, "v": Vector2.ZERO, "t": .5, "life": .5})
		else: tapped.emit(hit)

func _hit(m: Vector2) -> Dictionary:
	var s := cafe.s
	var busy_guest := {}; var idle_guest := {}
	for g in s.guests:
		var p := px(g.x, g.y) + Vector2(0, 8)
		if Rect2(p.x - 15, p.y - 40, 30, 44).has_point(m) or (g.state in ["ready", "waiting"] and Rect2(p.x - 24, p.y - 66, 48, 30).has_point(m)):
			if g.state in ["ready", "waiting"]: busy_guest = g
			elif g.state == "enjoying": idle_guest = g
	if not busy_guest.is_empty(): return {"type": "interact", "kind": "guest", "id": busy_guest.id}
	for c in s.cats:
		var p := px(c.x, c.y) + Vector2(0, 8 - c.lift)
		if Rect2(p.x - 16, p.y - 26, 32, 30).has_point(m): return {"type": "interact", "kind": "cat", "id": c.id}
	if not idle_guest.is_empty(): return {"type": "interact", "kind": "guest", "id": idle_guest.id}
	if Rect2(344, 14, 52, 46).has_point(m) or Rect2(368, 60, 24, 24).has_point(m): return {"type": "interact", "kind": "sign", "id": 0}
	for id in Cafe.STATIONS:
		if Rect2(8 + Cafe.STATIONS[id].x * TILE, 40, TILE, 44).has_point(m): return {"type": "interact", "kind": "station", "id": id}
	if Rect2(8 + 4 * TILE, 40, TILE, 44).has_point(m): return {"type": "interact", "kind": "fridge", "id": 0}
	for i in 4:
		if Rect2(8 + i * TILE, 60 + 40, TILE, 32).has_point(m): return {"type": "interact", "kind": "counter", "id": i}
	var best := {}; var bd := 20.0
	for d in s.dust:
		var n := (px(d.x + .5, d.y + .5) - m).length()
		if n < bd: bd = n; best = {"type": "interact", "kind": "dust", "id": d.id}
	return best

func _process(dt: float) -> void:
	time += dt
	if cafe == null: return
	if _hold and not decor:
		_hold_t -= dt
		if _hold_t <= 0:
			_hold_t = .18
			var c := Vector2i((((get_viewport().get_mouse_position() - position) / scale.x - ORIGIN) / TILE).floor())
			if cafe.is_free(c) and Vector2(c - Cafe.cell(cafe.s.players["1"])).length() >= 1: tapped.emit({"type": "move", "x": c.x, "y": c.y})
	for b in bits: b.t -= dt; b.p += b.v * dt
	bits = bits.filter(func(b): return b.t > 0)
	_tint.color = _daylight(); queue_redraw(); _glow.queue_redraw()

func evening() -> float:
	if cafe.s.phase in ["closing", "summary"]: return 1.0
	return clampf((float(cafe.s.clock) - .55) / .45, 0, 1)
func _daylight() -> Color:
	var c := Color("fff3ea").lerp(Color.WHITE, clampf(float(cafe.s.clock) * 4, 0, 1))
	if cafe.s.weather == "rain": c = c.lerp(Color("dfdcf0"), .5)
	return c.lerp(Color("ffd9b8"), smoothstep(0, .5, evening()) * .8).lerp(Color("b79bc4"), smoothstep(.45, 1, evening()) * .75)

# ------------------------------------------------------------ effects
func float_up(tex: String, x: float, y: float, n := 1) -> void:
	for i in n: bits.append({"tex": tex, "p": px(x, y) + Vector2(randf_range(-10, 10), -26 - i * 5), "v": Vector2(randf_range(-4, 4), -13), "t": 1.5 + i * .15, "life": 1.5})
func words(text: String, x: float, y: float, col := Color("4f7a52"), dy := 0.0) -> void:
	bits.append({"text": text, "col": col, "p": px(x, y) + Vector2(0, -34 + dy), "v": Vector2(0, -11), "t": 1.9, "life": 1.9})

# ------------------------------------------------------------ drawing
func _spr(n: String, feet: Vector2, col := Color.WHITE) -> void:
	var t: Texture2D = DB.tex(n); draw_texture(t, (feet - Vector2(t.get_width() / 2.0, t.get_height())).round(), col)
func _frame(n: String, i: int, w: int, feet: Vector2, flip := false, crop := 0) -> void:
	var t: Texture2D = DB.tex(n); var h := t.get_height() - crop
	var r := Rect2((feet - Vector2(w / 2.0, h)).round(), Vector2(-w if flip else w, h))
	draw_texture_rect_region(t, r, Rect2(i * w, 0, w, h))
func _write(text: String, at: Vector2, size: int, col: Color, box := false) -> void:
	var k := 1.0 / scale.x; var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := clampf(at.x, wide * k / 2 + 6, SIZE.x - wide * k / 2 - 6)
	draw_set_transform(Vector2(x, at.y), 0, Vector2(k, k))
	if box:
		var r := Rect2(-wide / 2 - 14, -size - 4, wide + 28, size + 18)
		var st := StyleBoxFlat.new(); st.bg_color = Color("fffaf0"); st.border_color = LINE; st.set_border_width_all(3); st.set_corner_radius_all(12); draw_style_box(st, r)
	else: draw_string_outline(font, Vector2(-wide / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 9, Color("fffaf0"))
	draw_string(font, Vector2(-wide / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if cafe == null: return
	var s := cafe.s
	_draw_windows(s)
	draw_texture(DB.tex("room"), Vector2.ZERO)
	_spr("sign_open" if s.phase == "open" else "sign_closed", Vector2(371 + (sin(time * 9) * 1.5 if s.phase == "open" and s.clock >= 1.0 else 0.0), 42))
	if s.weather == "sun" and evening() < .8:
		for bx in [6, 10]:
			var shift := lerpf(-1.0, 3.0, float(s.clock)) * TILE; var a := px(bx - .3, 0); var col := Color(1, .95, .7, .20 * (1 - evening()))
			draw_colored_polygon([a, a + Vector2(38, 0), a + Vector2(42 + shift, 74), a + Vector2(-6 + shift, 74)], col)
	var list := []  # [sort_y, callable]
	for f in s.furniture:
		if decor and int(ghost.get("id", -2)) == int(f.id): continue
		if DB.furniture[f.type].kind == "rug": _spr("rug_" + f.theme, px(f.x + 1.5, f.y + 2))
		else: list.append([f.y + 1.0 - (.62 if DB.furniture[f.type].kind == "seat" else .4 if f.type == "bed" else 0.0), _draw_piece.bind(f)])
	for d in s.dust: draw_texture(DB.tex("dust%d" % int(d.k)), px(d.x, d.y) + Vector2(1, 5))
	for b in s.boxes: list.append([b[1] + .1, _spr.bind("box", px(b[0] + .5, b[1] + 1) - Vector2(0, 2))])
	for id in Cafe.STATIONS: list.append([.95, _draw_station.bind(id)])
	list.append([.95, _spr.bind("st_fridge", px(4.5, 1))])
	if s.yarn != null: list.append([s.yarn[1], _spr.bind("yarn", px(s.yarn[0], s.yarn[1]) + Vector2(sin(time * 7) * 2, 9))])
	for c in s.cats: list.append([c.y + (.6 if c.lift > 0 else .05), _draw_cat.bind(c)])
	for g in s.guests: list.append([g.y, _draw_guest.bind(g)])
	for p in s.players.values(): list.append([p.y, _draw_player.bind(p)])
	list.sort_custom(func(a, b): return a[0] < b[0])
	for i in list: i[1].call()
	for g in s.guests: _draw_bubble(g)
	_draw_hint()
	if decor: _draw_decor()
	for b in bits:
		var a := clampf(b.t / b.life * 2, 0, 1)
		if b.has("tex"):
			var size := DB.tex(b.tex).get_size() * (.6 if b.tex == "bill" else 1.0)
			draw_texture_rect(DB.tex(b.tex), Rect2((b.p - size / 2).round(), size), false, Color(1, 1, 1, a))
		else: var col: Color = b.col; col.a = a; _write(b.text, b.p, 30, col)

func _draw_windows(s: Dictionary) -> void:
	var sky := Color("bfe3ee") if s.weather == "sun" else Color("a9b4cc")
	sky = sky.lerp(Color("f6b79a"), smoothstep(0, .5, evening())).lerp(Color("5f5486"), smoothstep(.5, 1, evening()))
	for x in [142, 238]:
		draw_rect(Rect2(x, 11, 44, 26), sky)
		draw_rect(Rect2(x, 29, 44, 8), Color("9cbf86").lerp(Color("5c5a78"), smoothstep(.3, 1, evening())))
		for i in 3: draw_circle(Vector2(x + 6 + i * 15, 30), 5 + i % 2, Color("84ad72").lerp(Color("4e4d6b"), smoothstep(.3, 1, evening())))
		if s.weather == "rain":
			for i in 14:
				var rx := fmod(i * 17.3, 42.0); var ry := fmod(time * 46 + i * 9.7, 24.0)
				draw_line(Vector2(x + 1 + rx, 12 + ry), Vector2(x + rx, 15 + ry), Color(1, 1, 1, .5))
		else:
			var cx := fmod(time * 1.5 + x, 60.0) - 14
			for q in [[0, 0, 4], [5, -1, 5], [10, 0, 4]]: 
				var at := Vector2(cx + q[0], 18 + q[1])
				if at.x > 4 and at.x < 39: draw_circle(at + Vector2(x, 0), q[2], Color(1, 1, 1, .7))

func _draw_piece(f: Dictionary) -> void:
	var feet := px(f.x + .5, f.y + 1) - Vector2(0, 1)
	if f.type == "plant": draw_set_transform(feet, sin(time * 1.1 + f.x) * .025); _spr("plant_" + f.theme, Vector2.ZERO); draw_set_transform(Vector2.ZERO)
	else: _spr(f.type + "_" + f.theme, feet)
	if f.type == "counter" and cafe.s.counter[int(f.x)] != null: _spr("it_" + cafe.s.counter[int(f.x)].item, feet - Vector2(0, 20))
	if DB.furniture[f.type].kind == "table":
		for g in cafe.s.guests:
			var d := Vector2(g.x - f.x - .5, g.y - f.y - .5)
			if g.got.size() > 0 and g.state in ["waiting", "enjoying"] and absf(d.length() - 1.0) < .1:
				var i := 0
				for it in g.got:
					var at := feet + Vector2(d.x * 7 + i * 5, -11 + d.y * 3 + i * 2); _spr("it_" + it, at); _steam(it, at - Vector2(2, 14)); i += 1

func _steam(item: String, at: Vector2) -> void:
	if DB.recipes[item].station == "oven": return
	for i in 2:
		var k := fmod(time * .6 + i * .5, 1.0)
		draw_circle(at + Vector2(sin(time * 3 + i * 2) * 1.5 + i * 2, -k * 9), 1.2 + k, Color(1, 1, 1, .5 * (1 - k)))

func _draw_station(id: String) -> void:
	var st: Dictionary = cafe.s.stations[id]; var at := px(Cafe.STATIONS[id].x + .5, 1)
	var wob := sin(time * 40) * .5 if st.recipe != "" and not st.ready else 0.0
	_spr("st_" + id, at + Vector2(wob, 0))
	if st.recipe == "": return
	if st.ready:
		var up := at + Vector2(0, -38 + sin(time * 4) * 1.5); _spr("bubble", up); _spr("it_" + st.recipe, up - Vector2(-1, 5))
		if st.flourish: draw_texture(DB.tex("sparkle"), up + Vector2(5, -24))
	else:
		var c := at + Vector2(0, -50); draw_circle(c, 8, Color("fffaf0")); draw_arc(c, 6, -PI / 2, -PI / 2 + TAU * minf(st.t, 1), 24, Color("e58f9f"), 3); draw_arc(c, 8, 0, TAU, 24, LINE, 1)
		if st.flourish: draw_texture(DB.tex("heart"), c - Vector2(6, 6))
		elif st.t > .35: draw_texture(DB.tex("sparkle"), c - Vector2(4.5, 4.5) * (1 + .15 * sin(time * 10)))
		if id != "oven": _steam(st.recipe, at - Vector2(0, 36))

func _person(sprite: String, e: Dictionary, feet: Vector2, crop := 0) -> void:
	var row: int = {"down": 0, "up": 3, "right": 6, "left": 6}[e.dir]
	_frame(sprite, row + ([1, 0, 2, 0][int(time * 9) % 4] if e.moving else 0), 24, feet, e.dir == "left", crop)
func _draw_player(p: Dictionary) -> void:
	var feet := px(p.x, p.y) + Vector2(0, 9); draw_texture(DB.tex("shadow"), feet - Vector2(12, 6))
	var side := {"down": Vector2(0, -4), "up": Vector2(0, -9), "right": Vector2(9, -5), "left": Vector2(-9, -5)}
	if p.dir == "up": _carry(p, feet + side.up)
	_person("p_player", p, feet)
	if p.dir != "up": _carry(p, feet + side[p.dir])
	if p.busy > 0 and p.busy <= DB.tuning.sweep_seconds and p.carry.is_empty():
		draw_set_transform(feet + Vector2(10, 0), sin(time * 22) * .4); _spr("broom", Vector2.ZERO); draw_set_transform(Vector2.ZERO)
func _carry(p: Dictionary, at: Vector2) -> void:
	for i in p.carry.size(): _spr("it_" + p.carry[i].item, at + Vector2(i * 12 - (p.carry.size() - 1) * 6, 0)); _steam(p.carry[i].item, at + Vector2(i * 12 - 6, -15))

func _draw_guest(g: Dictionary) -> void:
	var seated: bool = g.state in ["browsing", "ready", "waiting", "enjoying"]; var feet := px(g.x, g.y) + Vector2(0, 9)
	if not seated: draw_texture(DB.tex("shadow"), feet - Vector2(12, 6))
	g = g.duplicate() if seated else g
	if seated: g.moving = false
	_person(DB.guests[g.who].sprite, g, feet - Vector2(0, 9 if seated else 0) + Vector2(0, sin(time * 2 + float(g.id)) * .5 if seated else 0.0), 5 if seated else 0)
func _draw_bubble(g: Dictionary) -> void:
	var top := px(g.x, g.y) + Vector2(0, -34); var bob := sin(time * 3.5 + float(g.id)) * 1.2
	if g.state == "ready": _spr("bubble", top + Vector2(0, bob)); _spr("bang", top + Vector2(0, bob - 7))
	elif g.state == "waiting":
		for i in g.order.size():
			var at := top + Vector2(i * 24 - (g.order.size() - 1) * 12, bob); _spr("bubble", at); _spr("it_" + g.order[i], at - Vector2(-1, 5))
	if g.line_t > 0: _write(g.line, top + Vector2(0, -28 if g.state in ["ready", "waiting"] else -4), 21, LINE, true)

func _draw_cat(c: Dictionary) -> void:
	var feet := px(c.x, c.y) + Vector2(-3 if c.lift > 30 else 0, 10 - c.lift)
	var act: String = c.act if CAT.has(c.act) else "sit"
	if c.hold > 0 and act == "walk": act = "sit"
	var fr: Array = CAT[act]; var speed := 8.0 if act == "walk" else 1.1 if act == "nap" else 3.0 if act in ["groom", "play"] else .9
	var i: int = fr[int(time * speed + hash(c.id) % 7) % fr.size()]
	if act in ["sit", "box"] and fmod(time + hash(c.id) % 5, 4.3) < .15: i = 5
	if c.lift == 0 and act != "box": draw_texture(DB.tex("shadow"), feet - Vector2(12, 6))
	if act == "box": feet.y -= 6
	_frame("c_" + c.id, i, 30, feet, c.dir == "left")
	if act == "box":
		var t: Texture2D = DB.tex("box"); draw_texture_rect_region(t, Rect2((feet + Vector2(-13, -7)).round(), Vector2(26, 12)), Rect2(0, 12, 26, 12))
	if act == "nap":
		var k := fmod(time * .45 + hash(c.id) % 3, 1.0); _write("z", feet + Vector2(10 + k * 4, -14 - k * 9), 22, Color(.6, .5, .75, 1 - k))

func _draw_hint() -> void:
	if hot == "" or decor: return
	var at := Vector2.INF
	if hot == "sign": at = Vector2(371, 18)
	elif hot == "dust" and cafe.s.dust.size() > 0: at = px(cafe.s.dust[0].x + .5, cafe.s.dust[0].y + .2)
	elif Cafe.STATIONS.has(hot): at = px(Cafe.STATIONS[hot].x + .5, -.7)
	elif hot == "guest":
		for g in cafe.s.guests: if g.state in ["ready", "waiting"]: at = px(g.x, g.y - 2.3)
	if at == Vector2.INF: return
	at.y -= 4 + absf(sin(time * 4)) * 5
	draw_colored_polygon([at, at + Vector2(-8, -10), at + Vector2(8, -10)], LINE); draw_colored_polygon([at + Vector2(0, -2), at + Vector2(-5.5, -8.5), at + Vector2(5.5, -8.5)], Color("f7cf6b"))

func _draw_decor() -> void:
	for x in Cafe.W + 1: draw_line(px(x, 0), px(x, Cafe.H), Color(1, 1, 1, .22))
	for y in Cafe.H + 1: draw_line(px(0, y), px(Cafe.W, y), Color(1, 1, 1, .22))
	if ghost.is_empty(): return
	var d: Dictionary = DB.furniture[ghost.piece]; var w := int(d.get("w", 1)); var h := int(d.get("h", 1))
	draw_rect(Rect2(px(ghost.x, ghost.y), Vector2(w, h) * TILE), Color(.55, .8, .5, .5) if ghost.ok else Color(.95, .5, .5, .5))
	_spr(ghost.piece + "_" + ghost.theme, px(ghost.x + w / 2.0, ghost.y + h) - Vector2(0, 1), Color(1, 1, 1, .8 + .15 * sin(time * 5)))

func _draw_glow() -> void:
	if cafe == null: return
	var g: Texture2D = DB.tex("glow"); var e := .15 + .85 * smoothstep(.1, .8, evening())
	for f in cafe.s.furniture:
		if f.type == "lamp": var c := px(f.x + .5, f.y) - Vector2(0, 6); _glow.draw_texture_rect(g, Rect2(c - Vector2(52, 52), Vector2(104, 104)), false, Color(1, 1, 1, e))
	for x in [60, 200, 310]: _glow.draw_texture_rect(g, Rect2(x - 70, 0, 140, 120), false, Color(1, 1, 1, e * .55))
	if cafe.s.stations.oven.recipe != "": _glow.draw_texture_rect(g, Rect2(-6, 46, 52, 52), false, Color(1, .8, .7, .7))
