extends BattleView
## Canh che do Bua Xich: san da co tuong hai ben, An keo bua xich, dam linh, thung than.
## Dung lai anh sang, mau linh va kho hieu ung; luat nam o `war`.

const Crew := preload("res://game/flail/crew.gd")
const Gfx := preload("res://game/flail/gfx.gd")
const Sim := preload("res://game/flail/flail_sim.gd")
const Fx := preload("res://game/siege/fx.gd")
const Maps := preload("res://game/flail/maps.gd")
const RoadMarks := preload("res://game/flail/road_marks.gd")
const Wielder := preload("res://game/flail/wielder.gd")
const LandView := preload("res://game/flail/land_view.gd")
const Veil := preload("res://game/core/veil.gd")
const FIRE := Color(1.0, 0.45, 0.14)
## Ten hien trong tran cua linh va trum; loai nao co `like` thi dung lai hinh cua linh khac, them do cam tay.
const LOOKS := {
	"foot": {"name": "Lính Thường"}, "runner": {"name": "Lính Nhanh"}, "armored": {"name": "Lính Giáp"},
	"support": {"name": "Lính Trống"}, "breaker": {"name": "Lính Phá Xích"}, "siege": {"name": "Thú Công Thành"},
	"bomber": {"like": "runner", "name": "Lính Bom"},
	"slinger": {"like": "foot", "name": "Lính Ném Đá", "weapon": "props/rock_spire", "hold": 0.24},
	"lancer": {"like": "armored", "name": "Lính Húc", "weapon": "props/captain_mace"},
	"stoker": {"like": "foot", "name": "Lính Ném Than", "weapon": "props/overseer_shovel"},
	"captain": {"name": "Tướng Giữ Cổng"}, "bronze": {"name": "Giáp Đồng"}, "warden": {"name": "Chúa Xích"},
	"shatter": {"name": "Rìu Phá Xích"}, "overseer": {"name": "Chúa Lò"}, "fortress": {"name": "Cự Thú"},
}
var war: Sim
var fx: Fx
var region := 0
var tones: Array = [Color(0.45, 0.70, 0.85), Color(1.0, 0.42, 0.08)]      ## mau vet bua: luc cham, luc nong
var _yard: LandView
var marks: RoadMarks
var _moons: Array[Node3D] = []           ## hai vang trang cua Da
var slid := Vector2.ZERO                 ## camera vua dich bao nhieu, de ngon tay di theo
var _things := {}                        ## vat nhiem vu: id -> node
var _pressed := {}
var _frost: StandardMaterial3D
var me: Wielder                          ## An (hoac hero dang chon) va bua xich
var an: EnemyView
var _late: Array[Sim.Foe] = []           ## linh dung canh cho dung hinh dan
var _ahead_of_play := false             ## luc mo man thi dung het ngay, vao tran roi moi dung dan
var _barrels := {}
var _spin := {}                          ## id -> goc lon khi bay
var _last := {}
var _look := Vector3.ZERO                ## camera ngo theo An mot chut
var _whoosh := 0.0
var weapon := "hammer"
var _rings: Array[MeshInstance3D] = []   ## vong bao nguy hiem, dung lai moi khung
var _lanes: Array[MeshInstance3D] = []   ## duong huc
var _traps: Array = []                   ## [bay, phan dong, vat lieu vong]
var _coals := {}
var _pools := {}
var _picks := {}
var _find: Label3D                       ## "NHAT BUA!" tren qua bua bi dut xich
var _find_ring: MeshInstance3D
var hero := "an"
var outfit := ""
var _ahead := 0.0                        ## 0..1: khung nay nam o dau giua hai nhip cua luat
var _kicks := {}                         ## id -> [do nghieng, toc do]: bat nguoi ra khi an don ma khong nga
var _tumble := {}                        ## id -> [truc, goc]: lon vong theo huong bay
var _punch := Vector2.ZERO               ## camera giat theo huong cu danh
var _hum := 0.0
var _coal_quad: QuadMesh
var _rich := true                        ## may khoe: du tia lua va vach toc do; may yeu thi bot
var _ring_gap := 0.0                     ## hai vong song cach nhau mot chut, dap don dap khong thanh mot dam vong
var _arc_in := 0.0
var _fell := false                       ## An dang nam vi vua thua
var _bless := -1                         ## khung hinh vua dung day: vu no di kem ve thanh vong sang, khong thanh qua cau lua
var _glass: CanvasLayer                  ## lop phu tren canh, duoi bang dieu khien: vien toi, vach toc do, chop sang
var _dark: TextureRect
var _lines: TextureRect
var _wash: ColorRect
var _wash_left := 0.0
var _wash_full := 0.2


func open(w: Sim, where := 0, arm := "hammer") -> void:
	war = w
	region = where
	theme = 0
	weapon = arm
	sim = BattleSim.new({"id": 1, "gate_at": 16.0, "waves": [], "machines": [{"side": "L", "platform": 6.8}]}, {})
	var types := GameData.enemies()
	for id: String in LOOKS:
		types[id] = (types[LOOKS[id].get("like", id)] as Dictionary).duplicate()
		types[id].merge(LOOKS[id], true)
	for id: String in _needed():
		_enemy_scenes[id] = load("res://assets/models/%s.glb" % types[id].model)
	sim.enemy_types = types
	_build_light()
	_build_yard()
	fx = Fx.new()
	add_child(fx)
	fx.setup(camera)
	_build_an()
	for i in 14:
		_rings.append(_danger(Vector2(2, 2), 0.0))
	for i in 4:
		_lanes.append(_danger(Vector2(2.2, 11.0), 1.0))
	_coal_quad = QuadMesh.new()              # than bay: qua cau lua keo duoi, dau o ben phai hinh
	var flame: Texture2D = load(Fx.DIR % "comet")
	_coal_quad.size = Vector2(3.0, 3.0 * flame.get_height() / flame.get_width())
	_coal_quad.center_offset = Vector3(-1.1, 0, 0)
	var hot := ShaderMaterial.new()
	hot.shader = preload("res://game/siege/fx.gdshader")
	hot.set_shader_parameter("tex", flame)
	hot.set_shader_parameter("glow", 0.35)
	hot.set_shader_parameter("power", 1.35)
	hot.render_priority = 3
	_coal_quad.material = hot
	_lay_traps()
	_find = Label3D.new()
	_find.text = "NHẶT BÚA!"
	_find.font_size = INK
	_find.outline_size = INK_EDGE
	_find.pixel_size = 0.0075
	_find.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_find.no_depth_test = true
	_find.modulate = TEAL
	_find.outline_modulate = Color(0.08, 0.07, 0.09)
	_find.visible = false
	add_child(_find)
	_find_ring = _danger(Vector2(3.0, 3.0), 0.0)
	((_find_ring.mesh as PlaneMesh).material as ShaderMaterial).set_shader_parameter("tint", TEAL)
	Gfx.current()
	_rich = Gfx.level < 2
	_build_glass()
	warm_text()
	_warm()


## Chi nap mau linh se gap trong man (vo tan thi nap het).
func _needed() -> Array:
	if war.endless():
		return war.data.foes.keys()
	var out := {}
	for w: Dictionary in war.data.waves:
		for g: Dictionary in w.groups:
			out[g.type] = true
			for c: Array in war.data.foes[g.type].get("summon", []):
				out[c[0]] = true
	for id: String in war.mission.get("call", []):
		out[id] = true
	return out.keys()


## Ve thu moi loai hieu ung mot lan luc cua dang che man hinh, de may nap san bo ve va hinh: cu dap dau tien khong khung.
func _warm() -> void:
	var seen := Veil.busy()                  # khong co cua che thi ve that nho
	var at := spot(war.an, 0.6)
	var i := 0
	for k: String in Fx.KINDS:
		fx.play(k, at + Vector3(i % 5 - 2, 0, 0), 1.0 if seen else 0.02, 0.12, {"way": i % 4, "tint": Color(1, 1, 1, 0.5)})
		i += 1
	for k: String in fx._bursts:
		fx.burst(k, at, 0.5 if seen else 0.02)
	if seen:
		_dark.modulate.a = 0.01
		_lines.modulate.a = 0.01
		_wash.color = Color(1, 1, 1, 0.01)
		_glass.visible = true


## Lop phu cho canh ket va don no; an han khi khong dung nen khong ton gi.
func _build_glass() -> void:
	_glass = CanvasLayer.new()
	_glass.layer = 0
	_glass.visible = false
	add_child(_glass)
	var hole := GradientTexture2D.new()
	hole.width = 128
	hole.height = 128
	hole.fill = GradientTexture2D.FILL_RADIAL
	hole.fill_from = Vector2(0.5, 0.5)
	hole.fill_to = Vector2(1.08, 0.5)
	hole.gradient = Gradient.new()
	hole.gradient.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	hole.gradient.colors = PackedColorArray([Color(0.04, 0.02, 0.05, 0.0), Color(0.04, 0.02, 0.05, 0.10), Color(0.03, 0.015, 0.04, 0.96)])
	_dark = TextureRect.new()
	_dark.texture = hole
	_lines = TextureRect.new()
	_lines.texture = load(Fx.DIR % "focus")
	_lines.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_wash = ColorRect.new()
	_wash.color = Color(1, 1, 1, 0)
	for c: Control in [_dark, _lines, _wash]:
		if c is TextureRect:
			(c as TextureRect).expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glass.add_child(c)


## Chop mau ca man mot thoang (don no, cu ket). Giu mo de khong choi mat.
func blink(tone: Color, strong := 0.28, time := 0.2) -> void:
	_wash.color = Color(tone, strong)
	_wash_left = time
	_wash_full = time


func _show_glass(real: float) -> void:
	_wash_left = maxf(0.0, _wash_left - real)
	var flash := _wash_left / _wash_full
	_glass.visible = _ko > 0.01 or _wash_left > 0.0
	if not _glass.visible:
		return
	_wash.visible = _wash_left > 0.0
	_wash.modulate.a = flash
	_dark.visible = _ko > 0.01
	_dark.modulate.a = _ko * 0.85
	_lines.visible = _rich and _ko_age < 0.5
	if _lines.visible:                   # vach toc do nhay huong vai lan roi tat
		_lines.flip_h = int(_ko_age * 18.0) % 2 == 0
		_lines.flip_v = int(_ko_age * 9.0) % 2 == 0
		_lines.modulate.a = 0.55 * (1.0 - _ko_age / 0.5)


func _danger(size: Vector2, square: float) -> MeshInstance3D:
	var n := _flat_ring(size, square)
	var look := (n.mesh as PlaneMesh).material as ShaderMaterial
	look.set_shader_parameter("tint", RED)
	look.set_shader_parameter("ready", 1.0)
	n.visible = false
	return n


func _build_floor_trap(o: Sim.Trap) -> void:
	var made: Array[Node] = []
	var ring := _danger(Vector2.ONE * o.r * 2.1, 1.0 if o.kind in ["spikes", "press"] else 0.0)
	ring.position = spot(o.at, 0.07)
	ring.visible = true
	made.append(ring)
	var part: Node3D = null
	match o.kind:
		"spikes":
			var n := _model("traps/spike_trap", spot(o.at, -0.86), Vector3(0.94, 1.0, 0.94))
			part = n.find_child("Spikes", true, false)
			made.append(n)
		"press":                             # khoi sat treo tren cao, dap xuong roi keo len
			part = _model("traps/counterweight_hammer", Vector3.ZERO)
			var head := part.find_child("Hammer", true, false) as Node3D
			head.owner = null
			head.get_parent().remove_child(head)
			part.queue_free()
			part = Node3D.new()
			add_child(part)
			part.add_child(head)
			head.transform = Transform3D(Basis.from_scale(Vector3(2.1, 1.5, 2.1)), Vector3.ZERO)
			part.position = spot(o.at, 5.0)
			made.append(part)
		"saw":
			var rail := MeshInstance3D.new()
			var bar := BoxMesh.new()
			bar.size = Vector3(o.a.distance_to(o.b) + 1.2, 0.05, 0.22)
			var ink := StandardMaterial3D.new()
			ink.albedo_color = Color(0.10, 0.09, 0.10)
			bar.material = ink
			rail.mesh = bar
			rail.position = spot(o.a.lerp(o.b, 0.5), 0.03)
			rail.rotation.y = -(o.b - o.a).angle()
			add_child(rail)
			made.append(rail)
			part = Node3D.new()
			add_child(part)
			var src := _model("props/big_gear", Vector3.ZERO)
			var gear := src.find_child("Gear", true, false) as Node3D
			gear.owner = null
			gear.get_parent().remove_child(gear)
			src.queue_free()
			part.add_child(gear)
			gear.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * 1.05), Vector3(0, 0.45, 0))
			made.append(part)
		_:
			var hole := MeshInstance3D.new()
			var disc := CylinderMesh.new()
			disc.top_radius = o.r * 0.86
			disc.bottom_radius = disc.top_radius
			disc.height = 0.05
			var ink := StandardMaterial3D.new()
			ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ink.albedo_color = Color(0.16, 0.07, 0.05)
			disc.material = ink
			hole.mesh = disc
			hole.position = spot(o.at, 0.035)
			add_child(hole)
			part = hole
			made.append(hole)
	_traps.append([o, part, (ring.mesh as PlaneMesh).material, part.position.y, made, ring])


func spot(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, LANE_Y + up, p.y)


## San nam tron giua thanh tren va day man hinh.
var _ko_left := 0.0                      ## cu ket con giu may quay bao lau (giay that)
var _ko_at := Vector2.ZERO
const EDGE := 24.0                       ## chu bay cach mep man hinh it nhat chung nay
var _solid := 0.0                        ## vua tung no: khong nhap nhay, de nguoi hien ro trong khoanh khac dep nhat
var _slam_by := ""                       ## ai vua tung no, de song no ngay sau do mang net rieng
var _words: Array = []                   ## chu dang bay: [nhan, co luc dau, be rong va cao, da tranh len xuong bao nhieu]
var _ko := 0.0                           ## 0 = may quay thuong, 1 = da ap sat
var _ko_age := 9.0
var _ko_big := false                     ## ha trum: lui may ra cho du nguoi
var _ko_side := 1.0
var _turn_home := Vector3.ZERO
var _turn_set := Vector3.INF


func place_camera() -> void:
	var size := get_viewport().get_visible_rect().size
	var p := deg_to_rad(57.0)
	var up := Vector3(0, cos(p), -sin(p))
	var back := Vector3(0, sin(p), cos(p))
	var wide := tan(deg_to_rad(camera.fov * 0.5))
	var tall := wide * size.y / size.x
	var near := Vector3(0, LANE_Y, Sim.BOTTOM + 1.1)
	var far := Vector3(0, LANE_Y + 1.6, Sim.TOP + 0.4)
	var low := -0.97
	var high := 1.0 - 2.0 * (UiKit.safe_top(self) + 220.0) / size.y
	var away := ((near.dot(up) - far.dot(up)) / tall + low * near.dot(back) - high * far.dot(back)) / (low - high)
	away = maxf(away, near.dot(back) + 5.0 / wide)
	camera.rotation = Vector3(-p, 0, 0)
	_cam_home = back * away + up * (near.dot(up) - low * tall * (away - near.dot(back)))
	_look = _focus()
	camera.position = _cam_home + _look
	_env.fog_depth_begin = away + 8.0
	_env.fog_depth_end = away + 28.0


## Camera dang nham dau so voi khung san vuong: theo An, nhung khong lo ra ngoai hai dau ban do.
func _focus() -> Vector3:
	var land := war.land
	var here := between(war.an_was, war.an)      # cho dang ve cua An, khong phai cho cua nhip luat: khong thi ca san rung khi chay nhanh
	return Vector3(clampf(here.x * 0.62, -2.3, 2.3), 0, clampf(here.y - 0.8, minf(0.0, land.top - Sim.TOP), maxf(0.0, land.bottom - Sim.BOTTOM)))


## Mot diem anh tren man hinh ung voi bao nhieu don vi san (ngang, doc).
func per_pixel() -> Vector2:
	var c := camera.unproject_position(spot(Vector2(0, 0)))
	var x := camera.unproject_position(spot(Vector2(1, 0)))
	var y := camera.unproject_position(spot(Vector2(0, 1)))
	return Vector2(1.0 / maxf(1.0, x.x - c.x), 1.0 / maxf(1.0, y.y - c.y))


func _build_yard() -> void:
	if _yard:
		_yard.queue_free()
	_yard = LandView.new()
	add_child(_yard)
	_yard.build(war.land, region)
	if marks:
		marks.queue_free()
	marks = RoadMarks.new()
	add_child(marks)
	marks.open(self)
	var look: Dictionary = LandView.LOOKS[region]
	_env.background_color = look.sky
	_env.ambient_light_color = look.fill
	_env.fog_light_color = (look.sky as Color).lightened(0.05)
	for n in get_children():
		if n is DirectionalLight3D:
			(n as DirectionalLight3D).light_color = look.sun


## Dung lai san va bay (dau man, hoac khi vo tan sang vung khac).
func _lay_traps() -> void:
	for t: Array in _traps:
		for n: Node in t[4]:
			n.queue_free()
	_traps.clear()
	for o in war.traps:
		_build_floor_trap(o)


func _flat_ring(size: Vector2, square: float) -> MeshInstance3D:
	var look := ShaderMaterial.new()
	look.shader = load("res://game/battle/strike_ring.gdshader")
	look.set_shader_parameter("square", square)
	var q := PlaneMesh.new()
	q.size = size
	q.material = look
	var n := MeshInstance3D.new()
	n.mesh = q
	add_child(n)
	return n


## Sau khi danh tiep: dung lai lo hoac xe da vo.
func mend() -> void:
	for o in war.things:
		if not _things.has(o.id):
			_things[o.id] = _build_thing(o)


func _build_an() -> void:
	me = Wielder.new()
	add_child(me)
	me.tones = tones
	me.setup(self, hero, outfit, weapon, Color(0.25, 0.95, 0.95, 0.85))
	an = me.body


func _say(id: String, pitch := 1.0, db := 0.0, every := 45) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last.get(id, -9999)) < every:
		return
	_last[id] = now
	Sfx.play(id, pitch, db)


## Dung hinh mot ten linh.
func _dress_foe(f: Sim.Foe) -> void:
	var v := EnemyView.new()
	add_child(v)
	var look: Dictionary = sim.enemy_types[f.type]
	if f.boss:
		look = look.duplicate()
		look.scale = f.def.get("scale", 1.5)
	if not _enemy_scenes.has(f.type):    # loai khong co trong bang dot linh: nap muon con hon vo tran
		_enemy_scenes[f.type] = load("res://assets/models/%s.glb" % look.model)
	v.setup(f, look, _enemy_scenes[f.type])
	for n in v.get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is CylinderMesh:
			v.set_meta("disc", n)
	_views[f.id] = v
	if not f.boss:                       # linh chi cao co ngon tay tren man hinh: dung ban rut gon
		for m: MeshInstance3D in v._model.find_children("*", "MeshInstance3D", true, false):
			m.lod_bias = 0.35
	if not Gfx.current()[2] or war.foes.size() > 16 and f.weight < 2.0:      # dong qua thi linh nho chi con vong duoi chan, may do nang
		for m: MeshInstance3D in v._model.find_children("*", "MeshInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if f.bomb:
		var keg := _model("props/barrel", Vector3(0, 1.75, 0.1), Vector3.ONE * 0.72, 0.0, v)
		keg.rotation.z = PI * 0.5
	v.position = spot(f.at, f.high)


## Hinh cua mot ten; ten nao chua kip dung thi dung luon.
func _of(f: Sim.Foe) -> EnemyView:
	if not _views.has(f.id):
		_late.erase(f)
		_dress_foe(f)
	return _views[f.id]


## Moi khung dung them it linh dang cho, ten gan An truoc.
func _dress_late() -> void:
	_ahead_of_play = true
	for i in mini(2, _late.size()):
		var near: Sim.Foe = _late[0]
		for f: Sim.Foe in _late:
			if f.at.distance_squared_to(war.an) < near.at.distance_squared_to(war.an):
				near = f
		_late.erase(near)
		if not near.dead:
			_dress_foe(near)


# --- su kien
func react(ev: Dictionary) -> void:
	match ev.name:
		"spawn":
			var f: Sim.Foe = ev.foe
			if f.doing == Sim.Do.POST and not f.boss and _ahead_of_play:
				_late.append(f)              # doi canh o xa: dung hinh dan moi khung vai ten, khoi khung ca man
			else:
				_dress_foe(f)
			if f.boss:
				_say("roar", 0.8, 0.0, 0)
				shake(0.3)
				if f.doing != Sim.Do.POST:
					_enter(f)
		"barrel":
			var n := _model("props/barrel", spot(ev.barrel.at), Vector3.ONE * 1.25)
			for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			var ring := _flat_ring(Vector2(1.7, 1.7), 0.0)
			((ring.mesh as PlaneMesh).material as ShaderMaterial).set_shader_parameter("tint", AMBER)
			((ring.mesh as PlaneMesh).material as ShaderMaterial).set_shader_parameter("ready", 1.0)
			ring.reparent(n)
			ring.position = Vector3(0, 0.05, 0)
			_barrels[ev.barrel.id] = n
			fx.burst("dust", spot(ev.barrel.at), 0.6)
		"barrel_hit":
			_say("strike", 1.5, -4.0)
		"barrel_gone":
			if _barrels.has(ev.barrel.id):
				(_barrels[ev.barrel.id] as Node3D).queue_free()
				_barrels.erase(ev.barrel.id)
		"smash":
			_smash(ev)
		"clang":
			var p := spot(ev.at, 1.0)
			fx.play("clash", p, 2.6, 0.26, {"roll": randf() * TAU})
			fx.burst("sparks", p, 0.8, -_flat(ev.way))        # tia lua bat nguoc ve phia bua
			_kick(ev.foe, ev.way, ev.v * 0.35)
			_jolt(-ev.way, 0.10)
			_say("gate", randf_range(1.5, 1.8), -5.0, 90)
		"cracked":
			popup("VỠ GIÁP!", spot(ev.foe.at, 2.4), AMBER, 95)
			fx.burst("chips", spot(ev.foe.at, 0.8), 1.2)
			_say("snap", 1.2, -3.0, 80)
		"whip":
			_mark(ev.foe)
			fx.play("hit_teal", spot(ev.foe.at, 0.9), 1.3, 0.2, {"roll": randf() * TAU})
			_say("stab", 1.4, -8.0, 90)
		"bowl":
			_mark(ev.foe)
			fx.play("clash", spot(ev.foe.at, 0.9), 1.7, 0.22, {"roll": randf() * TAU})
			_say("strike", randf_range(1.4, 1.7), -8.0, 70)
		"kill":
			_mark(ev.foe)
		"thing":
			_things[ev.thing.id] = _build_thing(ev.thing)
		"harmed":
			var o: Sim.Thing = ev.thing
			fx.play("clash", spot(o.at, 1.0), 2.0, 0.22, {"roll": randf() * TAU})
			fx.burst("sparks", spot(o.at, 1.0), 0.6)
			_say("gate", randf_range(0.9, 1.05), -4.0, 200)
			shake(0.12)
		"bash":
			fx.play("clash", spot(ev.at, 0.9), 2.4, 0.24, {"roll": randf() * TAU})
			fx.burst("wood", spot(ev.at, 0.8), 0.9)
			_jolt(ev.way, 0.12)
			_wobbles[ev.thing.id] = 0.3
			_say("strike", randf_range(0.8, 0.95), 0.0, 60)
		"broken":
			_ground_hit(ev.thing.at, 4.6)
			fx.play("boom", spot(ev.thing.at, 0.8), 5.0, 0.5, {"roll": randf() * TAU, "hold": 0.25})
			fx.burst("wood", spot(ev.thing.at, 0.8), 2.0)
			shake(0.5)
			_say("boom", 0.85, 3.0, 0)
			if ev.thing.kind == "camp":
				popup("PHÁ TRẠI!", spot(ev.thing.at + Vector2(0, -1.4), 3.0), AMBER, 130)
			if _things.has(ev.thing.id):
				(_things[ev.thing.id] as Node).queue_free()
				_things.erase(ev.thing.id)
		"gust":
			popup("GIÓ MẠNH →" if ev.way.x > 0.0 else "← GIÓ MẠNH", spot(Vector2(0, -3.0), 3.0), AMBER, 120)
			_say("wind", 1.0, 0.0, 0)
		"shatter":
			var at := spot(ev.post.at, 0.9)
			_yard.broke(ev.post)
			var icy: bool = ev.post.kind == "ice"
			fx.burst("ice" if icy else "gems", at, 1.6)
			fx.play("hit_teal", at, 5.2 if icy else 3.6, 0.35, {"roll": randf() * TAU})
			fx.play("shock", spot(ev.post.at, 0.1), 6.6, 0.42, {"way": Fx.FLAT, "start": 0.25, "tint": Color(0.70, 0.95, 1.0) if icy else Color(0.86, 0.55, 1.0)})
			_say("ice" if icy else "crystal", randf_range(0.92, 1.08), 1.0, 40)
			shake(0.18)
		"grown":
			_yard.grew(ev.post)
			_say("card", 1.5, -14.0, 100)
		"boing":
			_yard.bounce(ev.post)
			fx.play("shock", spot(ev.post.at, 0.7), 2.6, 0.26, {"way": Fx.FLAT, "start": 0.4, "tint": Color(1.0, 0.78, 0.45)})
			_say("boing", randf_range(0.9, 1.12), 0.0, 60)
		"knock":
			fx.play("clash", spot(ev.at, 0.9), 1.5, 0.2, {"roll": randf() * TAU})
			_say("strike", 1.6, -9.0, 90)
		"frozen":
			if randf() < 0.4:
				fx.play("hit_teal", spot(ev.foe.at, 1.0), 1.5, 0.25, {"roll": randf() * TAU})
		"sawn":
			fx.play("slash", spot(ev.at, 0.8), 2.6, 0.2, {"roll": randf() * TAU})
			fx.burst("sparks", spot(ev.at, 0.7), 0.9, _flat(ev.way))
			_say("blade", randf_range(0.9, 1.1), 0.0, 80)
		"fall":
			_mark(ev.foe)
			if war.land.lava:
				fx.play("boom", spot(ev.foe.at, -0.4), 2.6, 0.5, {"roll": randf() * TAU, "hold": 0.2, "to": spot(ev.foe.at, 0.8)})
				fx.burst("sparks", spot(ev.foe.at, 0.0), 1.2)
				_say("flame", randf_range(0.8, 1.0), -2.0, 80)
			else:
				fx.burst("dust", spot(ev.foe.at), 0.4)
				_say("fall", randf_range(0.9, 1.25), -3.0, 90)
		"fallen":
			_late.erase(ev.foe)
			if _views.has(ev.foe.id):
				(_views[ev.foe.id] as Node).queue_free()
				_views.erase(ev.foe.id)
			_tumble.erase(ev.foe.id)
			_kicks.erase(ev.foe.id)
		"shield":
			popup("BÙA ĐÁ CHẶN ĐÒN!", spot(war.an, 2.8), AMBER, 120)
			fx.play("seal", spot(war.an, 0.1), 3.0, 0.6, {"way": Fx.FLAT, "spin": 3.0})
			_say("plate", 1.3, -2.0, 0)
		"revived":
			_stand_up()
		"last":
			_knock_out(ev.at, 1.0)
		"won":
			fx.play("ring", spot(war.an, 0.12), 9.0, 0.7, {"way": Fx.FLAT, "start": 0.1, "tint": AMBER})
			fx.play("flare", spot(war.an, 1.0), 4.0, 0.4, {"tint": Color(1.0, 0.86, 0.5)})
			for i in 3:
				fx.burst("sparks", spot(war.an + Vector2.from_angle(i * TAU / 3.0) * 1.1, 0.8), 1.3)
		"lost":
			_fell = war.life <= 0
			fx.burst("dust", spot(war.an, 0.2), 1.0)
		"rout":
			popup("ĐỊCH THÁO CHẠY!", spot(Vector2(0, war.an.y - 2.0), 3.0), AMBER, 130)
			_say("ready", 1.0, 0.0, 0)
		"moved":
			region = ev.region
			_build_yard()
			_lay_traps()
			fx.play("shock", spot(war.an, 0.12), 14.0, 0.8, {"way": Fx.FLAT, "start": 0.1, "tint": LandView.LOOKS[region].sun})
			_say("whirl", 0.7, 0.0, 0)
		"bump":
			var hard := clampf(ev.v / 12.0, 0.15, 1.0)
			fx.burst("dust", spot(ev.at, 0.2), 0.35 + 0.5 * hard, _flat(ev.way))
			if ev.way != Vector2.ZERO:
				fx.burst("chips", spot(ev.at, 0.7), 0.6 + 0.5 * hard, _flat(ev.way))
				_jolt(-ev.way, 0.08 * hard)
			_say("strike", randf_range(1.45, 1.75), -16.0 + 7.0 * hard, 90)
		"blast":
			_blast(ev)
		"land":
			fx.burst("dust", spot(ev.foe.at), 0.4)
		"gone":
			_gone(ev.foe)
		"wind":
			_of(ev.foe).say("!", 0.62)
		"tell":
			_of(ev.foe).say("!!", 0.85)
			_say("warn", 1.0, -2.0, 0)
		"charge":
			_say("roar", 1.1, 4.0, 0)
			fx.play("gust", spot(ev.foe.at, 0.9), 6.0, 0.5, {"way": Fx.ALONG, "dir": spot(ev.foe.face) - spot(Vector2.ZERO), "start": 0.4})
			_ground_hit(ev.foe.at, 3.0)
			shake(0.25)
		"leap":
			_say("leap", 1.0, 2.0, 0)
			fx.burst("dust", spot(ev.foe.at), 1.6)
			fx.play("shock", spot(ev.foe.at, 0.08), 5.0, 0.35, {"way": Fx.FLAT, "start": 0.3, "hold": 0.1})
		"whirl":
			_of(ev.foe).say("NÉ XA!", 1.6)
		"pound":
			_ground_hit(ev.foe.at, maxf(5.2, ev.r * 1.7))
			fx.play("shock", spot(ev.foe.at, 0.1), maxf(7.0, ev.r * 2.4), 0.5, {"way": Fx.FLAT, "start": 0.35, "hold": 0.3, "tint": Color(1.0, 0.7, 0.45)})
			_ring_of_dust(ev.foe.at, ev.r)
			fx.burst("chips", spot(ev.foe.at, 0.4), 1.8)
			shake(0.55)
			_say("quake", 1.0 if ev.r > 3.0 else 1.12, 4.0, 0)
		"plate":
			popup("VỠ GIÁP! CÒN %d" % ev.left if ev.left > 0 else "HẾT GIÁP! ĐẬP MẠNH!", spot(ev.foe.at + Vector2(0, -2.2), 3.0), AMBER, 115)
			fx.burst("armor", spot(ev.foe.at, 1.6), 1.0)
			fx.burst("sparks", spot(ev.foe.at, 1.6), 1.5)
			fx.play("clash", spot(ev.foe.at, 1.4), 6.0, 0.32, {"roll": randf() * TAU, "near": 3.0})
			fx.play("hit_teal", spot(ev.foe.at, 1.4), 4.4, 0.26, {"roll": randf() * TAU, "near": 3.0})
			fx.play("shock", spot(ev.foe.at, 0.1), 6.0, 0.4, {"way": Fx.FLAT, "start": 0.3})
			_mark(ev.foe)
			_say("plate", 1.0 if ev.left > 0 else 0.86, 1.0, 0)
			shake(0.4)
		"lob":
			fx.play("boom", spot(ev.foe.at, 1.6), 1.6, 0.25, {"roll": randf() * TAU})
			_say("throw", randf_range(0.92, 1.08), 0.0, 80)
		"shot":
			fx.play("boom", spot(ev.at, 0.4), ev.r * 1.9, 0.4, {"roll": randf() * TAU, "hold": 0.2})
			fx.play("crack", spot(ev.at, 0.04), ev.r * 2.0, 0.8, {"way": Fx.FLAT, "roll": randf() * TAU, "hold": 0.4})
			fx.burst("sparks", spot(ev.at, 0.3), 0.8)
			_say("ember", randf_range(0.9, 1.1), 4.0, 70)
			shake(0.12)
		"trap":
			var o: Sim.Trap = ev.trap
			if o.kind == "press":
				_ground_hit(o.at, 3.6)
				_ring_of_dust(o.at, 1.3)
				shake(0.28)
				_say("quake", 1.35, -1.0, 100)
			elif o.kind == "spikes":
				_say("spikes", randf_range(0.95, 1.05), 1.0, 200)
				fx.burst("dust", spot(o.at), 0.7)
				fx.burst("sparks", spot(o.at, 0.5), 0.7)
				fx.play("shock", spot(o.at, 0.1), 3.4, 0.28, {"way": Fx.FLAT, "start": 0.4, "hold": 0.1})
			else:
				for k in 3:                  # cot lua: ba qua lua noi nhau boc len
					fx.play("boom", spot(o.at, 0.5), 2.5 - k * 0.45, 0.5, {"roll": randf() * TAU, "hold": 0.35, "wait": k * 0.07, "to": spot(o.at, 1.0 + k * 1.1)})
				fx.burst("sparks", spot(o.at, 0.6), 1.0)
				_say("flame", randf_range(0.92, 1.06), -3.0, 200)
		"sawing":
			_of(ev.foe).say("CƯA XÍCH!", 0.9)
			_say("saw", 1.0, 4.0, 150)
		"snapped":
			popup("ĐỨT XÍCH!", spot(war.an, 2.8), RED, 140)
			var cut := spot(war.an.lerp(ev.at, 0.5), 1.0)
			fx.play("clash", cut, 4.0, 0.3, {"roll": randf() * TAU})
			fx.burst("sparks", cut, 1.4)
			_say("chain", 1.0, 4.0, 0)
			shake(0.3)
		"mended":
			popup("ĐÃ NỐI XÍCH!", spot(ev.at, 2.2), AMBER, 110)
			_say("repair", 1.2, 0.0, 0)
		"picked":
			if ev.kind == "heart":
				popup("+%d" % Sim.HEAL, spot(war.an, 2.8), Color(0.55, 1.0, 0.45), 120)
				fx.play("beam", spot(war.an), 2.0, 0.6, {"way": Fx.STAND, "tint": Color(1.0, 0.55, 0.5)})
				_say("heart", 1.0, 0.0, 0)
			else:
				_say("coin", 1.4, -9.0, 60)
		"goal", "opened", "backup", "leave", "shut":
			marks.react(ev)
		"woke":
			_say("warn", 1.3, -6.0, 200)
			for f in war.foes:
				if f.boss and f.squad == ev.squad:
					_say("roar", 0.8, 0.0, 0)
					_enter(f)
			var up := war.foes.filter(func(f: Sim.Foe) -> bool: return f.squad == ev.squad and _views.has(f.id))
			up.sort_custom(func(a: Sim.Foe, b: Sim.Foe) -> bool: return a.at.distance_squared_to(war.an) < b.at.distance_squared_to(war.an))
			for f: Sim.Foe in up.slice(0, 6):
				(_views[f.id] as EnemyView).say("!", 0.7)
		"fury":
			_fury(ev)
		"bolt":
			var hit := spot(ev.at, 0.2)
			fx.play("lightning", hit, 2.5, 0.24, {"way": Fx.STAND, "start": 1.0, "hold": 0.45, "power": 1.4})
			if _rich:                        # nhay lan hai manh hon, lech mot chut
				fx.play("lightning", hit + Vector3(0.12, 0, 0.05), 1.7, 0.16, {"way": Fx.STAND, "start": 1.0, "hold": 0.3, "wait": 0.12, "tall": 1.45})
			fx.play("flare", hit + Vector3(0, 0.4, 0), 2.8, 0.2, {"tint": Color(0.62, 0.84, 1.0)})
			fx.play("ring", spot(ev.at, 0.08), 3.6, 0.32, {"way": Fx.FLAT, "start": 0.2, "tint": Color(0.45, 0.72, 1.0)})
			fx.burst("sparks", hit, 0.8)
			_say("crystal", randf_range(0.65, 0.8), 0.0, 60)
			_say("boom", 1.5, -8.0, 90)
			shake(0.12)
		"dodge":
			popup("NÉ!", spot(war.an, 2.8), Color(0.80, 0.62, 1.0), 120)
			for i in 5:
				fx.play("puff_a", spot(war.an + Vector2.from_angle(i * TAU / 5.0) * 0.5, 0.8), 1.5, 0.45, {"tint": Color(0.62, 0.42, 0.95), "roll": i * 1.3})
			_say("leap", 1.6, -2.0, 0)
		"flame":
			for i in 5:
				var q: Vector2 = ev.at + ev.way * (0.7 + 0.6 * i)
				fx.play("boom", spot(q, 0.6), 1.3 + 0.35 * i, 0.38, {"roll": randf() * TAU, "wait": 0.03 * i})
			_say("flame", randf_range(0.9, 1.1), 0.0, 120)
		"drum":
			fx.play("ring", spot(ev.at, 0.12), ev.r * 2.3, 0.4, {"way": Fx.FLAT, "start": 0.15, "tint": Color(1.0, 0.76, 0.30), "power": 1.5})
			fx.play("ring", spot(ev.at, 0.14), ev.r * 1.5, 0.34, {"way": Fx.FLAT, "start": 0.15, "wait": 0.08, "tint": Color(1.0, 0.90, 0.62)})
			_say("quake", 1.5, -4.0, 120)
		"star":
			fx.play("comet", spot(ev.at, 1.8), 3.4, 0.25, {"tint": Color(0.80, 0.62, 1.0)})
			fx.play("clash", spot(ev.at, 0.9), 4.2, 0.4, {"roll": randf() * TAU, "tint": Color(0.80, 0.65, 1.0)})
			fx.burst("gems", spot(ev.at, 0.8), 1.4)
			_say("crystal", 1.1, 2.0, 0)
		"hook":
			fx.play("shock", spot(ev.at, 0.12), ev.r * 2.0, 0.35, {"way": Fx.FLAT, "start": 1.6, "tint": TEAL})
			_say("whirl", 1.4, -4.0, 200)
		"slam":
			var by := _slam_by
			_slam_by = ""
			if ev.cold:
				var ice := Color(0.55, 0.86, 1.0)
				fx.play("ring", spot(ev.at, 0.12), ev.r * 2.5, 0.6, {"way": Fx.FLAT, "start": 0.1, "tint": ice, "power": 1.5})
				fx.play("ring", spot(ev.at, 0.1), ev.r * 1.7, 0.5, {"way": Fx.FLAT, "start": 0.1, "tint": ice, "wait": 0.09})
				var many := 8 if _rich else 5
				for i in many:               # gai bang moc len noi nhau, suong lanh tran ra ngoai
					var way := Vector2.from_angle(i * TAU / many + 0.3)
					fx.play("geyser", spot(ev.at + way * ev.r * 0.62), 2.1, 0.62, {"way": Fx.STAND, "start": 0.3, "hold": 0.5, "wait": 0.05 + 0.02 * i, "tint": ice})
					if i % 2 == 0:
						fx.play("puff_a", spot(ev.at + way * ev.r * 0.6, 0.5), 2.0, 0.5, {"to": spot(ev.at + way * ev.r * 1.05, 0.6), "tint": Color(0.80, 0.95, 1.0, 0.32), "mono": 1.0, "roll": i * 1.1})
						fx.burst("ice", spot(ev.at + way * ev.r * 0.6, 0.5), 1.0)
				shake(0.5)
				_say("ice", 0.75, 4.0, 0)
				return
			if by == "thiet":
				_forge(ev)
				return
			var c := spot(ev.at)
			fx.play("flare", c + Vector3(0, 0.6, 0), ev.r * 1.1, 0.16, {"tint": Color(1.0, 0.82, 0.45)})
			var lumps := 6 if _rich else 4
			for i in lumps:                  # lua phut o vanh ngoai, chua cho cho An dung giua
				fx.play("boom", c + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / lumps) * maxf(2.6, ev.r * 0.85) + Vector3(0, 0.4, 0), 1.8, 0.32, {"roll": randf() * TAU, "wait": 0.05 + 0.025 * i})
			_ground_hit(ev.at, ev.r * 1.9)
			fx.play("ring", c + Vector3(0, 0.12, 0), ev.r * 2.6, 0.45, {"way": Fx.FLAT, "start": 0.15, "tint": Color(1.0, 0.72, 0.32), "power": 1.5})
			_ring_of_dust(ev.at, ev.r)
			fx.burst("chips", c + Vector3(0, 0.4, 0), 2.2)
			shake(0.7)
			_say("slam", 1.0, 2.0, 0)
		"gale":                          # ky nang Vong gio
			fx.play("shock", spot(ev.at, 0.35), ev.r * 2.3, 0.45, {"way": Fx.FLAT, "start": 0.2, "tint": TEAL})
			_ring_of_dust(ev.at, ev.r * 0.8)
			_say("wind", 1.3, -2.0, 0)
		"mist":
			popup("MÀN SƯƠNG!", spot(war.an, 3.0), AMBER, 120)
			fx.play("seal", spot(war.an, 0.1), 4.0, 0.8, {"way": Fx.FLAT, "spin": 3.0})
			_say("ready", 1.2, 0.0, 0)
		"dazed":
			_of(ev.foe).say("CHOÁNG", 2.2)
			if ev.wall:
				_ground_hit(ev.foe.at, 3.6)
				shake(0.4)
				_say("quake", 1.2, 0.0, 0)
		"grabbed":
			popup("BỊ GIỮ BÚA! KÉO RA XA!", spot(war.an, 2.6), RED, 100)
			fx.play("seal", spot(ev.foe.at, 0.1), 3.4, 0.8, {"way": Fx.FLAT, "spin": 3.0})
			_say("chain", 0.8, 0.0, 0)
		"tug_won":
			popup("ĐOẠT LẠI BÚA!", spot(ev.foe.at + Vector2(0, -2.4), 3.2), AMBER, 120)
			_of(ev.foe).say("CHOÁNG", 2.6)
			_ground_hit(ev.foe.at, 3.0)
			fx.burst("sparks", spot(ev.foe.at, 1.0), 1.4)
			_say("plate", 1.2, 0.0, 0)
			shake(0.35)
		"called":
			popup("GỌI VIỆN BINH!", spot(ev.foe.at, 3.4), RED, 105)
			_say("roar", 1.2, -2.0, 0)
		"hurt":
			fx.play("ring", spot(war.an, 0.1), 5.0, 0.36, {"way": Fx.FLAT, "start": 0.2, "tint": RED, "power": 1.5})
			fx.play("clash", spot(war.an, 1.0), 3.0, 0.3, {"roll": randf() * TAU})
			an.hurt()
			popup("−%d" % ev.n, spot(war.an, 3.0), RED, 110)
			shake(0.45)
			_say("hurt", 1.0, 2.0, 0)
		"combo":
			_say("coin", 0.8 + minf(ev.n, 40.0) * 0.02, -2.0, 0)
		"boss_down":
			var p := spot(ev.foe.at)
			_knock_out(ev.foe.at, 1.9)
			for i in 5 if _rich else 3:
				fx.play("boom", p + Vector3(randf_range(-1.3, 1.3), randf_range(0.3, 2.0), randf_range(-0.6, 0.6)), 2.6, 0.4, {"roll": randf() * TAU, "wait": 0.10 + i * 0.10})
			fx.play("beam", p, 3.4, 1.1, {"way": Fx.STAND, "start": 0.7, "hold": 0.55, "wait": 0.25})
			fx.burst("armor", p + Vector3(0, 1.2, 0), 1.1)
			_ground_hit(ev.foe.at, 6.0)
			shake(0.6)
			_say("roar", 0.6, 1.0, 0)


## Mo man don no: ten don va mau rieng cua tung nguoi.
func _fury(ev: Dictionary) -> void:
	var who: Dictionary = Crew.HEROES[ev.kind]
	var tone: Color = who.tone
	_slam_by = ev.kind
	if ev.get("mine", true):
		_solid = 0.9
	var foe: bool = not ev.get("mine", true)      # don cua dich: vong ngoai do, nhin la biet phai tranh
	popup(who.fury[0] + ("!!" if ev.big else "!"), spot(ev.at + Vector2(0, -2.6), 3.4), tone, 200 if ev.big else 170)
	fx.play("seal", spot(ev.at, 0.12), 7.0 if ev.big else 5.5, 0.9, {"way": Fx.FLAT, "spin": 4.0, "tint": tone})
	fx.play("ring", spot(ev.at, 0.14), 11.0 if ev.big else 8.0, 0.55, {"way": Fx.FLAT, "start": 0.1, "tint": RED if foe else tone, "power": 1.5})
	fx.play("flare", spot(ev.at, 1.0), 3.4, 0.18, {"tint": tone.lightened(0.35)})
	blink(tone, 0.16)
	shake(0.4)
	match String(ev.kind):
		"thiet":
			_say("plate", 0.6, 4.0, 0)
		"loi":
			_say("quake", 0.8, 3.0, 0)
		"da":
			_say("whirl", 0.7, 2.0, 0)


## Bua Than: khong no lua nhu Nen Dat ma vong sang dong thu ve dau bua, bua sang ruc roi lon len.
func _forge(ev: Dictionary) -> void:
	var from: Sim = war if ev.get("mine", true) else get("duel").b.s
	var p := spot(from.balls[0].at, 0.9)
	var copper := Color(1.0, 0.58, 0.24)
	for i in 3 if _rich else 2:
		fx.play("ring", spot(from.balls[0].at, 0.12 + 0.02 * i), 2.2, 0.36, {"way": Fx.FLAT, "start": 3.2, "hold": 0.6, "wait": 0.09 * i, "tint": copper, "power": 1.5})
	fx.play("flare", p, 5.0, 0.5, {"tint": Color(1.0, 0.76, 0.42), "wait": 0.10, "hold": 0.2})
	fx.play("clash", p, 5.2, 0.34, {"roll": randf() * TAU, "wait": 0.10})
	for i in 2:
		fx.burst("sparks", p, 1.7)
	fx.play("crack", spot(ev.at, 0.04), 4.0, 0.8, {"way": Fx.FLAT, "roll": randf() * TAU, "start": 0.6, "hold": 0.4})
	shake(0.55)
	_say("slam", 0.75, 2.0, 0)


## Luoi trang khuyet nam ngang: mep ngoai sang trang, bung tim dan.
func _crescent(r: float) -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	for i in 25:
		var a := lerpf(-1.95, 1.95, i / 24.0)
		var edge := Vector3(cos(a), 0, sin(a)) * r
		var thick := r * 0.62 * pow(maxf(0.0, cos(a * PI / 3.9)), 0.8)
		var belly := edge - Vector3(1, 0, 0) * thick
		rows.append([edge, edge.lerp(belly, 0.3), belly])
	var tones := [Color(0.95, 0.88, 1.0, 1.0), Color(0.72, 0.46, 1.0, 0.95), Color(0.42, 0.18, 0.95, 0.35)]
	for i in 24:
		for k in 2:
			for o: Vector2i in [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i, k + 1), Vector2i(i + 1, k), Vector2i(i + 1, k + 1), Vector2i(i, k + 1)]:
				t.set_color(tones[o.y])
				t.add_vertex(rows[o.x][o.y])
	return t.commit()


## Hai vang trang khuyet bay quanh Da khi dang dung No.
func _show_moon() -> void:
	if war.moon > 0.0 and _moons.is_empty():
		var ink := StandardMaterial3D.new()
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ink.vertex_color_use_as_albedo = true
		ink.cull_mode = BaseMaterial3D.CULL_DISABLED
		ink.disable_fog = true
		ink.render_priority = 3
		var shape := _crescent(0.95)
		for i in 2:
			var m := MeshInstance3D.new()
			m.mesh = shape
			m.material_override = ink
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			_moons.append(m)
	_arc_in -= get_process_delta_time()
	var draw := _arc_in <= 0.0 and war.moon > 0.0
	if draw:
		_arc_in = 0.13 if _rich else 0.2
	for i in _moons.size():
		_moons[i].visible = war.moon > 0.0
		if war.moon > 0.0:
			var p := war.moon_at(i)
			_moons[i].global_transform = Transform3D(Basis(Vector3.UP, -(p - war.an).angle() + 0.35), spot(p, 1.0))
			if draw:                         # vet trang khuyet om theo vong bay
				var out := p - war.an
				fx.play("slash", spot(war.an, 0.85), out.length() * 2.35, 0.2, {"way": Fx.FLAT, "roll": -out.angle(), "start": 1.0, "hold": 0.0, "tint": Color(0.62, 0.36, 1.0, 0.5)})


func _mark(f: Sim.Foe) -> void:
	if _views.has(f.id):
		(_views[f.id] as EnemyView).hurt()


func _ground_hit(p: Vector2, size: float) -> void:
	fx.play("crack", spot(p, 0.04), size, 0.9, {"way": Fx.FLAT, "roll": randf() * TAU, "start": 0.6, "hold": 0.5})
	fx.play("shock", spot(p, 0.08), size * 1.3, 0.4, {"way": Fx.FLAT, "hold": 0.2, "start": 0.25})
	fx.burst("dust", spot(p), 1.0)
	fx.burst("chips", spot(p), 1.0)


func _flat(way: Vector2) -> Vector3:
	return Vector3(way.x, 0, way.y)


## Nguoi trung don bat nghieng theo huong luc roi tu bat lai nhu lo xo; cang nang cang it nghieng.
func _kick(f: Sim.Foe, way: Vector2, force: float) -> void:
	var k: Array = _kicks.get(f.id, [Vector2.ZERO, Vector2.ZERO])
	k[1] = (k[1] + way * force * 2.2 / sqrt(maxf(1.0, f.weight * 0.5))).limit_length(9.0)
	_kicks[f.id] = k


func _jolt(way: Vector2, amount: float) -> void:
	if Progress.shake:
		_punch = (_punch + way * amount * 0.6).limit_length(0.12)


## Bui xo ra thanh vong tu mep don giam.
func _ring_of_dust(p: Vector2, r: float) -> void:
	for i in 9:
		var way := Vector2.from_angle(i * TAU / 9.0 + 0.2)
		fx.play("puff_a", spot(p + way * r * 0.75, 0.3), r * 0.46, 0.42, {"to": spot(p + way * r * 1.2, 0.5), "roll": i * 1.3, "start": 0.5, "hold": 0.05, "near": 0.4, "tint": Color(1, 1, 1, 0.45)})


func _smash(ev: Dictionary) -> void:
	var v: float = ev.v
	var hard := clampf((v - Sim.SOFT) / 18.0, 0.15, 1.0)
	var p := spot(ev.at, 0.9)
	_mark(ev.foe)
	var close := 0.72 if ev.at.distance_to(war.an) < 1.8 else 1.0      # dap sat nguoi thi thu nho cho khoi che An
	fx.play("clash", p, (1.7 + 1.9 * hard) * close, 0.22, {"roll": randf() * TAU})
	if v >= Sim.SMASH:
		if _ring_gap <= 0.0:
			_ring_gap = 0.13
			fx.play("ring", spot(ev.at, 0.08), (2.2 + 2.2 * hard) * close, 0.28, {"way": Fx.FLAT, "start": 0.25, "hold": 0.1, "tint": Color(1.0, 0.80, 0.46)})
			if _rich:
				fx.play("flare", p, (1.6 + 1.6 * hard) * close, 0.12, {"tint": Color(1.0, 0.92, 0.72)})
		fx.burst("chips", p, 0.5 + 0.4 * hard, _flat(ev.way))
	fx.burst("sparks", p, 0.6 + 0.6 * hard, _flat(ev.way))
	fx.burst("dust", spot(ev.at), 0.5 + 0.4 * hard, _flat(ev.way))
	_kick(ev.foe, ev.way, v * 0.4)
	_jolt(ev.way, 0.05 + 0.10 * hard)
	me.twist[0] += (8.0 + 10.0 * hard) * (1.0 if randf() < 0.5 else -1.0)      # dau bua xoan di sau cu va
	_say("strike", randf_range(0.85, 1.05) + 0.25 * (1.0 - hard), -6.0 + 6.0 * hard, 55)
	if v >= Sim.SMASH:                       # moi loai bua mot mau tieng them vao
		match weapon:
			"gear":
				_say("blade", randf_range(0.92, 1.1), 0.0, 80)
			"mace":
				_say("gate", randf_range(1.15, 1.3), -7.0, 80)
			"furnace":
				_say("flame", 1.25, -9.0, 160)


func _blast(ev: Dictionary) -> void:
	var p := spot(ev.at)
	var r: float = ev.r
	if _bless == Engine.get_process_frames():
		_ring_of_dust(ev.at, r * 0.8)
		return
	if ev.big:
		fx.play("flare", p + Vector3(0, 0.7, 0), r * 2.4, 0.16, {"tint": Color(1.0, 0.88, 0.6)})
	fx.play("boom", p + Vector3(0, 0.7, 0), r * (2.0 if ev.big else 1.5), 0.42, {"roll": randf() * TAU, "hold": 0.25})
	fx.play("shock", p + Vector3(0, 0.08, 0), r * 2.2, 0.4, {"way": Fx.FLAT, "start": 0.25})
	if ev.big:
		_ground_hit(ev.at, r * 1.4)
		fx.burst("wood", p + Vector3(0, 0.5, 0), 1.2)
		fx.burst("smoke", p + Vector3(0, 0.5, 0), 1.2)
		shake(0.42)
		fx.burst("sparks", p + Vector3(0, 0.7, 0), 1.6)
		_say("boom", randf_range(0.94, 1.05), 2.0, 60)
	else:
		_say("boom", randf_range(1.25, 1.45), -8.0, 80)


func _gone(f: Sim.Foe) -> void:
	var v: EnemyView = _views.get(f.id)
	if v == null:
		return
	_views.erase(f.id)
	_spin.erase(f.id)
	_tumble.erase(f.id)
	_kicks.erase(f.id)
	v.position = spot(f.at)
	fx.burst("dust", v.position, 0.5)
	if not f.boss:
		v.basis = Basis(Vector3.UP, randf() * TAU)
		v.squash()
		return
	v.rotation = Vector3(-1.35, v.rotation.y, 0.0)      # trum: nam guc roi tan thanh anh sang, khong bep di nhu linh
	fx.play("flare", v.position + v.basis.y * v._height * 0.5 + Vector3(0, 0.6, 0), 5.5, 0.5, {"tint": Color(1.0, 0.85, 0.5), "wait": 0.12})
	fx.play("ring", spot(f.at, 0.12), 8.0, 0.55, {"way": Fx.FLAT, "start": 0.1, "tint": AMBER, "wait": 0.12})
	for i in 3:
		fx.burst("sparks", spot(f.at + Vector2.from_angle(i * 2.1) * 0.8, 0.8), 1.7)
	v._bar.visible = false
	v._say.visible = false
	var t := create_tween()
	t.tween_property(v, "scale", v.scale * 1.12, 0.12)
	t.tween_property(v, "scale", Vector3.ONE * 0.01, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(v, "position:y", v.position.y + 1.4, 0.26)
	t.tween_callback(v.queue_free)


## Trum ra tran: dat nut, song do lan ra, bui tung.
func _enter(f: Sim.Foe) -> void:
	_ground_hit(f.at, 5.0)
	_ring_of_dust(f.at, 2.4)
	for i in 2:
		fx.play("ring", spot(f.at, 0.12), 7.0 + 4.0 * i, 0.6, {"way": Fx.FLAT, "start": 0.1, "tint": RED, "wait": 0.12 * i, "power": 1.5})
	blink(RED, 0.16, 0.35)
	shake(0.45)


## Cu ha guc: chop trang, song vang, tia lua; may quay ap sat va lam cham la viec cua canh choi.
func _knock_out(at: Vector2, big: float) -> void:
	_ko_big = big > 1.5
	var p := spot(at, 0.9)
	fx.play("flare", p, 4.2 * big, 0.3, {"tint": Color(1.0, 0.92, 0.72), "hold": 0.2})
	fx.play("clash", p, 3.6 * big, 0.34, {"roll": randf() * TAU})
	fx.play("ring", spot(at, 0.1), 6.5 * big, 0.55, {"way": Fx.FLAT, "start": 0.1, "tint": AMBER, "power": 1.6})
	fx.burst("sparks", p, 1.3 * big)
	blink(Color(1.0, 0.95, 0.85), 0.35, 0.22)
	shake(0.35)
	_say("ko", 1.0, 0.0, 0)


## Dung day: cot sang tu troi, vong sang quet linh ra, An tu nam bat len.
func _stand_up() -> void:
	_bless = Engine.get_process_frames()
	popup("ĐỨNG DẬY!", spot(war.an, 3.0), AMBER, 150)
	fx.play("seal", spot(war.an, 0.1), 4.6, 0.9, {"way": Fx.FLAT, "spin": 3.0})
	fx.play("beam", spot(war.an), 3.0, 1.2, {"way": Fx.STAND, "start": 0.6, "hold": 0.6})
	fx.play("flare", spot(war.an, 1.0), 5.0, 0.35, {"tint": Color(1.0, 0.92, 0.7)})
	for i in 2:
		fx.play("ring", spot(war.an, 0.12), 10.0 - 3.0 * i, 0.6, {"way": Fx.FLAT, "start": 0.08, "tint": AMBER, "wait": 0.14 * i, "power": 1.5})
	fx.burst("sparks", spot(war.an, 0.8), 1.6)
	blink(Color(1.0, 0.90, 0.65), 0.3, 0.3)
	_say("rise", 1.0, 2.0, 0)
	if _fell:
		me.stand()
	_fell = false


# --- moi khung hinh
func tick(delta: float, ahead: float, moving: bool) -> void:
	_ahead = ahead
	_dress_late()
	_show_an(delta, moving)
	for f in war.foes:
		_show_foe(f, delta, moving)
	for o in war.barrels:
		if _barrels.has(o.id):
			var n: Node3D = _barrels[o.id]
			n.position = spot(between(o.was, o.at), o.high)
			if o.fuse >= 0.0:
				n.rotation += Vector3(9.0, 0, 6.0) * delta
	_show_dangers(delta)
	_show_things(delta)
	_show_duty(delta)
	_yard.tick(delta)
	marks.tick(delta)
	_show_moon()
	_hum += delta
	_shake = move_toward(_shake, 0.0, delta * 0.9)
	var before := _look
	_look = _look.lerp(_focus(), 1.0 - exp(-5.0 * delta))
	slid = Vector2(_look.x - before.x, _look.z - before.z)
	_yard.follow(_look.z)
	_punch *= exp(-11.0 * delta)
	_ring_gap -= delta
	camera.position = _cam_home + _look + _flat(_punch) + camera.global_basis * Vector3(sin(_hum * 47.0) + 0.5 * sin(_hum * 81.0), sin(_hum * 59.0 + 1.0) + 0.5 * sin(_hum * 93.0), 0) * _shake * 0.4
	_closer(delta)


## Cu ha guc cuoi cung: may quay ap sat cho `at`, giu trong `time` giay (gio that, ke ca khi tran dang cham lai) roi tra ve.
## Lam cham thoi gian la viec cua canh choi. `time` = 0: tra may quay ve ngay.
func finale(at: Vector2, time := 1.1) -> void:
	_ko_left = time
	if time <= 0.0:
		return
	_ko_at = at
	_ko_age = 0.0
	_ko_side = 1.0 if at.x < war.an.x or is_equal_approx(at.x, war.an.x) and at.x <= 0.0 else -1.0


## May ha thap xuong mot chut va lia nhe quanh cho ha guc. Van o tren cao nen khong chui vao tuong.
func _closer(delta: float) -> void:
	var real := minf(delta / maxf(Engine.time_scale, 0.01), 0.05)
	_ko_left = maxf(0.0, _ko_left - real)
	_ko_age += real
	_ko = lerpf(_ko, 1.0 if _ko_left > 0.0 else 0.0, 1.0 - exp(-(8.0 if _ko_left > 0.0 else 5.0) * real))
	if camera.rotation != _turn_set:         # canh vua dat lai goc may (doi co man hinh): nho goc do lam goc nha
		_turn_home = camera.rotation
	for w: Variant in [me, get("rival")]:    # nguoi thua dang vang di: may nhin theo, khong de ho troi ra mep man hinh
		if _ko_left > 0.0 and w is Wielder and (w as Wielder).down > 0.05:
			var lie := (w as Wielder).body.position
			_ko_at = _ko_at.lerp(Vector2(lie.x, lie.z), 1.0 - exp(-3.0 * real))
	if _ko > 0.01:
		camera.rotation = _turn_home + Vector3(deg_to_rad(8.0), deg_to_rad(5.0 + 5.0 * minf(_ko_age, 2.0)) * _ko_side, 0) * _ko
		_turn_set = camera.rotation
		var goal := spot(_ko_at, 0.9) + camera.global_basis.z * ((12.5 if _ko_big else 9.0) - 0.5 * minf(_ko_age, 2.0))
		camera.position = camera.position.lerp(goal, _ko * 0.92)
	elif _turn_set != Vector3.INF:
		camera.rotation = _turn_home
		_turn_set = Vector3.INF
		_ko = 0.0
		_ko_big = false
	fx.guard.assign([me.body.position + Vector3(0, 0.85, 0)])
	if get("rival") != null:
		fx.guard.append((get("rival") as Wielder).body.position + Vector3(0, 0.85, 0))
	_show_glass(real)


## Chu bay: luon nam tron trong man hinh va khong de len nhau (xem _keep_words).
func popup(text: String, at: Vector3, color: Color, size := 150) -> void:
	var had := get_child_count()
	super.popup(text, at, color, size)
	if get_child_count() == had:
		return
	var l := get_child(-1) as Label3D
	var ink := ThemeDB.fallback_font
	_words.append([l, l.pixel_size, Vector2(ink.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, INK).x + INK_EDGE, ink.get_height(INK) * 0.86), 0.0])
	_keep_words()


func _process(_delta: float) -> void:        # nut con chay sau canh choi: luc nay may quay da dung cho cuoi cung cua khung
	_keep_words()


## Xep lai chu dang bay moi khung, vi may quay va chu deu dang di chuyen: may ap sat thi chu van giu co cu,
## chu sat mep thi day vao trong (chua le EDGE), dai qua man thi thu nho, trung chu ra truoc thi tranh len hoac xuong.
func _keep_words() -> void:
	if _words.is_empty():
		return
	var page := get_viewport().get_visible_rect().size
	var top := UiKit.safe_top(self) + (400.0 if get("duel") != null else 360.0)      # duoi thanh mau, thanh trum va dong nhac viec
	var taken: Array[Rect2] = []
	var bodies: Array[Rect2] = []            # ten don lon khong duoc nam de len nguoi
	for q in fx.guard:
		var c := camera.unproject_position(q)
		var tall := camera.unproject_position(q + camera.global_basis.y).distance_to(c)
		bodies.append(Rect2(c - Vector2(0.8, 1.1) * tall, Vector2(1.6, 2.2) * tall))
	var kept: Array = []
	for w: Array in _words:
		if not is_instance_valid(w[0]) or (w[0] as Node).is_queued_for_deletion():
			continue
		kept.append(w)
		var l: Label3D = w[0]
		var at := l.position
		var here := camera.unproject_position(at)
		var one := maxf(1.0, camera.unproject_position(at + camera.global_basis.x).distance_to(here))
		var near := clampf(camera.position.distance_to(at) / maxf(1.0, _cam_home.length()), 0.3, 1.0) if _ko > 0.01 else 1.0
		var dot := float(w[1]) * near * one              # mot diem chu bang bao nhieu diem man hinh
		var full: Vector2 = w[2]
		dot *= minf(1.0, (page.x - EDGE * 2.0) / (full.x * dot))
		var half := full * dot * 0.5
		var low := page.y - 340.0 - half.y      # tren nut no
		var mid := Vector2(clampf(here.x, EDGE + half.x, page.x - EDGE - half.x), clampf(here.y + float(w[3]), top + half.y, low))
		if l.modulate.a < 0.35:                 # sap tan thi khong giu cho nua
			continue
		mid.y = _free_row(taken + bodies if float(w[1]) > 0.0065 * 150.0 / INK else taken, mid, half, top + half.y, low)
		w[3] = mid.y - here.y if absf(mid.y - here.y) > 1.0 else 0.0      # nho cho da tranh, chu truoc tan roi cung khong nhay ve
		taken.append(Rect2(mid - half, half * 2.0))
		var push := Vector2(mid.x - here.x, here.y - mid.y) / dot
		if absf(l.pixel_size * one / dot - 1.0) > 0.01:
			l.pixel_size = dot / one
		if push.distance_squared_to(l.offset) > 0.5:      # doi la phai dung lai luoi chu, nen chi doi khi lech that
			l.offset = push
	_words = kept


## Dong trong gan `mid` nhat khong dung chu nao da xep.
func _free_row(taken: Array[Rect2], mid: Vector2, half: Vector2, top: float, low: float) -> float:
	var rows := [mid.y]
	for r in taken:
		rows.append(r.position.y - half.y - 2.0)
		rows.append(r.end.y + half.y + 2.0)
	var best := mid.y
	var gap := INF
	for y: float in rows:
		if absf(y - mid.y) >= gap or y < top or y > low:
			continue
		var me_here := Rect2(Vector2(mid.x, y) - half, half * 2.0)
		if not taken.any(func(r: Rect2) -> bool: return r.intersects(me_here)):
			best = y
			gap = absf(y - mid.y)
	return best


## Cho ve o giua hai nhip cua luat. Nhay xa (moi hien ra, bi keo ve) thi ve ngay cho moi.
func between(was: Vector2, now: Vector2) -> Vector2:
	return was.lerp(now, _ahead) if was.is_finite() and was.distance_squared_to(now) < 2.0 else now


## Vong do va duong huc: ve lai theo luat moi khung.
func _show_dangers(delta: float) -> void:
	var list := war.warnings()
	for f in war.foes:
		if f.doing == Sim.Do.WHIRL:
			list.append([between(f.was, f.at), f.size + Sim.AN_R + 0.35, 1.0])
	for i in _rings.size():
		var n := _rings[i]
		n.visible = i < list.size()
		if n.visible:
			n.position = spot(list[i][0], 0.06 + i * 0.002)
			n.scale = Vector3.ONE * float(list[i][1]) * (1.0 + 0.04 * sin(Time.get_ticks_msec() * 0.02))
			((n.mesh as PlaneMesh).material as ShaderMaterial).set_shader_parameter("tint", RED.lerp(Color(1.0, 0.85, 0.3), 0.6 * (1.0 - float(list[i][2]))))
	var k := 0
	for f in war.foes:
		if f.doing == Sim.Do.TELL and f.move == "charge" and k < _lanes.size():
			_lanes[k].visible = true
			_lanes[k].position = spot(f.at + f.face * 6.0, 0.06)
			_lanes[k].rotation.y = atan2(f.face.x, f.face.y)
			_lanes[k].scale.x = f.size + 0.35
			k += 1
	for i in range(k, _lanes.size()):
		_lanes[i].visible = false
	for t: Array in _traps:
		var o: Sim.Trap = t[0]
		var w := o.warning()
		if o.kind == "saw":
			t[1].position = spot(o.at)
			t[1].rotation.y += delta * 9.0
			(t[5] as Node3D).position = spot(o.at, 0.07)
			(t[2] as ShaderMaterial).set_shader_parameter("tint", RED)
			if randf() < delta * 7.0:
				fx.burst("sparks", spot(o.at, 0.3), 0.35)
			continue
		(t[2] as ShaderMaterial).set_shader_parameter("tint", Color(RED, 1.0) if w > 0.0 or o.hot() else Color(0.75, 0.62, 0.45, 0.4))
		if o.kind == "press":
			var drop := 0.75 if o.hot() else 5.0 + 0.35 * w * sin(Time.get_ticks_msec() * 0.05)
			t[1].position.y = lerpf(t[1].position.y, LANE_Y + drop, 1.0 - exp(-(45.0 if o.hot() else 4.0) * delta))
			t[1].visible = t[1].position.y < LANE_Y + 4.2 or w > 0.0
		elif o.kind == "spikes":
			var want := 0.55 if o.hot() else -0.42 + 0.12 * w
			t[1].position.y = lerpf(t[1].position.y, t[3] + want, 1.0 - exp(-30.0 * delta))
		else:
			var ink := ((t[1] as MeshInstance3D).mesh as CylinderMesh).material as StandardMaterial3D
			ink.albedo_color = Color(0.16, 0.07, 0.05).lerp(FIRE, 1.0 if o.hot() else w)


## Than bay, vung chay, do roi, bua bi dut.
func _show_things(delta: float) -> void:
	var live := {}
	for s in war.shots:
		live[s.id] = true
		if not _coals.has(s.id):
			var m := MeshInstance3D.new()
			m.mesh = _coal_quad
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			_coals[s.id] = m
		var k := clampf(1.0 - (s.left + (1.0 - _ahead) * Sim.DT) / s.full, 0.0, 1.0)
		var here := _arc(s, k)
		var x := (_arc(s, k + 0.02) - _arc(s, k - 0.02)).normalized()
		var z := camera.global_basis.z
		z = (z - x * x.dot(z)).normalized()
		_coals[s.id].transform = Transform3D(Basis(x, z.cross(x), z), here)
	_sweep(_coals, live)
	live = {}
	for p in war.pools:
		live[p.id] = true
		if not _pools.has(p.id):
			var n := _danger(Vector2.ONE * p.r * 2.0, 0.0)
			((n.mesh as PlaneMesh).material as ShaderMaterial).set_shader_parameter("tint", FIRE)
			n.visible = true
			n.position = spot(p.at, 0.05)
			_pools[p.id] = n
		if randf() < delta * 7.0:
			fx.play("boom", spot(p.at + Vector2.from_angle(randf() * TAU) * randf() * p.r * 0.7, 0.35), 0.9, 0.35, {"roll": randf() * TAU})
	_sweep(_pools, live)
	live = {}
	for o in war.picks:
		live[o.id] = true
		if not _picks.has(o.id):
			var s := Sprite3D.new()
			s.texture = UiKit.tex("relic/potion") if o.kind == "heart" else load(Fx.DIR % "pick_iron")
			s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			s.pixel_size = (1.15 if o.kind == "heart" else 1.05) / s.texture.get_width()
			s.no_depth_test = true
			s.render_priority = 3
			add_child(s)
			_picks[o.id] = s
		var lie := o.at                      # luat xep Sat thanh vong tron khit; ve thi van tung toe, lai gan An moi ve dung cho
		var lift := maxf(0.0, 0.35 - o.age) * 4.0
		if o.kind != "heart":
			var odd := fposmod(o.id * 0.618, 1.0)
			lie += Vector2.from_angle(o.id * 2.4) * (0.2 + 1.5 * odd) * minf(1.0, o.age / 0.3) * clampf(o.at.distance_to(war.an) / 2.0 - 0.5, 0.0, 1.0)
			lift += (0.6 + odd) * sin(minf(1.0, o.age / 0.45) * PI)
		_picks[o.id].position = spot(lie, 0.7 + 0.15 * sin(o.age * 5.0 + o.id) + lift)
	_sweep(_picks, live)
	var lost: Sim.Ball = null
	for b in war.balls:
		if b.loose:
			lost = b
	_find.visible = lost != null
	_find_ring.visible = lost != null
	if lost:
		_find.position = spot(lost.at, 2.2 + 0.2 * sin(Time.get_ticks_msec() * 0.01))
		_find_ring.position = spot(lost.at, 0.08)


func _arc(s: Sim.Shot, k: float) -> Vector3:
	return spot(s.from.lerp(s.at, k), 1.2 * (1.0 - k) + sin(k * PI) * 5.0)


func _sweep(all: Dictionary, live: Dictionary) -> void:
	for id: int in all.keys():
		if not live.has(id):
			(all[id] as Node).queue_free()
			all.erase(id)


func _show_an(delta: float, moving: bool) -> void:
	_solid -= delta
	me.show_all(self, war.head(), war.safe > 0.0 and _solid <= 0.0 and war.leaving <= 0.0 and fmod(war.safe, 0.16) >= 0.10 and moving, delta, moving)
	_whoosh -= delta * war.balls[0].vel.length()
	var v := war.balls[0].vel.length()
	if v > 11.0 and _whoosh <= 0.0:          # moi nua vong mot tieng gio
		_whoosh = 7.5
		_say("bolt", 0.45 + v * 0.018, -15.0 + v * 0.35, 120)


# wielder doc bon thu nay
var at: Vector2:
	get: return war.an
var was: Vector2:
	get: return war.an_was
var vel: Vector2:
	get: return war.an_vel
var balls: Array:
	get: return war.balls


## Con trong khung hinh khong, tinh rong ra mot than nguoi.
func _in_sight(p: Vector3) -> bool:
	var to := Vector3(_look.x, p.y, _look.z - 4.0) - p
	return camera.is_position_in_frustum(p + to.limit_length(2.2))


func _show_foe(f: Sim.Foe, delta: float, moving: bool) -> void:
	var v: EnemyView = _views.get(f.id)
	if v == null:
		return
	var here := between(f.was, f.at)
	v.position = spot(here, maxf(0.0, lerpf(f.was_high, f.high, _ahead)))
	v.visible = f.boss or _in_sight(v.position)
	if not v.visible:
		return
	if f.doing == Sim.Do.POST and v.posed and not _kicks.has(f.id) and f.frost <= 0.0 and not v.busy():      # dung canh: giu nguyen dang, khoi dung lai xuong moi khung
		return
	v.posed = f.doing == Sim.Do.POST
	(v.get_meta("disc") as Node3D).visible = f.high < 0.15 and f.doing != Sim.Do.FLY
	var walk := moving and f.doing in [Sim.Do.WALK, Sim.Do.CHARGE]
	v.animate(f.walked * 1.0 + f.id * 0.37, camera.global_basis, walk, delta)
	if _tumble.has(f.id) or _kicks.has(f.id):      # khung truoc dang nghieng: dat lai cho thang roi moi tinh tiep
		v.basis = Basis.IDENTITY
	v.rotation.y = atan2(f.face.x, f.face.y)
	if f.haste > 0.0 and moving and randf() < delta * 1.5:
		fx.burst("dust", v.position, 0.25)
	_chill(v, f)
	match f.doing:
		Sim.Do.FALL:
			v._bar.visible = false
			v.scale = Vector3.ONE * clampf(0.35 + f.left, 0.2, 1.0)
			var t: Array = _tumble.get(f.id, [Vector3.RIGHT, 0.0])
			t[1] += delta * 7.0
			_tumble[f.id] = t
		Sim.Do.WHIRL:
			_spin[f.id] = _spin.get(f.id, 0.0) + delta * 17.0
			v.rotation.y = _spin[f.id]
			_say("whirl", 1.0, 2.0, 700)
			if randf() < delta * 18.0:
				fx.play("slash", spot(here, 1.1), 5.2, 0.2, {"way": Fx.FLAT, "roll": _spin[f.id] + PI * (randi() % 2), "start": 0.8})
			if randf() < delta * 8.0:
				fx.play("puff_a", spot(here + Vector2.from_angle(randf() * TAU) * f.size, 0.3), 1.6, 0.45, {"roll": randf() * TAU})
		Sim.Do.LEAP:
			v.rotation.x = 0.3
		Sim.Do.CUT:
			v.rotation.x = 0.3 + sin(Time.get_ticks_msec() * 0.04) * 0.12
			if randf() < delta * 20.0:       # tia lua o cho cua cham xich
				var bite := Geometry2D.get_closest_point_to_segment(f.at, war.an, war.balls[0].at)
				fx.play("clash", spot(bite, 1.0), randf_range(1.2, 2.2), 0.13, {"roll": randf() * TAU, "near": 2.4})
				if randf() < 0.35:
					fx.burst("sparks", spot(bite, 1.0), 0.6)
		Sim.Do.FLY:
			v._bar.visible = false
			if f.dead or f.hp < f.max_hp:    # lon vong quanh truc vuong goc voi huong bay, dung nhu vat bi hat
				var t: Array = _tumble.get(f.id, [Vector3.RIGHT, 0.0])
				if f.vel.length() > 0.5 and t[1] == 0.0:
					t[0] = Vector3.UP.cross(_flat(f.vel)).normalized()
				t[1] += delta * (2.0 + f.vel.length() * 0.75)
				_tumble[f.id] = t
		Sim.Do.WIND:
			v.rotation.x = -0.35 * (1.0 - f.left / f.full)
		Sim.Do.TELL:
			v.rotation.x = -0.25
			v.position += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.05
		Sim.Do.CHARGE:
			v.rotation.x = 0.35
			if randf() < delta * 26.0:       # bui cuon sau lung
				var side := f.face.orthogonal() * randf_range(-0.9, 0.9) * f.size
				fx.play("puff_a", spot(here - f.face * f.size + side, 0.4), randf_range(1.6, 2.6), 0.55, {"roll": randf() * TAU, "to": spot(here - f.face * (f.size + 1.2) + side, 1.0)})
		Sim.Do.DAZE:
			v.rotation.z = sin(Time.get_ticks_msec() * 0.006) * 0.12
			v.rotation.x = 0.0
		_:
			_spin.erase(f.id)
			v.rotation.x = lerp_angle(v.rotation.x, 0.0, 1.0 - exp(-12.0 * delta))
			v.rotation.z = 0.0
	if f.boss and f.dead:                    # trum guc: nga ngua ra roi moi tan
		v._bar.visible = false
		(v.get_meta("disc") as Node3D).visible = false
		v.rotation.x = -1.35 * smoothstep(0.0, 0.55, 1.0 - f.left)
	_lean_back(v, f, delta)


## Lon vong khi bay (quanh giua nguoi chu khong phai quanh ban chan) va bat nghieng khi an don.
func _lean_back(v: EnemyView, f: Sim.Foe, delta: float) -> void:
	var turn := Basis.IDENTITY
	if _tumble.has(f.id):
		var t: Array = _tumble[f.id]
		if f.doing != Sim.Do.FLY:            # da roi xuong: lom com dung day
			t[1] = lerp_angle(t[1], 0.0, 1.0 - exp(-9.0 * delta))
			if absf(wrapf(t[1], -PI, PI)) < 0.03:
				_tumble.erase(f.id)
		turn = Basis(t[0], t[1])
	if _kicks.has(f.id):
		var k: Array = _kicks[f.id]
		k[1] += (-150.0 * k[0] - 15.0 * k[1]) * minf(delta, 0.03)
		k[0] = (k[0] + k[1] * minf(delta, 0.03)).limit_length(0.6)
		if k[0].length() < 0.004 and k[1].length() < 0.05:
			_kicks.erase(f.id)
		elif f.doing != Sim.Do.FLY and k[0].length() > 0.001:
			turn = Basis(Vector3.UP.cross(_flat(k[0])).normalized(), k[0].length()) * turn
	if turn != Basis.IDENTITY:
		var waist := v._height * (0.45 if f.doing == Sim.Do.FLY or _tumble.has(f.id) else 0.0)
		v.basis = turn * Basis.from_euler(Vector3(0.0 if _tumble.has(f.id) else v.rotation.x, v.rotation.y, 0.0))
		v.position += Vector3.UP * waist - v.basis.y * waist


## Dong bang: phu mot lop xanh trong len nguoi.
func _chill(v: EnemyView, f: Sim.Foe) -> void:
	var on := f.frost > 0.0
	if on == v.has_meta("cold"):
		return
	if _frost == null:
		_frost = StandardMaterial3D.new()
		_frost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_frost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_frost.albedo_color = Color(0.45, 0.88, 1.0, 0.55)
	if on:
		v.set_meta("cold", true)
	else:
		v.remove_meta("cold")
		fx.burst("ice", spot(f.at, 0.8), 0.4)
	for m: MeshInstance3D in v._model.find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = _frost if on else null


# --- vat cua nhiem vu
var _wobbles := {}


func _build_thing(o: Sim.Thing) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = spot(o.at)
	match o.kind:
		"core":
			_model("props/furnace", Vector3.ZERO, Vector3.ONE * 1.05, 0.0, n)
		"cart":
			_model("props/coal_cart", Vector3.ZERO, Vector3.ONE * 1.35, 0.0, n)
			for side: float in [-1.0, 1.0]:      # thung hang cho de thay la xe cua ta
				_model("props/crate", Vector3(side * 0.28, 0.95, 0.0), Vector3.ONE * 0.5, side * 20.0, n)
		_:
			_tent(n)
	if o.kind != "camp":
		var ring := _flat_ring(Vector2.ONE * (o.r + 0.55) * 2.0, 0.0)
		((ring.mesh as PlaneMesh).material as ShaderMaterial).set_shader_parameter("tint", TEAL)
		((ring.mesh as PlaneMesh).material as ShaderMaterial).set_shader_parameter("ready", 1.0)
		ring.reparent(n)
		ring.position = Vector3(0, 0.06, 0)
	return n


## Leu cua dich: vai do bon mai, coc go, co va thung hang.
func _tent(n: Node3D) -> void:
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.62, 0.13, 0.10)
	cloth.roughness = 0.95
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.86, 0.60, 0.22)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.22, 0.13)
	var add := func(mesh: PrimitiveMesh, ink: Material, at: Vector3, turn := Vector3.ZERO) -> void:
		mesh.material = ink
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.position = at
		m.rotation = turn
		n.add_child(m)
	var roof := CylinderMesh.new()
	roof.radial_segments = 6
	roof.rings = 1
	roof.top_radius = 0.10
	roof.bottom_radius = 1.22
	roof.height = 1.15
	add.call(roof, cloth, Vector3(0, 1.38, 0))
	var side := CylinderMesh.new()
	side.radial_segments = 6
	side.rings = 1
	side.top_radius = 1.04
	side.bottom_radius = 1.10
	side.height = 0.82
	var dark := cloth.duplicate() as StandardMaterial3D
	dark.albedo_color = Color(0.40, 0.09, 0.08)
	add.call(side, dark, Vector3(0, 0.41, 0))
	var band := CylinderMesh.new()
	band.radial_segments = 6
	band.rings = 1
	band.top_radius = 1.20
	band.bottom_radius = 1.24
	band.height = 0.13
	add.call(band, trim, Vector3(0, 0.84, 0))
	var pole := CylinderMesh.new()
	pole.radial_segments = 8
	pole.top_radius = 0.05
	pole.bottom_radius = 0.06
	pole.height = 1.3
	add.call(pole, wood, Vector3(0, 2.3, 0))
	var flag := PrismMesh.new()
	flag.size = Vector3(0.45, 0.75, 0.04)
	add.call(flag, cloth, Vector3(0.36, 2.66, 0), Vector3(0, 0, -PI * 0.5))
	var door := BoxMesh.new()
	door.size = Vector3(0.62, 0.72, 0.08)
	var gap := StandardMaterial3D.new()
	gap.albedo_color = Color(0.07, 0.05, 0.05)
	add.call(door, gap, Vector3(0, 0.37, 0.95))
	_model("props/crate", Vector3(1.05, 0, 0.75), Vector3.ONE * 0.62, 25.0, n)
	_model("props/barrel", Vector3(-1.1, 0, 0.7), Vector3.ONE * 0.7, 0.0, n)


func _show_duty(delta: float) -> void:
	for o in war.things:
		if not _things.has(o.id):
			continue
		var n: Node3D = _things[o.id]
		n.position = spot(between(o.was, o.at))
		if o.kind == "cart" and o.at.distance_squared_to(o.was) > 0.000001:
			var way := o.at - o.was
			n.rotation.y = lerp_angle(n.rotation.y, atan2(way.x, way.y) + PI * 0.5, 1.0 - exp(-4.0 * delta))
			n.position.y += absf(sin(o.gone * 9.0)) * 0.05
		if _wobbles.has(o.id):
			_wobbles[o.id] -= delta
			n.rotation.z = sin(_wobbles[o.id] * 60.0) * 0.10 * maxf(0.0, _wobbles[o.id]) / 0.3
			if _wobbles[o.id] <= 0.0:
				_wobbles.erase(o.id)
	if war.land.gust != Vector2.ZERO and randf() < delta * 7.0:
		var side := -signf(war.land.gust.x)
		var y := war.an.y + randf_range(-8.0, 5.0)
		fx.play("gust", spot(Vector2(side * 6.0, y), randf_range(0.6, 2.0)), randf_range(2.6, 4.0), 0.7, {"tint": Color(1, 1, 1, 0.45), "way": Fx.ALONG, "dir": Vector3(-side, 0, 0), "to": spot(Vector2(-side * 6.0, y), 1.2), "start": 0.8})
