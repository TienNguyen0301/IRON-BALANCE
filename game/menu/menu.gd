extends Control
## Cac man hinh ngoai tran: sanh, ban do, vung, xuong, tuy chon. Cho, lo trinh, nhiem vu, di vat nam o pages.gd.

const FLAIL := "res://game/flail/flail.tscn"
const Campaign := preload("res://game/flail/campaign.gd")
const View := preload("res://game/flail/flail_view.gd")
const Meta := preload("res://game/flail/meta.gd")
const Pages := preload("res://game/menu/pages.gd")
const Stage := preload("res://game/menu/stage.gd")
const Vault := preload("res://game/menu/vault.gd")
const Arena := preload("res://game/menu/arena.gd")
const Modes := preload("res://game/flail/modes.gd")
const Shop := preload("res://game/flail/shop.gd")
const Lobby := preload("res://game/menu/lobby.gd")
const Veil := preload("res://game/core/veil.gd")
const Profile := preload("res://game/menu/profile.gd")
const Fly := preload("res://game/menu/fly.gd")
const Juice := preload("res://game/core/juice.gd")
const Ads := preload("res://game/core/ads.gd")
const Gfx := preload("res://game/flail/gfx.gd")
## Hinh cua cac trang hay mo nhat, nap san luc dang dung o sanh.
const WARM := ["kit/sym_back", "kit/topbar", "kit/window", "kit/sym_close", "icon_star", "icon_star_empty", "kit/node_done", "kit/node_next", "kit/node_locked", "kit/node_boss", "kit/mark_arrow",
	"shop/core", "relic/keg", "up/cards", "relic/potion", "kit/arm_hammer", "kit/arm_mace", "kit/arm_furnace", "kit/arm_star", "kit/arm_drum", "kit/arm_anchor", "kit/arm_dragon", "kit/pip_on", "kit/pip_off",
	"up/power", "up/spin", "up/run", "up/life", "up/fury", "skill/long_chain", "hero/linh", "hero/thiet", "hero/loi", "hero/da", "kit/sym_lock", "arena/fury_an", "relic/badge", "arena/daily", "shop/hard", "arena/endless",
	"shop/trip_2", "shop/card", "shop/ticket", "shop/noads", "hero/an_dawn", "hero/an_royal", "arena/xp", "arena/rank_0", "arena/rank_1", "arena/rank_2", "arena/rank_3", "arena/rank_4", "arena/rank_5",
	"shop/gem_1", "shop/gem_2", "shop/gem_3", "shop/gem_4", "shop/gem_5", "shop/gem_6", "kit/sym_ad", "skill/hot_heart", "skill/bronze_skin", "skill/gale", "skill/mend", "skill/twin", "skill/whirl",
	"hero/dongson", "hero/an_forest", "hero/an_frost", "hero/an_night", "hero/an_ember", "relic/boots", "relic/flint", "relic/stone", "relic/feather", "relic/magnet", "relic/cold", "relic/spring", "relic/dust",
	"relic/lava", "relic/oil", "relic/fang", "arena/stand", "arena/ring_1", "arena/ring_2", "arena/ring_3", "relic/trail_fire", "relic/trail_frost", "relic/trail_storm", "relic/trail_gold"]
const Flow := preload("res://game/menu/flow.gd")
const SPOTS := [Vector2(0.50, 0.83), Vector2(0.52, 0.66), Vector2(0.47, 0.51), Vector2(0.53, 0.37), Vector2(0.47, 0.235), Vector2(0.52, 0.10)]

var screen := ""
var _region := 0
var _take: Array[String] = []            ## do dung mot lan da chon cho tran sap vao
var pages := Pages.new(self)
var vault := Vault.new(self)
var arena := Arena.new(self)
var lobby := Lobby.new(self)
var profile := Profile.new(self)
var fly := Fly.new()
var flow := Flow.new(self)
var spots := {}                          ## vat pham -> o se bay vao, tung man hinh tu dien
var pending := {}                        ## dang bay, chua cong vao so tren thanh
var _coins := {}                         ## "iron", "gems" -> chu so tren thanh
var _hard := false                       ## ban do vung dang xem o che do Kho
var same := false                        ## dang dung lai dung trang cu (vua mua, vua nhan): khong chay hieu ung vao trang, giu cho cuon
var _root: Control
var _pop: Control
var _born := 0                           ## luc bang noi hien len, de cu bam thu hai cua bam dup khong dong mat no
var _going := false                      ## da bam vao tran, dang doi canh
var _key := ""                           ## trang va the dang mo
var _list: ScrollContainer
var _keep := 0                           ## cho cuon can tra lai
var _seen_region := 0                    ## vung va the cua trang dang mo, de trang sau biet truot sang ben nao
var _seen_side := 0
var _shown := {}                         ## so tien dang hien, chay dan toi so that
var _runs := {}
var _word: Control                       ## loi nhan ngan o day man


func _ready() -> void:
	Sfx.music("menu")
	_region = Campaign.region(maxi(1, (load("res://game/flail/flail.gd") as GDScript).current))
	_hard = (load("res://game/flail/flail.gd") as GDScript).hard
	add_child(fly)
	get_tree().create_timer(0.8).timeout.connect(func() -> void:
		if not _going:
			UiKit.warm(WARM))
	var late := Shop.resume()
	show_screen(Progress.open_screen)
	if not Meta.carry.is_empty():        # vua danh xong: do kiem duoc bay vao thanh
		var got: Dictionary = Meta.carry
		Meta.carry = {}
		_hold(got)
		_launch.call_deferred(got, {})
	if late > 0:
		var given := _popup()
		given.add_child(UiKit.center(UiKit.label("Đã nhận %d gói mua lần trước" % late, 48, UiKit.AMBER, true)))
		given.add_child(UiKit.button("Đóng", _close_pop, true))
	if Updater.apk_url != "" and not Updater.told:
		Updater.told = true
		var v := _popup()
		v.add_child(UiKit.center(UiKit.label("Có bản cài mới", 60, UiKit.AMBER, true)))
		v.add_child(UiKit.center(UiKit.label("Bản này cần tải và cài lại. Cài đè lên bản đang có, tiến trình vẫn giữ nguyên.", 42)))
		v.add_child(UiKit.button("Tải về", func() -> void: OS.shell_open(Updater.apk_url), true))
		v.add_child(UiKit.button("Để sau", _close_pop, false))


func _exit_tree() -> void:
	UiKit.forget()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and (event as InputEventKey).keycode == KEY_ESCAPE:
		back()


func back() -> void:
	if _going or Ads.on():               # dang doi canh hay dang chieu quang cao thi menu phia sau dung yen
		return
	if _pop:
		_close_pop()
	elif screen == "home":
		_leave()
	else:
		show_screen("map" if screen == "chapter" else "home")


## Nut lui o sanh: hoi mot cau roi moi thoat.
func _leave() -> void:
	var v := _popup()
	v.add_child(UiKit.center(UiKit.label("Thoát game?", 60, UiKit.AMBER, true)))
	var r: HBoxContainer = pages.row()
	v.add_child(r)
	for o: Array in [["Thoát", get_tree().quit, false], ["Chơi tiếp", _close_pop, true]]:
		var b := UiKit.button(o[0], o[1], o[2])
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		r.add_child(b)


func show_screen(id: String) -> void:
	if _going:
		return
	fly.settle()
	_hush()
	_close_pop()
	var key := "%s %s %s %s %d %s" % [id, vault.page, pages.feats, arena.table, _region, _hard]
	same = key == _key
	_keep = _list.scroll_vertical if same and is_instance_valid(_list) else 0
	_key = key
	var old := _root
	var was := screen
	var live := old != null and not Flow.still()
	flow.tabbed = live and not same and Flow.kin(id, was)
	var tabs := Flow.marks(old)
	var region := _seen_region
	var side := signf(_side(id) - _seen_side)
	_list = null
	_seen_region = _region
	_seen_side = _side(id)
	screen = id
	spots.clear()
	_coins.clear()
	Progress.open_screen = id
	_root = Control.new()
	_root.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_root)
	move_child(fly, -1)
	match id:
		"home": _home()
		"map": _map()
		"chapter": _chapter_screen()
		"workshop": _workshop()
		"settings": _settings()
		"market": pages.market()
		"road": pages.road()
		"quests": pages.quests()
		"relics": pages.relics()
		"offers": vault.offers()
		"treasury": vault.treasury()
		"crew": vault.crew()
		"modes": arena.modes()
		"arena": arena.duel()
		"board": arena.board()
	Flow.glide(_root, tabs)
	if not live or same:
		if old:
			_bury(old)
		return
	if id in ["map", "chapter"]:
		var size := get_viewport_rect().size
		var top := UiKit.safe_top(self) + 158.0
		flow.zoom = Vector2(size.x * SPOTS[_region].x, top + (size.y - top) * SPOTS[_region].y)
	if not flow.tabbed:
		flow.turn(old, was, _root)
	elif id == "chapter" and region != _region:
		flow.flip(old, _root, signf(_region - region))
	else:
		flow.swap(old, _root, side if side != 0.0 else 1.0)


## Thu tu cua the dang mo trong hang the, de biet truot sang ben nao.
func _side(id: String) -> int:
	match id:
		"crew": return ["info", "skills", "wear"].find(vault.page)
		"quests": return int(pages.feats)
		"chapter": return int(_hard)
		"board": return 10 + ["cups", "endless", "stars"].find(arena.table)
	return Flow.ORDER.find(id)


func _bury(old: Control) -> void:
	lobby.rescue(old)
	old.queue_free()


## Cac muc trong danh sach noi len lan luot khi vua vao trang; doi the thi ca danh sach truot mot luot nen thoi.
func _enter(n: Node) -> void:
	var c := n as Control
	if same or flow.tabbed or c == null or Flow.still() or c.get_index() > 7:
		return
	Flow.rise(c, c.get_index())


## Loi nhan ngan o day man, tu mat. Dung khi bam vao thu con khoa hoac thieu tien.
func toast(text: String) -> void:
	Sfx.play("deny", 1.0, -6.0)
	_hush()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.INK, 0.96), 30, 4, UiKit.AMBER))
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.z_index = 60
	p.add_child(UiKit.label(text, 36, UiKit.BONE, true))
	add_child(p)
	_word = p
	p.reset_size()
	var size := get_viewport_rect().size
	p.position = Vector2((size.x - p.size.x) * 0.5, size.y * 0.72)
	p.modulate.a = 0.0
	var t := p.create_tween()
	t.tween_property(p, "modulate:a", 1.0, 0.10)
	t.parallel().tween_property(p, "position:y", p.position.y - 30.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(1.5)
	t.tween_property(p, "modulate:a", 0.0, 0.25)
	t.tween_callback(p.queue_free)


func _hush() -> void:
	if is_instance_valid(_word):
		_word.queue_free()


## Nut dang mo van tra loi khi bam: noi vi sao chua dung duoc.
func excuse(b: Button, text: String) -> void:
	var c := Button.new()
	c.flat = true
	c.focus_mode = FOCUS_NONE
	c.set_anchors_preset(PRESET_FULL_RECT)
	for state: String in ["normal", "hover", "pressed"]:
		c.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	c.pressed.connect(toast.bind(text))
	b.add_child(c)


# --- khung chung
func _column(top: float, sep := 24) -> VBoxContainer:
	var m := MarginContainer.new()
	m.set_anchors_preset(PRESET_FULL_RECT)
	m.mouse_filter = MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 48)
	m.add_theme_constant_override("margin_top", int(top + UiKit.safe_top(self)))
	_root.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	m.add_child(v)
	return v


func _space(v: Container) -> void:
	var c := Control.new()
	c.size_flags_vertical = SIZE_EXPAND_FILL
	c.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(c)


## Thanh tren: nut lui, ten man hinh, Sat va Pha Le.
func _header(title: String, to: String) -> void:
	var top := UiKit.safe_top(self)
	var back_plate := ColorRect.new()
	back_plate.color = Color(UiKit.INK, 0.93)
	back_plate.set_anchors_preset(PRESET_TOP_WIDE)
	back_plate.offset_bottom = top + 158
	back_plate.set_meta("bar", true)
	_root.add_child(back_plate)
	var trim := UiKit.panel("topbar")
	trim.set_anchors_preset(PRESET_TOP_WIDE)
	trim.offset_left = -6
	trim.offset_right = 6
	trim.offset_top = top + 146
	trim.offset_bottom = top + 184
	trim.set_meta("bar", true)
	_root.add_child(trim)
	var b := UiKit.round_button("back", show_screen.bind(to))
	b.position = Vector2(20, top + 18)
	b.set_meta("bar", true)
	_root.add_child(b)
	var l := UiKit.label(title, 42, UiKit.BONE, true)
	l.position = Vector2(152, top + 48)
	l.set_meta("bar", true)
	_root.add_child(l)
	_seat(_purse(), 20.0, top + 39)


## Dat hang tien sat le phai; so dai ra thi hang no sang trai.
func _seat(row: HBoxContainer, right: float, y: float) -> void:
	var wide := get_viewport_rect().size.x
	row.set_meta("bar", true)
	_root.add_child(row)
	row.position = Vector2(wide - right - row.get_combined_minimum_size().x, y)
	row.resized.connect(func() -> void: row.position.x = wide - right - row.size.x)


func _close_pop() -> void:
	_drop(false)


## `now`: xoa ngay vi bang khac thay vao cho.
func _drop(now: bool) -> void:
	if _pop:
		if _pop.has_meta("gift"):        # dong bang nhan qua thi qua bay di
			var from := {}
			for k: String in _pop.get_meta("from"):
				var n: Control = _pop.get_meta("from")[k]
				from[k] = n.get_global_rect().get_center()
			_launch.call_deferred(_pop.get_meta("gift"), from)
		var gone := _pop
		_pop = null
		if now or DisplayServer.get_name() == "headless":
			gone.queue_free()
			return
		gone.mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED
		gone.mouse_filter = MOUSE_FILTER_IGNORE
		var t := gone.create_tween()
		t.tween_property(gone, "modulate:a", 0.0, 0.11)
		t.parallel().tween_property(gone.get_child(0), "scale", (gone.get_child(0) as Control).scale * 0.94, 0.11)
		t.tween_callback(gone.queue_free)


## So tren thanh chua cong phan sap bay toi.
func _hold(what: Dictionary) -> void:
	for k: String in ["iron", "gems"]:
		if int(what.get(k, 0)) > 0:
			pending[k] = int(pending.get(k, 0)) + int(what[k])
	_count_coins()


func _count_coins() -> void:
	for k: String in _coins:
		var goal := maxi(0, (Progress.iron if k == "iron" else Meta.gems()) - int(pending.get(k, 0)))
		var was: int = _shown.get(k, goal)
		if _runs.has(k):
			(_runs[k] as Tween).kill()
			_runs.erase(k)
		_say_coin(was if DisplayServer.get_name() != "headless" else goal, k)
		if _shown[k] != goal:
			_runs[k] = create_tween()
			(_runs[k] as Tween).tween_method(_say_coin.bind(k), was, goal, 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _say_coin(n: int, k: String) -> void:
	_shown[k] = n
	if is_instance_valid(_coins.get(k)):
		(_coins[k] as Label).text = UiKit.coin(n)


## Cho tung mon bay vao o cua no; `from`: cho xuat phat cua tung mon, thieu thi tu giua man hinh.
func _launch(what: Dictionary, from: Dictionary) -> void:
	await get_tree().process_frame
	if not is_inside_tree():                 # da roi sang canh khac
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var mid := get_viewport_rect().size * Vector2(0.5, 0.52)
	for k: String in what:
		var many := typeof(what[k]) in [TYPE_INT, TYPE_FLOAT]
		if many and int(what[k]) <= 0:
			continue
		var n := clampi(int(what[k]) / (12 if k == "iron" else 2), 3, 12) if k in ["iron", "gems", "xp"] else mini(4, int(what[k])) if many else 1
		var to: Control = spots.get(k, spots.get({"outfit": "hero", "arm": "core"}.get(k, "bag")))
		var left := {"n": int(what[k])} if many else {"n": 0}
		fly.send(UiKit.tex(Meta.picture(k, what[k])), n, from.get(k, mid), to, func(i: int, all: int) -> void:
			if k in ["iron", "gems"]:
				var part: int = left.n / (all - i)
				left.n -= part
				pending[k] = maxi(0, int(pending.get(k, 0)) - part)
				_count_coins())


func _popup() -> VBoxContainer:
	var fresh := _pop == null
	var tabs := Flow.marks(_pop)
	_hush()
	_drop(true)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.03, 0.04, 0.80)
	shade.set_anchors_preset(PRESET_FULL_RECT)
	shade.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and Time.get_ticks_msec() - _born > 300:
			_close_pop())
	add_child(shade)
	move_child(fly, -1)
	_pop = shade
	if fresh:
		_born = Time.get_ticks_msec()
	var center := CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	center.offset_top = UiKit.safe_top(self)
	center.mouse_filter = MOUSE_FILTER_IGNORE
	shade.add_child(center)
	var box := UiKit.panel("window")
	box.mouse_filter = MOUSE_FILTER_STOP
	box.custom_minimum_size.x = 980
	center.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 24)
	box.add_child(v)
	var look := {"k": 1.0}
	var fit := func() -> void:           # bang cao hon man thi thu nho lai cho vua, khong bao gio mat nut
		UiKit.squeeze(center, box, shade.size.y - center.offset_top + center.offset_bottom, look.k)
	center.resized.connect(fit)
	box.resized.connect(fit)
	if fresh and DisplayServer.get_name() != "headless":
		shade.modulate.a = 0.0
		look.k = 0.86
		var t := shade.create_tween().set_parallel()
		t.tween_property(shade, "modulate:a", 1.0, 0.10)
		t.tween_method(func(k: float) -> void:
			look.k = k
			fit.call(), 0.86, 1.0, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_corner.call_deferred(box, v)
	if not tabs.is_empty():
		Flow.glide.call_deferred(v, tabs)
	return v


## Nut dong o goc bang, tru khi bang da co nut thoat rieng hoac chi la loi bao dang doi canh.
func _corner(box: Control, v: Control) -> void:
	if not is_instance_valid(v) or not is_instance_valid(box):
		return
	var all := v.find_children("*", "Button", true, false)
	var going := v.get_child_count() == 1 and v.get_child(0) is Label and (v.get_child(0) as Label).text.ends_with("…")
	if going or all.any(func(b: Button) -> bool: return b.text in ["Đóng", "Thôi", "Để sau", "Lấy", "Chơi tiếp"]):
		return
	var hold := Control.new()
	hold.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_child(hold)
	var x := UiKit.round_button("close", _close_pop, 108.0)
	x.name = "Shut"
	hold.add_child(x)
	var put := func() -> void: x.position = Vector2(hold.size.x - 16.0, -92.0)
	hold.resized.connect(put)
	put.call()


# --- sanh
func _home() -> void:
	_hard = false
	vault.look_hero = ""
	vault.look_outfit = "-"
	lobby.home()


func _place(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size
	_root.add_child(c)


## Hang tren cung cua sanh: ho so nguoi choi o goc trai; Sat, Pha Le, tuy chon ben phai.
func _player_bar(top: float) -> void:
	var wide := get_viewport_rect().size.x
	var gear := UiKit.round_button("gear", show_screen.bind("settings"), 116)
	gear.position = Vector2(wide - 136, top + 20)
	_root.add_child(gear)
	gear.size = Vector2(116, 116)
	_seat(_purse(), 148.0, top + 39)
	profile.box(Rect2(20, top + 20, 344, 116))
	spots["xp"] = _root.find_child("Me", false, false)


## Sat va Pha Le: vien toi don gian, hinh, so; Pha Le co dau cong de toi cho nap.
func _purse() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for kind: String in ["iron", "gems"]:
		var gem := kind == "gems"
		var pill := PanelContainer.new()
		var skin := UiKit.box(Color(0.06, 0.05, 0.06, 0.92), 39, 3, UiKit.BRONZE if not gem else Color(UiKit.TEAL, 0.75))
		skin.content_margin_left = 12
		skin.content_margin_right = 20 if not gem else 8
		skin.content_margin_top = 6
		skin.content_margin_bottom = 6
		pill.add_theme_stylebox_override("panel", skin)
		pill.custom_minimum_size = Vector2(176 if not gem else 206, 78)
		pill.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(pill)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		line.mouse_filter = MOUSE_FILTER_IGNORE
		pill.add_child(line)
		line.add_child(UiKit.icon("icon_iron" if not gem else "relic/gem", 54))
		var n := UiKit.label("", 36, UiKit.BONE, true)
		n.size_flags_horizontal = SIZE_EXPAND_FILL
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		n.size_flags_vertical = SIZE_FILL
		line.add_child(n)
		spots[kind] = pill
		_coins[kind] = n
		if gem:
			var plus := Control.new()
			plus.custom_minimum_size = Vector2(54, 54)
			plus.size_flags_vertical = SIZE_SHRINK_CENTER
			plus.mouse_filter = MOUSE_FILTER_IGNORE
			plus.draw.connect(func() -> void:
				plus.draw_circle(Vector2(27, 27), 27, UiKit.TEAL)
				plus.draw_rect(Rect2(23, 12, 8, 30), UiKit.INK)
				plus.draw_rect(Rect2(12, 23, 30, 8), UiKit.INK))
			line.add_child(plus)
			var hit := Button.new()          # ca o la nut toi cho nap
			hit.name = "Gems_plus"
			hit.focus_mode = FOCUS_NONE
			for state: String in ["normal", "hover", "pressed"]:
				hit.add_theme_stylebox_override(state, StyleBoxEmpty.new())
			hit.pressed.connect(func() -> void:
				if screen != "treasury":
					Sfx.play("tap")
					show_screen("treasury"))
			var room := Control.new()        # vung bam cao hon vien de ngon tay khong truot
			room.mouse_filter = MOUSE_FILTER_IGNORE
			pill.add_child(room)
			room.add_child(hit)
			hit.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			hit.offset_left = -12
			hit.offset_right = 8
			hit.offset_top = -20
			hit.offset_bottom = 20
	_count_coins()
	return row


## Cham do kem so viec dang cho.
func dot(on: Control, n: int) -> void:
	if n <= 0:
		return
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.set_anchors_preset(PRESET_TOP_RIGHT)
	c.draw.connect(func() -> void:
		var text := str(n) if n < 100 else "99+"
		c.draw_circle(Vector2(-20, 18), 28, UiKit.INK)
		c.draw_circle(Vector2(-20, 18), 23, UiKit.RED)
		c.draw_string(UiKit.bold(), Vector2(-46, 28), text, HORIZONTAL_ALIGNMENT_CENTER, 52, 28 if n < 100 else 22, Color.WHITE))
	on.add_child(c)


## Nhan nho o goc tren cua mot nut.
func badge(on: Control, text: String, tone: Color) -> void:
	var l := UiKit.center(UiKit.label(text, 26, UiKit.INK, true))
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	var s := UiKit.box(tone, 14)
	s.set_content_margin_all(6)
	l.add_theme_stylebox_override("normal", s)
	l.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	l.offset_left = 40
	l.offset_right = -40
	l.offset_top = 6
	on.add_child(l)


## Trang cuon duoc duoi thanh tren; `fixed` la phan dung yen o dau trang.
func _scroll(fixed: Control = null) -> VBoxContainer:
	var v := _column(206, 20)
	(v.get_parent() as MarginContainer).add_theme_constant_override("margin_bottom", 0)      # danh sach chay toi mep man, khong bi cat ngang giua chung
	if fixed:
		v.add_child(fixed)
	var s := ScrollContainer.new()
	s.size_flags_vertical = SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.scroll_deadzone = 20
	v.add_child(s)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 18)
	var tail := MarginContainer.new()        # cho tho o cuoi danh sach
	tail.add_theme_constant_override("margin_bottom", 56)
	tail.size_flags_horizontal = SIZE_EXPAND_FILL
	tail.mouse_filter = MOUSE_FILTER_PASS
	s.add_child(tail)
	tail.add_child(list)
	list.child_entered_tree.connect(func(n: Node) -> void:
		_let_through.call_deferred(n)
		_enter(n))
	_list = s
	if _keep > 0:                            # vua mua xong thi dung nguyen cho dang xem
		var want := _keep
		var until := Time.get_ticks_msec() + 120
		s.get_v_scroll_bar().changed.connect(func() -> void:
			if Time.get_ticks_msec() < until:
				s.scroll_vertical = want)
	return list


## Danh sach dai: dung ngay `first` hang dau cho kin man, phan khuat ben duoi moi khung them vai hang de luc mo khong khung.
func _feed(v: Container, rows: Array[Callable], first := 12) -> void:
	var at := 0
	for make in rows:
		if at >= first and at % 3 == 0 and not same and not Flow.still():
			await get_tree().process_frame
			if not is_instance_valid(v) or not v.is_inside_tree():
				return
		v.add_child(make.call())
		at += 1


## Nut trong trang cuon phai cho ngon tay keo xuyen qua, neu khong dat tay len nut la khong cuon duoc.
func _let_through(n: Node) -> void:
	if not is_instance_valid(n):
		return
	for c: Node in [n] + n.find_children("*", "Control", true, false):
		if (c as Control).mouse_filter == MOUSE_FILTER_STOP:
			(c as Control).mouse_filter = MOUSE_FILTER_PASS


## Vao tran: man n, hoac 0 la vo tan.
func _play(n: int, mode := "") -> void:
	if _going:                           # bam dup thi chi vao mot lan
		return
	_going = true
	var flail := load("res://game/flail/flail.gd") as GDScript
	flail.current = n
	flail.hard = _hard and n > 0
	flail.mode = mode
	if mode != "":
		_take.clear()
	flail.take = _take.duplicate()
	if n > 0:
		Veil.go(FLAIL, "MÀN %d%s" % [n, " KHÓ" if flail.hard else ""], Campaign.levels()[n - 1].title)
	else:
		Veil.go(FLAIL, {"daily": "THỬ THÁCH NGÀY", "hunt": "SĂN TRÙM"}.get(mode, "VÔ TẬN"))


func _next_level() -> int:
	for n in range(1, Campaign.COUNT + 1):
		if Progress.war_stars(n) == 0:
			return n
	return Campaign.COUNT


# --- ban do: sau vung di tu cong lang len toi long lo
func _map() -> void:
	var top := UiKit.safe_top(self) + 158.0
	var pic := UiKit.picture("bg_world_map")
	pic.offset_top = top
	_root.add_child(pic)
	var size := get_viewport_rect().size
	_header("Bản đồ", "home")
	var here := Campaign.region(_next_level())
	for r in Campaign.REGIONS.size():
		var d: Dictionary = Campaign.REGIONS[r]
		var open := Progress.war_open(r * 5 + 1)
		var b := Button.new()
		b.name = "Region_%d" % r
		b.focus_mode = FOCUS_NONE
		UiKit.springy(b, 0.97)
		for state: String in ["normal", "hover", "pressed"]:
			var f := UiKit.box(Color(UiKit.INK, 0.90 if state != "pressed" else 1.0), 40, 5, Color(d.tone if open else UiKit.MUTED, 1.0 if r == here else 0.7))
			b.add_theme_stylebox_override(state, f)
		b.pressed.connect(func() -> void:
			if not open:
				toast("Qua màn %d để mở %s" % [r * 5, d.name])
				return
			Sfx.play("tap")
			_region = r
			show_screen("chapter"))
		var y: float = top + (size.y - top) * SPOTS[r].y
		_place(b, Rect2(size.x * SPOTS[r].x - 270, y - 76, 540, 152))
		var node := UiKit.icon("kit/" + ("node_locked" if not open else "node_done" if Progress.war_stars(r * 5 + 5) > 0 else "node_next"), 128)
		node.position = Vector2(14, 12)
		node.size = Vector2(128, 128)
		b.add_child(node)
		if open:
			var no := UiKit.outline(UiKit.center(UiKit.label(str(r + 1), 50, UiKit.BONE, true)), 12)
			no.position = Vector2(14, 12)
			no.size = Vector2(128, 128)
			no.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			b.add_child(no)
		var name_of := UiKit.label(d.name, 44, d.tone if open else UiKit.MUTED, true)
		name_of.position = Vector2(156, 14)
		b.add_child(name_of)
		var note := UiKit.label("%d / 15 sao" % Meta.region_stars(r) if open else "Qua màn %d để mở" % (r * 5), 32, UiKit.BONE if open else UiKit.MUTED)
		note.position = Vector2(156, 80)
		b.add_child(note)
		if r == here and open:
			var p := UiKit.pointer(84)
			p.position = Vector2(228, -84)
			b.add_child(p)


# --- mot vung: nam man tren con duong, trum o cuoi
func _spot(i: int) -> Vector2:
	var s := get_viewport_rect().size
	return Vector2(s.x * [0.30, 0.70, 0.28, 0.75, 0.45][i], lerpf(s.y - 330.0, UiKit.safe_top(self) + (600.0 if Campaign.hard_open(_region) else 460.0), i / 4.0))


func _chapter_screen() -> void:
	var d: Dictionary = Campaign.REGIONS[_region]
	_root.add_child(UiKit.picture(d.bg, 0.22))
	var path := Control.new()
	path.mouse_filter = MOUSE_FILTER_IGNORE
	path.draw.connect(func() -> void:
		for i in 4:
			var on := Progress.war_stars(_region * 5 + i + 1, _hard) > 0
			path.draw_dashed_line(_spot(i), _spot(i + 1), Color(UiKit.INK, 0.8), 22.0, 34.0)
			path.draw_dashed_line(_spot(i), _spot(i + 1), Color(d.tone if on else UiKit.BONE, 1.0 if on else 0.5), 12.0, 34.0))
	_root.add_child(path)
	_hard = _hard and Campaign.hard_open(_region)
	_header("%d · %s" % [_region + 1, d.name], "map")
	var note := UiKit.center(UiKit.label("%s   ·   %d / 15 sao" % [d.text, Meta.region_stars(_region, _hard)], 34, UiKit.BONE, true))
	var strip := UiKit.box(Color(UiKit.INK, 0.80), 0)      # dai toi lien voi thanh tren: chu khong chim vao tranh
	strip.content_margin_top = 14
	strip.content_margin_bottom = 12
	note.add_theme_stylebox_override("normal", strip)
	note.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	note.offset_top = UiKit.safe_top(self) + 170
	_root.add_child(note)
	_root.move_child(note, path.get_index() + 1)
	if Campaign.hard_open(_region):
		for o: Array in [["Thường", false], ["Khó", true]]:
			var b := UiKit.tab(o[0], func() -> void:
				_hard = o[1]
				show_screen("chapter"), _hard == o[1])
			b.name = "Mode_%s" % o[1]
			var half := get_viewport_rect().size.x * 0.5
			_place(b, Rect2(half + (10 if o[1] else -270), UiKit.safe_top(self) + 256, 260, 104))
		if _hard:
			var skull := UiKit.icon("shop/hard", 96)
			_place(skull, Rect2(get_viewport_rect().size.x * 0.5 + 284, UiKit.safe_top(self) + 260, 96, 96))
	for i in 5:
		_level_node(i, _region * 5 + i + 1)
	var size := get_viewport_rect().size
	for side: int in [-1, 1]:
		var to := _region + side
		if to < 0 or to >= Campaign.REGIONS.size() or not Progress.war_open(to * 5 + 1):
			continue
		var b := UiKit.round_button("back" if side < 0 else "next", func() -> void:
			_region = to
			show_screen("chapter"))
		b.position = Vector2(24 if side < 0 else size.x - 140, size.y - 150)
		_root.add_child(b)


func _level_node(i: int, n: int) -> void:
	var open := Progress.war_open(n) if not _hard else i == 0 or Progress.war_stars(n - 1, true) > 0
	var boss := n % 5 == 0
	var size := 226.0 if boss else 184.0
	var got := Progress.war_stars(n, _hard)
	var id := "node_locked" if not open else "node_done" if got > 0 else "node_next"
	if boss:
		id = "node_boss" if open else "node_boss_locked"
	var pic := UiKit.sheet(id)
	var k := size / 262.0
	var axis := 166.0 if boss else 132.0           # tam vong tron trong tranh, sung va o khoa nam ngoai vong
	var b := TextureButton.new()
	b.texture_normal = pic
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.size = pic.get_size() * k
	b.position = _spot(i) - Vector2(b.size.x * 0.5, axis * k)
	b.name = "Level_%d" % n
	UiKit.springy(b, 0.92)
	b.pressed.connect(func() -> void:
		if not open:
			toast("Thắng màn %d%s trước đã" % [n - 1, " Khó" if _hard else ""])
			return
		Sfx.play("tap")
		_open_level(n))
	_root.add_child(b)
	var title: String = Campaign.levels()[n - 1].title
	var job: String = Campaign.MISSIONS[Campaign.mission(n)][0]
	b.draw.connect(func() -> void:
		var f := UiKit.bold()
		var at := Vector2(0, axis * k + 23)
		b.draw_string_outline(f, at, str(n), HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 64, 14, UiKit.INK)
		b.draw_string(f, at, str(n), HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 64, UiKit.BONE if open else UiKit.MUTED)
		var y := axis * k + size * 0.5 + 6
		if open:
			for j in 3:
				UiKit.star(b, Vector2(b.size.x * 0.5 + (j - 1) * 54, y), 26, j < got)
		var x := b.size.x * 0.5 - 260
		var wide := maxf(f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x, f.get_string_size(job, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x) + 44.0
		b.draw_style_box(UiKit.box(Color(UiKit.INK, 0.74), 20), Rect2(b.size.x * 0.5 - wide * 0.5, y + 34, wide, 94))      # nen toi de chu khong chim vao tranh
		for o: Array in [[title, 36, 74, UiKit.BONE if open else UiKit.MUTED], [job, 32, 114, Campaign.REGIONS[_region].tone if open else UiKit.MUTED]]:
			b.draw_string(f, Vector2(x, y + o[2]), o[0], HORIZONTAL_ALIGNMENT_CENTER, 520, o[1], o[3]))
	if (n == _next_level() and not _hard or _hard and got == 0) and open:
		var p := UiKit.pointer(84)
		p.position = Vector2(b.size.x * 0.5 - 42, -78)
		b.add_child(p)


func _open_level(n: int) -> void:
	var level: Dictionary = Campaign.levels()[n - 1]
	var types := GameData.enemies()
	var v := _popup()
	v.add_theme_constant_override("separation", 18)
	v.add_child(UiKit.center(UiKit.label("MÀN %d%s  ·  %s" % [n, " KHÓ" if _hard else "", Campaign.REGIONS[Campaign.region(n)].name], 36, UiKit.MUTED, true)))
	v.add_child(UiKit.center(UiKit.label(level.title, 62, UiKit.AMBER, true)))
	var got := Progress.war_stars(n, _hard)
	var stars := Control.new()
	stars.custom_minimum_size.y = 84
	stars.draw.connect(func() -> void:
		for k in 3:
			UiKit.star(stars, Vector2(stars.size.x * 0.5 + (k - 1) * 100, 42), 38, k < got))
	v.add_child(stars)
	var job: Array = Campaign.MISSIONS[Campaign.mission(n)]
	var p: PanelContainer = pages.plate(UiKit.TEAL, 0.9)
	var pv := VBoxContainer.new()
	p.add_child(pv)
	pv.add_child(UiKit.center(UiKit.label("%s: %s" % [job[0], job[1].to_lower() if n % 5 else "hạ " + String(GameData.enemies()[Campaign.BOSSES[n / 5 - 1]].name)], 38, UiKit.TEAL, true)))
	pv.add_child(UiKit.center(UiKit.label(level.tip, 34)))
	if _hard:
		pv.add_child(UiKit.center(UiKit.label("Lính đông, nhiều máu và nhanh hơn. Thắng lần đầu: 2 %s. Đủ 3 sao: 5 Pha Lê." % Meta.NAMES.core, 32, UiKit.AMBER)))
	v.add_child(p)
	var row: HBoxContainer = pages.row()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	var cast := Campaign.cast(n)
	var wide := minf(200.0, 806.0 / cast.size() - 6.0)      # dong linh luon nam gon mot hang; dong qua thi bo ten
	for id: String in cast:
		var look: Dictionary = View.LOOKS.get(id, {})
		var type: Dictionary = types[look.get("like", id)]
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 0)
		var pic := UiKit.slot("foe_" + (id if look.has("like") else String(type.model).get_file()), minf(124.0, wide))
		pic.size_flags_horizontal = SIZE_SHRINK_CENTER
		c.add_child(pic)
		if cast.size() <= 5:
			var t := UiKit.center(UiKit.label(look.get("name", type.name), 28, UiKit.MUTED))
			t.custom_minimum_size.x = wide
			c.add_child(t)
		row.add_child(c)
	v.add_child(row)
	for g: String in ["Thắng màn", "Còn từ %d máu" % Campaign.strong(Campaign.LIFE + int(Campaign.kit().get("life", 0))), level.goal.text]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		line.add_child(UiKit.icon("icon_star", 40))
		var gt := UiKit.label(g, 32)
		gt.size_flags_horizontal = SIZE_EXPAND_FILL
		gt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_child(gt)
		v.add_child(line)
	_equip(v)
	v.add_child(_go(n))


func _open_endless() -> void:
	_hard = false
	var v := _popup()
	v.add_child(UiKit.center(UiKit.label("VÔ TẬN", 66, UiKit.AMBER, true)))
	v.add_child(UiKit.center(UiKit.label("Mỗi 5 đợt có một trùm\nHạ trùm là sang vùng mới\nKỷ lục: đợt %d" % int(Progress.war.best), 40)))
	_equip(v)
	v.add_child(_go(0))


func _go(n: int) -> Button:
	var b := UiKit.button("VÀO TRẬN", _play.bind(n), true)
	b.name = "Go"
	b.custom_minimum_size.y = 148
	b.add_theme_font_size_override("font_size", 60)
	Juice.shine.call_deferred(b)
	return b


## Do mang theo; nguoi moi chua co gi va chua mua noi gi thi khong bay ra cho roi.
func _equip(v: Container) -> void:
	var row := _pack()
	if Meta.GOODS.keys().all(func(id: String) -> bool: return Meta.stock(id) == 0 and Progress.iron < int(Meta.GOODS[id][3])):
		row.free()
		return
	v.add_child(row)


## Hang chon do dung mot lan. Het hang thi bam la mua luon mot mon.
func _pack() -> Control:
	_take.clear()
	var row: HBoxContainer = pages.row()
	for id: String in Meta.GOODS:
		var g: Array = Meta.GOODS[id]
		var b := UiKit.image_button(g[2], "", func() -> void: pass)
		b.name = "Take_" + id
		b.custom_minimum_size.y = 176
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		var show := func() -> void:
			var n := Meta.stock(id)
			b.text = "Mang theo" if id in _take else "Có %d" % n if n > 0 else "Mua %d Sắt" % g[3]
			b.disabled = n == 0 and Progress.iron < g[3]
			var tone := UiKit.TEAL if id in _take else UiKit.BONE
			for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
				b.add_theme_color_override(state, tone)
			b.self_modulate = Color(0.75, 1.25, 1.25) if id in _take else Color.WHITE
		b.pressed.connect(func() -> void:
			if id in _take:
				_take.erase(id)
			elif Meta.stock(id) > 0 or Meta.good_buy(id):
				_take.append(id)
			show.call())
		show.call()
		row.add_child(b)
	return row


# --- xuong
func _workshop() -> void:
	_root.add_child(UiKit.picture("bg_workshop", 0.45))
	_header("Xưởng", "home")
	var v := _scroll(pages.tabs([["workshop", "Búa"], ["relics", "Di vật"]], "workshop"))
	var arms: PanelContainer = pages.plate(UiKit.AMBER, 0.5)
	v.add_child(arms)
	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 8)
	arms.add_child(av)
	var using := Campaign.weapon()
	av.add_child(UiKit.label(Campaign.WEAPONS[using].name, 40, UiKit.TEAL, true))
	av.add_child(vault._wrap(Campaign.WEAPONS[using].text, 32, UiKit.MUTED))
	var plus := Meta.Crew.plus_text(Campaign.WEAPONS[using])
	if plus != "":
		av.add_child(UiKit.label(plus, 32, UiKit.AMBER, true))
	var row := GridContainer.new()
	row.columns = 4
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 4)
	av.add_child(row)
	for id: String in Campaign.WEAPONS:
		row.add_child(_arm(id, id == using))
	av.add_child(_forge(using))
	for id: String in Campaign.UPGRADES:
		v.add_child(_upgrade_row(id))


## Ren dau bua dang dung: moi cap can Sat va Loi ren.
func _forge(id: String) -> Control:
	var n := Meta.Crew.forged(id)
	var p := Meta.Crew.forge_price(id)
	var box: PanelContainer = pages.plate(UiKit.AMBER, 0.6)
	var r: HBoxContainer = pages.row()
	box.add_child(r)
	r.add_child(UiKit.icon("shop/core", 110))
	var t := VBoxContainer.new()
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	t.size_flags_vertical = SIZE_SHRINK_CENTER
	r.add_child(t)
	t.add_child(UiKit.label("Rèn cấp %d / %d" % [n, Meta.Crew.FORGE_MAX], 38, UiKit.AMBER, true))
	var note := UiKit.label("Sức đập +%d" % n if n > 0 else "+1 sức đập mỗi cấp", 32, UiKit.BONE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_child(note)
	var short: bool = not p.is_empty() and Meta.Crew.cores() < p[1]
	t.add_child(UiKit.label("%s: %d" % [Meta.NAMES.core, Meta.Crew.cores()] if p.is_empty() else "%s: %d / %d" % [Meta.NAMES.core, Meta.Crew.cores(), p[1]], 32, UiKit.RED if short else UiKit.MUTED, true))
	var b: Button
	if short:
		b = pages.small("Mua Lõi", _sell_core, false)
		b.disabled = false
		b.name = "Core"
	else:
		b = pages.small("Tối đa" if p.is_empty() else UiKit.num(p[0]), func() -> void:
			if Meta.Crew.forge(id):
				Sfx.play("plate")
				Sfx.play("repair")
				show_screen("workshop"), not p.is_empty() and Progress.iron >= p[0], "" if p.is_empty() else "iron")
		b.name = "Forge"
		if not p.is_empty() and b.disabled:
			excuse(b, "Còn thiếu %s Sắt" % UiKit.num(p[0] - Progress.iron))
	b.custom_minimum_size.x = 218
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	r.add_child(b)
	return box


func _sell_core() -> void:
	var v := _popup()
	v.add_child(UiKit.icon("shop/core", 240))
	v.add_child(UiKit.center(UiKit.label("%d %s" % [Meta.CORE_PACK[0], Meta.NAMES.core], 60, UiKit.AMBER, true)))
	v.add_child(UiKit.center(UiKit.label("Cũng có thưởng ở màn Khó, Thử thách ngày và Săn trùm", 36)))
	var b := UiKit.button(str(Meta.CORE_PACK[1]), func() -> void:
		if Meta.core_buy():
			show_screen("workshop")
			pages.reward({"core": Meta.CORE_PACK[0]})
		else:
			vault.short(Meta.CORE_PACK[1]), true)
	UiKit.face(b, UiKit.tex("relic/gem"), 64.0)
	b.name = "Buy_core"
	v.add_child(b)


func _arm(id: String, using: bool) -> Control:
	var open := Campaign.owned(id)
	var c := VBoxContainer.new()
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	var b := Button.new()
	b.name = "Arm_" + id
	b.focus_mode = FOCUS_NONE
	var sold: bool = not open and Campaign.WEAPONS[id].has("gems")
	b.disabled = not open and not sold
	UiKit.springy(b)
	if b.disabled:
		excuse(b, "%s: %s" % [Campaign.WEAPONS[id].name, Campaign.how(id)])
	b.custom_minimum_size = Vector2(176, 160)
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	var frame := UiKit.box(Color(UiKit.INK, 0.75), 24, 8 if using else 3, UiKit.AMBER if using else Color(UiKit.MUTED, 0.5))
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, frame)
	var pic := UiKit.icon("kit/arm_" + id, 0)
	pic.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 16)
	pic.modulate = Color.WHITE if open else Color(0.42, 0.42, 0.48)
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(pic)
	if not open:
		var lock := UiKit.icon("relic/gem" if sold else "kit/sym_lock", 52)
		lock.position = Vector2(114, 98)
		b.add_child(lock)
	b.pressed.connect(func() -> void:
		if sold:
			_sell_arm(id)
			return
		Sfx.play("repair")
		Progress.war.weapon = id
		Progress.save()
		show_screen("workshop"))
	c.add_child(b)
	var t := UiKit.center(UiKit.label("Đang dùng" if using else Campaign.WEAPONS[id].name if open else Campaign.how(id), 30, UiKit.AMBER if using else UiKit.BONE if open else UiKit.MUTED))
	t.custom_minimum_size = Vector2(200, 76)
	c.add_child(t)
	return c


func _sell_arm(id: String) -> void:
	var d: Dictionary = Campaign.WEAPONS[id]
	var v := _popup()
	v.add_child(UiKit.icon("kit/arm_" + id, 280))
	v.add_child(UiKit.center(UiKit.label(d.name, 58, UiKit.AMBER, true)))
	v.add_child(UiKit.center(UiKit.label(d.text, 38)))
	var b := UiKit.button(str(d.gems), func() -> void:
		if Meta.arm_buy(id):
			show_screen("workshop")
			pages.reward({"arm": id}, "BÚA MỚI")
		else:
			vault.short(d.gems), true)
	UiKit.face(b, UiKit.tex("relic/gem"), 64.0)
	b.name = "Buy_arm"
	v.add_child(b)
	if Shop.first_open():
		v.add_child(UiKit.button("Hoặc nhận ở quà nạp lần đầu", vault.first))


## "Sức đập 38 → 42" cua nhan vat dang dung.
func _step(id: String, full: bool) -> String:
	for q: String in Meta.Crew.STATS:
		var s: Array = Meta.Crew.STATS[q]
		if s[3] == id:
			var now := int(Meta.Crew.HEROES[Meta.Crew.hero()].stats[q]) + int(Meta.Crew.extra(Meta.Crew.hero(), Campaign.WEAPONS[Campaign.weapon()], Meta.Crew.forged(Campaign.weapon()))[q])
			return "%s %d" % [s[0], now] if full else "%s %d → %d" % [s[0], now, now + int(s[2])]
	return ""


func _upgrade_row(id: String) -> Control:
	var d: Dictionary = Campaign.UPGRADES[id]
	var level := int(Progress.war.up.get(id, 0))
	var price := Campaign.price(id, level)
	var box: PanelContainer = pages.plate()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	row.add_child(UiKit.icon(d.icon if "/" in d.icon else "icon_" + d.icon, 100))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(v)
	v.add_child(UiKit.label(d.name, 40, UiKit.BONE, true))
	var t := UiKit.label(d.text if d.has("text") else _step(id, price < 0), 32, UiKit.MUTED)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	var pips := Control.new()
	pips.custom_minimum_size.y = 40
	pips.draw.connect(func() -> void:
		for i in d.prices.size():
			pips.draw_texture_rect(UiKit.sheet("pip_on" if i < level else "pip_off"), Rect2(i * 84, 6, 78, 35), false))
	v.add_child(pips)
	var b: Button = pages.small("Tối đa" if price < 0 else UiKit.num(price), func() -> void:
		if Progress.war_buy(id, price):
			Sfx.play("repair")
			show_screen("workshop")
			_cheer("Buy_" + id), price >= 0 and Progress.iron >= price, "iron" if price >= 0 else "")
	b.custom_minimum_size.x = 218
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	if price >= 0 and b.disabled:
		excuse(b, "Còn thiếu %s Sắt" % UiKit.num(price - Progress.iron))
	b.name = "Buy_" + id
	row.add_child(b)
	return box


## Tia lua o hang vua nang cap.
func _cheer(id: String) -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var b := _root.find_child(id, true, false) as Control
	if b:
		Juice.burst(b, b.size * 0.5, "spark")


# --- tuy chon
func _settings() -> void:
	_root.add_child(UiKit.picture("bg_lobby", 0.35))
	_header("Cài đặt", "home")
	var v := _scroll()
	pages.title(v, "Âm thanh và cảm giác")
	for o: Array in [["music", "Nhạc nền", "music"], ["sound", "Âm thanh", "sound"], ["shake", "Rung", "vibrate"]]:
		var b := UiKit.switch_row(o[2], o[1], func() -> bool: return Progress.get(o[0]), func() -> void:
			Progress.set(o[0], not Progress.get(o[0]))
			Progress.save()
			Sfx.refresh_music()
			if o[0] == "shake" and Progress.shake:
				Input.vibrate_handheld(60))
		b.name = "Set_" + o[0]
		v.add_child(b)
	pages.title(v, "Đồ họa")
	var r: HBoxContainer = pages.row()
	v.add_child(r)
	Gfx.current()
	var best := 1 if OS.has_feature("mobile") else 0
	for o: Array in [["Đẹp", best], ["Vừa", 2], ["Mượt", 3]]:
		var b := UiKit.tab(o[0], func() -> void:
			_paint(o[1]), Gfx.level == o[1] or o[1] == best and Gfx.level < 2)
		b.name = "Gfx_%d" % o[1]
		r.add_child(b)
	v.add_child(UiKit.center(UiKit.label("Máy nóng hoặc giật thì chọn Mượt", 32, UiKit.MUTED)))
	pages.title(v, "Khác")
	var story := UiKit.button("Xem lại cốt truyện", func() -> void:
		Progress.war.seen = Progress.war.seen.filter(func(id: String) -> bool: return id.begins_with("foe_"))
		Progress.save()
		toast("Cốt truyện sẽ hiện lại khi vào màn"))
	story.name = "Story"
	v.add_child(story)
	var info := pages.plate() as PanelContainer
	v.add_child(info)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 12)
	info.add_child(iv)
	for o: Array in [["Phiên bản", Updater.label()], ["Tiến trình", "Lưu trên máy này"], ["Đối thủ Đấu hạng", "Do máy điều khiển"]]:
		var line: HBoxContainer = pages.row()
		iv.add_child(line)
		var a := UiKit.label(o[0], 32, UiKit.MUTED)
		a.size_flags_horizontal = SIZE_EXPAND_FILL
		line.add_child(a)
		line.add_child(UiKit.label(o[1], 32, UiKit.BONE, true))


## Chon muc do hoa va nho lai; tran sau dung muc nay.
func _paint(level: int) -> void:
	Gfx.level = level
	var f := FileAccess.open(Gfx.FILE, FileAccess.WRITE) if Progress.keep else null
	if f:
		f.store_string(str(level))
	show_screen("settings")
