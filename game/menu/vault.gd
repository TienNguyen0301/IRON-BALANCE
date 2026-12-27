extends RefCounted
## Trang Kho bau (goi mua bang tien that), bang xac nhan, lich su nap, va trang Nhan vat. `m` la menu.gd.

const Meta := preload("res://game/flail/meta.gd")
const Shop := preload("res://game/flail/shop.gd")
const Crew := preload("res://game/flail/crew.gd")
const Stage := preload("res://game/menu/stage.gd")

var m: Control
var look_hero := ""                      ## dang xem ai o trang Nhan vat
var look_outfit := "-"


func _init(menu: Control) -> void:
	m = menu


func _wrap(text: String, size: int, tone := UiKit.MUTED, strong := false) -> Label:
	var l := UiKit.label(text, size, tone, strong)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


# --- cua hang: mot cho duy nhat cho moi thu mua ban, ba the
func counter(tab: String, pic: String) -> VBoxContainer:
	m._root.add_child(UiKit.picture(pic, 0.35))
	m._header("Cửa hàng", "home")
	return m._scroll(m.pages.tabs([["offers", "Ưu đãi"], ["treasury", "Nạp"], ["market", "Chợ"]], tab))


func offers() -> void:
	var v := counter("offers", "bg_treasury")
	if Shop.first_open():
		v.add_child(_first_card())
	var trips := ["trip_4", "trip_2", "trip_1"].filter(func(sku: String) -> bool: return Shop.shown(sku))
	var list := trips.slice(0, 1) + ["starter", "linh"].filter(func(sku: String) -> bool: return Shop.shown(sku))      # chi mot goi hanh trang moi nhat, bay het ra thi roi
	if not list.is_empty():
		m.pages.title(v, "Gói một lần")
		for sku: String in list:
			v.add_child(_offer(sku))
	m.pages.title(v, "Dài hạn")
	v.add_child(_card())
	if not Meta.has_gold():
		v.add_child(_offer("gold", "Thêm hàng quà vàng 30 bậc: %s, đồ nâng cấp và áo Hoàng gia" % _gold_sum()))


## Qua kem lan nap dau.
func _first_card() -> Control:
	var box: PanelContainer = m.pages.plate(UiKit.RED, 1.0)
	(box.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color(0.24, 0.07, 0.06, 0.96)
	var r: HBoxContainer = m.pages.row()
	box.add_child(r)
	r.add_child(UiKit.icon("arena/first_gift", 220))
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.add_theme_constant_override("separation", 8)
	r.add_child(t)
	t.add_child(_wrap("Quà nạp lần đầu", 44, UiKit.AMBER, true))
	t.add_child(_wrap("Mua gói nào cũng được, tặng kèm:", 32, UiKit.BONE))
	t.add_child(_chips(Shop.FIRST))
	var b: Button = m.pages.small("Nạp ngay", m.show_screen.bind("treasury"), true)
	b.name = "First_go"
	b.custom_minimum_size.x = 250
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(b)
	return box


func first() -> void:
	var v: VBoxContainer = m._popup()
	v.add_child(UiKit.icon("arena/first_gift", 340))
	v.add_child(UiKit.center(UiKit.label("QUÀ NẠP LẦN ĐẦU", 58, UiKit.AMBER, true)))
	v.add_child(UiKit.center(UiKit.label("Mua một gói bất kỳ, từ %s, tặng kèm:" % Shop.money(Shop.PACKS.gem_1.price), 38)))
	var f := _chips(Shop.FIRST) as HFlowContainer
	f.alignment = FlowContainer.ALIGNMENT_CENTER
	v.add_child(f)
	v.add_child(UiKit.center(UiKit.label(Meta.Campaign.WEAPONS.dragon.text, 34, UiKit.MUTED)))
	var b := UiKit.button("Chọn gói", m.show_screen.bind("treasury"), true)
	b.name = "First_go"
	v.add_child(b)
	v.add_child(UiKit.button("Để sau", m._close_pop, false))


func treasury() -> void:
	var v := counter("treasury", "bg_treasury")
	if Shop.first_open():
		var tip: PanelContainer = m.pages.plate(UiKit.RED, 0.9)
		tip.add_child(UiKit.center(UiKit.label("Lần nạp đầu tặng thêm búa Đầu rồng và %d Lõi rèn" % Shop.FIRST.core, 32, UiKit.AMBER, true)))
		v.add_child(tip)
	m.pages.title(v, "Pha Lê")
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 16)
	v.add_child(g)
	for i in range(1, 7):
		var sku := "gem_%d" % i
		var p: Dictionary = Shop.PACKS[sku]
		var twice: bool = Shop.bought(sku) == 0
		var b: Button = m.pages.small(Shop.money(p.price), confirm.bind(sku), true)
		b.name = "Pack_" + sku
		var w: Control = m.pages.ware(p.pic, "%d Pha Lê" % Shop.content(sku).gems, "Gấp đôi lần đầu" if twice else p.name, b, UiKit.AMBER if twice else UiKit.MUTED)
		g.add_child(w)
	var h := UiKit.button("Lịch sử và giới hạn nạp", history, false)
	h.name = "History"
	v.add_child(h)


func _gold_sum() -> String:
	var n := 0
	for g: Dictionary in Meta.GOLD:
		n += int(g.get("gems", 0))
	return "%d Pha Lê" % n


## The ngang cua mot goi: hinh, ten, trong goi co gi, gia.
func _offer(sku: String, text := "") -> Control:
	var p: Dictionary = Shop.PACKS[sku]
	var box: PanelContainer = m.pages.plate(UiKit.AMBER, 0.9)
	var r: HBoxContainer = m.pages.row()
	box.add_child(r)
	r.add_child(UiKit.icon(p.pic, 190))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", 8)
	r.add_child(v)
	v.add_child(_wrap(p.name, 42, UiKit.AMBER, true))
	if text != "":
		v.add_child(_wrap(text, 32, UiKit.BONE))
	else:
		v.add_child(_chips(p.what))
	var b: Button = m.pages.small(Shop.money(p.price), confirm.bind(sku), true)
	b.custom_minimum_size.x = 230
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.name = "Pack_" + sku
	r.add_child(b)
	return box


func _chips(what: Dictionary) -> Control:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 18)
	f.add_theme_constant_override("v_separation", 4)
	for k: String in what:
		var c := HBoxContainer.new()
		c.add_theme_constant_override("separation", 6)
		c.add_child(UiKit.icon(Meta.picture(k, what[k]), 44))
		c.add_child(UiKit.label(Meta.label(k, what[k]), 32, UiKit.BONE, true))
		f.add_child(c)
	return f


func _card() -> Control:
	var left := Shop.card_left()
	var due := Shop.card_due()
	if left == 0 and due == 0:
		return _offer("card", "80 Pha Lê ngay và 15 mỗi ngày trong 30 ngày")
	var box: PanelContainer = m.pages.plate(UiKit.TEAL, 0.9)
	var r: HBoxContainer = m.pages.row()
	box.add_child(r)
	r.add_child(UiKit.icon("shop/card", 190))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(v)
	v.add_child(_wrap("Thẻ tháng", 42, UiKit.TEAL, true))
	v.add_child(_wrap("Còn %d ngày" % left if left > 0 else "Đã hết hạn", 34, UiKit.BONE))
	var c := VBoxContainer.new()
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(c)
	var b: Button = m.pages.small("Nhận %d" % (due * Shop.CARD_GEMS) if due > 0 else "Mai nhận tiếp", func() -> void:
		var what := Shop.card_claim()
		if not what.is_empty():
			m.show_screen("offers")
			m.pages.reward(what), due > 0, "gems" if due > 0 else "")
	b.custom_minimum_size.x = 260
	b.name = "Card_claim"
	c.add_child(b)
	if left <= 5:
		var again: Button = m.pages.small("Gia hạn", confirm.bind("card"), true)
		again.custom_minimum_size.x = 260
		again.name = "Pack_card"
		c.add_child(again)
	return box


## Bang xac nhan: ghi ro nhan gi, het bao nhieu, truoc khi mua.
func confirm(sku: String) -> void:
	var p: Dictionary = Shop.PACKS[sku]
	var v: VBoxContainer = m._popup()
	v.add_child(UiKit.icon(p.pic, 240))
	v.add_child(UiKit.center(UiKit.label(p.name, 56, UiKit.AMBER, true)))
	var f := _chips(Shop.content(sku)) as HFlowContainer
	f.alignment = FlowContainer.ALIGNMENT_CENTER
	v.add_child(f)
	if sku == "card":
		v.add_child(UiKit.center(UiKit.label("và 15 Pha Lê mỗi ngày trong 30 ngày", 36)))
	elif sku == "gold":
		v.add_child(UiKit.center(UiKit.label("và hàng quà vàng 30 bậc ở Lộ trình, dùng mãi", 36)))
	v.add_child(UiKit.center(UiKit.label(Shop.money(p.price), 64, UiKit.BONE, true)))
	var why := Shop.refuse(sku)
	if why != "":
		v.add_child(UiKit.center(UiKit.label(why, 38, UiKit.RED, true)))
	else:
		if Shop.TEST:
			v.add_child(UiKit.center(UiKit.label("Bản chơi thử, không trừ tiền thật.", 34, UiKit.TEAL)))
		var b := UiKit.button("Mua thử" if Shop.TEST else "Mua", _buy.bind(sku), true)
		b.name = "Buy_now"
		v.add_child(b)
	v.add_child(UiKit.button("Thôi", m._close_pop, false))


func _buy(sku: String) -> void:
	var what := Shop.buy(sku)
	if what.is_empty():
		confirm(sku)
		return
	m.show_screen(m.screen)
	m.pages.reward(what, "CẢM ƠN BẠN!")


func history() -> void:
	var v: VBoxContainer = m._popup()
	v.add_child(UiKit.center(UiKit.label("Lịch sử nạp", 56, UiKit.AMBER, true)))
	v.add_child(UiKit.center(UiKit.label("Tháng này: %s%s" % [Shop.money(Shop.month_spent()), " (thử)" if Shop.TEST else ""], 40, UiKit.BONE, true)))
	var all := Shop.orders().filter(func(o: Dictionary) -> bool: return o.state == "given")
	all.reverse()
	for o: Dictionary in all.slice(0, 6):
		var r: HBoxContainer = m.pages.row()
		var t := _wrap("%s\n%s · mã %s" % [Shop.PACKS[o.sku].name if Shop.PACKS.has(o.sku) else o.sku, Time.get_date_string_from_unix_time(int(o.at)), o.id], 32, UiKit.BONE)
		r.add_child(t)
		r.add_child(UiKit.label(Shop.money(int(o.price)), 36, UiKit.AMBER, true))
		v.add_child(r)
	if all.is_empty():
		v.add_child(UiKit.center(UiKit.label("Chưa mua gói nào.", 36, UiKit.MUTED)))
	v.add_child(UiKit.center(UiKit.label("Giới hạn nạp mỗi tháng", 34, UiKit.TEAL)))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 12)
	v.add_child(g)
	for c: int in Shop.CAPS:
		var b := UiKit.button("Không đặt" if c == 0 else Shop.money(c), func() -> void:
			Shop.set_cap(c)
			history(), int(Meta.w().cap) == c)
		b.custom_minimum_size.y = 104
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.name = "Cap_%d" % c
		g.add_child(b)
	v.add_child(UiKit.button("Đóng", m._close_pop, false))


# --- nhan vat: ba the thong tin, ky nang, trang phuc
var page := "info"


func crew() -> void:
	if look_hero == "":
		look_hero = Crew.hero()
	if look_outfit == "-" or not Crew.fits(look_hero, look_outfit):
		look_outfit = Crew.outfit() if look_hero == Crew.hero() else ""
	m._root.add_child(UiKit.picture("bg_workshop", 0.55))
	m._header("Nhân vật", "home")
	var h: Dictionary = Crew.HEROES[look_hero]
	var mine := Crew.has_hero(look_hero)
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.custom_minimum_size.y = 580
	var seen := [null]
	var hand: Control = m.lobby.spinner(func() -> Node3D: return seen[0])
	hand.set_anchors_preset(Control.PRESET_FULL_RECT)
	top.add_child(frame)
	if DisplayServer.get_name() != "headless":
		var port := SubViewport.new()
		port.own_world_3d = true
		port.transparent_bg = true
		port.msaa_3d = Viewport.MSAA_2X
		frame.add_child(port)
		var s := Stage.new()
		s.try_hero = look_hero
		s.try_outfit = look_outfit
		s.near = true
		port.add_child(s)
		seen[0] = s
	var cover := Control.new()           # lop hung ngon tay nam tren khung nguoi
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.custom_minimum_size.y = 0
	top.add_child(cover)
	hand.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hand.position = Vector2(0, -592)
	hand.size = Vector2(1040, 570)
	cover.add_child(hand)
	# ten va viec, goc tren trai cua khung nguoi
	var name_of := UiKit.label(h.name, 84, h.tone, true)
	name_of.position = Vector2(8, 4)
	var job := UiKit.label(h.role, 36, UiKit.BONE, true)
	job.position = Vector2(12, 112)
	for l: Label in [name_of, job]:
		l.add_theme_constant_override("outline_size", 18)
		l.add_theme_color_override("font_outline_color", UiKit.INK)
	var over := Control.new()
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.add_child(name_of)
	over.add_child(job)
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size.y = 0
	top.add_child(holder)
	over.position.y = -604
	holder.add_child(over)
	# nut dung / mua
	var b: Button
	if Crew.hero() == look_hero:
		b = m.pages.small("Đang dùng", func() -> void: pass, false)
	elif mine:
		b = m.pages.small("Dùng", func() -> void:
			Meta.w().hero = look_hero
			Progress.save()
			Sfx.play("repair")
			m.show_screen("crew"), true)
	else:
		b = m.pages.small(str(h.gems), func() -> void:
			if Meta.hero_buy(look_hero):
				m.show_screen("crew")
				m.pages.reward({"hero": look_hero}, "NHÂN VẬT MỚI")
			else:
				short(h.gems), true, "gems")
	b.name = "Hero_go"
	b.size = Vector2(250, 100)
	b.position = Vector2(734, -128)
	holder.add_child(b)
	# nam nguoi
	var r: HBoxContainer = m.pages.row()
	r.add_theme_constant_override("separation", 10)
	top.add_child(r)
	for id: String in Crew.HEROES:
		var c := UiKit.image_button("hero/" + id, Crew.HEROES[id].name, func() -> void:
			look_hero = id
			look_outfit = "-"
			m.show_screen("crew"))
		c.name = "Hero_" + id
		c.custom_minimum_size.y = 196
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if id == look_hero:
			c.self_modulate = Color(1.35, 1.25, 1.05)
			c.add_theme_color_override("font_color", UiKit.AMBER)
		if not Crew.has_hero(id):
			var lock := UiKit.icon("kit/sym_lock", 44)
			lock.position = Vector2(12, 10)
			c.add_child(lock)
		m.dot(c, Crew.unspent(id))
		r.add_child(c)
	r = m.pages.row()
	r.add_theme_constant_override("separation", 10)
	top.add_child(r)
	for o: Array in [["info", "Thông tin"], ["skills", "Kỹ năng"], ["wear", "Trang phục"]]:
		var t := UiKit.button(o[1], func() -> void:
			page = o[0]
			m.show_screen("crew"), page == o[0])
		t.name = "Page_" + o[0]
		t.custom_minimum_size.y = 100
		t.add_theme_font_size_override("font_size", 36)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(t)
	var v: VBoxContainer = m._scroll(top)
	match page:
		"info": _about(v, look_hero)
		"skills": m.arena.skills(v, look_hero)
		"wear": _closet(v)


## Chi so, net rieng, don no, tieu su.
func _about(v: VBoxContainer, id: String) -> void:
	var h: Dictionary = Crew.HEROES[id]
	if not Crew.has_hero(id):
		var by: Dictionary = {"stars": Progress.war_total(), "best": int(Progress.war.best), "cups": int(m.arena.Ranks.book().top)}
		var free: PanelContainer = m.pages.plate(UiKit.TEAL, 0.9)
		free.add_child(UiKit.center(UiKit.label("Lấy miễn phí: %s (đang %d / %d)" % [h.by[2], by[h.by[0]], h.by[1]], 34, UiKit.TEAL, true)))
		v.add_child(free)
	var box: PanelContainer = m.pages.plate(h.tone, 0.7)
	v.add_child(box)
	var g := VBoxContainer.new()
	g.add_theme_constant_override("separation", 12)
	box.add_child(g)
	var arm := Meta.Campaign.weapon()
	var more := Crew.extra(id, Meta.Campaign.WEAPONS[arm], Crew.forged(arm))
	for q: String in Crew.STATS:
		var o := [Crew.STATS[q][0], int(h.stats[q]), int(more[q]), Crew.STATS[q][4]]
		var r: HBoxContainer = m.pages.row()
		g.add_child(r)
		var l := UiKit.label(o[0], 34, UiKit.BONE, true)
		l.custom_minimum_size.x = 230
		r.add_child(l)
		var bar: Control = m.pages.meter(clampf(float(o[1] + o[2]) / o[3], 0.05, 1.0), h.tone, 30.0)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(bar)
		var n := UiKit.label(str(o[1]) if o[2] == 0 else "%d %+d" % [o[1], o[2]], 34, UiKit.AMBER, true)
		n.custom_minimum_size.x = 170
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.add_child(n)
	v.add_child(_fact("arena/fury_" + id, "Đòn nộ: %s" % h.fury[0], h.fury[1], h.tone))
	v.add_child(_fact("relic/badge", "Nét riêng", h.trait, UiKit.TEAL))
	v.add_child(_fact("icon_blueprint", "Tiểu sử", h.bio, UiKit.MUTED))


func _fact(pic: String, head: String, text: String, tone: Color) -> Control:
	var p: PanelContainer = m.pages.plate(tone, 0.7)
	var r: HBoxContainer = m.pages.row()
	p.add_child(r)
	var i := UiKit.icon(pic, 132)
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(i)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(t)
	t.add_child(_wrap(head, 38, tone if tone != UiKit.MUTED else UiKit.BONE, true))
	t.add_child(_wrap(text, 33, UiKit.BONE))
	return p


func _closet(v: VBoxContainer) -> void:
	var list := Crew.OUTFITS.keys().filter(func(id: String) -> bool: return id != "" and Crew.fits(look_hero, id))
	list.sort_custom(func(a: String, b: String) -> bool: return Crew.OUTFITS[a].size() > Crew.OUTFITS[b].size())      # bo do rieng len dau
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	v.add_child(g)
	for id: String in [""] + list:
		g.add_child(_outfit(id))


## The trang phuc: bam hinh de mac thu len nguoi o tren, bam nut de mac hoac mua.
func _outfit(id: String) -> Control:
	var o: Array = Crew.OUTFITS[id]
	var mine := Crew.has_outfit(id)
	var on := Crew.outfit() == id and Crew.hero() == look_hero
	var p: PanelContainer = m.pages.plate(UiKit.AMBER if id == look_outfit else UiKit.MUTED, 1.0 if id == look_outfit else 0.4)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 8)
	p.add_child(c)
	var see := Button.new()
	see.name = "See_" + id
	see.focus_mode = Control.FOCUS_NONE
	see.custom_minimum_size = Vector2(0, 230)
	see.icon = UiKit.tex(Crew.portrait(look_hero, id))
	see.expand_icon = true
	see.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for state: String in ["normal", "hover", "pressed"]:
		see.add_theme_stylebox_override(state, UiKit.box(Color(o[1], 0.28), 16))
	see.pressed.connect(func() -> void:
		Sfx.play("tap")
		look_outfit = id
		m.show_screen("crew"))
	c.add_child(see)
	var name_of := UiKit.center(UiKit.label(o[0], 34, UiKit.BONE, true))
	name_of.custom_minimum_size.x = 180
	c.add_child(name_of)
	var b: Button
	if on:
		b = m.pages.small("Đang mặc", func() -> void: pass, false)
	elif mine:
		b = m.pages.small("Mặc", func() -> void:
			Meta.w().outfit = id
			if Crew.has_hero(look_hero):
				Meta.w().hero = look_hero
			look_outfit = id
			Progress.save()
			Sfx.play("repair")
			m.show_screen("crew"), true)
	elif o[4] > 0:
		b = m.pages.small(str(o[4]), func() -> void:
			if Meta.outfit_buy(id):
				look_outfit = id
				m.show_screen("crew")
				m.pages.reward({"outfit": id})
			else:
				short(o[4]), true, "gems")
	else:
		b = m.pages.small({"dawn": "Gói ưu đãi", "royal": "Lộ trình", "ember": "45 sao Khó"}.get(id, "Bản đồ"), m.show_screen.bind({"dawn": "offers", "royal": "road"}.get(id, "map")), true)
	b.custom_minimum_size.x = 0
	b.name = "Wear_" + id
	c.add_child(b)
	return p


## Thieu Pha Le: noi thieu bao nhieu va hai cach co them.
func short(price: int) -> void:
	Sfx.play("deny")
	var v: VBoxContainer = m._popup()
	v.add_child(UiKit.icon("relic/gem", 170))
	v.add_child(UiKit.center(UiKit.label("Còn thiếu %d Pha Lê" % (price - Meta.gems()), 54, UiKit.AMBER, true)))
	v.add_child(UiKit.button("Làm nhiệm vụ", m.show_screen.bind("quests"), true))
	v.add_child(UiKit.button("Nạp Pha Lê", m.show_screen.bind("treasury"), false))
	v.add_child(UiKit.button("Đóng", m._close_pop, false))
