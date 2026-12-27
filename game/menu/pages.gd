extends RefCounted
## Cac trang cho, lo trinh thuong, nhiem vu, di vat. `m` la menu.gd.

const Meta := preload("res://game/flail/meta.gd")

var m: Control
var feats := false                       ## trang nhiem vu dang mo the "Thanh tich"


func _init(menu: Control) -> void:
	m = menu


# --- manh ghep chung
func title(v: Container, text: String, note := "") -> void:
	var l := UiKit.label(text, 40, UiKit.AMBER, true)
	l.add_theme_constant_override("outline_size", 14)
	l.add_theme_color_override("font_outline_color", UiKit.INK)
	v.add_child(l)
	if note != "":
		var n := UiKit.label(note, 32, UiKit.BONE)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.add_theme_constant_override("outline_size", 10)
		n.add_theme_color_override("font_outline_color", UiKit.INK)
		v.add_child(n)


func plate(tone := UiKit.MUTED, alpha := 0.35) -> PanelContainer:
	var p := PanelContainer.new()
	var s := UiKit.box(Color(UiKit.INK, 0.90), 26, 4, Color(tone, alpha))
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 16
	s.content_margin_bottom = 16
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p


func small(text: String, action: Callable, on: bool, coin := "") -> Button:
	var b := UiKit.button(text, action, on)
	b.custom_minimum_size = Vector2(200, 96)
	b.add_theme_font_size_override("font_size", 34 if text.length() < 9 else 28)
	if coin != "":
		UiKit.face(b, UiKit.tex(Meta.picture(coin)), 48.0, 10)
	b.disabled = not on
	return b


## Mot mon hang: hinh, ten, mot dong tac dung, nut.
func ware(pic: String, head: String, text: String, button: Button, tone := UiKit.MUTED) -> Control:
	var p := plate(tone, 0.4 if tone == UiKit.MUTED else 0.9)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(UiKit.icon(pic, 130))
	var h := UiKit.center(UiKit.label(head, 34, UiKit.BONE, true))
	h.custom_minimum_size.x = 180
	v.add_child(h)
	var t := UiKit.center(UiKit.label(text, 28, UiKit.MUTED))
	t.custom_minimum_size.x = 180
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(t)
	button.custom_minimum_size.x = 0
	v.add_child(button)
	return p


func row() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 16)
	return r


func meter(value: float, tone := UiKit.TEAL, height := 26.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = height
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		c.draw_style_box(UiKit.box(Color(0.05, 0.045, 0.05), int(height * 0.5)), Rect2(Vector2.ZERO, c.size))
		if value > 0.0:
			c.draw_style_box(UiKit.box(tone, int(height * 0.36)), Rect2(4, 4, maxf(height - 8.0, (c.size.x - 8.0) * minf(1.0, value)), height - 8.0)))
	return c


## Hop bao vua nhan duoc gi.
func reward(what: Dictionary, head := "NHẬN ĐƯỢC") -> void:
	Sfx.play("coin")
	Sfx.play("card")
	var v: VBoxContainer = m._popup()
	v.add_child(UiKit.center(UiKit.label(head, 60, UiKit.AMBER, true)))
	var r := HFlowContainer.new()
	r.alignment = FlowContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("h_separation", 40)
	var from := {}
	for k: String in what:
		var c := VBoxContainer.new()
		var pic := UiKit.icon(Meta.picture(k, what[k]), 170)
		c.add_child(pic)
		from[k] = pic
		var t := UiKit.center(UiKit.label(Meta.label(k, what[k]), 34, UiKit.BONE, true))
		t.custom_minimum_size.x = 230
		c.add_child(t)
		r.add_child(c)
	v.add_child(r)
	v.add_child(UiKit.button("Lấy", m._close_pop, true))
	m._pop.set_meta("gift", what)
	m._pop.set_meta("from", from)
	m._hold(what)


## Hang the o dau trang: [ma man hinh, chu].
func tabs(list: Array, now: String) -> Control:
	var r := row()
	r.add_theme_constant_override("separation", 10)
	for o: Array in list:
		var b := UiKit.button(o[1], m.show_screen.bind(o[0]), o[0] == now)
		b.custom_minimum_size.y = 104
		b.add_theme_font_size_override("font_size", 38)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.name = "Tab_" + o[0]
		r.add_child(b)
	return r


# --- cho
func market() -> void:
	var v: VBoxContainer = m.vault.counter("market", "bg_market")
	title(v, "Hôm nay")
	var r := row()
	v.add_child(r)
	var deals := Meta.deals()
	for i in 3:
		var o: Array = deals[i]
		var k: String = o[0].keys()[0]
		var free: bool = o[2] == 0
		var can: bool = not o[3] and (free or (Progress.iron if o[1] == "iron" else Meta.gems()) >= o[2])
		var b := small("Đã lấy" if o[3] else "Nhận" if free else str(o[2]), func() -> void:
			if Meta.deal_buy(i):
				m.show_screen("market")
				reward(o[0]), can, "" if free or o[3] else o[1])
		b.name = "Deal_%d" % i
		r.add_child(ware(Meta.picture(k), "Quà mỗi ngày" if free else "Giá tốt", Meta.describe(o[0]), b, UiKit.TEAL if free and not o[3] else UiKit.MUTED))
	title(v, "Rương", "Rương vàng: 20%% ra vệt búa, chắc chắn có sau %d rương nữa" % (Meta.DRY - int(Meta.w().dry)))
	r = row()
	v.add_child(r)
	for id: String in Meta.CHESTS:
		var c: Array = Meta.CHESTS[id]
		var b := small(str(c[3]), func() -> void:
			var what := Meta.chest_open(id)
			if not what.is_empty():
				m.show_screen("market")
				reward(what, "MỞ RƯƠNG"), (Progress.iron if c[2] == "iron" else Meta.gems()) >= c[3], c[2])
		b.name = "Open_" + id
		r.add_child(ware("relic/" + id, c[0], c[1], b, UiKit.AMBER if id == "chest_gold" else UiKit.MUTED))
	title(v, "Đồ mang vào trận")
	r = row()
	v.add_child(r)
	for id: String in Meta.GOODS:
		var g: Array = Meta.GOODS[id]
		var b := small(str(g[3]), func() -> void:
			if Meta.good_buy(id):
				Sfx.play("coin")
				m.show_screen("market"), Progress.iron >= g[3], "iron")
		b.name = "Good_" + id
		r.add_child(ware(g[2], "%s (%d)" % [g[0], Meta.stock(id)], g[1], b))
	title(v, "Vệt búa")
	for id: String in Meta.SKINS:
		v.add_child(_skin(id))


func _skin(id: String) -> Control:
	var s: Array = Meta.SKINS[id]
	var mine: bool = id == "" or id in Meta.w().skins
	var on: bool = Meta.w().skin == id
	var p := plate(UiKit.AMBER if on else UiKit.MUTED, 0.9 if on else 0.4)
	var r := row()
	p.add_child(r)
	if s[4] != "":
		r.add_child(UiKit.icon(s[4], 110))
	else:
		r.add_child(UiKit.icon("kit/arm_hammer", 110))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(v)
	v.add_child(UiKit.label(s[0], 38, UiKit.BONE, true))
	var bar := Control.new()
	bar.custom_minimum_size.y = 18
	bar.draw.connect(func() -> void:
		bar.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(380, 0), Vector2(380, 14), Vector2(0, 14)]), PackedColorArray([s[1], s[2], s[2], s[1]])))
	v.add_child(bar)
	var b: Button
	if on:
		b = small("Đang dùng", func() -> void: pass, false)
	elif mine:
		b = small("Dùng", func() -> void:
			Meta.w().skin = id
			Progress.save()
			m.show_screen("market"), true)
	elif s[3] > 0:
		b = small(str(s[3]), func() -> void:
			if Meta.skin_buy(id):
				m.show_screen("market")
				reward({"skin": id})
			else:
				m.vault.short(s[3]), true, "gems")
	else:
		b = small("Lộ trình %d" % (Meta.ROAD.find({"skin": id}) + 1), func() -> void: m.show_screen("road"), true)
	b.custom_minimum_size.x = 250
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.name = "Skin_" + id
	r.add_child(b)
	return p


# --- lo trinh thuong
func road() -> void:
	m._root.add_child(UiKit.picture("bg_lobby", 0.3))
	m._header("Lộ trình", "home")
	var at := Meta.road()
	var top := plate(UiKit.TEAL, 0.8)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 10)
	top.add_child(tv)
	tv.add_child(UiKit.label("Cấp %d" % at[0], 46, UiKit.TEAL, true))
	tv.add_child(meter(float(at[1]) / at[2]))
	tv.add_child(UiKit.label("%d / %d" % [at[1], at[2]], 30, UiKit.MUTED))
	(tv.get_child(-1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not Meta.has_gold():
		var g: Button = UiKit.button("Mở hàng vàng: %s" % m.vault.Shop.money(m.vault.Shop.PACKS.gold.price), m.vault.confirm.bind("gold"), true)
		g.name = "Gold"
		tv.add_child(g)
	var v: VBoxContainer = m._scroll(top)
	var focus: Control
	for i in range(1, maxi(Meta.ROAD.size(), at[0] + 3) + 1):
		var r := _step(i, at[0])
		v.add_child(r)
		if focus == null and (not Meta.got("r%d" % i) or Meta.gold_open(i)):
			focus = r
	if focus:
		for k in 2:
			await m.get_tree().process_frame
		if is_instance_valid(focus):
			(v.get_parent() as ScrollContainer).scroll_vertical = int(maxf(0.0, focus.position.y - 160.0))


func _step(i: int, level: int) -> Control:
	var taken := Meta.got("r%d" % i)
	var open := i <= level
	var what := Meta.road_prize(i)
	var p := plate(UiKit.AMBER if open and not taken else UiKit.MUTED, 0.9 if open and not taken else 0.3)
	p.modulate = Color(1, 1, 1, 0.6) if taken else Color.WHITE
	var r := row()
	p.add_child(r)
	var n := UiKit.center(UiKit.label(str(i), 48, UiKit.AMBER if open else UiKit.MUTED, true))
	n.custom_minimum_size.x = 84
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(n)
	for k: String in what:
		r.add_child(UiKit.icon(Meta.picture(k, what[k]), 92))
	var t := UiKit.label(Meta.describe(what), 36, UiKit.BONE if open else UiKit.MUTED, true)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(t)
	var b := small("Đã nhận" if taken else "Nhận" if open else "Cấp %d" % i, func() -> void:
		if Meta.road_claim(i):
			m.show_screen("road")
			reward(what), open and not taken)
	b.name = "Step_%d" % i
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(b)
	if i > Meta.GOLD.size():
		return p
	var two := VBoxContainer.new()
	two.add_theme_constant_override("separation", 6)
	two.add_child(p)
	two.add_child(_gold(i, level))
	return two


## Hang vang nam ngay duoi hang mien phi cua cung bac.
func _gold(i: int, level: int) -> Control:
	var taken := Meta.got("g%d" % i)
	var ready := Meta.gold_open(i)
	var what: Dictionary = Meta.GOLD[i - 1]
	var p := plate(UiKit.AMBER, 0.9 if ready else 0.35)
	(p.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color(0.25, 0.17, 0.06, 0.94)
	p.modulate = Color(1, 1, 1, 0.6) if taken else Color.WHITE
	var r := row()
	p.add_child(r)
	var tag := UiKit.icon("shop/ticket", 84)
	r.add_child(tag)
	for k: String in what:
		r.add_child(UiKit.icon(Meta.picture(k, what[k]), 72))
	var t := UiKit.label(Meta.describe(what), 34, UiKit.AMBER if Meta.has_gold() else UiKit.MUTED, true)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(t)
	var b := small("Đã nhận" if taken else "Nhận" if ready else "Cấp %d" % i if Meta.has_gold() else "Khóa", func() -> void:
		if Meta.gold_claim(i):
			m.show_screen("road")
			reward(what), ready)
	b.name = "Gold_%d" % i
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(b)
	return p


# --- nhiem vu va thanh tich
func quests() -> void:
	m._root.add_child(UiKit.picture("bg_map", 0.5))
	m._header("Nhiệm vụ", "home")
	var tabs := row()
	for o: Array in [["Hôm nay", false], ["Thành tích", true]]:
		var b := UiKit.button(o[0], func() -> void:
			feats = o[1]
			m.show_screen("quests"), feats == o[1])
		b.custom_minimum_size.y = 104
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.name = "Tab_%s" % o[1]
		tabs.add_child(b)
	var v: VBoxContainer = m._scroll(tabs)
	if feats:
		for id: String in Meta.FEATS:
			v.add_child(_feat(id))
		return
	var t := Meta.day()
	for id: String in t.q:
		var q: Array = Meta.QUESTS[id]
		var have := Meta.quest_have(id)
		v.add_child(_task(q[0], have, q[2], Meta.QUEST_PAY, id in t.got, have >= q[2], func() -> void:
			if Meta.quest_claim(id):
				m.show_screen("quests")
				reward(Meta.QUEST_PAY), "Quest_" + id))
	var n: int = t.q.filter(func(id: String) -> bool: return id in t.got).size()
	v.add_child(_task("Xong cả ba việc", n, 3, Meta.QUEST_ALL, "all" in t.got, n >= 3, func() -> void:
		if Meta.quest_claim("all"):
			m.show_screen("quests")
			reward(Meta.QUEST_ALL), "Quest_all"))


func _feat(id: String) -> Control:
	var f: Array = Meta.FEATS[id]
	var n := Meta.feat_step(id)
	var all: bool = n >= f[2].size()
	var need: int = f[2][mini(n, f[2].size() - 1)]
	var what := {"gems": Meta.FEAT_GEMS[mini(n, f[2].size() - 1)]}
	return _task("%s: %s" % [f[0], f[1] % need], mini(Meta.feat_have(id), need), need, what, all, Meta.feat_ready(id), func() -> void:
		if Meta.feat_claim(id):
			m.show_screen("quests")
			reward(what), "Feat_" + id)


func _task(text: String, have: int, need: int, what: Dictionary, taken: bool, ready: bool, action: Callable, id: String) -> Control:
	var p := plate(UiKit.AMBER if ready and not taken else UiKit.MUTED, 0.9 if ready and not taken else 0.35)
	p.modulate = Color(1, 1, 1, 0.6) if taken else Color.WHITE
	var r := row()
	p.add_child(r)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(v)
	var t := UiKit.label(text, 38, UiKit.BONE, true)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	v.add_child(meter(float(have) / need, UiKit.AMBER if ready else UiKit.TEAL))
	var gifts := row()
	gifts.add_child(UiKit.label("%d / %d" % [have, need], 32, UiKit.MUTED))
	for k: String in what:
		gifts.add_child(UiKit.icon(Meta.picture(k), 44))
		gifts.add_child(UiKit.label("+%d" % what[k], 32, UiKit.AMBER, true))
	v.add_child(gifts)
	var b := small("Đã nhận" if taken else "Nhận" if ready else "Chưa xong", action, ready and not taken)
	b.custom_minimum_size.x = 220
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.name = id
	r.add_child(b)
	return p


# --- di vat
func relics() -> void:
	m._root.add_child(UiKit.picture("bg_workshop", 0.45))
	m._header("Xưởng", "home")
	var top := plate(UiKit.TEAL, 0.8)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 12)
	top.add_child(tv)
	tv.add_child(UiKit.label("Đang đeo", 38, UiKit.TEAL, true))
	var r := row()
	tv.add_child(r)
	var on := Meta.worn()
	for i in 3:
		var c := VBoxContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var open := i < Meta.slots()
		var pic := UiKit.slot("relic/" + on[i] if i < on.size() else "sym_lock", 170, i >= on.size())
		if open and i >= on.size():
			pic.get_child(0).visible = false
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(pic)
		var t := UiKit.center(UiKit.label(Meta.RELICS[on[i]][0] if i < on.size() else "Còn trống" if open else "Qua màn %d" % (i * 10), 32, UiKit.BONE if i < on.size() else UiKit.MUTED))
		t.custom_minimum_size.x = 260
		c.add_child(t)
		r.add_child(c)
	var both := VBoxContainer.new()
	both.add_theme_constant_override("separation", 16)
	both.add_child(tabs([["workshop", "Búa"], ["relics", "Di vật"]], "relics"))
	both.add_child(top)
	var v: VBoxContainer = m._scroll(both)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 16)
	v.add_child(g)
	for id: String in Meta.RELICS:
		var mine := Meta.has_relic(id)
		var b := UiKit.image_button("relic/" + id, Meta.RELICS[id][0], _relic.bind(id))
		b.name = "Relic_" + id
		b.custom_minimum_size.y = 290
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not mine:
			for s: String in ["normal", "hover", "pressed"]:
				b.add_theme_color_override("icon_%s_color" % s, Color(0.22, 0.22, 0.28))
				b.add_theme_color_override("font_color" if s == "normal" else "font_%s_color" % s, UiKit.MUTED)
		if id in on:
			m.badge(b, "Đang đeo", UiKit.TEAL)
		g.add_child(b)


func _relic(id: String) -> void:
	var d: Array = Meta.RELICS[id]
	var mine := Meta.has_relic(id)
	var v: VBoxContainer = m._popup()
	var pic := UiKit.icon("relic/" + id, 260)
	pic.modulate = Color.WHITE if mine else Color(0.3, 0.3, 0.36)
	v.add_child(pic)
	v.add_child(UiKit.center(UiKit.label(d[0], 60, UiKit.AMBER, true)))
	v.add_child(UiKit.center(UiKit.label(d[1], 42)))
	if not mine:
		v.add_child(UiKit.center(UiKit.label("Cách lấy: " + Meta.how(id), 38, UiKit.TEAL)))
	else:
		var on := id in Meta.worn()
		v.add_child(UiKit.button("Tháo ra" if on else "Đeo", func() -> void:
			Meta.wear(id)
			Sfx.play("repair")
			m.show_screen("relics"), true))
	v.add_child(UiKit.button("Đóng", m._close_pop, false))
