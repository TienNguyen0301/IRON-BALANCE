extends RefCounted
## Sanh: nguoi dung giua, viec lam moi ngay ben trai, uu dai ben phai, hai nut choi lon, nam the o day. `m` la menu.gd.

const Meta := preload("res://game/flail/meta.gd")
const Shop := preload("res://game/flail/shop.gd")
const Modes := preload("res://game/flail/modes.gd")
const Campaign := preload("res://game/flail/campaign.gd")
const Crew := preload("res://game/flail/crew.gd")
const Stage := preload("res://game/menu/stage.gd")

var m: Control
var stage: Node3D                        ## san khau co nguoi dang dung


func _init(menu: Control) -> void:
	m = menu


func home() -> void:
	stage = null
	m._root.add_child(UiKit.picture("bg_menu"))
	var size: Vector2 = m.get_viewport_rect().size
	var top := UiKit.safe_top(m)
	var dots := Meta.dots()
	m._player_bar(top)
	var logo := UiKit.icon("logo", 0)
	logo.name = "Logo"
	m._place(logo, Rect2(size.x * 0.5 - 300, top + 146, 600, 345))
	var play_y := size.y - 262.0 - 52.0 - 168.0
	var floor_y := play_y - 84.0            # chan nguoi dung khoang nay
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.position = Vector2(0, floor_y - 900.0)
	frame.size = Vector2(size.x, 1000)
	m._root.add_child(frame)
	if DisplayServer.get_name() != "headless":
		var port := SubViewport.new()
		port.own_world_3d = true
		port.transparent_bg = true
		port.msaa_3d = Viewport.MSAA_2X
		frame.add_child(port)
		stage = Stage.new()
		port.add_child(stage)
	# trai: viec moi ngay
	var y := top + 500.0
	var i := 0
	for o: Array in [["quests", "relic/quest", "Nhiệm vụ", dots.quests, "quests"], ["gift", "relic/chest", "Quà ngày", dots.market, "market"], ["board", "arena/podium", "Xếp hạng", 0, "arena"]]:
		var b := UiKit.image_button(o[1], o[2], m.show_screen.bind(o[4]))
		b.name = "Side_" + o[0]
		m._place(b, Rect2(20, y + i * 214, 190, 200))
		m.dot(b, o[3])
		i += 1
	# phai: uu dai
	i = 0
	for sku: String in _offers():
		_banner(sku, Rect2(size.x - 256, y + i * 262, 236, 248))
		i += 1
	m._place(spinner(func() -> Node3D: return stage), Rect2(230, floor_y - 700.0, 580, 760))
	# mot nut choi duy nhat; dau hang nam trong muc Xep hang
	var next: int = m._next_level()
	var play := UiKit.button("MÀN %d" % next, m._open_level.bind(next), true)
	play.name = "Play"
	play.add_theme_font_size_override("font_size", 64)
	m._place(play, Rect2(size.x * 0.5 - 310, play_y, 620, 168))
	# nam the o day
	var bar := ColorRect.new()
	bar.color = Color(UiKit.INK, 0.92)
	m._place(bar, Rect2(0, size.y - 262, size.x, 262))
	var w := (size.x - 30.0) / 5.0
	i = 0
	var modes := Modes.daily_open()
	for o: Array in [["shop", "relic/chest_gold", "Cửa hàng", int(Shop.card_due() > 0), "offers"], ["crew", _face(), "Nhân vật", dots.crew, "crew"], ["map", "icon_blueprint", "Bản đồ", 0, "map"], ["workshop", "kit/arm_" + Campaign.weapon(), "Xưởng", dots.relics, "workshop"], ["modes", "relic/trophy", "Chế độ", int(modes and not Modes.daily_done()), "modes"]]:
		var b := UiKit.image_button(o[1], o[2], m.show_screen.bind(o[4]))
		b.name = "Nav_" + o[0]
		m._place(b, Rect2(15 + i * w + 4, size.y - 248, w - 8, 216))
		m.dot(b, o[3])
		if o[0] == "modes" and not modes:
			b.text = "Qua màn %d" % Modes.DAILY_FROM
			b.disabled = true
		i += 1
	m.spots["bag"] = m._root.find_child("Nav_shop", true, false)
	m.spots["core"] = m._root.find_child("Nav_workshop", true, false)
	m.spots["hero"] = m._root.find_child("Nav_crew", true, false)


## Vung cham de giu va keo cho nguoi xoay; cham nhanh thi vung bua.
static func spinner(of: Callable) -> Control:
	var c := Control.new()
	c.name = "Spinner"
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	var went := [0.0]
	c.gui_input.connect(func(e: InputEvent) -> void:
		var s: Node3D = of.call()
		if s == null or not is_instance_valid(s):
			return
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			s.held = e.pressed
			if e.pressed:
				went[0] = 0.0
			elif went[0] < 18.0 and not s.near:
				Sfx.play("whirl")
				s.whirl()
		elif e is InputEventMouseMotion and s.held:
			went[0] += absf(e.relative.x)
			s.turn(e.relative.x))
	return c


func _face() -> String:
	return Crew.portrait(Crew.hero(), Crew.outfit())


## Nhieu nhat hai uu dai: qua nap lan dau (cho toi khi da mua mot goi), roi goi hop nhat luc nay hoac the thang.
func _offers() -> Array:
	var out := []
	if Shop.first_open():
		out.append("first")
	var deal := Shop.star_offer()
	if deal != "":
		out.append(deal)
	elif Shop.card_left() == 0:
		out.append("card")
	return out.slice(0, 2)


## Bien uu dai: quang sang xoay phia sau, vien vang, ten va gia.
func _banner(sku: String, r: Rect2) -> void:
	var first := sku == "first"
	var tone := UiKit.RED if first else UiKit.AMBER
	var b := Button.new()
	b.name = "Deal" if not first else "First"
	b.focus_mode = Control.FOCUS_NONE
	b.clip_contents = true
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, UiKit.box(Color(0.24, 0.07, 0.06, 0.96) if first else Color(0.22, 0.14, 0.05, 0.96), 26, 6, tone.lightened(0.15)))
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		if first:
			m.vault.first()
		else:
			m.vault.confirm(sku))
	m._place(b, r)
	var glow := Control.new()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.position = Vector2(r.size.x * 0.5, 100)
	glow.draw.connect(func() -> void:
		for k in 10:
			var a := TAU * k / 10.0
			glow.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a) * 190, Vector2.from_angle(a + 0.3) * 190]), Color(tone, 0.20)))
	b.add_child(glow)
	glow.create_tween().set_loops().tween_property(glow, "rotation", TAU, 14.0).from(0.0)
	var pic := UiKit.icon("arena/first_gift" if first else Shop.PACKS[sku].pic, 0)
	pic.position = Vector2(r.size.x * 0.5 - 80, 12)
	pic.size = Vector2(160, 150)
	pic.pivot_offset = pic.size * 0.5
	b.add_child(pic)
	var t := pic.create_tween().set_loops()
	t.tween_property(pic, "scale", Vector2.ONE * 1.07, 0.7).set_trans(Tween.TRANS_SINE)
	t.tween_property(pic, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)
	for o: Array in [["Nạp lần đầu" if first else String(Shop.PACKS[sku].name).replace("Hành trang ", "Gói "), 160, 30, UiKit.BONE], ["Tặng búa Rồng" if first else Shop.money(Shop.PACKS[sku].price), 198, 27 if first else 32, tone.lightened(0.25)]]:
		var l := UiKit.label(o[0], o[2], o[3], true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(4, o[1])
		l.size = Vector2(r.size.x - 8, 40)
		l.clip_text = true
		b.add_child(l)
