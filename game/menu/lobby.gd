extends RefCounted
## Sanh: nguoi dung giua, viec lam moi ngay ben trai, uu dai ben phai, mot nut choi, nam the o day. `m` la menu.gd.
## Thu mo dan: chua thang man 1 thi chi co nut choi va nam the; thang roi moi co viec ngay; qua man 2 moi co uu dai.

const Meta := preload("res://game/flail/meta.gd")
const Shop := preload("res://game/flail/shop.gd")
const Modes := preload("res://game/flail/modes.gd")
const Campaign := preload("res://game/flail/campaign.gd")
const Crew := preload("res://game/flail/crew.gd")
const Stage := preload("res://game/menu/stage.gd")
const Juice := preload("res://game/core/juice.gd")

const Backdrop := preload("res://game/menu/backdrop.gdshader")
const DOCK := 226.0                      ## cao dai duoi cung
const PLAY := Vector2(700, 208)
const DIM := [0.86, 1.0, 0.72, 1.08, 1.0, 0.92]      ## moi vung mot do sang: bang va dung nham von choi nen ha bot

var m: Control
var _kept: Texture2D
var stage: Node3D                        ## san khau co nguoi dang dung
var _port: SubViewport                   ## khung hinh chua san khau, giu lai giua hai lan ve sanh: dung lai ca nguoi thi khung mot nhip
var _of := ""                            ## san khau dang giu la cua ai, mac gi, cam bua gi


func _init(menu: Control) -> void:
	m = menu
	m.tree_exiting.connect(func() -> void:
		if is_instance_valid(_port) and not _port.is_inside_tree():
			_port.free())


## Trang `old` sap bi xoa: go san khau ra de lan sau dung lai.
func rescue(old: Control) -> void:
	if is_instance_valid(_port) and old.is_ancestor_of(_port):
		_port.get_parent().remove_child(_port)


func home() -> void:
	stage = null
	var size: Vector2 = m.get_viewport_rect().size
	var top := UiKit.safe_top(m)
	var dots := Meta.dots()
	var fresh := Progress.war_stars(1) == 0
	var next: int = m._next_level()
	var region := Campaign.region(next)
	var land: Dictionary = Campaign.REGIONS[region]
	var play_y := size.y - DOCK - 40.0 - PLAY.y
	var floor_y := play_y - 138.0 - maxf(0.0, size.y - 1920.0) * 0.36      # chan nguoi dung khoang nay; may dai thi nhac len cho can
	var back := _backdrop(land, region, Vector2(0.5, (floor_y - 470.0) / size.y), size)
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.position = Vector2(0, floor_y - 1070.0)      # du cao de day be da khong bi cat ngang
	frame.size = Vector2(size.x, 1340)
	var shade := Control.new()               # bong be da tren mat duong
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.draw.connect(func() -> void: shade.draw_texture_rect(Juice._tex("dot"), Rect2(size.x * 0.5 - 680, floor_y - 60, 1360, 440), false, Color(0, 0, 0, 0.85)))
	m._root.add_child(shade)
	m._root.add_child(frame)
	if DisplayServer.get_name() != "headless":
		_people(frame)
		stage.tint(land.tone)
		stage.turned = func(yaw: float) -> void: back.set_shader_parameter("shift", clampf(yaw, -1.2, 1.2) * -0.010)
	m._player_bar(top)
	# trai: viec moi ngay
	var y := top + 184.0
	var i := 0
	for o: Array in [] if fresh else [["quests", "relic/quest", "Nhiệm vụ", dots.quests, "quests"], ["gift", "relic/chest", "Quà ngày", dots.market, "market"], ["board", "arena/podium", "Xếp hạng", 0, "arena"]]:
		var b := tile(o[1], o[2], m.show_screen.bind(o[4]), Rect2(14, y + i * 204, 184, 192), 132.0, o[3])
		b.name = "Side_" + o[0]
		_arrive(b, Vector2(-90, 0), 0.06 + i * 0.03)
		i += 1
	# phai: uu dai
	i = 0
	for sku: String in _offers() if Progress.war_stars(2) > 0 else []:
		_arrive(_banner(sku, Rect2(size.x - 198, y + i * 236, 184, 224)), Vector2(90, 0), 0.06 + i * 0.03)
		i += 1
	m._place(spinner(func() -> Node3D: return stage), Rect2(size.x * 0.5 - 330.0, floor_y - 860.0, 660, 920))
	var play := _play(fresh, next, land, Rect2(Vector2((size.x - PLAY.x) * 0.5, play_y), PLAY))
	_dock(size, dots)
	# nguoi moi: mui ten chi viec nen lam tiep, nut choi truoc, roi nang cap lan dau khi vua du Sat
	var forge: Control = m._root.find_child("Nav_workshop", true, false)
	var first_up: bool = not fresh and (Progress.war.up as Dictionary).is_empty() and Campaign.UPGRADES.keys().any(func(id: String) -> bool: return Progress.iron >= Campaign.price(id, 0))
	if fresh or first_up:
		var hand := UiKit.pointer(96)
		hand.position = Vector2(PLAY.x * 0.5 - 48, -92) if fresh else Vector2(forge.size.x * 0.5 - 48, -96)
		(play if fresh else forge).add_child(hand)
	if fresh:
		_focus(play.get_parent() as Control)
	m.spots["bag"] = m._root.find_child("Nav_shop", true, false)
	m.spots["core"] = forge
	m.spots["hero"] = m._root.find_child("Nav_crew", true, false)
	_arrive(frame, Vector2(0, 46), 0.0)
	_greet(size, floor_y)


## Canh cua vung dang choi, toi dan o mep tren duoi, sang quanh nguoi; bui bay theo vung.
func _backdrop(land: Dictionary, region: int, focus: Vector2, size: Vector2) -> ShaderMaterial:
	var back := UiKit.picture(land.bg, 0.0, true)
	_kept = (back as TextureRect).texture      # giu lai de ve sanh khoi doc lai tu may
	var ink := ShaderMaterial.new()
	ink.shader = Backdrop
	var tone: Color = land.tone
	ink.set_shader_parameter("tone", Vector3(tone.r, tone.g, tone.b))
	ink.set_shader_parameter("dim", DIM[region])
	ink.set_shader_parameter("focus", focus)
	ink.set_shader_parameter("tall", size.y / size.x * 0.72)
	back.material = ink
	m._root.add_child(back)
	var air := Control.new()
	air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m._place(air, Rect2(Vector2.ZERO, size))
	Juice.motes(air, Juice.air(region))
	return ink


## Nguoi tren be: dung lai san khau cu neu van nguoi do, ao do, bua do.
func _people(frame: SubViewportContainer) -> void:
	var who := str([Crew.hero(), Crew.outfit(), Campaign.weapon(), Meta.tones()])
	if is_instance_valid(_port):
		if _port.get_parent():
			_port.get_parent().remove_child(_port)
		if _of != who:
			_port.queue_free()
			_port = null
	if is_instance_valid(_port):
		_port.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		frame.add_child(_port)
		stage = _port.get_child(0)
		stage.home()
		return
	_port = SubViewport.new()
	_port.own_world_3d = true
	_port.transparent_bg = true
	_port.msaa_3d = Viewport.MSAA_2X
	frame.add_child(_port)
	stage = Stage.new()
	_port.add_child(stage)
	_of = who


## Nut choi duy nhat, to nhat man: dong lon la viec lam, dong nho la man sap danh.
func _play(fresh: bool, next: int, land: Dictionary, r: Rect2) -> Button:
	var hold := Control.new()                # nhip tho nam o lop nay, con nut thi lun khi bam
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m._place(hold, r)
	hold.pivot_offset = r.size * 0.5
	var glow := Control.new()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.draw.connect(func() -> void: glow.draw_texture_rect(Juice._tex("dot"), Rect2(-r.size.x * 0.12, -r.size.y * 0.55, r.size.x * 1.24, r.size.y * 2.1), false, Color(1.0, 0.58, 0.16, 0.34)))
	hold.add_child(glow)
	var play := UiKit.button("CHƠI" if fresh else "VÀO TRẬN", m._play.bind(1) if fresh else m._open_level.bind(next), true)      # nguoi moi vao thang tran dau
	play.name = "Play"
	play.add_theme_font_override("font", UiKit.title())
	play.add_theme_font_size_override("font_size", 80)
	for state: String in ["normal", "hover", "pressed"]:
		play.get_theme_stylebox(state).content_margin_bottom += 60.0
	hold.add_child(play)
	play.size = r.size
	var line := UiKit.snug(UiKit.label("Màn %d · %s" % [next, land.name], 38, Color(UiKit.INK, 0.86), true), r.size.x - 120.0)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.position = Vector2(60, r.size.y - 74)
	line.size = Vector2(r.size.x - 120, 48)
	play.add_child(line)
	if DisplayServer.get_name() != "headless":
		var t := hold.create_tween().set_loops()
		t.tween_property(hold, "scale", Vector2.ONE * 1.018, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(hold, "scale", Vector2.ONE, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var s := play.create_tween().set_loops()      # vet sang luot qua 4,5 giay mot lan
		s.tween_callback(Juice.shine.bind(play))
		s.tween_interval(1.9)
		s.tween_callback(Juice.clear.bind(play))
		s.tween_interval(2.6)
	_arrive(hold, Vector2(0, 70), 0.05)
	return play


## Nguoi moi: toi het sanh, chi nut choi sang. Chua danh tran nao thi cham cho khac chi lam nut nay len; danh roi thi cham la het toi.
func _focus(hold: Control) -> void:
	var dark := ColorRect.new()
	dark.name = "Dark"
	dark.color = Color(0.02, 0.02, 0.04, 0.80)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	m._root.add_child(dark)
	hold.move_to_front()
	var tried: bool = not (Progress.war.get("seen", []) as Array).is_empty()
	dark.gui_input.connect(func(e: InputEvent) -> void:
		if not (e is InputEventMouseButton and e.pressed):
			return
		if tried:
			dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dark.create_tween().tween_property(dark, "modulate:a", 0.0, 0.2)
		else:
			Juice.pop(hold.get_node("Play")))
	if DisplayServer.get_name() != "headless":
		dark.modulate.a = 0.0
		var t := dark.create_tween()
		t.tween_interval(0.55)               # thay ca sanh mot nhip roi moi toi lai
		t.tween_property(dark, "modulate:a", 1.0, 0.35)


## Dai lien o day man: nen sam, vien dong manh, vach chia mo, hinh khong khung.
func _dock(size: Vector2, dots: Dictionary) -> void:
	var bar := Control.new()
	bar.name = "Dock"
	m._place(bar, Rect2(0, size.y - DOCK, size.x, DOCK))
	bar.draw.connect(func() -> void:
		var w := bar.size.x
		bar.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, DOCK), Vector2(0, DOCK)]), PackedColorArray([Color(0.150, 0.128, 0.140), Color(0.150, 0.128, 0.140), Color(0.062, 0.053, 0.060), Color(0.062, 0.053, 0.060)]))
		bar.draw_rect(Rect2(0, -5, w, 5), Color(0.05, 0.04, 0.05))
		bar.draw_rect(Rect2(0, 0, w, 4), Color(0.72, 0.49, 0.22))
		bar.draw_rect(Rect2(0, 4, w, 2), Color(0.30, 0.19, 0.09))
		for k in range(1, 5):
			var x := w * k / 5.0
			bar.draw_rect(Rect2(x - 1, 40, 2, DOCK - 80), Color(1, 1, 1, 0.09)))
	var w := size.x / 5.0
	var i := 0
	var modes := Modes.daily_open()
	for o: Array in [["shop", "relic/chest_gold", "Cửa hàng", int(Shop.card_due() > 0), "offers"], ["crew", _face(), "Nhân vật", dots.crew, "crew"], ["map", "icon_blueprint", "Bản đồ", 0, "map"], ["workshop", "kit/arm_" + Campaign.weapon(), "Xưởng", dots.relics, "workshop"], ["modes", "relic/trophy", "Chế độ", int(modes and not Modes.daily_done()), "modes"]]:
		var shut: bool = o[0] == "modes" and not modes
		var b := tile(o[1], "Qua màn %d" % Modes.DAILY_FROM if shut else o[2], m.show_screen.bind(o[4]), Rect2(i * w, 6, w, DOCK - 6), 128.0, o[3], bar)
		b.name = "Nav_" + o[0]
		if shut:
			b.disabled = true
			b.modulate = Color(0.62, 0.62, 0.66)
			m.excuse(b, "Qua màn %d để mở Chế độ chơi" % Modes.DAILY_FROM)
		i += 1
	_arrive(bar, Vector2(0, 90), 0.08)


## Hinh lon khong khung, bong mem, chu vien toi duoi hinh. Ca o la vung bam; bam thi hinh nay len. `count` > 0: cham do va hinh lac nhe.
func tile(pic: String, text: String, action: Callable, r: Rect2, side: float, count := 0, on: Control = null) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		action.call())
	b.position = r.position
	b.size = r.size
	(on if on else m._root).add_child(b)
	var hold := Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold.position = Vector2((r.size.x - side) * 0.5, 10)
	hold.size = Vector2(side, side)
	hold.draw.connect(func() -> void: hold.draw_texture_rect(Juice._tex("dot"), Rect2(-side * 0.22, side * 0.02, side * 1.44, side * 1.16), false, Color(0, 0, 0, 0.62)))
	b.add_child(hold)
	var face := UiKit.icon(pic, 0)
	face.size = hold.size
	face.pivot_offset = hold.size * 0.5
	hold.add_child(face)
	var l := UiKit.outline(UiKit.snug(UiKit.label(text, 32, UiKit.BONE, true), r.size.x - 12.0), 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = Vector2(2, side + 8)
	l.size = Vector2(r.size.x - 4, 46)
	b.add_child(l)
	m.dot(hold, count)
	b.button_down.connect(func() -> void: _hop(face, 0.86, 0.07))
	b.button_up.connect(func() -> void: _hop(face, 1.0, 0.26))
	if count > 0 and DisplayServer.get_name() != "headless":
		var t := face.create_tween().set_loops()
		t.tween_interval(2.4 + r.position.y * 0.0012)      # moi hinh lech nhip mot chut
		for a: float in [0.10, -0.10, 0.07, -0.05, 0.0]:
			t.tween_property(face, "rotation", a, 0.09).set_trans(Tween.TRANS_SINE)
	return b


func _hop(face: Control, to: float, time: float) -> void:
	var t := face.create_tween()
	t.tween_property(face, "scale", Vector2.ONE * to, time).set_trans(Tween.TRANS_BACK if to == 1.0 else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Vao sanh: tung phan truot vao cho, xong het trong 0,35 giay. Lam moi tai cho thi dung yen. Vung bam co ngay tu dau.
func _arrive(c: Control, from: Vector2, late: float) -> void:
	if m.same or DisplayServer.get_name() == "headless":
		return
	var home_at := c.position
	c.position += from
	c.modulate.a = 0.0
	var t := c.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "position", home_at, 0.22).set_delay(late)
	t.tween_property(c, "modulate:a", 1.0, 0.16).set_delay(late)


## Tu lan truoc o sanh toi gio co thang them tran nao thi an mung mot lan.
func _greet(size: Vector2, floor_y: float) -> void:
	var tally := int(Meta.w().stats.get("won", 0)) + int(Meta.w().stats.get("duel", 0))
	var was := int(Progress.get_meta("lobby_won", tally))
	Progress.set_meta("lobby_won", tally)
	if tally <= was or stage == null:
		return
	stage.cheer()
	var on: Control = m._root
	var t := on.create_tween()
	t.tween_interval(0.35)
	t.tween_callback(func() -> void:
		Sfx.play("reward")
		Juice.burst(on, Vector2(size.x * 0.5, floor_y - 420.0), "paper")
		Juice.burst(on, Vector2(size.x * 0.5, floor_y - 640.0), "star"))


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
				Juice.burst(c, e.position, "spark")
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


## Uu dai: hinh lon co quang sang xoay, ten, gia nam trong mot nhan mau nho.
func _banner(sku: String, r: Rect2) -> Button:
	var first := sku == "first"
	var tone := UiKit.RED if first else UiKit.AMBER
	var b := tile("arena/first_gift" if first else Shop.PACKS[sku].pic, "Nạp lần đầu" if first else Shop.title(sku), m.vault.first if first else m.vault.confirm.bind(sku), r, 136.0)
	b.name = "Deal" if not first else "First"
	var glow := Control.new()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.position = Vector2(r.size.x * 0.5, 80)
	b.add_child(glow)
	b.move_child(glow, 0)
	glow.draw.connect(func() -> void:
		var at := PackedVector2Array()
		var ink := PackedColorArray()
		for k in 9:
			var a := TAU * k / 9.0
			at.append_array([Vector2.ZERO, Vector2.from_angle(a) * 104, Vector2.from_angle(a + 0.34) * 104])
			ink.append_array([Color(tone, 0.60), Color(tone, 0.0), Color(tone, 0.0)])
		RenderingServer.canvas_item_add_triangle_array(glow.get_canvas_item(), PackedInt32Array(range(at.size())), at, ink))      # ca chin tia mot lan ve
	if DisplayServer.get_name() != "headless":
		glow.create_tween().set_loops().tween_property(glow, "rotation", TAU, 26.0).from(0.0)
	var price := UiKit.label(("Tặng búa" if Shop.first_what().has("arm") else "Tặng quà") if first else Shop.money(Shop.PACKS[sku].price), 28, UiKit.INK if not first else UiKit.BONE, true)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	price.position = Vector2(16, 184)
	price.size = Vector2(r.size.x - 32, 40)
	var plate := UiKit.box(tone if not first else Color(0.76, 0.17, 0.13), 14)
	plate.set_content_margin_all(0)
	price.add_theme_stylebox_override("normal", plate)
	UiKit.snug(price, r.size.x - 48.0)
	b.add_child(price)
	return b
