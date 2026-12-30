class_name Hud
extends CanvasLayer
## Every button, panel and message. It asks for changes with `act` and `decor`; it never edits state itself.
signal act(action: Dictionary)
signal decor(what: String, arg: String)
signal begin(fresh: bool)

const LINE := Color("5a3a3c")
const CREAM := Color("fff6e8")
const PINK := Color("f5b3bf")
var cafe: Cafe
var root := Control.new()
var side := VBoxContainer.new()
var top := HBoxContainer.new()
var _panel: Control
var _shade := ColorRect.new()
var _money: Label
var _today: Label
var _day: Label
var _stars := HBoxContainer.new()
var _bar: ProgressBar
var _orders: Label
var _toasts := VBoxContainer.new()
var _note: Button
var _note_text := ""
var tips_on := true
var _decor_bar: PanelContainer
var _decor_tools: HBoxContainer
var _shown_money := -1.0
var _buttons := []

func _ready() -> void:
	root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.theme = _theme(); add_child(root)
	_build_top(); _build_side()
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); _toasts.grow_horizontal = Control.GROW_DIRECTION_BOTH; _toasts.offset_top = 78
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE; _toasts.alignment = BoxContainer.ALIGNMENT_BEGIN; root.add_child(_toasts)
	_note = Button.new(); _note.add_theme_stylebox_override("normal", _box(Color("fff0b8"), Color("d9a95f"), 4, 14)); _note.add_theme_stylebox_override("hover", _box(Color("fff5cc"), Color("d9a95f"), 4, 14)); _note.add_theme_stylebox_override("pressed", _box(Color("fff0b8"), Color("d9a95f"), 4, 14))
	_note.add_theme_font_size_override("font_size", 23); _note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); _note.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_note.offset_left = 14; _note.offset_bottom = -12; _note.visible = false; _note.pressed.connect(_ask_tips); root.add_child(_note)
	_shade.color = Color(.35, .2, .25, .45); _shade.set_anchors_preset(Control.PRESET_FULL_RECT); _shade.visible = false; root.add_child(_shade)
	show_game(false)

# ------------------------------------------------------------ look
static func _box(bg: Color, border: Color, radius := 12, pad := 14, width := 3) -> StyleBoxFlat:
	var b := StyleBoxFlat.new(); b.bg_color = bg; b.border_color = border; b.set_border_width_all(width); b.set_corner_radius_all(radius)
	b.content_margin_left = pad; b.content_margin_right = pad; b.content_margin_top = pad * .6; b.content_margin_bottom = pad * .6
	return b
func _theme() -> Theme:
	var t := Theme.new(); t.default_font = load("res://assets/fonts/Jersey15.ttf"); t.default_font_size = 24
	t.set_color("font_color", "Label", LINE)
	for q in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: t.set_color(q, "Button", LINE)
	t.set_color("font_disabled_color", "Button", Color("a08a88"))
	var n := _box(PINK, LINE); n.border_width_bottom = 6; var h := _box(Color("ffc8d1"), LINE); h.border_width_bottom = 6; var p := _box(Color("e99cab"), LINE); p.content_margin_top += 3
	t.set_stylebox("normal", "Button", n); t.set_stylebox("hover", "Button", h); t.set_stylebox("pressed", "Button", p); t.set_stylebox("disabled", "Button", _box(Color("e8dcd4"), Color("a08a88"))); t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	var panel := _box(CREAM, LINE, 18, 22, 4); panel.shadow_color = Color(.3, .15, .2, .3); panel.shadow_size = 8; t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("background", "ProgressBar", _box(Color("f0dccb"), LINE, 6, 2, 2)); t.set_stylebox("fill", "ProgressBar", _box(Color("f7cf6b"), LINE, 6, 2, 2))
	t.set_constant("separation", "VBoxContainer", 10); t.set_constant("separation", "HBoxContainer", 10)
	return t
func _label(text: String, size := 24, col := LINE) -> Label:
	var l := Label.new(); l.text = text; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col); return l
func _wrap(l: Label, w: float) -> Label: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = w; return l
func _btn(text: String, f: Callable, w := 0.0) -> Button:
	var b := Button.new(); b.text = text; b.custom_minimum_size = Vector2(w, 60); b.focus_mode = Control.FOCUS_NONE; b.pressed.connect(func(): Sfx.play("pop"); f.call()); return b
func _pic(n: String, size := Vector2(48, 48), region := Rect2()) -> TextureRect:
	var r := TextureRect.new(); var t: Texture2D = DB.tex(n)
	if region.has_area(): var a := AtlasTexture.new(); a.atlas = t; a.region = region; t = a
	r.texture = t; r.custom_minimum_size = size; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; return r
static func cash(n: int) -> String:
	var t := str(absi(n)); var i := t.length() - 3
	while i > 0: t = t.insert(i, ","); i -= 3
	return ("-" if n < 0 else "") + "$" + t

# ------------------------------------------------------------ main screen
func _build_top() -> void:
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); top.offset_left = 12; top.offset_right = -12; top.offset_top = 8; top.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(top)
	var a := PanelContainer.new(); a.add_theme_stylebox_override("panel", _box(CREAM, LINE, 14, 14)); a.mouse_filter = Control.MOUSE_FILTER_STOP; top.add_child(a)
	var h := HBoxContainer.new(); a.add_child(h); _day = _label("Day 1", 24); h.add_child(_day); _stars.add_theme_constant_override("separation", 2); h.add_child(_stars)
	for i in 5: _stars.add_child(_pic("star", Vector2(28, 28)))
	_bar = ProgressBar.new(); _bar.custom_minimum_size = Vector2(90, 20); _bar.show_percentage = false; _bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(_bar)
	var b := PanelContainer.new(); b.add_theme_stylebox_override("panel", _box(CREAM, LINE, 14, 14)); top.add_child(b); _orders = _label("", 22); b.add_child(_orders)
	var gap := Control.new(); gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL; gap.mouse_filter = Control.MOUSE_FILTER_IGNORE; top.add_child(gap)
	var c := PanelContainer.new(); c.add_theme_stylebox_override("panel", _box(Color("e6f2dc"), Color("4f7a52"), 14, 14)); top.add_child(c)
	var w := HBoxContainer.new(); c.add_child(w); _today = _label("", 20, Color("6f8f6a")); w.add_child(_today)
	var stack := Control.new(); stack.custom_minimum_size = Vector2(62, 36); w.add_child(stack)
	for i in 3: var q := _pic("bill", Vector2(54, 34)); q.position = Vector2(8 - i * 4, 6 - i * 4); stack.add_child(q)
	_money = _label("$0", 32, Color("3f6343")); w.add_child(_money)
func _build_side() -> void:
	side.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT); side.grow_horizontal = Control.GROW_DIRECTION_BEGIN; side.grow_vertical = Control.GROW_DIRECTION_BOTH; side.offset_right = -10; side.offset_top = 30; side.offset_bottom = 30; side.add_theme_constant_override("separation", 8); root.add_child(side)
	for q in [["Pantry", "in_milk", show_pantry], ["Decorate", "plant_strawberry", func(): decor.emit("start", "")], ["Cats", "c_biscuit", show_friends.bind(true)], ["Guests", "heart", show_friends.bind(false)], ["Menu", "it_coffee", show_menu]]:
		var b := _btn("", q[2]); b.custom_minimum_size = Vector2(96, 84); b.text = q[0]; b.add_theme_font_size_override("font_size", 19)
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_BOTTOM; b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		for st in ["normal", "hover", "pressed"]:
			var box: StyleBoxFlat = root.theme.get_stylebox(st, "Button").duplicate(); box.content_margin_top = 48; box.content_margin_bottom = 4; box.content_margin_left = 4; box.content_margin_right = 4; b.add_theme_stylebox_override(st, box)
		var pic := _pic(q[1], Vector2(52, 42), Rect2(90, 0, 30, 26) if q[1] == "c_biscuit" else Rect2()); pic.position = Vector2(22, 6); b.add_child(pic); side.add_child(b); _buttons.append(b)
func show_game(v: bool) -> void: top.visible = v; side.visible = v

func _process(dt: float) -> void:
	if cafe == null: return
	var s := cafe.s
	if _shown_money < 0: _shown_money = s.money
	_shown_money = move_toward(_shown_money, float(s.money), dt * maxf(30, absf(s.money - _shown_money) * 5))
	_money.text = cash(int(round(_shown_money))); _today.text = "today " + cash(int(s.today.sales + s.today.tips))
	_day.text = "Day %d" % int(s.day)
	for i in 5: _stars.get_child(i).texture = DB.tex("star" if i < int(s.stars) else "star_off")
	var steps: Array = DB.tuning.star_points; var lv := int(s.stars)
	_bar.min_value = 0; _bar.max_value = 1; _bar.value = 1.0 if lv >= 5 else inverse_lerp(float(steps[lv - 1]), float(steps[lv]), cafe.points())
	var waiting: int = s.guests.filter(func(g): return g.state in ["ready", "waiting"]).size()
	_orders.text = {"prepare": "Getting ready", "open": "Open: %d waiting, %d served" % [waiting, int(s.today.served)], "closing": "Closing up", "summary": "Closed"}[s.phase]
	_update_note()

func hint(text: String) -> void: _note_text = text
func _update_note() -> void:
	_note.visible = tips_on and _note_text != "" and _panel == null and _decor_bar == null and top.visible
	if _note.visible and _note.text != _note_text: _note.text = _note_text; _note.size = Vector2.ZERO; _note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 12)
func _ask_tips() -> void:
	var v := _open("Grandma's notes", 520); v.add_child(_wrap(_label("Would you like the little notes to keep helping, or explore by yourself?"), 460))
	v.add_child(_btn("Keep the notes", close)); v.add_child(_btn("Hide the notes", func(): tips_on = false; close()))

func toast(text: String, icon := "paw") -> void:
	while _toasts.get_child_count() > 1: var old := _toasts.get_child(0); _toasts.remove_child(old); old.queue_free()
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _box(CREAM, Color("d9738a"), 14, 16)); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var h := HBoxContainer.new(); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(h); h.add_child(_pic(icon, Vector2(32, 32))); var l := _label(text, 22)
	if text.length() > 58: _wrap(l, 640)
	h.add_child(l); _toasts.add_child(p)
	var t := p.create_tween(); t.tween_interval(4.2); t.tween_property(p, "modulate:a", 0.0, .5); t.tween_callback(p.queue_free)

# ------------------------------------------------------------ panels
func is_busy() -> bool: return _panel != null
func close() -> void:
	if _panel: _panel.queue_free(); _panel = null
	_shade.visible = false
func _open(title: String, w := 760.0, closable := true, h := 0.0) -> VBoxContainer:
	close(); _shade.visible = true
	var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(c); _panel = c
	var p := PanelContainer.new(); p.custom_minimum_size = Vector2(w, h); c.add_child(p); var v := VBoxContainer.new(); p.add_child(v)
	var head := HBoxContainer.new(); v.add_child(head); var l := _label(title, 34, Color("b8485f")); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; head.add_child(l)
	if closable: head.add_child(_btn("Close", close, 110))
	return v
func _scroll(v: VBoxContainer, h: float) -> VBoxContainer:
	var s := ScrollContainer.new(); s.custom_minimum_size.y = h; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(s)
	var inner := VBoxContainer.new(); inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var m := MarginContainer.new(); m.add_theme_constant_override("margin_right", 18); m.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.add_child(m); m.add_child(inner); return inner

func show_title(has_save: bool) -> void:
	close(); var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(c); _panel = c
	var p := PanelContainer.new(); p.custom_minimum_size.x = 560; c.add_child(p); var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; p.add_child(v)
	var cats := HBoxContainer.new(); cats.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(cats)
	for id in DB.cats: cats.add_child(_pic("c_" + id, Vector2(120, 104), Rect2(90, 0, 30, 26)))
	for q in [["Cozy Cat Cafe", 58, Color("b8485f")], ["Grandma left you the keys. The cats have opinions.", 23, LINE]]: var l := _label(q[0], q[1], q[2]); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	v.add_child(_btn("Continue" if has_save else "Unlock the door", func(): close(); begin.emit(false)))
	if has_save: v.add_child(_btn("Start a new cafe", _confirm_new))
func _confirm_new() -> void:
	var v := _open("Start again?", 560, false); v.add_child(_wrap(_label("This replaces your saved cafe with a brand new one."), 500))
	v.add_child(_btn("Keep my cafe", func(): close(); begin.emit(false))); v.add_child(_btn("Start a new cafe", func(): close(); begin.emit(true)))

func show_recipe_choice(station: String) -> void:
	var v := _open("What shall we make?", 560)
	for r in cafe.recipes_at(station):
		var b := _btn("%s   %s" % [DB.recipes[r].name, cash(int(DB.recipes[r].price))], func(): close(); act.emit({"type": "interact", "kind": "station", "id": station, "recipe": r}))
		b.icon = DB.tex("it_" + r); b.expand_icon = true; b.custom_minimum_size.y = 76; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.disabled = not cafe.recipe_ready(r); v.add_child(b)

func show_menu() -> void:
	var v := _open("Today's menu", 780); var list := _scroll(v, 400)
	for r in DB.recipes:
		var d: Dictionary = DB.recipes[r]; var h := HBoxContainer.new(); list.add_child(h); var known: bool = cafe.s.known.has(r)
		var pic := _pic("it_" + r, Vector2(60, 60)); if not known: pic.modulate = Color(.35, .22, .25, .8)
		h.add_child(pic); var t := VBoxContainer.new(); t.add_theme_constant_override("separation", 0); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(t)
		t.add_child(_label(d.name if known else "???", 26))
		var need := []
		for k in d.needs: need.append(DB.ingredients[k].name)
		t.add_child(_label(", ".join(need) if known else ("A regular may ask for it soon." if d.unlock.has("day") else "Reach %d stars." % int(d.unlock.get("stars", 1))), 20, Color("8a6a68")))
		if known: h.add_child(_label("" if cafe.recipe_ready(r) else "Out of stock", 20, Color("b8485f"))); h.add_child(_label(cash(int(d.price)), 28, Color("3f6343")))
	var row := HBoxContainer.new(); v.add_child(row)
	row.add_child(_btn("Sound: on" if Sfx.on else "Sound: off", func(): Sfx.set_on(not Sfx.on); show_menu(), 200)); row.add_child(_btn("Notes: on" if tips_on else "Notes: off", func(): tips_on = not tips_on; show_menu(), 200))

func show_friends(cats: bool) -> void:
	var v := _open("Our cats" if cats else "Our guests", 860); var list := _scroll(v, 480); var T := DB.tuning
	for id in (DB.cats if cats else DB.guests):
		var d: Dictionary = DB.cats[id] if cats else DB.guests[id]
		if d.has("walkin"): continue
		var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _box(Color("fffaf2"), Color("e3bfa8"), 12, 14)); list.add_child(p); var h := HBoxContainer.new(); p.add_child(h)
		var met: bool = cats or cafe.visits(id) > 0
		var pic := _pic("c_" + id if cats else d.sprite, Vector2(110, 96), Rect2(90, 0, 30, 26) if cats else Rect2(0, 0, 24, 36)); if not met: pic.modulate = Color(.35, .22, .25, .7)
		h.add_child(pic); var t := VBoxContainer.new(); t.add_theme_constant_override("separation", 1); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(t)
		var lv := cafe.cat_level(id) if cats else cafe.friend_level(id)
		t.add_child(_label("%s   %s" % [d.name if met else "???", (T.cat_friend_names if cats else T.friend_names)[lv] if met else "Hasn't visited yet"], 26))
		if not met: continue
		if cats:
			t.add_child(_label("%s. %s." % [d.look, d.personality], 20, Color("8a6a68"))); t.add_child(_label("Loves: %s   Treat: %s" % [d.activity.to_lower(), d.treat.to_lower()], 20, Color("8a6a68"))); t.add_child(_label(d.detail, 20, Color("b8485f")))
		else:
			var fav: Dictionary = DB.recipes[d.favorite]; t.add_child(_label("The usual: %s   Favorite cat: %s" % [fav.name.to_lower() if lv > 0 or cafe.s.known.has(d.favorite) else "something you don't make yet", DB.cats[d.cat].name], 20, Color("8a6a68"))); t.add_child(_wrap(_label("\"%s\"" % d.lines[mini(lv, d.lines.size() - 1)], 20, Color("b8485f")), 600))
		var bar := ProgressBar.new(); bar.custom_minimum_size.y = 16; bar.show_percentage = false; var steps: Array = T.cat_friend_points if cats else T.friend_visits; var val := int(cafe.s.cat_friend[id]) if cats else cafe.visits(id)
		bar.max_value = 1; bar.step = 0; bar.value = 1.0 if lv >= steps.size() - 1 else inverse_lerp(float(steps[lv]), float(steps[lv + 1]), val); t.add_child(bar)

func show_pantry() -> void:
	var v := _open("Pantry", 860); var basket := {}; var list := _scroll(v, 390); var refresh := []
	var later := _btn("", func(): act.emit({"type": "order", "basket": basket.duplicate(), "rush": false}); show_pantry()); var now := _btn("", func(): act.emit({"type": "order", "basket": basket.duplicate(), "rush": true}); show_pantry())
	var update := func() -> void:
		for f in refresh: f.call()
		var a := cafe.basket_cost(basket, false); var b := cafe.basket_cost(basket, true); var used: bool = int(cafe.s.shop_run_day) == int(cafe.s.day)
		later.text = "Deliver tomorrow  " + cash(a); later.disabled = a <= 0 or a > int(cafe.s.money); now.text = "Corner shop used today" if used else "Corner shop, now  " + cash(b); now.disabled = used or b <= 0 or b > int(cafe.s.money)
	for id in DB.ingredients:
		var d: Dictionary = DB.ingredients[id]; basket[id] = 0; var h := HBoxContainer.new(); list.add_child(h); h.add_child(_pic("in_" + id, Vector2(46, 46)))
		var n := _label(d.name, 24); n.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(n)
		var coming := int(cafe.s.delivery.get(id, 0)); h.add_child(_label("Have %d%s" % [int(cafe.s.stock[id]), " (+%d)" % coming if coming else ""], 22, Color("b8485f") if int(cafe.s.stock[id]) < 4 else Color("8a6a68")))
		var count := _label("0", 26); count.custom_minimum_size.x = 48; count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.add_child(_btn("-", func(): basket[id] = maxi(0, basket[id] - 5); update.call(), 60)); h.add_child(count); h.add_child(_btn("+5", func(): basket[id] = mini(95, basket[id] + 5); update.call(), 70)); refresh.append(func(): count.text = str(basket[id]))
	var row := HBoxContainer.new(); v.add_child(row)
	var fill := func() -> void:
		for id in basket: basket[id] = maxi(0, ceili((15 - int(cafe.s.stock[id]) - int(cafe.s.delivery.get(id, 0))) / 5.0) * 5)
		update.call()
	row.add_child(_btn("Fill to 15", fill, 150))
	for b in [later, now]: b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; row.add_child(b)
	update.call()

func show_summary() -> void:
	var t: Dictionary = cafe.s.today; var v := _open("Day %d, all tucked in" % int(cafe.s.day), 720, false)
	var m := PanelContainer.new(); m.add_theme_stylebox_override("panel", _box(Color("ffe3e5"), Color("e58f9f"), 12, 16)); v.add_child(m); var mh := HBoxContainer.new(); m.add_child(mh); mh.add_child(_pic("c_smudge", Vector2(80, 70), Rect2(180, 0, 30, 26))); mh.add_child(_wrap(_label("Moment of the day: " + t.moment, 24), 540))
	var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 24); v.add_child(g)
	for q in [["Sales", cash(int(t.sales))], ["Guests served", str(int(t.served))], ["Tips", cash(int(t.tips))], ["Left delighted", str(int(t.delighted))], ["Supplies", cash(-int(t.supplies)) if t.supplies > 0 else "$0"], ["Cats petted", str(int(t.pets))]]:
		var a := _label(q[0], 23, Color("8a6a68")); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_child(a); g.add_child(_label(q[1], 26))
	var tot := HBoxContainer.new(); v.add_child(tot); tot.add_child(_pic("bill", Vector2(80, 52))); tot.add_child(_label("Earned today  " + cash(int(t.sales + t.tips)), 32, Color("3f6343")))
	var lv := int(cafe.s.stars); var st := HBoxContainer.new(); v.add_child(st); st.add_child(_pic("star", Vector2(36, 36)))
	st.add_child(_label("%d star%s" % [lv, "" if lv == 1 else "s"] + ("" if lv >= 5 else "   %d of %d petal points to the next" % [cafe.points(), int(DB.tuning.star_points[lv])]), 24))
	var row := HBoxContainer.new(); v.add_child(row)
	for q in [["Order supplies", show_evening_pantry], ["Good morning!", func(): close(); act.emit({"type": "next_day"})]]: var b := _btn(q[0], q[1]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size.y = 72; row.add_child(b)
func show_evening_pantry() -> void: show_pantry()

# ------------------------------------------------------------ decorating
func open_decor() -> void:
	close(); side.visible = false; _decor_bar = PanelContainer.new(); _decor_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); _decor_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN; _decor_bar.offset_left = 8; _decor_bar.offset_right = -8; _decor_bar.offset_bottom = -6
	_decor_bar.add_theme_stylebox_override("panel", _box(CREAM, LINE, 14, 12)); root.add_child(_decor_bar); root.move_child(_decor_bar, _shade.get_index()); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); _decor_bar.add_child(v)
	_decor_tools = HBoxContainer.new(); _decor_tools.custom_minimum_size.y = 60; v.add_child(_decor_tools)
	var sc := ScrollContainer.new(); sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.custom_minimum_size.y = 118; v.add_child(sc); var h := HBoxContainer.new(); h.name = "Cards"; sc.add_child(h)
	decor_tools({})
func close_decor() -> void:
	if _decor_bar: _decor_bar.queue_free(); _decor_bar = null
	side.visible = true
func decor_tools(ghost: Dictionary) -> void:
	if _decor_bar == null: return
	for c in _decor_tools.get_children(): _decor_tools.remove_child(c); c.queue_free()
	var stored := {}
	for q in cafe.s.storage: stored[q.type] = int(stored.get(q.type, 0)) + 1
	if ghost.is_empty(): 
		var l := _label("Pick something below, or tap a piece in the room to move it.   Coziness +%d%% tips" % roundi(cafe.cozy_bonus() * 100), 22); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _decor_tools.add_child(l)
	else:
		var d: Dictionary = DB.furniture[ghost.piece]; var fixed: bool = d.get("fixed", false)
		var l := _label(d.name if ghost.ok or fixed else "Needs clear space and a path to every seat", 22); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.clip_text = true; _decor_tools.add_child(l)
		for t in DB.themes:
			var col: Color = {"strawberry": Color("f0a3b1"), "cream": Color("f3dfbc"), "honey": Color("dba066"), "lavender": Color("c7b2e6")}[t]; var b := _btn("", func(): decor.emit("theme", t), 60); b.tooltip_text = DB.themes[t]
			for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, _box(col, LINE, 30, 8, 6 if ghost.theme == t else 2))
			_decor_tools.add_child(b)
		if not fixed:
			var own: bool = int(ghost.get("id", -1)) >= 0; var ok := _btn("Put here" if own or stored.has(ghost.piece) else "Buy  " + cash(int(d.price)), func(): decor.emit("place", ""), 130); ok.disabled = not ghost.ok or (not own and not stored.has(ghost.piece) and int(d.price) > int(cafe.s.money)); _decor_tools.add_child(ok)
			if own: _decor_tools.add_child(_btn("Store", func(): decor.emit("store", "")))
			elif stored.has(ghost.piece) and int(d.price) > 0: _decor_tools.add_child(_btn("Return  +" + cash(int(d.price)), func(): decor.emit("sell", "")))
		_decor_tools.add_child(_btn("Cancel" if not fixed else "OK", func(): decor.emit("cancel", "")))
	_decor_tools.add_child(_btn("Done", func(): decor.emit("done", ""), 90))
	var cards: HBoxContainer = _decor_bar.find_child("Cards", true, false)
	for c in cards.get_children(): cards.remove_child(c); c.queue_free()
	for id in DB.furniture:
		var d: Dictionary = DB.furniture[id]
		if d.get("fixed", false): continue
		var b := _btn("", func(): decor.emit("pick", id)); b.custom_minimum_size = Vector2(170, 108); b.mouse_filter = Control.MOUSE_FILTER_PASS; b.tooltip_text = d.note
		var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 0); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(v)
		v.add_child(_pic("%s_%s" % [id, ghost.get("theme", "strawberry") if ghost.get("theme", "") != "worn" else "strawberry"], Vector2(60, 52))); 
		for q in [[d.name, 17, LINE], ["Stored: %d" % stored[id] if stored.has(id) else "%s  %s" % [d.tier, cash(int(d.price))], 17, Color("b8485f") if stored.has(id) else Color("3f6343")]]: var l := _label(q[0], q[1], q[2]); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
		cards.add_child(b)
