extends Node3D
## Moc tren ban do dai: dai lua hieu, banh rang khoa, cong chan giua hai chang, cong dich, mui ten duoi chan.

const Sim := preload("res://game/flail/flail_sim.gd")
const Maps := preload("res://game/flail/maps.gd")
const Batch := preload("res://game/flail/batch.gd")
const LIGHT := Color(0.20, 0.95, 0.82)
const GOLD := Color(0.50, 0.32, 0.11)
const WARM := Color(1.0, 0.72, 0.22)
const DIM := Color(0.62, 0.58, 0.52)

var view: Node3D                         ## flail_view
var war: Sim
var _goals: Array = []                   ## [Goal, node, lua, vong, cot sang]
var _bars := {}                          ## chang -> song chan
var _gate: Array = []                    ## [vong, cot sang]
var _arrow: Node3D
var _arrow_ink: StandardMaterial3D
var _doors: Array = []                   ## [cua, vong do]
var _time := 0.0
var _step := 0                           ## da bao may nac khi dang thap


func open(v: Node3D) -> void:
	view = v
	war = v.war
	for g in war.goals:
		if g.kind == "beacon":
			_goals.append(_beacon(g))
		elif g.kind == "key":
			_goals.append(_key(g))
	for b: Array in war.bars:
		_bars[b[0]] = _portcullis(b[1])
	var plan := war.land.plan
	if war.stage and plan.task != "boss":
		_gate = [_ring(plan.gate, Sim.GATE_R, DIM), _beam(plan.gate, 1.1, LIGHT)]
		(_gate[1] as Node3D).visible = false
	for d: Array in plan.doors + plan.tops.map(func(p: Vector2) -> Array: return [p, 0, 0.0]):
		var r := _ring(d[0], 0.95, view.RED)
		r.visible = false
		_doors.append([d[0], r])
	_make_arrow()


func _ring(at: Vector2, r: float, tone: Color) -> MeshInstance3D:
	var n: MeshInstance3D = view._flat_ring(Vector2.ONE * r * 2.0, 0.0)
	n.reparent(self)
	n.position = view.spot(at, 0.06)
	_tone(n, tone)
	return n


func _tone(n: MeshInstance3D, tone: Color, ready := 1.0) -> void:
	var ink := (n.mesh as PlaneMesh).material as ShaderMaterial
	ink.set_shader_parameter("tint", tone)
	ink.set_shader_parameter("ready", ready)


## Vong tien do quanh moc: chay day dan theo luc dung thap.
func _arc(at: Vector2, r: float) -> MeshInstance3D:
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * r * 2.0
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://game/flail/arc.gdshader")
	ink.render_priority = 1
	q.material = ink
	var m := MeshInstance3D.new()
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = view.spot(at, 0.09)
	m.visible = false
	add_child(m)
	return m


## Dong chu lo lung tren moc, noi dang lam gi.
func _note(at: Vector2, high: float) -> Label3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = view.INK
	l.outline_size = view.INK_EDGE
	l.pixel_size = 0.0065 * 92 / view.INK
	l.render_priority = 12
	l.outline_render_priority = 11
	l.outline_modulate = Color(0.1, 0.07, 0.06)
	l.position = view.spot(at, high)
	l.visible = false
	add_child(l)
	return l


## Vong, chu va tieng nac khi An dang dung thap lua hoac go banh rang.
func _progress(a: Array, now: bool) -> void:
	var g: Sim.Goal = a[0]
	var near := now and war.an.distance_to(g.at) < (1.9 if g.kind == "beacon" else 1.6)
	var arc: MeshInstance3D = a[5]
	var note: Label3D = a[6]
	arc.visible = now and (near or g.heat > 0.0)
	(a[3] as Node3D).visible = not arc.visible and not (g.done and g.kind == "key")
	note.visible = now and war.an.distance_to(g.at) < 7.0
	if not now:
		return
	var tone: Color = view.RED if g.blocked and near else WARM
	var ink := (arc.mesh as PlaneMesh).material as ShaderMaterial
	ink.set_shader_parameter("fill", clampf(g.heat, 0.0, 1.0))
	ink.set_shader_parameter("tint", tone)
	var text: String = "ĐỨNG VÀO VÒNG" if not near else "ĐÁNH LUI LÍNH!" if g.blocked else "ĐANG THẮP LỬA" if g.kind == "beacon" else "ĐANG LẤY"
	if note.text != text:
		note.text = text
	note.modulate = tone if near else Color.WHITE
	note.scale = Vector3.ONE * (1.0 + (0.06 * sin(_time * 9.0) if near else 0.0))
	var step := int(g.heat * 6.0)
	if near and step > _step:                # moi nac mot tieng, cang gan xong cang cao
		view._say("strike", 1.1 + 0.14 * step, -5.0, 0)
		view.fx.burst("sparks", view.spot(g.at, 1.5), 0.5 + 0.12 * step)
	_step = step


## Cot sang mong dung thang, nhin tu xa la biet dich o dau.
func _beam(at: Vector2, r: float, tone: Color) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r * 1.15
	c.bottom_radius = r
	c.height = 5.0
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 20
	c.rings = 1
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.disable_fog = true
	var fade := GradientTexture2D.new()
	fade.fill_from = Vector2(0, 0)
	fade.fill_to = Vector2(0, 0.5)
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color(1, 1, 1, 0.0))
	fade.gradient.set_color(1, Color(1, 1, 1, 0.5))
	ink.albedo_texture = fade
	ink.albedo_color = Color(tone, 0.55)
	c.material = ink
	var m := MeshInstance3D.new()
	m.mesh = c
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = view.spot(at, 2.5)
	add_child(m)
	return m


func _solid(parent: Node3D, mesh: PrimitiveMesh, color: Color, at: Vector3, glow := 0.0) -> MeshInstance3D:
	var ink := StandardMaterial3D.new()
	ink.albedo_color = color
	ink.roughness = 0.85
	if glow > 0.0:
		ink.emission_enabled = true
		ink.emission = color
		ink.emission_energy_multiplier = glow
	mesh.material = ink
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	parent.add_child(m)
	return m


func _drum(low: float, high: float, h: float, sides := 8) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = low
	c.top_radius = high
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c


func _beacon(g: Sim.Goal) -> Array:
	var n := Node3D.new()
	n.position = view.spot(g.at)
	add_child(n)
	var stone := Color(0.36, 0.32, 0.31)
	var gold := GOLD
	_solid(n, _drum(0.74, 0.66, 0.22), stone, Vector3(0, 0.11, 0))
	_solid(n, _drum(0.50, 0.40, 0.72), stone.lightened(0.10), Vector3(0, 0.58, 0))
	_solid(n, _drum(0.46, 0.46, 0.08), gold, Vector3(0, 0.90, 0))
	_solid(n, _drum(0.42, 0.62, 0.30), stone, Vector3(0, 1.08, 0))
	_solid(n, _drum(0.65, 0.65, 0.07), gold, Vector3(0, 1.24, 0))
	_solid(n, _drum(0.52, 0.52, 0.06), Color(0.09, 0.08, 0.09), Vector3(0, 1.27, 0))
	for i in 4:
		var horn := _solid(n, _drum(0.10, 0.02, 0.42, 5), stone.lightened(0.05), Vector3(0.56, 1.42, 0).rotated(Vector3.UP, i * PI * 0.5 + PI * 0.25))
		horn.rotation.y = i * PI * 0.5
	Batch.fuse(n, "beacon")
	var flame := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.62, 0.86)
	var soft := GradientTexture2D.new()      # dom lua tron mem; hinh cuc khoi cong sang chong len nhau thanh qua bong trang
	soft.width = 64
	soft.height = 64
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	soft.gradient.add_point(0.4, Color(1, 1, 1, 0.45))
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ink.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	ink.vertex_color_use_as_albedo = true
	ink.albedo_texture = soft
	q.material = ink
	flame.mesh = q
	flame.amount = 16
	flame.lifetime = 0.8
	flame.position.y = 1.35
	flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flame.emission_sphere_radius = 0.26
	flame.direction = Vector3.UP
	flame.spread = 9.0
	flame.gravity = Vector3(0, 2.2, 0)
	flame.initial_velocity_min = 0.9
	flame.initial_velocity_max = 2.1
	flame.scale_amount_min = 0.6
	flame.scale_amount_max = 1.1
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1.0))
	shrink.add_point(Vector2(1, 0.12))
	flame.scale_amount_curve = shrink
	flame.color = Color(0.08, 0.62, 0.52, 0.55)
	flame.emitting = false
	n.add_child(flame)
	return [g, n, flame, _ring(g.at, 1.9, DIM), _beam(g.at, 0.5, LIGHT), _arc(g.at, 1.9), _note(g.at, 3.1)]


func _key(g: Sim.Goal) -> Array:
	var n := Node3D.new()
	n.position = view.spot(g.at, 0.9)
	add_child(n)
	var src: Node3D = view._model("props/big_gear", Vector3.ZERO)
	var gear := src.find_child("Gear", true, false) as Node3D
	gear.owner = null
	gear.get_parent().remove_child(gear)
	src.queue_free()
	n.add_child(gear)
	gear.transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.62), Vector3.ZERO)
	return [g, n, null, _ring(g.at, 1.6, Color(1.0, 0.80, 0.30)), _beam(g.at, 0.55, Color(1.0, 0.78, 0.30)), _arc(g.at, 1.6), _note(g.at, 2.5)]


## Song sat chan ngang loi di; mo thi tut xuong dat.
func _portcullis(at: Vector2) -> Node3D:
	var n := Node3D.new()
	n.position = view.spot(at)
	add_child(n)
	var iron := Color(0.24, 0.23, 0.26)
	for i in 9:
		var x := -2.0 + i * 0.5
		_solid(n, _drum(0.08, 0.08, 1.7, 6), iron, Vector3(x, 0.85, 0))
		_solid(n, _drum(0.12, 0.0, 0.32, 6), GOLD, Vector3(x, 1.86, 0))
	for y: float in [0.45, 1.3]:
		var b := BoxMesh.new()
		b.size = Vector3(4.4, 0.16, 0.16)
		_solid(n, b, iron.lightened(0.08), Vector3(0, y, 0))
	var plate := BoxMesh.new()
	plate.size = Vector3(0.95, 0.95, 0.14)
	_solid(n, plate, Color(0.60, 0.16, 0.12), Vector3(0, 0.95, 0.14)).rotation.z = PI * 0.25
	var gem := BoxMesh.new()
	gem.size = Vector3(0.4, 0.4, 0.12)
	_solid(n, gem, Color(0.75, 0.45, 0.12), Vector3(0, 0.95, 0.22), 0.3).rotation.z = PI * 0.25
	Batch.fuse(n, "portcullis")
	for s: float in [-1.0, 1.0]:         # hai tru da giu song
		var post := BoxMesh.new()
		post.size = Vector3(0.55, 2.3, 0.7)
		var p := _solid(self, post, Color(0.40, 0.36, 0.36), view.spot(at, 1.15) + Vector3(s * 2.45, 0, 0))
		var cap := BoxMesh.new()
		cap.size = Vector3(0.72, 0.2, 0.86)
		_solid(p, cap, GOLD, Vector3(0, 1.2, 0))
	return n


func _make_arrow() -> void:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(1.25, 1.25)
	_arrow_ink = StandardMaterial3D.new()
	_arrow_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_arrow_ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_arrow_ink.render_priority = 1
	_arrow_ink.albedo_color = Color(LIGHT, 0.9)
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:                         # mui ten chu V doi, nhon ve phia +y cua anh
		for x in 64:
			var side := absf(x - 31.5)
			for top: float in [58.0, 34.0]:
				var edge := top - side * 0.9
				if y <= edge and y >= edge - 13.0 and side < 27.0:
					img.set_pixel(x, y, Color.WHITE)
	img.generate_mipmaps()
	_arrow_ink.albedo_texture = ImageTexture.create_from_image(img)
	p.material = _arrow_ink
	m.mesh = p
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arrow = m
	add_child(m)
	m.visible = false


func react(ev: Dictionary) -> void:
	match ev.name:
		"goal":
			var g: Sim.Goal = ev.goal
			var fx: Node = view.fx
			fx.play("seal", view.spot(g.at, 0.12), 5.0, 0.9, {"way": 1, "spin": 3.0})
			fx.play("ring", view.spot(g.at, 0.14), 9.0, 0.6, {"way": 1, "start": 0.1, "tint": LIGHT, "power": 1.5})
			fx.play("flare", view.spot(g.at, 1.5), 4.5, 0.35, {"tint": Color(0.75, 1.0, 0.95)})
			if g.kind == "beacon":           # lua bung len thanh cot roi tan
				for i in 3:
					fx.play("boom", view.spot(g.at, 1.5), 2.4 - 0.4 * i, 0.5, {"roll": i * 2.0, "hold": 0.3, "wait": 0.07 * i, "to": view.spot(g.at, 2.2 + 1.0 * i), "tint": Color(0.25, 0.95, 0.85)})
			fx.burst("sparks", view.spot(g.at, 1.4), 1.5)
			view.popup({"beacon": "ĐÃ THẮP LỬA!", "key": "LẤY ĐƯỢC BÁNH RĂNG!"}.get(g.kind, "MỞ ĐƯỜNG!"), view.spot(g.at, 3.2), view.AMBER, 130)
			view._say("ready", 1.0, 2.0, 0)
			for a: Array in _goals:
				if a[0] == g and g.kind == "key":
					(a[1] as Node3D).visible = false
		"leave":
			view.fx.play("ring", view.spot(ev.at, 0.08), 7.0, 0.5, {"way": 1, "start": 0.15, "tint": LIGHT, "power": 1.5})
			view.fx.play("flare", view.spot(ev.at, 1.2), 5.0, 0.4, {"tint": Color(0.75, 1.0, 0.95)})
			view.popup("QUA CỔNG!", view.spot(ev.at, 3.0), view.AMBER, 130)
			view.fx.burst("sparks", view.spot(ev.at, 1.0), 1.4)
			view._say("ready", 1.2, 2.0, 0)
			create_tween().tween_property(_gate[1], "scale", Vector3(1.5, 1.6, 1.5), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"shut":
			view.popup({"keys": "THIẾU BÁNH RĂNG", "camps": "CÒN TRẠI CHƯA PHÁ", "cart": "CHỜ XE TỚI"}.get(war.land.plan.task, "CÒN ĐÀI CHƯA THẮP"), view.spot(ev.at, 2.6), WARM, 110)
			view._say("warn", 0.9, -6.0, 0)
		"opened":
			for k: int in _bars:
				var n: Node3D = _bars[k]
				if view.spot(ev.at).distance_to(n.position) < 0.5:
					create_tween().tween_property(n, "position:y", n.position.y - 2.3, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
					for x: float in [-1.6, 0.0, 1.6]:
						view.fx.burst("dust", view.spot(ev.at + Vector2(x, 0)), 1.3)
					view.fx.burst("chips", view.spot(ev.at, 0.3), 1.2)
					view.fx.play("ring", view.spot(ev.at, 0.1), 6.0, 0.45, {"way": 1, "start": 0.2, "tint": LIGHT})
			view._say("gate", 0.8, 2.0, 0)
			view.shake(0.25)
		"backup":
			view.popup("VIỆN BINH TỚI!", view.spot(war.an, 5.4), view.RED, 110)
			view._say("wave", 1.1, -2.0, 0)


func tick(delta: float) -> void:
	_time += delta
	for i in _goals.size():
		var a: Array = _goals[i]
		var g: Sim.Goal = a[0]
		var now := g.part == war.wave and not g.done
		(a[4] as Node3D).visible = now
		_progress(a, now)
		if g.kind == "key":
			(a[1] as Node3D).rotation.y += delta * (2.2 + 9.0 * g.heat)
			(a[1] as Node3D).position.y = view.LANE_Y + 0.95 + sin(_time * 3.0) * 0.14
			continue
		var fire: CPUParticles3D = a[2]
		fire.emitting = g.done or g.heat > 0.02
		fire.scale = Vector3.ONE * (1.25 if g.done else 0.45 + 0.75 * g.heat)
		fire.color = Color(0.08, 0.62, 0.52, 0.55) if g.done else Color(0.75, 0.36, 0.08, 0.6)
		var ring: MeshInstance3D = a[3]
		ring.scale = Vector3.ONE * (1.0 + 0.03 * sin(_time * 6.0) if now else 1.0)
		_tone(ring, view.RED if g.blocked and now and g.lit else LIGHT if g.done else Color(1.0, 0.78, 0.35) if now else Color(DIM, 0.5))
	if not _gate.is_empty():
		var free := war.goals.all(func(g: Sim.Goal) -> bool: return g.done or g.kind == "stop") and war.wave + 1 >= war.wave_count()
		(_gate[1] as Node3D).visible = free
		_tone(_gate[0], LIGHT if free else Color(0.85, 0.80, 0.70, 0.9), 1.0 if free else 0.0)
	var hot := war.doors_hot()
	for d: Array in _doors:
		var on := hot.any(func(h: Array) -> bool: return (h[0] as Vector2).distance_to(d[0]) < 0.1)
		(d[1] as Node3D).visible = on
		if on:
			(d[1] as Node3D).scale = Vector3.ONE * (1.0 + 0.15 * sin(_time * 14.0))
	_point(delta)


## Mui ten tren san truoc mat An, chi loi di toi dich.
func _point(delta: float) -> void:
	var goal := war.aim()
	var far := war.an.distance_to(goal)
	var busy := war.foes.any(func(f: Sim.Foe) -> bool: return not f.dead and f.doing != Sim.Do.POST and f.at.distance_to(war.an) < 4.5)
	var show_it := war.stage and far > 3.2 and war.phase == Sim.Phase.PLAY
	_arrow_ink.albedo_color.a = move_toward(_arrow_ink.albedo_color.a, (0.28 if busy else 0.9) if show_it else 0.0, delta * 3.0)
	_arrow.visible = _arrow_ink.albedo_color.a > 0.02
	if not _arrow.visible:
		return
	var way := war.land.toward(war.an, goal) - war.an
	if way.length() < 0.3:
		return
	var turn := atan2(way.x, way.y)
	_arrow.rotation.y = lerp_angle(_arrow.rotation.y, turn, 1.0 - exp(-8.0 * delta))
	var step := Vector2(sin(_arrow.rotation.y), cos(_arrow.rotation.y)) * (1.7 + 0.35 * fmod(_time * 1.4, 1.0))
	_arrow.position = view.spot(war.an + step, 0.1)
