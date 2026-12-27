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


# --- kho bau
func treasury() -> void:
	m._root.add_child(UiKit.picture("bg_treasury", 0.25))
	m._header("Kho báu", "home")
	var v: VBoxContainer = m._scroll()
	if Shop.TEST:
		var p: PanelContainer = m.pages.plate(UiKit.TEAL, 0.9)
		p.add_child(_wrap("Bản chơi thử: bấm mua là nhận luôn, không trừ tiền thật.", 34, UiKit.TEAL, true))
		v.add_child(p)
	var trips := ["trip_4", "trip_2", "trip_1"].filter(func(sku: String) -> bool: return Shop.shown(sku))
	var offers := trips.slice(0, 1) + ["starter", "linh"].filter(func(sku: String) -> bool: return Shop.shown(sku))      # chi mot goi hanh trang moi nhat, bay het ra thi roi
	if not offers.is_empty():
		m.pages.title(v, "Ưu đãi", "Mỗi gói chỉ mua một lần")
		for sku: String in offers:
			v.add_child(_offer(sku))
	m.pages.title(v, "Dài hạn")
	v.add_child(_card())
	if not Meta.has_gold():
		v.add_child(_offer("gold", "Mở thêm hàng quà vàng 30 bậc: %s, đồ nâng cấp và áo Hoàng gia. Bậc đã qua nhận được ngay." % _gold_sum()))
	m.pages.title(v, "Pha Lê", "Lần đầu mua mỗi gói được gấp đôi")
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
	m.pages.title(v, "Pha Lê dùng làm gì")
	var r: HBoxContainer = m.pages.row()
	v.add_child(r)
	for o: Array in [["face_linh", "Nhân vật", "crew"], ["shop/core", "Rèn búa", "workshop"], ["relic/chest_gold", "Rương, vệt búa", "market"]]:
		var b := UiKit.image_button(o[0], o[1], m.show_screen.bind(o[2]))
		b.custom_minimum_size.y = 220
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(b)
	v.add_child(_wrap("Không mua gì vẫn chơi hết game: nhân vật, Lõi rèn và Pha Lê đều kiếm được khi chơi.", 32, UiKit.BONE))
	var h := UiKit.button("Lịch sử và giới hạn nạp", history, false, "gear")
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
		v.add_child(_wrap("Mua lẻ khoảng %s" % Shop.money(Shop.worth(sku)), 30))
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
		return _offer("card", "Nhận ngay 80 Pha Lê, rồi mỗi ngày 15 trong 30 ngày (tổng 530). Quên một ngày thì hôm sau nhận bù.")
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
			m.show_screen("treasury")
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
		var b := UiKit.button("Mua thử" if Shop.TEST else "Mua", _buy.bind(sku), true, "forward")
		b.name = "Buy_now"
		v.add_child(b)
	v.add_child(UiKit.button("Thôi", m._close_pop, false, "close"))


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
	v.add_child(UiKit.center(UiKit.label("Giới hạn mỗi tháng: quá mức này thì game không cho mua nữa", 34, UiKit.TEAL)))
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
	v.add_child(UiKit.button("Đóng", m._close_pop, false, "close"))


# --- nhan vat va trang phuc
func crew() -> void:
	if look_hero == "":
		look_hero = Crew.hero()
	if look_outfit == "-":
		look_outfit = Crew.outfit()
	m._root.add_child(UiKit.picture("bg_workshop", 0.55))
	m._header("Nhân vật", "home")
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.custom_minimum_size.y = 560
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
	var h: Dictionary = Crew.HEROES[look_hero]
	var mine := Crew.has_hero(look_hero)
	var info: PanelContainer = m.pages.plate(UiKit.TEAL if mine else UiKit.MUTED, 0.8)
	top.add_child(info)
	var r: HBoxContainer = m.pages.row()
	info.add_child(r)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(t)
	t.add_child(_wrap(h.name, 48, UiKit.AMBER, true))
	t.add_child(_wrap(h.text, 34, UiKit.BONE))
	if not mine:
		var have: int = Progress.war_total() if h.by[0] == "stars" else int(Progress.war.best)
		t.add_child(_wrap("Lấy miễn phí: %s (đang %d)" % [h.by[2], have], 32, UiKit.TEAL))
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
	b.custom_minimum_size.x = 230
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(b)
	var v: VBoxContainer = m._scroll(top)
	r = m.pages.row()
	v.add_child(r)
	for id: String in Crew.HEROES:
		var c := UiKit.image_button("face_an" if id == "an" else Meta.picture("hero", id), Crew.HEROES[id].name, func() -> void:
			look_hero = id
			m.show_screen("crew"))
		c.name = "Hero_" + id
		c.custom_minimum_size.y = 230
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if id == look_hero:
			m.badge(c, "Đang xem", UiKit.AMBER)
		elif not Crew.has_hero(id):
			m.badge(c, "Chưa có", UiKit.MUTED)
		r.add_child(c)
	m.arena.skills(v, look_hero)
	m.pages.title(v, "Trang phục", "Chỉ đổi màu áo, mặc được cho cả ba người")
	for id: String in Crew.OUTFITS:
		v.add_child(_outfit(id))


func _outfit(id: String) -> Control:
	var o: Array = Crew.OUTFITS[id]
	var mine := Crew.has_outfit(id)
	var on := Crew.outfit() == id
	var p: PanelContainer = m.pages.plate(UiKit.AMBER if id == look_outfit else UiKit.MUTED, 0.9 if id == look_outfit else 0.4)
	var r: HBoxContainer = m.pages.row()
	p.add_child(r)
	var dots := Control.new()
	dots.custom_minimum_size = Vector2(190, 84)
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots.draw.connect(func() -> void:
		for i in 3:
			dots.draw_circle(Vector2(36 + i * 56, 42), 34, UiKit.INK)
			dots.draw_circle(Vector2(36 + i * 56, 42), 29, o[1 + i]))
	r.add_child(dots)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(t)
	t.add_child(_wrap(o[0], 38, UiKit.BONE, true))
	if o[5] != "" and not mine:
		t.add_child(_wrap("Có ở: " + o[5], 30))
	if id != look_outfit:
		var see: Button = m.pages.small("Xem", func() -> void:
			look_outfit = id
			m.show_screen("crew"), false)
		see.disabled = false
		see.custom_minimum_size.x = 150
		see.name = "See_" + id
		r.add_child(see)
	var b: Button
	if on:
		b = m.pages.small("Đang mặc", func() -> void: pass, false)
	elif mine:
		b = m.pages.small("Mặc", func() -> void:
			Meta.w().outfit = id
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
		b = m.pages.small({"dawn": "Kho báu", "royal": "Kho báu"}.get(id, "Bản đồ"), m.show_screen.bind("treasury" if id != "ember" else "map"), true)
	b.custom_minimum_size.x = 230
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.name = "Wear_" + id
	r.add_child(b)
	return p


## Thieu Pha Le: noi thieu bao nhieu va hai cach co them.
func short(price: int) -> void:
	Sfx.play("deny")
	var v: VBoxContainer = m._popup()
	v.add_child(UiKit.icon("relic/gem", 170))
	v.add_child(UiKit.center(UiKit.label("Còn thiếu %d Pha Lê" % (price - Meta.gems()), 54, UiKit.AMBER, true)))
	v.add_child(UiKit.button("Làm nhiệm vụ", m.show_screen.bind("quests"), true, "forward"))
	v.add_child(UiKit.button("Tới Kho báu", m.show_screen.bind("treasury"), false))
	v.add_child(UiKit.button("Đóng", m._close_pop, false, "close"))
