extends RefCounted
## Trang Cua hang (goi mua bang tien that, Pha Le mien phi), lich su nap, va trang Nhan vat. `m` la menu.gd.
## Bam gia la mua luon: trong goi co gi phai thay du tren the truoc khi bam.

const Meta := preload("res://game/flail/meta.gd")
const Shop := preload("res://game/flail/shop.gd")
const Crew := preload("res://game/flail/crew.gd")
const Stage := preload("res://game/menu/stage.gd")
const Ads := preload("res://game/core/ads.gd")
const Juice := preload("res://game/core/juice.gd")

var m: Control
var _port: SubViewport                   ## khung nguoi 3D o trang Nhan vat
var look_hero := ""                      ## dang xem ai o trang Nhan vat
var look_outfit := "-"
var _busy := false                       ## dang xu ly mot lan mua hay mot quang cao, bam nua thi bo qua


func _init(menu: Control) -> void:
	m = menu


func _wrap(text: String, size: int, tone := UiKit.MUTED, strong := false) -> Label:
	var l := UiKit.label(text, size, tone, strong)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


# --- cua hang: mot cho duy nhat cho moi thu mua ban, ba the
func counter(tab: String, pic: String) -> VBoxContainer:
	m._root.add_child(UiKit.picture(pic, 0.55))
	m._header("Cửa hàng", "home")
	var v: VBoxContainer = m._scroll(m.pages.tabs([["offers", "Ưu đãi"], ["treasury", "Nạp"], ["market", "Chợ"]], tab))
	if tab == "market":                  # pages.market() bay tiep phan con lai, xong thi muc doi Sat ve cho ngay duoi hang trong ngay
		var box := _trade()
		v.add_child(box)
		_settle_trade.call_deferred(v, box)
	return v


func _settle_trade(v: VBoxContainer, box: Control) -> void:
	if not is_instance_valid(v) or not is_instance_valid(box):
		return
	for i in v.get_child_count():
		if v.get_child(i) != box and v.get_child(i).find_child("Deal_0", true, false):
			v.move_child(box, i)
			return


## Doi Sat lay Loi va Pha Le, moi ngay vai lan, lan sau dat hon.
func _trade() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	m.pages.title(v, "Đổi Sắt")
	var r: HBoxContainer = m.pages.row()
	v.add_child(r)
	for k: String in Meta.TRADES:
		var o := Meta.trade(k)
		var full: bool = k == "core" and Meta.core_need() == 0
		var on: bool = not o.is_empty() and not full
		var b: Button = m.pages.small(UiKit.num(o[1]) if on else "Đã đủ" if full else "Mai có tiếp", func() -> void:
			var what := Meta.trade_buy(k)
			if not what.is_empty():
				m.show_screen("market")
				m.pages.reward(what), on and Progress.iron >= o[1], "iron" if on else "")
		b.name = "Trade_" + k
		var left := Meta.trade_left(k)
		r.add_child(m.pages.ware(Meta.picture(k), Meta.describe({k: o[0] if not o.is_empty() else Meta.TRADES[k][0][0]}), "Đủ để rèn mọi đầu búa" if full else "Còn %d lần hôm nay" % left if left > 0 else "Đã hết lượt hôm nay", b))
	return v


func offers() -> void:
	var v := counter("offers", "bg_treasury")
	if Shop.first_open():
		v.add_child(_first_card())
	var star := Shop.star_offer()
	if star != "":
		v.add_child(_big(star))
	var trips := ["trip_4", "trip_2", "trip_1"].filter(func(sku: String) -> bool: return Shop.shown(sku))      # chi mot goi hanh trang moi nhat, bay het ra thi roi
	var more := (trips.slice(0, 1) + ["linh"]).filter(func(sku: String) -> bool: return sku != star and Shop.shown(sku))
	if not more.is_empty():
		m.pages.title(v, "Gói một lần")
		for sku: String in more:
			v.add_child(_offer(sku))
	m.pages.title(v, "Quyền lợi dài hạn")
	v.add_child(_card())
	for sku: String in ["gold", "noads"]:
		v.add_child(_offer(sku))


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
	t.add_child(_wrap("Mua gói bất kỳ, tặng kèm:", 32, UiKit.BONE))
	t.add_child(_chips(Shop.first_what()))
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
	v.add_child(_tiles(Shop.first_what()))
	if Shop.first_what().has("arm"):
		v.add_child(UiKit.center(UiKit.label(Meta.Campaign.WEAPONS.dragon.text, 34, UiKit.MUTED)))
	var b := UiKit.button("Chọn gói", m.show_screen.bind("treasury"), true)
	b.name = "First_go"
	v.add_child(b)
	v.add_child(UiKit.button("Để sau", m._close_pop, false))


func treasury() -> void:
	var v := counter("treasury", "bg_treasury")
	v.add_child(_free())
	if Shop.first_open():
		var tip: PanelContainer = m.pages.plate(UiKit.RED, 0.9)
		tip.add_child(UiKit.center(UiKit.label("Lần nạp đầu tặng thêm: %s" % Meta.describe(Shop.first_what()), 32, UiKit.AMBER, true)))
		v.add_child(tip)
	m.pages.title(v, "Pha Lê")
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 16)
	v.add_child(g)
	for i in range(1, 7):
		g.add_child(_gem("gem_%d" % i, i == 6))
	if Shop.shown("noads"):
		v.add_child(_offer("noads"))
	var h := UiKit.button("Lịch sử và giới hạn nạp", history, false)
	h.name = "History"
	v.add_child(h)


## Mot goi Pha Le: so to, lan dau thi ghi ro phan tang.
func _gem(sku: String, best: bool) -> Control:
	var p: Dictionary = Shop.PACKS[sku]
	var twice: bool = Shop.bought(sku) == 0
	var box: PanelContainer = m.pages.plate(UiKit.AMBER, 1.0 if best else 0.45)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if best:
		var look := box.get_theme_stylebox("panel") as StyleBoxFlat
		look.bg_color = Color(0.25, 0.17, 0.06, 0.95)
		look.set_border_width_all(6)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	box.add_child(v)
	v.add_child(UiKit.icon(p.pic, 164))
	v.add_child(UiKit.center(UiKit.label(UiKit.num(int(Shop.content(sku).gems)), 50, UiKit.BONE, true)))
	var note := UiKit.center(UiKit.label("%s + %s tặng" % [UiKit.num(p.what.gems), UiKit.num(p.what.gems)] if twice else "Pha Lê", 28, UiKit.TEAL if twice else UiKit.MUTED, twice))
	v.add_child(note)
	v.add_child(UiKit.center(UiKit.label("Lợi nhất" if best else "Lần đầu gấp đôi" if twice else p.name, 28, UiKit.AMBER if best else UiKit.MUTED, best)))
	var b: Button = m.pages.small(Shop.money(p.price), buy.bind(sku), true)
	b.custom_minimum_size = Vector2(0, 104)
	b.name = "Pack_" + sku
	v.add_child(b)
	return box


## Pha Le mien phi: xem quang cao, moi ngay may lan, lan sau nhieu hon mot chut.
func _free() -> Control:
	var left := Ads.left("gems")
	var all := Shop.AD_GEMS.size()
	var box: PanelContainer = m.pages.plate(UiKit.TEAL if left > 0 else UiKit.MUTED, 0.9 if left > 0 else 0.4)
	var r: HBoxContainer = m.pages.row()
	box.add_child(r)
	r.add_child(UiKit.icon("relic/gem", 130))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", 6)
	r.add_child(v)
	v.add_child(_wrap("Pha Lê miễn phí", 42, UiKit.TEAL, true))
	v.add_child(_wrap("Còn %d lần hôm nay" % left if left > 0 else "Ngày mai có thêm %d lần" % all, 32, UiKit.BONE))
	var steps: HBoxContainer = m.pages.row()
	steps.add_theme_constant_override("separation", 10)
	v.add_child(steps)
	for i in all:
		var now := i == all - left
		var l := UiKit.center(UiKit.label("+%d" % Shop.AD_GEMS[i], 30, UiKit.INK if now else UiKit.BONE if i > all - left else UiKit.MUTED, true))
		var s := UiKit.box(UiKit.TEAL if now else Color(0, 0, 0, 0.45), 12)
		s.set_content_margin_all(4)
		l.add_theme_stylebox_override("normal", s)
		l.custom_minimum_size.x = 62
		if i < all - left:
			l.modulate.a = 0.45
		steps.add_child(l)
	var b: Button = m.pages.small("Đã hết" if left == 0 else "Nhận", free_gems, left > 0)
	if left > 0:
		Ads.mark(b)
	b.custom_minimum_size = Vector2(330, 112)
	b.add_theme_font_size_override("font_size", 38)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.name = "Free_gems"
	r.add_child(b)
	return box


func free_gems() -> void:
	if _busy:
		return
	_busy = true
	var n := Shop.ad_gems(Ads.left("gems"))
	var ok: bool = await Ads.watch("gems")
	_busy = false
	if not ok:
		return
	var what := {"gems": n}
	Meta.give(what)
	m.show_screen(m.screen)
	m.pages.reward(what)


func _gold_sum() -> String:
	var n := 0
	for g: Dictionary in Meta.GOLD:
		n += int(g.get("gems", 0))
	return "%d Pha Lê" % n


## Dong ghi them cho goi co quyen loi ngoai mon do nhan ngay.
func _note(sku: String) -> String:
	match sku:
		"card": return "Thêm %d Pha Lê mỗi ngày trong %d ngày" % [Shop.CARD_GEMS, Shop.CARD_DAYS]
		"gold": return "Mở 30 phần quà vàng ở Lộ trình, có %s" % _gold_sum()
		"noads": return "Nhận thưởng ngay, không cần xem"
	return ""


## Goi noi nhat trang: hinh to, tung mon mot o, nut gia rong het the.
func _big(sku: String) -> Control:
	var p: Dictionary = Shop.PACKS[sku]
	var box: PanelContainer = m.pages.plate(UiKit.AMBER, 1.0)
	var look := box.get_theme_stylebox("panel") as StyleBoxFlat
	look.bg_color = Color(0.25, 0.17, 0.06, 0.96)
	look.set_border_width_all(6)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	box.add_child(v)
	var r: HBoxContainer = m.pages.row()
	r.add_theme_constant_override("separation", 26)
	v.add_child(r)
	r.add_child(UiKit.icon(p.pic, 190))
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(t)
	t.add_child(_wrap(Shop.title(sku), 56, UiKit.AMBER, true))
	t.add_child(_wrap("Chỉ bán một lần", 34, UiKit.BONE))
	v.add_child(_tiles(p.what))
	var b := UiKit.button(Shop.money(p.price), buy.bind(sku), true)
	b.add_theme_font_size_override("font_size", 54)
	b.name = "Pack_" + sku
	v.add_child(b)
	b.ready.connect(func() -> void: Juice.shine(b))
	return box


## Moi mon mot o: hinh, so luong, ten.
func _tiles(what: Dictionary) -> Control:
	var r: HBoxContainer = m.pages.row()
	r.add_theme_constant_override("separation", 12)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	for k: String in what:
		var cell := PanelContainer.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var s := UiKit.box(Color(0, 0, 0, 0.42), 20)
		s.set_content_margin_all(10)
		cell.add_theme_stylebox_override("panel", s)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		cell.add_child(v)
		v.add_child(UiKit.icon(Meta.picture(k, what[k]), 112))
		var many := what[k] is int or what[k] is float
		var name_of: String = Meta.NAMES[k] if Meta.NAMES.has(k) else Meta.GOODS[k][0] if many else {"outfit": "Áo", "hero": "Nhân vật", "arm": "Đầu búa", "skin": "Vệt búa"}[k]
		var big: String = UiKit.num(int(what[k])) if many else {"outfit": Crew.OUTFITS, "arm": Meta.Campaign.WEAPONS, "hero": Crew.HEROES, "skin": Meta.SKINS}[k][what[k]][0 if k in ["outfit", "skin"] else "name"]
		for o: Array in [[big, 42 if many else 32, UiKit.BONE, true], [name_of, 28, UiKit.MUTED, false]]:
			var l := UiKit.center(UiKit.label(o[0], o[1], o[2], o[3]))
			l.custom_minimum_size = Vector2(150, 56 if o[3] else 0)
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			v.add_child(l)
		r.add_child(cell)
	return r


## The ngang cua mot goi: hinh, ten, trong goi co gi, gia.
func _offer(sku: String) -> Control:
	var p: Dictionary = Shop.PACKS[sku]
	var mine: bool = p.get("once", false) and Shop.bought(sku) > 0
	var box: PanelContainer = m.pages.plate(UiKit.MUTED if mine else UiKit.AMBER, 0.4 if mine else 0.9)
	var r: HBoxContainer = m.pages.row()
	box.add_child(r)
	r.add_child(UiKit.icon(p.pic, 130 if mine else 184))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", 8)
	r.add_child(v)
	v.add_child(_wrap(Shop.title(sku), 42, UiKit.BONE if mine else UiKit.AMBER, true))
	if not mine:
		v.add_child(_chips(p.what))
	if _note(sku) != "":
		v.add_child(_wrap(_note(sku), 32, UiKit.MUTED if mine else UiKit.BONE))
	var b: Button = m.pages.small("Đã có" if mine else Shop.money(p.price), buy.bind(sku), not mine)
	b.custom_minimum_size = Vector2(230, 104)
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
		return _offer("card")
	var box: PanelContainer = m.pages.plate(UiKit.TEAL, 0.9)
	var r: HBoxContainer = m.pages.row()
	box.add_child(r)
	r.add_child(UiKit.icon("shop/card", 190))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(v)
	v.add_child(_wrap(Shop.title("card"), 42, UiKit.TEAL, true))
	v.add_child(_wrap("Còn %d ngày" % left if left > 0 else "Đã hết hạn", 34, UiKit.BONE))
	if left <= 5:
		v.add_child(_wrap("Gia hạn: %d Pha Lê, thêm %d ngày" % [Shop.PACKS.card.what.gems, Shop.CARD_DAYS], 28, UiKit.MUTED))
	var c := VBoxContainer.new()
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(c)
	var b: Button = m.pages.small("Nhận %d" % (due * Shop.CARD_GEMS) if due > 0 else "Mai nhận", func() -> void:
		var what := Shop.card_claim()
		if not what.is_empty():
			m.show_screen("offers")
			m.pages.reward(what), due > 0, "gems" if due > 0 else "")
	b.custom_minimum_size.x = 300
	b.add_theme_font_size_override("font_size", 32)
	b.name = "Card_claim"
	c.add_child(b)
	if left <= 5:
		var again: Button = m.pages.small(Shop.money(Shop.PACKS.card.price), buy.bind("card"), true)
		again.custom_minimum_size.x = 300
		again.name = "Pack_card"
		c.add_child(again)
	return box


## Bien o sanh va nut o Lo trinh goi vao day. O sanh chua thay trong goi co gi nen mo the hang; cho khac thi mua luon.
func confirm(sku: String) -> void:
	if m.screen == "home":
		look(sku)
	else:
		buy(sku)


## The hang cua mot goi: du mon nhan duoc, bam gia la mua.
func look(sku: String) -> void:
	var p: Dictionary = Shop.PACKS[sku]
	var v: VBoxContainer = m._popup()
	v.add_child(UiKit.icon(p.pic, 230))
	v.add_child(UiKit.center(UiKit.label(Shop.title(sku), 60, UiKit.AMBER, true)))
	if p.get("once", false):
		v.add_child(UiKit.center(UiKit.label("Chỉ bán một lần", 34, UiKit.MUTED)))
	v.add_child(_tiles(Shop.content(sku)))
	if _note(sku) != "":
		v.add_child(UiKit.center(UiKit.label(_note(sku), 36)))
	if Shop.first_open():
		v.add_child(UiKit.center(UiKit.label("Lần nạp đầu tặng thêm: %s" % Meta.describe(Shop.first_what()), 32, UiKit.TEAL, true)))
	var b := UiKit.button(Shop.money(p.price), buy.bind(sku), true)
	b.add_theme_font_size_override("font_size", 56)
	b.name = "Pack_" + sku
	v.add_child(b)
	Juice.shine(b)
	v.add_child(UiKit.button("Đóng", m._close_pop, false))


## Mua luon: che man hinh mot nhip, giao hang, hien qua. Bam hai lan van chi mot don.
func buy(sku: String) -> void:
	if _busy:
		return
	var why := Shop.refuse(sku)
	if why != "":
		_sorry(why)
		return
	_busy = true
	m._close_pop()
	var shade := _working()
	if DisplayServer.get_name() != "headless":
		await m.get_tree().create_timer(0.55).timeout
	var what: Dictionary = await Shop.buy(sku)
	_busy = false
	shade.queue_free()
	if what.is_empty():
		_sorry("Không nhận được gói. Hãy thử lại")
		return
	m.show_screen(m.screen)
	m.pages.reward(what, Shop.title(sku).to_upper())
	Juice.burst(m._pop, m._pop.size * Vector2(0.5, 0.3), "paper")


func _working() -> Control:
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.03, 0.04, 0.75)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.z_index = 60
	m.add_child(shade)
	var wheel := Control.new()
	wheel.set_anchors_preset(Control.PRESET_CENTER)
	wheel.draw.connect(func() -> void:
		wheel.draw_arc(Vector2.ZERO, 58.0, 0.0, TAU, 48, Color(UiKit.BONE, 0.18), 14.0, true)
		wheel.draw_arc(Vector2.ZERO, 58.0, 0.0, 1.7, 20, UiKit.AMBER, 14.0, true))
	shade.add_child(wheel)
	wheel.create_tween().set_loops().tween_property(wheel, "rotation", TAU, 0.7).from(0.0)
	var l := UiKit.center(UiKit.label("Đang xử lý", 44, UiKit.BONE, true))
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	l.position += Vector2(-300, 100)
	l.size = Vector2(600, 60)
	shade.add_child(l)
	return shade


func _sorry(why: String) -> void:
	Sfx.play("deny")
	var v: VBoxContainer = m._popup()
	v.add_child(UiKit.center(UiKit.label(why, 44, UiKit.AMBER, true)))
	if int(Meta.w().cap) > 0:
		v.add_child(UiKit.button("Đổi giới hạn nạp", history, true))
	v.add_child(UiKit.button("Đóng", m._close_pop, false))


func history() -> void:
	var v: VBoxContainer = m._popup()
	v.add_child(UiKit.center(UiKit.label("Gói đã nhận", 56, UiKit.AMBER, true)))
	v.add_child(UiKit.center(UiKit.label("Tổng giá gói tháng này: %s" % Shop.money(Shop.month_spent()), 38, UiKit.BONE, true)))
	var all := Shop.orders().filter(func(o: Dictionary) -> bool: return o.state == "given")
	all.reverse()
	for o: Dictionary in all.slice(0, 6):
		var r: HBoxContainer = m.pages.row()
		var t := _wrap("%s\n%s · mã %s" % [Shop.title(o.sku), Time.get_date_string_from_unix_time(int(o.at)), o.id], 32, UiKit.BONE)
		r.add_child(t)
		r.add_child(UiKit.label(Shop.money(int(o.price)), 36, UiKit.AMBER, true))
		v.add_child(r)
	if all.is_empty():
		v.add_child(UiKit.center(UiKit.label("Chưa có gói nào", 36, UiKit.MUTED)))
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
		var who := "%s %s" % [look_hero, look_outfit]
		if is_instance_valid(_port) and _port.get_meta("who") == who:      # doi the thi mang nguyen nguoi dang dung sang, khoi dung lai va khoi chop
			_port.get_parent().remove_child(_port)
			frame.add_child(_port)
			seen[0] = _port.get_child(0)
		else:
			var port := SubViewport.new()
			port.own_world_3d = true
			port.transparent_bg = true
			port.msaa_3d = Viewport.MSAA_2X
			port.set_meta("who", who)
			frame.add_child(port)
			var s := Stage.new()
			s.try_hero = look_hero
			s.try_outfit = look_outfit
			s.near = true
			s.ready.connect(func() -> void: s.camera.h_offset -= 0.22)      # nguoi dung lech phai, chua cho cho ten ben trai
			port.add_child(s)
			seen[0] = s
			_port = port
			if not m.flow.tabbed and m.same:      # vua chon nguoi khac: buoc ra chu khong hien bup mot cai
				m.Flow.ride(frame, Vector2(0, 46), 0.26)
				frame.modulate.a = 0.0
				frame.create_tween().tween_property(frame, "modulate:a", 1.0, 0.14)
	var cover := Control.new()           # lop hung ngon tay nam tren khung nguoi
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.custom_minimum_size.y = 0
	top.add_child(cover)
	hand.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hand.position = Vector2(0, -592)
	hand.size = Vector2(1040, 570)
	cover.add_child(hand)
	# ten va viec, goc tren trai cua khung nguoi
	var name_of := UiKit.label(h.name, 76, h.tone, true)
	name_of.position = Vector2(8, 4)
	var job := UiKit.label(h.role, 36, UiKit.BONE, true)
	job.position = Vector2(12, 104)
	job.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	job.size.x = 325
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
		b = m.pages.small("Đang chọn", func() -> void: pass, false)
	elif mine:
		b = m.pages.small("Chọn", func() -> void:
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
		var t := UiKit.tab(o[1], func() -> void:
			page = o[0]
			m.show_screen("crew"), page == o[0])
		t.name = "Page_" + o[0]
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
		free.add_child(UiKit.center(UiKit.label("Miễn phí: %s (%d / %d)" % [h.by[2], by[h.by[0]], h.by[1]], 34, UiKit.TEAL, true)))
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
	v.add_child(_fact("arena/fury_" + id, "Nộ: %s" % h.fury[0], h.fury[1], h.tone))
	v.add_child(_fact("relic/badge", "Đặc điểm", h.trait, UiKit.TEAL))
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
		b = m.pages.small("Đang dùng", func() -> void: pass, false)
	elif not Crew.has_hero(look_hero) and (mine or o.size() > 6):      # chua co nguoi thi chua mac, cung chua ban bo do rieng cua nguoi do
		b = m.pages.small("Cần có %s" % Crew.HEROES[look_hero].name, func() -> void: pass, false)
	elif mine:
		b = m.pages.small("Trang bị", func() -> void:
			Meta.w().outfit = id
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


## Thieu Pha Le: noi thieu bao nhieu va cac cach co them.
func short(price: int) -> void:
	Sfx.play("deny")
	var v: VBoxContainer = m._popup()
	v.add_child(UiKit.icon("relic/gem", 170))
	v.add_child(UiKit.center(UiKit.label("Còn thiếu %s Pha Lê" % UiKit.num(price - Meta.gems()), 54, UiKit.AMBER, true)))
	v.add_child(UiKit.button("Làm nhiệm vụ", m.show_screen.bind("quests"), true))
	var left := Ads.left("gems")
	if left > 0:
		var b := Ads.mark(UiKit.button("Nhận %d Pha Lê" % Shop.ad_gems(left), free_gems, false))
		b.add_theme_font_size_override("font_size", 40)
		b.name = "Free_gems"
		v.add_child(b)
	v.add_child(UiKit.button("Nạp Pha Lê", m.show_screen.bind("treasury"), false))
	v.add_child(UiKit.button("Đóng", m._close_pop, false))
