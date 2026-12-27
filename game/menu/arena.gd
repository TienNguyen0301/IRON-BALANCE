extends RefCounted
## Dau truong, bang xep hang, trang Che do choi (vo tan, thu thach ngay, san trum) va phan cay ky nang cua trang Nhan vat. `m` la menu.gd.

const Meta := preload("res://game/flail/meta.gd")
const Modes := preload("res://game/flail/modes.gd")
const Crew := preload("res://game/flail/crew.gd")
const Campaign := preload("res://game/flail/campaign.gd")
const Ranks := preload("res://game/flail/ranks.gd")
const DUEL := "res://game/flail/duel.tscn"

var m: Control


func _init(menu: Control) -> void:
	m = menu


var table := "cups"                      ## bang xep hang dang mo


# --- dau truong
func duel() -> void:
	m._root.add_child(UiKit.picture("bg_arena", 0.25))
	m._header("Xếp hạng", "home")
	var d := Ranks.book()
	var n := Ranks.cups()
	var r := Ranks.of(n)
	var tone: Color = Ranks.RANKS[r][2]
	var v: VBoxContainer = m._scroll(_pages("arena"))
	var badge := UiKit.icon("arena/rank_%d" % r, 380)
	v.add_child(badge)
	v.add_child(UiKit.center(UiKit.label("Hạng %s" % Ranks.RANKS[r][0], 64, tone, true)))
	var box: PanelContainer = m.pages.plate(tone, 0.9)
	v.add_child(box)
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 12)
	box.add_child(b)
	b.add_child(UiKit.center(UiKit.label("%d điểm" % n, 48, UiKit.BONE, true)))
	b.add_child(m.pages.meter(Ranks.toward(n), tone, 34.0))
	if r < Ranks.RANKS.size() - 1:
		b.add_child(UiKit.center(UiKit.label("Còn %d điểm tới hạng %s, thưởng %d Pha Lê" % [Ranks.RANKS[r + 1][1] - n, Ranks.RANKS[r + 1][0], Ranks.RANKS[r + 1][3]], 32, UiKit.MUTED)))
	var facts: HBoxContainer = m.pages.row()
	v.add_child(facts)
	for o: Array in [["Thắng", int(d.won), UiKit.TEAL], ["Thua", int(d.lost), UiKit.RED], ["Liên thắng", int(d.run), UiKit.AMBER], ["Xếp hạng", Ranks.place("cups"), UiKit.BONE]]:
		var p: PanelContainer = m.pages.plate(o[2], 0.5)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var t := VBoxContainer.new()
		p.add_child(t)
		t.add_child(UiKit.center(UiKit.label(str(o[1]), 52, o[2], true)))
		t.add_child(UiKit.center(UiKit.label(o[0], 30, UiKit.MUTED)))
		facts.add_child(p)
	var go := UiKit.button("TÌM ĐỐI THỦ" if Ranks.open() else "QUA MÀN %d ĐỂ MỞ" % Ranks.FROM, fight, true)
	go.name = "Fight"
	go.disabled = not Ranks.open()
	go.custom_minimum_size.y = 180
	go.add_theme_font_size_override("font_size", 56)
	v.add_child(go)
	m.pages.title(v, "Các hạng")
	for i in Ranks.RANKS.size():
		var o: Array = Ranks.RANKS[i]
		var p: PanelContainer = m.pages.plate(o[2] if i == r else UiKit.MUTED, 0.9 if i == r else 0.3)
		var line: HBoxContainer = m.pages.row()
		p.add_child(line)
		line.add_child(UiKit.icon("arena/rank_%d" % i, 104))
		var t := VBoxContainer.new()
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(t)
		t.add_child(UiKit.label(o[0], 38, o[2], true))
		t.add_child(UiKit.label("Từ %d điểm" % o[1], 30, UiKit.MUTED))
		if o[3] > 0:
			var got: bool = int(d.paid) >= i
			line.add_child(UiKit.icon("relic/gem", 56))
			var gems := UiKit.label("đã nhận" if got else "+%d" % o[3], 36, UiKit.MUTED if got else UiKit.AMBER, true)
			gems.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(gems)
		v.add_child(p)


## Hai the cua muc Xep hang: danh, va xem bang.
func _pages(on: String) -> VBoxContainer:
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	var r: HBoxContainer = m.pages.row()
	top.add_child(r)
	for o: Array in [["arena", "Đấu hạng"], ["board", "Bảng xếp hạng"]]:
		var b := UiKit.button(o[1], m.show_screen.bind(o[0]), on == o[0])
		b.name = "Page_" + o[0]
		b.custom_minimum_size.y = 104
		b.add_theme_font_size_override("font_size", 38)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(b)
	return top


func fight() -> void:
	m._popup().add_child(UiKit.center(UiKit.label("Đang ra sân…", 60, UiKit.AMBER, true)))
	for k in 2:
		await m.get_tree().process_frame
	m.get_tree().change_scene_to_file(DUEL)


# --- bang xep hang
func board() -> void:
	m._root.add_child(UiKit.picture("bg_arena", 0.45))
	m._header("Xếp hạng", "home")
	var list := Ranks.board(table)
	var unit: String = {"cups": "", "endless": "đợt", "stars": "sao"}[table]
	var top := _pages("board")
	var tabs: HBoxContainer = m.pages.row()
	top.add_child(tabs)
	for o: Array in [["cups", "Đấu hạng"], ["endless", "Vô tận"], ["stars", "Sao"]]:
		var b := UiKit.button(o[1], func() -> void:
			table = o[0]
			m.show_screen("board"), table == o[0])
		b.name = "Table_" + o[0]
		b.custom_minimum_size.y = 88
		b.add_theme_font_size_override("font_size", 32)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
	# buc: nhi, nhat, ba
	var stand: HBoxContainer = m.pages.row()
	stand.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(stand)
	for k: int in [1, 0, 2]:
		var p: Dictionary = list[k]
		var tone: Color = [Color(1.0, 0.76, 0.24), Color(0.78, 0.80, 0.90), Color(0.85, 0.55, 0.36)][k]
		var c := VBoxContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_SHRINK_END
		c.add_theme_constant_override("separation", 2)
		c.add_child(UiKit.icon(p.get("pic", "hero/" + String(p.hero)), 210 if k == 0 else 160))
		c.add_child(UiKit.center(UiKit.label(p.name, 30, UiKit.BONE, true)))
		c.add_child(UiKit.center(UiKit.label(("%d %s" % [p.value, unit]).strip_edges(), 34, tone, true)))
		var block := PanelContainer.new()
		var skin := UiKit.box(tone.darkened(0.45), 14, 4, tone)
		block.add_theme_stylebox_override("panel", skin)
		block.custom_minimum_size.y = [150, 110, 84][k]
		var num := UiKit.center(UiKit.label(str(k + 1), 58, tone, true))
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		block.add_child(num)
		skin.set_content_margin_all(0)
		c.add_child(block)
		stand.add_child(c)
	var mine: Dictionary = list.filter(func(p: Dictionary) -> bool: return p.me)[0]
	if mine.place > 3:
		top.add_child(_rank_row(mine, unit))
	var v: VBoxContainer = m._scroll(top)
	v.add_theme_constant_override("separation", 8)
	for p: Dictionary in list.slice(3, 50):
		v.add_child(_rank_row(p, unit))


func _rank_row(p: Dictionary, unit: String) -> Control:
	var box: PanelContainer = m.pages.plate(UiKit.TEAL if p.me else UiKit.MUTED, 1.0 if p.me else 0.25)
	var r: HBoxContainer = m.pages.row()
	box.add_child(r)
	var n := UiKit.center(UiKit.label(str(p.place), 38, UiKit.TEAL if p.me else UiKit.MUTED, true))
	n.custom_minimum_size.x = 80
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(n)
	r.add_child(UiKit.icon(p.get("pic", "hero/" + String(p.hero)), 80))
	var t := UiKit.label(p.name, 36, UiKit.BONE, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(t)
	if table == "cups":
		r.add_child(UiKit.icon("arena/rank_%d" % Ranks.of(p.value), 60))
	var s := UiKit.label(("%d %s" % [p.value, unit]).strip_edges(), 38, UiKit.AMBER, true)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(s)
	return box


func modes() -> void:
	m._root.add_child(UiKit.picture("bg_region_lava", 0.45))
	m._header("Chế độ chơi", "home")
	var v: VBoxContainer = m._scroll()
	# thu thach ngay
	var t := Modes.daily()
	var twist: Array = Modes.TWISTS[t[0]]
	var open := Modes.daily_open()
	var done := Modes.daily_done()
	v.add_child(_mode("daily", "relic/quest", "Thử thách ngày", UiKit.TEAL,
		"%s · %s" % [twist[0], Campaign.REGIONS[2 if t[0] == "ice" else Campaign.region(t[1])].name] if open else "Mỗi ngày một luật chơi lạ",
		twist[1] + "." if open else "", "Đã nhận thưởng hôm nay, chơi lại cho vui" if done else "",
		{} if done else Modes.DAILY_PAY, open, "Qua màn %d để mở" % Modes.DAILY_FROM, m._play.bind(0, "daily")))
	# san trum
	open = Modes.hunt_open()
	var log := Modes.hunt_log()
	var best := int(log.get("best", 0))
	v.add_child(_mode("hunt", "shop/hard", "Săn trùm", UiKit.RED,
		"Tuần này: %d / 6 trùm" % int(log.down) if open else "Sáu trùm liên tiếp",
		"Đánh liền sáu trùm, mỗi trùm trên sân của nó. Hạ một trùm hồi 200 máu.",
		"Nhanh nhất: %s" % Modes.clock(best) if best > 0 else "", {} if int(log.down) >= 6 else Modes.HUNT_PAY, open, "Qua màn %d để mở" % Modes.HUNT_FROM, m._play.bind(0, "hunt"), "mỗi trùm"))
	# vo tan
	open = Progress.war_stars(Campaign.ENDLESS_FROM) > 0
	v.add_child(_mode("endless", "relic/trophy", "Vô tận", UiKit.AMBER, "Kỷ lục: đợt %d" % int(Progress.war.best) if open else "Trụ được bao lâu?",
		"Cứ 5 đợt gặp một trùm, hạ xong thì sang vùng đất khác.", "", {}, open, "Qua màn %d để mở" % Campaign.ENDLESS_FROM, m._open_endless))


func _mode(id: String, pic: String, head: String, tone: Color, line: String, text: String, extra: String, pay: Dictionary, open: bool, lock: String, action: Callable, per := "") -> Control:
	var p: PanelContainer = m.pages.plate(tone if open else UiKit.MUTED, 0.9)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	var r: HBoxContainer = m.pages.row()
	v.add_child(r)
	var face := UiKit.icon(pic, 200)
	face.modulate = Color.WHITE if open else Color(0.4, 0.4, 0.45)
	r.add_child(face)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(t)
	t.add_child(m.vault._wrap(head, 52, tone if open else UiKit.MUTED, true))
	t.add_child(m.vault._wrap(line, 38, UiKit.BONE, true))
	for s: String in [text, extra]:
		if s != "":
			t.add_child(m.vault._wrap(s, 32, UiKit.MUTED if s == text else UiKit.TEAL))
	if open and not pay.is_empty():
		var g: HBoxContainer = m.pages.row()
		g.add_child(UiKit.label("Thưởng %s" % per if per != "" else "Thưởng", 32, UiKit.MUTED))
		for k: String in pay:
			g.add_child(UiKit.icon(Meta.picture(k), 48))
			g.add_child(UiKit.label("+%d" % pay[k], 34, UiKit.AMBER, true))
		v.add_child(g)
	var b := UiKit.button("VÀO TRẬN" if open else lock, action, open)
	b.disabled = not open
	b.name = "Mode_" + id
	v.add_child(b)
	return p


# --- cay ky nang
func skills(v: VBoxContainer, id: String) -> void:
	var xp := Crew.skill_xp(id)
	var n := Crew.tiers(id)
	var need: int = Crew.SKILL_AT[mini(n, 2)]
	m.pages.title(v, "Kỹ năng của %s" % Crew.HEROES[id].name, "Chơi bằng nhân vật này để mở. Mỗi bậc chọn một, đổi lúc nào cũng được." if Crew.has_hero(id) else "Có nhân vật rồi mới mở được.")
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
