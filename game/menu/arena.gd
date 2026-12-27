extends RefCounted
## Trang Che do choi (vo tan, thu thach ngay, san trum) va phan cay ky nang cua trang Nhan vat. `m` la menu.gd.

const Meta := preload("res://game/flail/meta.gd")
const Modes := preload("res://game/flail/modes.gd")
const Crew := preload("res://game/flail/crew.gd")
const Campaign := preload("res://game/flail/campaign.gd")

var m: Control


func _init(menu: Control) -> void:
	m = menu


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
		"Đánh liền sáu trùm, mỗi trùm trên sân của nó. Tim không hồi giữa các trận.",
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
	var b := UiKit.button("VÀO TRẬN" if open else lock, action, open, "play" if open else "lock")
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
