extends CanvasLayer
## Quang cao nhan thuong: nguoi choi tu chon xem, xem het moi duoc thuong. Khong bao gio tu bat len.
## Chua noi mang quang cao nao: dang chieu quang cao cua chinh game. Khi co tai khoan thi chi thay ruot ham _show(): chieu, cho xong, tra ve true / false.
## Trong luc chieu ca game dung lai. Man hinh nao nghe nut lui Android thi hoi Ads.on() truoc, dang chieu thi bo qua.
## Khong dat class_name de goi cap nhat chay duoc tren APK dang cai.

const Meta := preload("res://game/flail/meta.gd")
## Cho dat -> so lan moi ngay
const PLACES := {
	"rise": 5,        ## hoi sinh trong tran, moi tran mot lan
	"double": 3,      ## nhan doi thuong cuoi tran: them khoang 1000 Sat moi ngay
	"gems": 5,        ## Pha Le mien phi o Cua hang, xem Shop.AD_GEMS
	"gift": 1,        ## nhan them mot lan qua ngay
	"shield": 3,      ## thua dau hang thi giu lai diem
}
const LONG := 5.0
## Cac mau: hero = nhan vat, wear = trang phuc, arm = bua, hunt = san trum. [loai, ma, nen]
const REEL := [
	["hero", "linh", "bg_region_ice"], ["arm", "dragon", "bg_region_lava"], ["hero", "thiet", "bg_workshop"], ["hunt", "", "bg_arena"],
	["hero", "loi", "bg_chapter_2"], ["wear", "dongson", "bg_lobby"], ["hero", "da", "bg_chapter_3"], ["wear", "aodai", "bg_region_crystal"],
]

signal done(ok: bool)

static var _live: CanvasLayer            ## quang cao dang chieu
static var _next := -1                   ## mau ke tiep trong REEL

var _left := LONG
var _last := 0
var _hold := false                       ## dang hoi "Bo phan thuong?" hoac app dang an
var _asleep := false
var _over := false
var _wait: Label
var _strip: Control
var _take: Button
var _ask: Control
var _spin: Node3D
var _was := {}                           ## trang thai game truoc khi chieu


static func _today() -> Dictionary:
	var w := Meta.w()
	var now := int(Meta.day().id)
	if not w.get("ads") is Dictionary:
		w.ads = {}
	if int(w.ads.get("day", -1)) < now or not w.ads.get("seen") is Dictionary:
		w.ads = {"day": now, "seen": {}}
	w.ads.day = now                      # may tung chay sai gio: giu so da xem
	return w.ads.seen


static func left(place: String) -> int:
	return maxi(0, int(PLACES[place]) - int(_today().get(place, 0)))


## Nut doi bang mot lan xem quang cao: hinh man phim dung truoc chu, chu chi noi thu duoc nhan. Da mua goi bo quang cao thi khong can hinh.
static func mark(b: Button) -> Button:
	if not free_pass():
		UiKit.face(b, UiKit.sheet("sym_ad"), 62.0, 18, true)
	return b


## Co goi "Bo quang cao" thi nhan thuong ngay, khong phai xem.
static func free_pass() -> bool:
	return Meta.w().orders.any(func(o: Dictionary) -> bool: return o.sku == "noads" and o.state == "given")


## Dang chieu quang cao?
static func on() -> bool:
	return is_instance_valid(_live)


## Chieu mot quang cao. Tra ve true neu duoc nhan thuong. Goi: if await Ads.watch("rise"): ...
static func watch(place: String) -> bool:
	if on() or left(place) <= 0:
		return false
	var ok := true
	if not free_pass() and DisplayServer.get_name() != "headless":
		_live = (load("res://game/core/ads.gd") as GDScript).new()
		(Engine.get_main_loop() as SceneTree).root.add_child(_live)
		ok = await _live._show()
		_live.queue_free()
		_live = null
	if ok:
		_today()[place] = int(_today().get(place, 0)) + 1
		Progress.save()
	return ok


func _init() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS


## Chieu va cho nguoi xem xong. Noi mang quang cao that thi thay ham nay.
func _show() -> bool:
	_freeze(true)
	_build(_pick())
	_last = Time.get_ticks_msec()
	var ok: bool = await done
	_freeze(false)
	return ok


## Dung game, nho nhac, tat hinh 3D cua game phia sau cho may do nong. Xong thi tra lai dung nhu cu.
func _freeze(yes: bool) -> void:
	var tree := get_tree()
	Sfx.duck(yes)
	if yes:
		_was = {"paused": tree.paused, "flat": tree.root.disable_3d}
		tree.paused = true
		tree.root.disable_3d = true
	else:
		tree.paused = _was.paused
		tree.root.disable_3d = _was.flat


## Mau ke tiep; bo qua thu nguoi choi da co.
static func _pick() -> Array:
	if _next < 0:
		_next = randi() % REEL.size()
	for i in REEL.size():
		var r: Array = REEL[_next % REEL.size()]
		_next = (_next + 1) % REEL.size()
		var have: bool = r[0] == "hero" and Meta.Crew.has_hero(r[1]) or r[0] == "wear" and Meta.Crew.has_outfit(r[1]) or r[0] == "arm" and Meta.Campaign.owned(r[1])
		if not have:
			return r
	return REEL[3]


## Chu cua mot mau: [ten lon, dong phu, net hay, cach lay, mau]
static func words(r: Array) -> Array:
	match r[0]:
		"hero":
			var h: Dictionary = Meta.Crew.HEROES[r[1]]
			return [h.name, h.role, h.trait, "%s, hoặc %d Pha Lê" % [h.by[2], h.gems], h.tone]
		"wear":
			var o: Array = Meta.Crew.OUTFITS[r[1]]
			return [o[0], "Trang phục của %s" % Meta.Crew.HEROES[o[6].hero].name, "Ngoại hình hoàn toàn mới", "%d Pha Lê" % o[4], (o[1] as Color).lightened(0.35)]
		"arm":
			var a: Dictionary = Meta.Campaign.WEAPONS[r[1]]
			return [a.name, "Đầu búa mới", a.text, "%d Pha Lê%s" % [a.gems, ", hoặc quà nạp lần đầu" if (load("res://game/flail/shop.gd") as GDScript).first_open() else ""], Color(1.0, 0.56, 0.22)]
	return ["Săn trùm", "Sáu trùm liên tiếp", "Hạ mỗi trùm, nhận một phần thưởng", "Thưởng mới mỗi thứ Hai", UiKit.RED]


# --- ve
func _build(r: Array) -> void:
	var t := words(r)
	var back := Control.new()
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_STOP      # khong cho cham xuyen xuong game
	add_child(back)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(black)
	back.add_child(UiKit.picture(r[2], 0.45))
	var size := get_viewport().get_visible_rect().size
	var top := UiKit.safe_top(back)
	var low := size.y - 720.0                # tu day xuong la chu
	var rays := Control.new()
	rays.position = Vector2(size.x * 0.5, lerpf(top + 180.0, low, 0.5))
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.draw.connect(func() -> void:
		for k in 12:
			var a := TAU * k / 12.0
			rays.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a) * 900.0, Vector2.from_angle(a + 0.26) * 900.0]), PackedColorArray([Color(t[4], 0.42), Color(t[4], 0.0), Color(t[4], 0.0)])))
	back.add_child(rays)
	rays.create_tween().set_loops().tween_property(rays, "rotation", TAU, 40.0).from(0.0)
	_figure(back, r, Rect2(0, top + 150.0, size.x, low - top - 150.0))
	var shade := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.34, 1.0])
	g.gradient.colors = PackedColorArray([Color(UiKit.INK, 0.0), Color(UiKit.INK, 0.88), Color(UiKit.INK, 1.0)])
	g.fill_to = Vector2(0, 1)
	g.width = 8
	g.height = 128
	shade.texture = g
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.position = Vector2(0, low - 170.0)
	shade.size = Vector2(size.x, size.y - low + 170.0)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(shade)
	var v := VBoxContainer.new()
	v.position = Vector2(60, low)
	v.size = Vector2(size.x - 120.0, 420)
	v.add_theme_constant_override("separation", 10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(v)
	for o: Array in [[t[0], 124, t[4], true], [t[1], 44, UiKit.BONE, true], [t[2], 40, UiKit.BONE, false], [t[3], 38, UiKit.AMBER, true]]:
		var l := UiKit.center(UiKit.label(o[0], o[1], o[2], o[3]))
		l.add_theme_constant_override("outline_size", 16)
		l.add_theme_color_override("font_outline_color", UiKit.INK)
		v.add_child(l)
	var tag := UiKit.label("Quảng cáo", 30, UiKit.BONE)
	tag.add_theme_stylebox_override("normal", UiKit.box(Color(0, 0, 0, 0.55), 14))
	tag.position = Vector2(30, top + 40)
	back.add_child(tag)
	var x := UiKit.round_button("close", _close, 116)
	x.name = "Close"
	x.position = Vector2(size.x - 146, top + 30)
	back.add_child(x)
	# day man hinh: thanh dem, het gio thi thanh nut nhan
	_strip = Control.new()
	_strip.position = Vector2(140, size.y - 190)
	_strip.size = Vector2(size.x - 280, 96)
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.draw.connect(func() -> void:
		var all := Rect2(Vector2.ZERO, _strip.size)
		_strip.draw_style_box(UiKit.box(Color(0, 0, 0, 0.7), 40, 4, Color(UiKit.MUTED, 0.5)), all)
		var k := clampf(1.0 - _left / LONG, 0.0, 1.0)
		if k > 0.02:
			_strip.draw_style_box(UiKit.box(Color(UiKit.TEAL, 0.32), 34), Rect2(8, 8, maxf(68.0, (all.size.x - 16.0) * k), all.size.y - 16.0)))
	back.add_child(_strip)
	_wait = UiKit.center(UiKit.label("", 38, UiKit.BONE, true))
	_wait.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wait.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_strip.add_child(_wait)
	_take = UiKit.button("Nhận thưởng", _finish.bind(true), true)
	_take.name = "Take"
	_take.position = Vector2(140, size.y - 216)
	_take.size = Vector2(size.x - 280, 150)
	_take.add_theme_font_size_override("font_size", 56)
	_take.visible = false
	back.add_child(_take)
	back.modulate.a = 0.0
	back.create_tween().tween_property(back, "modulate:a", 1.0, 0.2)
	_tick(0.0)


## Nguoi, bua hay trum dung hinh 3D cho net o man to.
func _figure(back: Control, r: Array, area: Rect2) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.position = area.position
	frame.size = area.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(frame)
	var port := SubViewport.new()
	port.own_world_3d = true
	port.transparent_bg = true
	port.msaa_3d = Viewport.MSAA_2X
	frame.add_child(port)
	if r[0] in ["hero", "wear"]:
		frame.size = Vector2(1.30, 1.62) * area.size.x      # khung rong hon man cho nguoi to; phan du o duoi nam sau lop toi cua chu
		frame.position = area.get_center() - frame.size * 0.5
		var s: Node3D = (load("res://game/menu/stage.gd") as GDScript).new()
		s.try_hero = r[1] if r[0] == "hero" else Meta.Crew.OUTFITS[r[1]][6].hero
		s.try_outfit = "" if r[0] == "hero" else r[1]
		s.near = true
		port.add_child(s)
		return
	var world := Node3D.new()
	port.add_child(world)
	var cam := Camera3D.new()
	world.add_child(cam)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_CLEAR_COLOR
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.85, 0.82, 0.92)
	air.environment.ambient_light_energy = 0.8
	world.add_child(air)
	for o: Array in [[Vector3(-42, -30, 0), Color(1.0, 0.95, 0.86), 1.8], [Vector3(-20, 150, 0), Color(1.0, 0.55, 0.30), 1.6]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = o[0]
		sun.light_color = o[1]
		sun.light_energy = o[2]
		world.add_child(sun)
	if r[0] == "arm":
		_spin = _put(world, "weapons/dragon_head", 2.3, Vector3.ZERO)
		cam.look_at_from_position(Vector3(0, 0.9, 4.6), Vector3.ZERO)
		cam.fov = 45.0
	else:
		for o: Array in [["bosses/fortress_beast", 2.7, Vector3(0, 0.15, -1.3)], ["bosses/gate_captain", 1.75, Vector3(-1.05, -0.55, 0.5)], ["bosses/furnace_overseer", 1.75, Vector3(1.05, -0.55, 0.5)]]:
			_put(world, o[0], o[1], o[2])
		cam.look_at_from_position(Vector3(0, 0.7, 6.0), Vector3(0, -0.05, 0))
		cam.fov = 45.0


## Dat mot model vao canh, co gian cho vua `big` met, tam o `at`.
func _put(world: Node3D, id: String, big: float, at: Vector3) -> Node3D:
	var hub := Node3D.new()
	hub.position = at
	world.add_child(hub)
	var m: Node3D = (load("res://assets/models/%s.glb" % id) as PackedScene).instantiate()
	hub.add_child(m)
	var box := AABB()
	for n: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var b := (hub.global_transform.affine_inverse() * n.global_transform) * n.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	var k := big / maxf(0.01, maxf(box.size.x, box.size.y))
	m.scale *= k
	m.position = (m.position - box.get_center()) * k
	return hub


# --- dem gio
func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()         # gio that: canh lam cham cua tran khong keo dai quang cao
	var dt := minf(0.1, (now - _last) / 1000.0)      # app bi an lau roi mo lai thi khong tinh khoang do
	_last = now
	if _spin:
		_spin.rotate_y(dt * 0.9)
	if not _over and not _hold and not _asleep and _strip:
		_tick(dt)


func _tick(dt: float) -> void:
	_left = maxf(0.0, _left - dt)
	_wait.text = "Nhận thưởng sau %d giây" % ceili(_left)
	_strip.queue_redraw()
	if _left > 0.0:
		return
	_over = true
	_strip.visible = false
	_take.visible = true
	Sfx.play("ready")


## Nut X hay nut lui: het gio thi nhan, chua het thi hoi.
func _close() -> void:
	if _over:
		_finish(true)
	elif _ask:
		_keep()
	else:
		_question()


func _question() -> void:
	_hold = true
	_ask = ColorRect.new()
	(_ask as ColorRect).color = Color(0.04, 0.03, 0.04, 0.8)
	_ask.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_ask)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ask.add_child(mid)
	var box := UiKit.panel("window")
	box.custom_minimum_size.x = 900
	mid.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 26)
	box.add_child(v)
	v.add_child(UiKit.center(UiKit.label("Bỏ phần thưởng?", 58, UiKit.AMBER, true)))
	v.add_child(UiKit.center(UiKit.label("Còn %d giây nữa là nhận thưởng" % ceili(_left), 40)))
	var go := UiKit.button("Xem tiếp", _keep, true)
	go.name = "Keep"
	v.add_child(go)
	var off := UiKit.button("Bỏ", _finish.bind(false), false)
	off.name = "Drop"
	v.add_child(off)


func _keep() -> void:
	if _ask:
		_ask.queue_free()
		_ask = null
	_hold = false


func _finish(ok: bool) -> void:
	_over = true
	if ok:
		_take.disabled = true
	_hold = true
	set_process(false)
	done.emit(ok)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if _strip and is_processing():
				_close()
		NOTIFICATION_APPLICATION_PAUSED:
			_asleep = true
		NOTIFICATION_APPLICATION_RESUMED:
			_asleep = false
			_last = Time.get_ticks_msec()


## Giu phim khong cho roi xuong game o duoi.
func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo() and event.keycode == KEY_ESCAPE:
			_close()
