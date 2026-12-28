extends RefCounted
## Dau truong, bang xep hang, trang Che do choi (vo tan, thu thach ngay, san trum) va phan cay ky nang cua trang Nhan vat. `m` la menu.gd.

const Meta := preload("res://game/flail/meta.gd")
const Modes := preload("res://game/flail/modes.gd")
const Crew := preload("res://game/flail/crew.gd")
const Campaign := preload("res://game/flail/campaign.gd")
const Ranks := preload("res://game/flail/ranks.gd")
const Juice := preload("res://game/core/juice.gd")
const DUEL := "res://game/flail/duel.tscn"

var m: Control


func _init(menu: Control) -> void:
	m = menu


var table := "cups"                      ## bang xep hang dang mo


# --- dau hang: huy hieu, tien do, sau hang, nut o day. Vua mot man, khong phai cuon.
func duel() -> void:
	m._root.add_child(UiKit.picture("bg_arena", 0.35))
	var beam := _beam()
	m._header("Xếp hạng", "home")
	var d := Ranks.book()
	var n := Ranks.cups()
	var r := Ranks.of(n)
	var last := Ranks.RANKS.size() - 1
	var tone: Color = Ranks.RANKS[r][2]
	var tall: bool = m.get_viewport_rect().size.y - UiKit.safe_top(m) > 2050.0
	var v: VBoxContainer = m._column(206, 22 if tall else 16)
	v.add_child(_pages("arena"))
	m._space(v)
	var badge := UiKit.icon("arena/rank_%d" % r, 470 if tall else 360)
	badge.name = "Badge"
	badge.set_meta("own", true)              # tu bat ra
	v.add_child(badge)
	_follow(beam, badge, tone)
	Juice.pop.call_deferred(badge)
	v.add_child(UiKit.outline(UiKit.center(UiKit.label("Hạng %s" % Ranks.RANKS[r][0], 76, tone, true)), 14))
	v.add_child(UiKit.outline(UiKit.center(UiKit.label("%s điểm" % UiKit.num(n), 50, UiKit.BONE, true)), 12))
	if r < last:                             # hang dang giu --- con bao xa --- hang ke
		var road: HBoxContainer = m.pages.row()
		v.add_child(road)
		var bar: Control = m.pages.meter(Ranks.toward(n), tone, 36.0)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		road.add_child(bar)
		road.add_child(UiKit.icon("arena/rank_%d" % (r + 1), 92))
		v.add_child(UiKit.outline(UiKit.center(UiKit.label("Còn %s điểm lên hạng %s" % [UiKit.num(Ranks.RANKS[r + 1][1] - n), Ranks.RANKS[r + 1][0]], 34, UiKit.BONE)), 10))
	m._space(v)
	v.add_child(_facts([["Thắng", int(d.won)], ["Thua", int(d.lost)], ["Chuỗi thắng", int(d.run)], ["Thứ hạng", Ranks.place("cups")]]))
	v.add_child(_ladder(r, int(d.paid)))
	m._space(v)
	var go := UiKit.button("TÌM ĐỐI THỦ" if Ranks.open() else "Qua màn %d để mở" % Ranks.FROM, fight, true)
	go.name = "Fight"
	go.disabled = not Ranks.open()
	go.custom_minimum_size.y = 190
	go.add_theme_font_size_override("font_size", 60)
	v.add_child(go)
	if Ranks.open():
		Juice.shine.call_deferred(go)


## Tia sang diu nam ngay tren nen, duoi thanh dau va moi thu khac; `_follow` dat no sau `on`.
func _beam() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.modulate.a = 0.30
	m._root.add_child(c)
	return c


func _follow(beam: Control, on: Control, tone: Color) -> void:
	var a: WeakRef = weakref(beam)           # roi trang ngay trong khung do thi hai thu nay da mat
	var b: WeakRef = weakref(on)
	var seat := func() -> void:
		var x := a.get_ref() as Control
		var y := b.get_ref() as Control
		if x and y:
			x.size = y.size
			x.global_position = y.get_global_transform() * (y.size * 0.5) - y.size * 0.5      # theo tam, vi `on` dang phong to dan
	Juice.rays.call_deferred(beam, tone)
	on.resized.connect(seat, CONNECT_DEFERRED)
	m.get_tree().process_frame.connect(seat, CONNECT_ONE_SHOT)


## Dai so lieu: mot nen lien, vach chia mo, khong o vien.
func _facts(list: Array) -> Control:
	var p := _sheet()
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 0)
	p.add_child(r)
	for i in list.size():
		if i > 0:
			var cut := ColorRect.new()
			cut.color = Color(UiKit.BONE, 0.14)
			cut.custom_minimum_size = Vector2(3, 0)
			r.add_child(cut)
		var t := VBoxContainer.new()
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.size_flags_stretch_ratio = 1.0
		t.custom_minimum_size.x = 200
		t.add_theme_constant_override("separation", -4)
		r.add_child(t)
		var many := UiKit.num(list[i][1])
		t.add_child(UiKit.center(UiKit.label(many, UiKit.fit(many, 54, 190.0, UiKit.title()), UiKit.BONE, true)))
		t.add_child(UiKit.center(UiKit.label(list[i][0], 30, UiKit.MUTED)))
	return p


## Nen toi em, bo goc, khong vien.
func _sheet() -> PanelContainer:
	var p := PanelContainer.new()
	var s := UiKit.box(Color(UiKit.INK, 0.80), 28)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 18
	s.content_margin_bottom = 18
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p


## Sau hang noi nhau bang mot duong: da qua thi sang, dang giu thi to, chua toi thi mo.
func _ladder(at: int, paid: int) -> Control:
	var p := _sheet()
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 0)
	p.add_child(r)
	const SEAT := 150.0
	r.draw.connect(func() -> void:
		var wide := r.size.x / Ranks.RANKS.size()
		var y := SEAT * 0.5
		r.draw_line(Vector2(wide * 0.5, y), Vector2(r.size.x - wide * 0.5, y), Color(UiKit.BONE, 0.16), 10.0)
		if at > 0:
			r.draw_line(Vector2(wide * 0.5, y), Vector2(wide * (at + 0.5), y), UiKit.AMBER, 10.0)
		r.draw_circle(Vector2(wide * (at + 0.5), y), 84.0, Color(Ranks.RANKS[at][2], 0.24)))
	for i in Ranks.RANKS.size():
		var o: Array = Ranks.RANKS[i]
		var c := VBoxContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.custom_minimum_size.x = 150
		c.add_theme_constant_override("separation", 0)
		r.add_child(c)
		var hold := CenterContainer.new()
		hold.custom_minimum_size.y = SEAT
		c.add_child(hold)
		var pic := UiKit.icon("arena/rank_%d" % i, 148 if i == at else 104)
		pic.modulate = Color.WHITE if i <= at else Color(0.50, 0.50, 0.55)
		hold.add_child(pic)
		c.add_child(UiKit.center(UiKit.label(o[0], 27, o[2] if i <= at else UiKit.MUTED, true)))
		c.add_child(UiKit.center(UiKit.label(UiKit.num(o[1]), 27, UiKit.BONE if i <= at else UiKit.MUTED)))
		var gift := HBoxContainer.new()
		gift.alignment = BoxContainer.ALIGNMENT_CENTER
		gift.add_theme_constant_override("separation", 2)
		gift.custom_minimum_size.y = 46
		c.add_child(gift)
		if int(o[3]) > 0:
			if paid >= i:
				gift.add_child(UiKit.label("Đã nhận", 26, UiKit.MUTED))
			else:
				gift.add_child(UiKit.icon("relic/gem", 44))
				gift.add_child(UiKit.label("+%d" % o[3], 32, UiKit.AMBER, true))
	return p


## Hai the cua muc Xep hang: danh, va xem bang.
func _pages(on: String) -> VBoxContainer:
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	var r: HBoxContainer = m.pages.row()
	top.add_child(r)
	for o: Array in [["arena", "Đấu hạng"], ["board", "Bảng xếp hạng"]]:
		var b := UiKit.tab(o[1], m.show_screen.bind(o[0]), on == o[0])
		b.name = "Page_" + o[0]
		r.add_child(b)
	return top


func fight() -> void:
	if m._going:                         # bam dup thi chi vao mot lan
		return
	m._going = true
	m.Veil.go(DUEL, "ĐẤU HẠNG", "Hạng %s" % Ranks.RANKS[Ranks.of(Ranks.cups())][0])


# --- bang xep hang: buc ba nguoi dau, danh sach lien, hang cua minh ghim o day
const STAND := Vector2(984, 297)             ## buc nhat nhi ba; bon so sau theo thu tu nhat, nhi, ba, do tren hinh stand.png
const MID := [0.501, 0.178, 0.835]
const FLOOR := [0.045, 0.235, 0.355]
const PLATE := [Rect2(0.401, 0.365, 0.200, 0.315), Rect2(0.086, 0.510, 0.180, 0.240), Rect2(0.745, 0.615, 0.180, 0.205)]
const RING := [256.0, 232.0, 182.0]
const HOLE := [Vector3(0.499, 0.531, 0.575), Vector3(0.499, 0.499, 0.545), Vector3(0.499, 0.499, 0.70)]
const MEDAL := [Color(1.0, 0.76, 0.24), Color(0.80, 0.83, 0.93), Color(0.88, 0.58, 0.38)]


func board() -> void:
	m._root.add_child(UiKit.picture("bg_arena", 0.50))
	var beam := _beam()
	m._header("Xếp hạng", "home")
	var list := Ranks.board(table)
	var unit: String = {"cups": "", "endless": "đợt", "stars": "sao"}[table]
	var top := _pages("board")
	top.add_child(_tables())
	top.add_child(_podium(list, unit, beam))
	var v: VBoxContainer = m._scroll(top)
	v.add_theme_constant_override("separation", 6)
	var mine: Dictionary = list.filter(func(p: Dictionary) -> bool: return p.me)[0]
	if mine.place > 3:                   # luon thay minh dung dau
		var foot := MarginContainer.new()
		foot.name = "Mine"
		foot.add_theme_constant_override("margin_bottom", 40)
		foot.add_child(_rank_row(mine, unit, true))
		m._list.get_parent().add_child(foot)
	var far: bool = mine.place > 33      # o xa thi cho xem them may nguoi ngay tren va ngay duoi minh
	var rows: Array[Callable] = []
	for p: Dictionary in list.slice(3, 30 if far else 50):
		rows.append(_rank_row.bind(p, unit))
	if far:
		rows.append(func() -> Control: return UiKit.center(UiKit.label("· · ·", 50, UiKit.MUTED, true)))
		for p: Dictionary in list.slice(maxi(30, mine.place - 4), mini(100, mine.place + 3)):
			rows.append(_rank_row.bind(p, unit))
	m._feed(v, rows)


## Ba bang: chu tran, bang dang xem co gach vang duoi chan.
func _tables() -> Control:
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	for o: Array in [["cups", "Đấu hạng"], ["endless", "Vô tận"], ["stars", "Sao"]]:
		var on: bool = table == o[0]
		var b := UiKit.tab(o[1], func() -> void:
			table = o[0]
			m.show_screen("board"), on)
		b.name = "Table_" + o[0]
		b.custom_minimum_size.y = 84
		for state: String in ["normal", "hover", "pressed"]:
			var s := UiKit.box(Color(UiKit.INK, 0.0), 0)
			s.border_color = UiKit.AMBER
			s.border_width_bottom = 6 if on else 0
			s.expand_margin_left = -70
			s.expand_margin_right = -70
			b.add_theme_stylebox_override(state, s)
		b.add_theme_constant_override("outline_size", 10)
		b.add_theme_color_override("font_outline_color", UiKit.INK)
		r.add_child(b)
	return r


## Nhi, nhat, ba dung tren buc da.
func _podium(list: Array, unit: String, beam: Control) -> Control:
	var hold := Control.new()
	hold.name = "Podium"
	hold.set_meta("slide", true)
	hold.custom_minimum_size = Vector2(STAND.x, 650)
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var block := UiKit.icon("arena/stand", 100)
	block.position = Vector2(0, hold.custom_minimum_size.y - STAND.y)
	block.custom_minimum_size = STAND
	block.size = STAND
	hold.add_child(block)
	for k: int in [1, 2, 0]:
		var p: Dictionary = list[k]
		var mid: float = STAND.x * MID[k]
		var floor_y: float = block.position.y + STAND.y * FLOOR[k]
		var big: float = RING[k]
		var man := Control.new()
		man.size = Vector2(big, big)
		man.position = Vector2(mid - big * 0.5, floor_y - big - 97.0)
		man.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hold.add_child(man)
		var face := _face(p, big * HOLE[k].z, MEDAL[k].darkened(0.55))
		face.position = Vector2(big * HOLE[k].x, big * HOLE[k].y) - Vector2.ONE * big * HOLE[k].z * 0.5
		man.add_child(face)
		var ring := UiKit.icon("arena/ring_%d" % (k + 1), big)
		ring.size = Vector2(big, big)
		man.add_child(ring)
		if k == 0:
			_follow(beam, man, MEDAL[0])
		Juice.pop.call_deferred(man, [0.24, 0.12, 0.0][k])
		var name_of := UiKit.outline(UiKit.center(UiKit.label(p.name, UiKit.fit(p.name, 34, [350.0, 306.0, 306.0][k]), UiKit.TEAL if p.me else UiKit.BONE, true)), 12)
		name_of.position = Vector2(mid - 190, floor_y - 106)
		name_of.size = Vector2(380, 48)
		hold.add_child(name_of)
		var score := ("%s %s" % [UiKit.num(p.value), unit]).strip_edges()
		var many := UiKit.outline(UiKit.center(UiKit.label(score, 38, MEDAL[k], true)), 12)
		many.position = Vector2(mid - 158, floor_y - 50)
		many.size = Vector2(316, 50)
		hold.add_child(many)
		var plate: Rect2 = PLATE[k]          # so khac chim tren bang kim loai
		var num := UiKit.center(UiKit.label(str(k + 1), [84, 60, 52][k], Color(0.16, 0.10, 0.08, 0.90), true))
		num.position = block.position + plate.position * STAND
		num.size = plate.size * STAND
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hold.add_child(num)
	return hold


## Chan dung tron cua mot nguoi.
func _face(p: Dictionary, size: float, fill: Color) -> TextureRect:
	var pic := UiKit.icon(p.get("pic", "hero/" + String(p.hero)), size)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.size = Vector2(size, size)
	var key := fill.to_html()
	if not _round.has(key):                  # moi mau nen mot chat lieu, dung chung ca danh sach
		var skin := ShaderMaterial.new()
		skin.shader = preload("res://game/menu/round.gdshader")
		skin.set_shader_parameter("fill", fill)
		skin.set_shader_parameter("zoom", 1.38)
		_round[key] = skin
	pic.material = _round[key]
	return pic


var _round := {}


func _rank_row(p: Dictionary, unit: String, pinned := false) -> Control:
	var box := PanelContainer.new()
	var skin := UiKit.box(Color(0.05, 0.27, 0.29, 0.96) if p.me else Color(UiKit.INK, 0.80 if int(p.place) % 2 == 0 else 0.62), 22, 4 if p.me else 0, UiKit.TEAL)
	skin.content_margin_left = 14
	skin.content_margin_right = 26
	skin.content_margin_top = 12 if pinned else 8
	skin.content_margin_bottom = skin.content_margin_top
	box.add_theme_stylebox_override("panel", skin)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	var r: HBoxContainer = m.pages.row()
	box.add_child(r)
	var n := UiKit.center(UiKit.label(str(p.place), 40, UiKit.BONE if p.me else UiKit.MUTED, true))
	n.custom_minimum_size.x = 84
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(n)
	r.add_child(_face(p, 88, Color(0.10, 0.42, 0.44) if p.me else Color(0.30, 0.25, 0.26)))
	var t := UiKit.label(p.name, UiKit.fit(p.name, 38, 420.0), UiKit.BONE, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(t)
	var s := UiKit.label(("%s %s" % [UiKit.num(p.value), unit]).strip_edges(), 40, UiKit.AMBER, true)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(s)
	if table == "cups":
		r.add_child(UiKit.icon("arena/rank_%d" % Ranks.of(p.value), 72))
	return box


func modes() -> void:
	m._root.add_child(UiKit.picture("bg_region_lava", 0.45))
	m._header("Chế độ chơi", "home")
	var v: VBoxContainer = m._scroll()
	_room = clampf((m.get_viewport_rect().size.y - UiKit.safe_top(m) - 206.0 - 56.0 - 36.0) / 3.0, 0.0, 640.0)      # ba the chia deu man hinh
	# thu thach ngay
	var t := Modes.daily()
	var twist: Array = Modes.TWISTS[t[0]]
	var open := Modes.daily_open()
	var done := Modes.daily_done()
	# chi mot nut vang: viec con thuong chua lay, het thi Vo tan
	var pick := "daily" if open and not done else "hunt" if Modes.hunt_open() and int(Modes.hunt_log().down) < 6 else "endless"
	v.add_child(_mode("daily", "arena/daily", "Thử thách ngày", UiKit.TEAL,
		"%s · %s" % [twist[0], Campaign.REGIONS[2 if t[0] == "ice" else Campaign.region(t[1])].name] if open else "Mỗi ngày một luật chơi mới",
		twist[1] if open else "", "Đã nhận thưởng hôm nay" if done else "",
		{} if done else Modes.DAILY_PAY, open, "Qua màn %d để mở" % Modes.DAILY_FROM, m._play.bind(0, "daily"), "", pick == "daily"))
	# san trum
	open = Modes.hunt_open()
	var log := Modes.hunt_log()
	var best := int(log.get("best", 0))
	v.add_child(_mode("hunt", "shop/hard", "Săn trùm", UiKit.RED,
		"Tuần này: %d / 6 trùm" % int(log.down) if open else "Sáu trùm liên tiếp",
		"Mỗi trùm một sân riêng, hạ xong hồi 200 máu",
		"Nhanh nhất: %s" % Modes.clock(best) if best > 0 else "", {} if int(log.down) >= 6 else Modes.HUNT_PAY, open, "Qua màn %d để mở" % Modes.HUNT_FROM, m._play.bind(0, "hunt"), "mỗi trùm", pick == "hunt"))
	# vo tan
	open = Progress.war_stars(Campaign.ENDLESS_FROM) > 0
	v.add_child(_mode("endless", "arena/endless", "Vô tận", UiKit.AMBER, "Kỷ lục: đợt %d" % int(Progress.war.best) if open else "Đợt lính nối tiếp không dứt",
		"Cứ 5 đợt có một trùm, hạ xong sang vùng mới", "", {}, open, "Qua màn %d để mở" % Campaign.ENDLESS_FROM, m._open_endless, "", pick == "endless"))


var _room := 0.0


func _mode(id: String, pic: String, head: String, tone: Color, line: String, text: String, extra: String, pay: Dictionary, open: bool, lock: String, action: Callable, per := "", gold := true) -> Control:
	var p: PanelContainer = m.pages.plate(tone if open else UiKit.MUTED, 0.9)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	var r: HBoxContainer = m.pages.row()
	v.add_child(r)
	p.custom_minimum_size.y = _room
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var face := UiKit.icon(pic, clampf(_room * 0.46, 200.0, 290.0))
	face.modulate = Color.WHITE if open else Color(0.4, 0.4, 0.45)
	r.add_child(face)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(t)
	t.add_theme_constant_override("separation", 8)
	t.add_child(m.vault._wrap(head, 60, tone if open else UiKit.MUTED, true))
	t.add_child(m.vault._wrap(line, 38, UiKit.BONE, true))
	for s: String in [text, extra]:
		if s != "":
			t.add_child(m.vault._wrap(s, 36, UiKit.MUTED if s == text else UiKit.TEAL))
	if open and not pay.is_empty():
		var g: HBoxContainer = m.pages.row()
		g.add_child(UiKit.label("Thưởng %s" % per if per != "" else "Thưởng", 32, UiKit.MUTED))
		for k: String in pay:
			g.add_child(UiKit.icon(Meta.picture(k), 48))
			g.add_child(UiKit.label("+%d" % pay[k], 34, UiKit.AMBER, true))
		v.add_child(g)
	var b := UiKit.button("VÀO TRẬN" if open else lock, action, open and gold)
	b.disabled = not open
	b.name = "Mode_" + id
	v.add_child(b)
	return p


# --- cay ky nang
func skills(v: VBoxContainer, id: String) -> void:
	var xp := Crew.skill_xp(id)
	var n := Crew.tiers(id)
	var need: int = Crew.SKILL_AT[mini(n, 2)]
	m.pages.title(v, "Kỹ năng của %s" % Crew.HEROES[id].name, "Ra trận để mở bậc, mỗi bậc chọn một kỹ năng" if Crew.has_hero(id) else "Cần có nhân vật này để mở")
	if n < 3:
		var r: HBoxContainer = m.pages.row()
		var bar: Control = m.pages.meter(float(xp) / need)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(bar)
		r.add_child(UiKit.label("%d / %d tới bậc %d" % [xp, need, n + 1], 32, UiKit.BONE, true))
		v.add_child(r)
	for t in 3:
		var r: HBoxContainer = m.pages.row()
		v.add_child(r)
		for i in 2:
			r.add_child(_skill(id, t, i, t < n and Crew.has_hero(id)))


func _skill(id: String, t: int, i: int, open: bool) -> Control:
	var s: Array = Crew.SKILLS[id][t][i]
	var on := Crew.picked(id, t) == i
	var p: PanelContainer = m.pages.plate(UiKit.AMBER if on else UiKit.TEAL if open else UiKit.MUTED, 1.0 if on else 0.6 if open else 0.3)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size.x = 440
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var r: HBoxContainer = m.pages.row()
	v.add_child(r)
	var pic := UiKit.icon(s[2], 88)
	pic.modulate = Color.WHITE if open else Color(0.45, 0.45, 0.5)
	r.add_child(pic)
	var head: Label = m.vault._wrap(s[0], 36, UiKit.AMBER if on else UiKit.BONE if open else UiKit.MUTED, true)
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(head)
	var text: Label = m.vault._wrap(s[1], 30, UiKit.BONE if open else UiKit.MUTED)
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(text)
	var b: Button = m.pages.small("Đang chọn" if on else "Chọn" if open else "Bậc %d" % (t + 1), func() -> void:
		if Crew.choose(id, t, i):
			Sfx.play("card")
			m.show_screen("crew"), open and not on)
	b.name = "Skill_%d_%d" % [t, i]
	v.add_child(b)
	return p
