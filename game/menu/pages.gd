extends RefCounted
## Cac trang cho, lo trinh thuong, nhiem vu, di vat. `m` la menu.gd.

const Meta := preload("res://game/flail/meta.gd")
const STRIP := 40                        ## so bac hien cung luc o lo trinh
const Juice := preload("res://game/core/juice.gd")
const Ads := preload("res://game/core/ads.gd")

var m: Control
var _watching := false
var feats := false                       ## trang nhiem vu dang mo the "Thanh tich"


func _init(menu: Control) -> void:
	m = menu


# --- manh ghep chung
func title(v: Container, text: String, note := "") -> void:
	var l := UiKit.label(text, 40, UiKit.AMBER, true)
	UiKit.outline(l)
	v.add_child(l)
	if note != "":
		var n := UiKit.label(note, 32, UiKit.BONE)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiKit.outline(n, 10)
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
	b.add_theme_font_size_override("font_size", 36 if text.length() < 9 else 30 if text.length() < 12 else 28)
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
	Sfx.play("reward")
	var v: VBoxContainer = m._popup()
	var top := UiKit.outline(UiKit.center(UiKit.label(head, 60, UiKit.AMBER, true)), 12)
	top.z_index = 1
	v.add_child(top)
	var late := 0.08
	var r := HFlowContainer.new()
	r.alignment = FlowContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("h_separation", 40)
	var from := {}
	for k: String in what:
		var c := VBoxContainer.new()
		var pic := UiKit.icon(Meta.picture(k, what[k]), 190)
		c.add_child(pic)
		from[k] = pic
		var t := UiKit.center(UiKit.label(Meta.label(k, what[k]), 34, UiKit.BONE, true))
		t.custom_minimum_size.x = 230
		t.z_index = 1                    # chu luon nam tren tia sang va Pha Le bay ra
		UiKit.outline(t, 10)
		c.add_child(t)
		r.add_child(c)
	v.add_child(r)
	for pic: Control in from.values():       # tung mon bat ra, tia sang quay phia sau
		Juice.rays(pic)
		Juice.pop(pic, late)
		late += 0.09
	v.add_child(UiKit.button("Lấy", m._close_pop, true))
	m._pop.set_meta("gift", what)
	m._pop.set_meta("from", from)
	m._hold(what)
	_cheer.call_deferred(from.get("gems", from.values()[0]) if not from.is_empty() else null, "gems" if what.has("gems") else "gold")


func _cheer(pic: Control, kind: String) -> void:
	await m.get_tree().process_frame
	if is_instance_valid(pic) and pic.is_inside_tree():
		Juice.burst(pic, pic.size * 0.5, kind)


## Chu trang thai thay cho nut chua bam duoc: do roi mat hon mot nut xam.
func status(text: String, tone := UiKit.MUTED) -> Control:
	var l := UiKit.center(UiKit.label(text, 32, tone, true))
	l.custom_minimum_size.x = 200
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func done() -> Control:
	var c := CenterContainer.new()
	c.custom_minimum_size = Vector2(200, 80)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(UiKit.tick(72))
	return c


## Hang the o dau trang: [ma man hinh, chu].
func tabs(list: Array, now: String) -> Control:
	var r := row()
	r.add_theme_constant_override("separation", 10)
	for o: Array in list:
		var b := UiKit.tab(o[1], m.show_screen.bind(o[0]), o[0] == now)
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
	if Meta.gift_more() and Ads.left("gift") > 0:
		var more := plate(UiKit.TEAL, 0.8)
		v.add_child(more)
		var mr := row()
		more.add_child(mr)
		mr.add_child(UiKit.icon("relic/chest", 100))
		var mt := UiKit.label("Thêm một phần quà hôm nay", 36, UiKit.BONE, true)
		mt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mr.add_child(mt)
		var again := Ads.mark(small("Nhận", _gift_more, true))
		again.name = "Gift_more"
		again.custom_minimum_size.x = 290
		again.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mr.add_child(again)
	title(v, "Rương", _sure())
	r = row()
	v.add_child(r)
	for id: String in Meta.CHESTS:
		var c: Array = Meta.CHESTS[id]
		var b := small(str(c[3]), _open.bind(id), _can_open(id), c[2])
		b.name = "Open_" + id
		var w := ware("relic/" + id, c[0], c[1], b, UiKit.AMBER if id == "chest_gold" else UiKit.MUTED)
		r.add_child(w)
		# cham vao hinh hay chu thi xem trong ruong co gi; nut trai het o nam duoi cung, cuon trang van khong bam nham
		var see := Button.new()
		see.name = "Chest_" + id
		see.focus_mode = Control.FOCUS_NONE
		see.mouse_filter = Control.MOUSE_FILTER_PASS
		for state: String in ["normal", "hover", "pressed"]:
			see.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		see.pressed.connect(func() -> void:
			Sfx.play("tap")
			_chest(id))
		var inside := w.get_child(0) as Control
		inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
		w.add_child(see)
		w.move_child(see, 0)
		var more := UiKit.center(UiKit.label("Xem tỉ lệ", 28, UiKit.TEAL, true))
		inside.add_child(more)
		inside.move_child(more, b.get_index())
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
		var w := ware(g[2], g[0], g[1], b)
		r.add_child(w)
		var have := UiKit.outline(UiKit.label("×%s" % UiKit.num(Meta.stock(id)), 36, UiKit.AMBER if Meta.stock(id) > 0 else UiKit.MUTED, true))
		have.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		have.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		have.grow_vertical = Control.GROW_DIRECTION_BEGIN
		w.get_child(0).get_child(0).add_child(have)
	title(v, "Vệt búa")
	for id: String in Meta.SKINS:
		v.add_child(_skin(id))


func _sure() -> String:
	return "Chắc chắn có %s sau %d rương" % ["40 Pha Lê" if _all_trails() else "vệt búa", Meta.DRY - int(Meta.w().dry)]


## Du ca hai vet rut duoc tu ruong: ruong doi vet thanh Pha Le.
func _all_trails() -> bool:
	return ["fire", "storm"].all(func(s: String) -> bool: return s in Meta.w().skins)


func _can_open(id: String) -> bool:
	return (Progress.iron if Meta.CHESTS[id][2] == "iron" else Meta.gems()) >= Meta.CHESTS[id][3]


func _open(id: String) -> void:
	var what := Meta.chest_open(id)
	if not what.is_empty():
		m.show_screen("market")
		reward(what, "MỞ RƯƠNG")


## Trong ruong co gi va ti le. So phai khop Meta.chest_open.
func _chest(id: String) -> void:
	var c: Array = Meta.CHESTS[id]
	var gold := id == "chest_gold"
	var v: VBoxContainer = m._popup()
	v.add_child(UiKit.icon("relic/" + id, 220))
	v.add_child(UiKit.center(UiKit.label(c[0], 60, UiKit.AMBER, true)))
	var list: Array = [["icon_iron", "250 Sắt"], ["shop/core", "1 Lõi"]] if gold else []
	list.append(["up/cards", "%d món: %s. Món nào cũng dễ ra như nhau" % [4 if gold else 2, ", ".join(Meta.GOODS.values().map(func(g: Array) -> String: return g[0]))]])
	if gold:
		list.append(["relic/trail_fire", "Cứ 5 rương thì khoảng 1 rương có %s" % ("40 Pha Lê, vì bạn đã đủ vệt búa" if _all_trails() else "vệt búa")])
	for o: Array in list:
		var p := plate()
		var r := row()
		p.add_child(r)
		r.add_child(UiKit.icon(o[0], 88))
		var t := UiKit.label(o[1], 36)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(t)
		v.add_child(p)
	if gold:
		v.add_child(UiKit.center(UiKit.label(_sure(), 36, UiKit.TEAL, true)))
	var b := UiKit.button(str(c[3]), _open.bind(id), _can_open(id))
	UiKit.face(b, UiKit.tex(Meta.picture(c[2])), 64.0)
	b.disabled = not _can_open(id)
	b.name = "Chest_go"
	v.add_child(b)


## Xem quang cao de nhan qua ngay lan nua. Dang chieu thi bam them khong an.
func _gift_more() -> void:
	if _watching:
		return
	_watching = true
	var ok: bool = await Ads.watch("gift")
	_watching = false
	if not ok:
		return
	var what := Meta.gift_again()
	if not what.is_empty() and m.screen == "market":
		m.show_screen("market")
		reward(what)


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
		b = small("Trang bị", func() -> void:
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
	var line := row()
	tv.add_child(line)
	var lv := UiKit.label("Cấp %d" % at[0], 50, UiKit.TEAL, true)
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(lv)
	var need := UiKit.label("%d / %d" % [at[1], at[2]], 32, UiKit.MUTED, true)
	need.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(need)
	tv.add_child(meter(float(at[1]) / at[2]))
	if not Meta.has_gold():
		var g: Button = UiKit.button("Mở hàng vàng: %s" % m.vault.Shop.money(m.vault.Shop.PACKS.gold.price), m.vault.confirm.bind("gold"), true)
		g.name = "Gold"
		tv.add_child(g)
	var v: VBoxContainer = m._scroll(top)
	var focus: Control
	# chi dung doan duong quanh bac dang cho nhan: di toi cap tram ma dung het thi trang mo rat cham
	var last := maxi(Meta.ROAD.size(), at[0] + 3)
	var from := 1
	while from < last and from <= at[0] and Meta.got("r%d" % from) and (from > Meta.GOLD.size() or Meta.got("g%d" % from) or not Meta.gold_open(from)):
		from += 1
	from = maxi(1, mini(from - 3, last - STRIP + 1))
	var rows: Array[Callable] = []
	var aim := -1
	for i in range(from, mini(last, from + STRIP - 1) + 1):
		rows.append(_step.bind(i, at[0]))
		if aim < 0 and (not Meta.got("r%d" % i) or Meta.gold_open(i)):
			aim = i - from
	m._feed(v, rows, maxi(9, aim + 7))
	if aim >= 0:
		focus = v.get_child(aim)
	if focus and not m.same:
		for k in 2:
			await m.get_tree().process_frame
		if is_instance_valid(focus) and focus.is_inside_tree() and is_instance_valid(m._list) and m.screen == "road":
			(m._list as ScrollContainer).scroll_vertical = int(maxf(0.0, focus.position.y - 160.0))


func _step(i: int, level: int) -> Control:
	var taken := Meta.got("r%d" % i)
	var open := i <= level
	var what := Meta.road_prize(i)
	var p := plate(UiKit.AMBER if open and not taken else UiKit.MUTED, 0.9 if open and not taken else 0.3)
	p.modulate = Color(1, 1, 1, 0.6) if taken else Color.WHITE
	var r := row()
	p.add_child(r)
	var n := UiKit.snug(UiKit.center(UiKit.label(str(i), 48, UiKit.AMBER if open else UiKit.MUTED, true)), 80.0)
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
	if taken:
		r.add_child(done())
	elif not open:
		r.add_child(status("Cấp %d" % i))
	else:
		var b := small("Nhận", func() -> void:
			if Meta.road_claim(i):
				m.show_screen("road")
				reward(what), true)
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
	if taken:
		r.add_child(done())
	elif ready:
		var b := small("Nhận", func() -> void:
			if Meta.gold_claim(i):
				m.show_screen("road")
				reward(what), true)
		b.name = "Gold_%d" % i
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(b)
	elif Meta.has_gold():
		r.add_child(status("Cấp %d" % i))
	else:
		var lock := UiKit.icon("kit/sym_lock", 48)
		lock.custom_minimum_size.x = 200
		lock.modulate = UiKit.AMBER.darkened(0.25)
		r.add_child(lock)
	return p


# --- nhiem vu va thanh tich
func quests() -> void:
	m._root.add_child(UiKit.picture("bg_map", 0.5))
	m._header("Nhiệm vụ", "home")
	var tabs := row()
	for o: Array in [["Hôm nay", false], ["Thành tích", true]]:
		var b := UiKit.tab(o[0], func() -> void:
			feats = o[1]
			m.show_screen("quests"), feats == o[1])
		b.name = "Tab_%s" % o[1]
		m.dot(b, _waiting(o[1]))
		tabs.add_child(b)
	var v: VBoxContainer = m._scroll(tabs)
	if feats:
		var ids := Meta.FEATS.keys()         # nhan duoc thi len dau, xong het thi xuong cuoi
		var at := func(id: String) -> int: return 0 if Meta.feat_ready(id) else 2 if Meta.feat_step(id) >= Meta.FEATS[id][2].size() else 1
		for k in 3:
			for id: String in ids:
				if at.call(id) == k:
					v.add_child(_feat(id))
		return
	var t := Meta.day()
	for id: String in t.q:
		var q: Array = Meta.QUESTS[id]
		var have := Meta.quest_have(id)
		v.add_child(_task(q[0], have, q[2], Meta.QUEST_PAY, id in t.got, have >= q[2], func() -> void:
			if Meta.quest_claim(id):
				m.show_screen("quests")
				reward(Meta.QUEST_PAY), "Quest_" + id, _way(id)))
	var n: int = t.q.filter(func(id: String) -> bool: return id in t.got).size()
	v.add_child(_task("Xong cả ba nhiệm vụ", n, 3, Meta.QUEST_ALL, "all" in t.got, n >= 3, func() -> void:
		if Meta.quest_claim("all"):
			m.show_screen("quests")
			reward(Meta.QUEST_ALL), "Quest_all"))
	if "all" in t.got:
		v.add_child(UiKit.outline(UiKit.center(UiKit.label("Đã xong hết nhiệm vụ hôm nay, mai có nhiệm vụ mới", 36, UiKit.BONE, true))))


## So qua dang cho nhan o moi the.
func _waiting(of_feats: bool) -> int:
	if of_feats:
		return Meta.FEATS.keys().filter(Meta.feat_ready).size()
	var t := Meta.day()
	return t.q.filter(func(id: String) -> bool: return id not in t.got and Meta.quest_done(id)).size() + int("all" not in t.got and t.q.all(func(id: String) -> bool: return id in t.got))


## Bam "Đi" thi toi cho lam viec do: Dau hang, hoac man dang danh.
func _way(id: String) -> Callable:
	return func() -> void:
		if id == "duel":
			m.show_screen("arena")
		else:
			m._open_level(m._next_level())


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


func _task(text: String, have: int, need: int, what: Dictionary, taken: bool, ready: bool, action: Callable, id: String, go := Callable()) -> Control:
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
	gifts.add_child(UiKit.label("%s / %s" % [UiKit.num(have), UiKit.num(need)], 32, UiKit.MUTED))
	for k: String in what:
		gifts.add_child(UiKit.icon(Meta.picture(k), 44))
		gifts.add_child(UiKit.label("+%d" % what[k], 32, UiKit.AMBER, true))
	v.add_child(gifts)
	if taken:
		p.name = id
		r.add_child(done())
	elif ready or go.is_valid():
		var b := small("Nhận" if ready else "Đi", action if ready else go, ready)
		b.disabled = false
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.name = id
		r.add_child(b)
	else:
		p.name = id
	return p


# --- di vat
func relics() -> void:
	m._root.add_child(UiKit.picture("bg_workshop", 0.45))
	m._header("Xưởng", "home")
	var top := plate(UiKit.TEAL, 0.8)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 12)
	top.add_child(tv)
	tv.add_child(UiKit.label("Đang trang bị", 38, UiKit.TEAL, true))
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
			for s: Array in [["normal", 1.0], ["hover", 1.08], ["pressed", 0.7]]:      # chua cho cho nhan, khong de len hinh; `pad` rieng nen khong dung chung khung voi o khac
				var f := UiKit.kit("slot", 0.62, Color(0.75, 1.2, 1.2) * float(s[1]), 22.5)
				f.content_margin_top = 58.0
				b.add_theme_stylebox_override(s[0], f)
			m.badge(b, "Đang dùng", UiKit.TEAL)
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
		v.add_child(UiKit.button("Tháo ra" if on else "Trang bị", func() -> void:
			Meta.wear(id)
			Sfx.play("repair")
			m.show_screen("relics"), not on))
