extends SceneTree
## Luat, do kho va thao tac cua che do Bua Xich: godot --headless --path . -s tests/test_flail.gd [-- --shots=DIR]

const Sim := preload("res://game/flail/flail_sim.gd")
const Bot := preload("res://tests/flail_bot.gd")
var failed := 0
var passed := 0
var data: Dictionary


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("HONG: ", what)


func _initialize() -> void:
	data = GameData._read("res://data/flail.json")
	_rules()
	_levels()
	_hands.call_deferred()


## San trong, khong ai ra, An dung giua.
func field() -> Sim:
	var s := Sim.new(data, 1)
	s._queue.clear()
	s._queue.append({"t": 1e9, "type": "foot", "side": "top"})
	s._clock = -1e9
	s.barrels.clear()
	s.an = Vector2.ZERO
	s.want = Vector2.ZERO
	return s


func put(s: Sim, type: String, at: Vector2) -> Sim.Foe:
	var f := s.add(type)
	f.at = at
	f.speed = 0.0
	f.doing = Sim.Do.WALK
	return f


func hit(s: Sim, f: Sim.Foe, v: float) -> Array[String]:
	var b := s.balls[0]
	b.at = f.at + Vector2(-1.1, 0)
	s.an = b.at + Vector2(0, 2.0)
	s.want = s.an
	b.vel = Vector2(v, 0)
	var seen: Array[String] = []
	for i in 12:
		s.step()
		for e in s.events:
			seen.append(e.name)
	return seen


func _rules() -> void:
	# xoay ngon tay vong nho thi bua quay nhanh, dung tay thi bua cham lai
	var s := field()
	for i in 90:
		s.drag(Vector2.from_angle(i * Sim.DT * TAU * 1.5) * 8.0 * Sim.DT)
		s.step()
	var fast := s.balls[0].vel.length()
	ok(fast > Sim.SMASH, "xoay 1,5 giay la du suc dap manh (%.1f)" % fast)
	ok(s.balls[0].at.distance_to(s.an) <= s.balls[0].len + 0.05, "bua khong roi khoi xich")
	for i in 300: s.step()
	ok(s.balls[0].vel.length() < 4.0, "bo tay thi bua dung dan")
	# mot cai vuot ngang cung quang duoc bua
	s = field(); s.balls[0].at = Vector2(0, 2.4)
	for i in 12:
		s.drag(Vector2(0.28, 0)); s.step()
	var top := 0.0
	for i in 20:
		s.step(); top = maxf(top, s.balls[0].vel.length())
	ok(top > Sim.SOFT, "vuot mot cai la bua van di (%.1f)" % top)
	# cham thi chi day, nhanh thi ha va hat bay
	s = field(); var f := put(s, "foot", Vector2(1, -2)); hit(s, f, 3.0)
	ok(f.hp == f.max_hp, "bua cham thi khong dau")
	s = field(); f = put(s, "foot", Vector2(1, -2)); var seen := hit(s, f, 20.0)
	ok(f.dead and "smash" in seen and s.kills == 1, "bua nhanh thi ha linh")
	# bay trung nguoi khac thi ca hai nga
	s = field(); f = put(s, "foot", Vector2(1, -2)); var g := put(s, "foot", Vector2(2.6, -2)); seen = hit(s, f, 20.0)
	for i in 20: s.step()
	ok(g.hp < g.max_hp, "linh bay xo trung dong bon")
	# giap
	s = field(); f = put(s, "armored", Vector2(1, -2)); seen = hit(s, f, 10.0)
	ok("clang" in seen and f.hp == f.max_hp and f.shell > 0.0, "giap: cham thi doi ra")
	s = field(); f = put(s, "armored", Vector2(1, -2)); seen = hit(s, f, 22.0)
	ok("cracked" in seen and f.hp < f.max_hp, "giap: du nhanh thi vo")
	# thung than
	s = field(); var o := Sim.Barrel.new(); o.at = Vector2(1, -2); s.barrels.append(o)
	f = put(s, "armored", Vector2(4.0, -2)); s.an = Vector2(0, 0); s.want = s.an; s.balls[0].at = Vector2(-0.2, -2); s.balls[0].vel = Vector2(15, 0)
	for i in 50: s.step()
	ok(s.barrels.is_empty() and f.dead, "thung than bay vao giap thi no ha luon")
	# An trung don: mat mot tim, duoc yen mot luc, ca dam bi bat ra
	s = field(); s.an = Vector2.ZERO; s.balls[0].at = Vector2(0, 2)
	f = put(s, "foot", Vector2(0, -1.0)); g = put(s, "foot", Vector2(1.0, 0))
	for i in 40: s.step()
	ok(s.hearts == s.hearts_max - 1 and s.safe > 0.0, "bi danh thi mat dung mot tim (%d)" % s.hearts)
	# trum: gianh bua thi keo ra xa moi lay lai duoc
	s = field(); f = put(s, "warden", Vector2(1, -2)); f.left = 99.0; seen = hit(s, f, 9.0)
	ok("grabbed" in seen and s.balls[0].held == f, "danh nhe vao trum thi bi gianh bua")
	for i in 90:
		if s.balls[0].held: s.drag((s.an - f.at).normalized() * 0.12)
		s.step()
	ok(s.balls[0].held == null and f.doing == Sim.Do.DAZE and s.hearts == s.hearts_max, "giat lai duoc thi trum choang")
	var hp := f.hp; hit(s, f, 20.0); ok(hp - f.hp > 80.0, "trum choang thi an du don (%d)" % (hp - f.hp))
	s = field(); f = put(s, "warden", Vector2(1, -2)); f.left = 99.0; hit(s, f, 9.0)
	for i in 230: s.step()
	ok(s.hearts < s.hearts_max and s.balls[0].held == null, "khong giat thi an don roi duoc tra bua")
	# trum huc vao tuong thi choang
	s = field(); f = put(s, "warden", Vector2(0, -5)); f.left = 0.01; s.an = Vector2(3.5, -5); s.want = s.an; s.step()
	ok(f.doing == Sim.Do.TELL, "trum bao truoc khi huc")
	s.want = Vector2(3.5, -1); s.an = s.want
	for i in 80: s.step()
	ok(f.doing == Sim.Do.DAZE and s.hearts == s.hearts_max, "ne duoc thi trum dam tuong va choang")
	# the
	for id: String in data.cards:
		s = field(); s.phase = Sim.Phase.CARDS; s.cards.assign([id]); s.hearts = 2; s.pick(0)
		ok(s.taken[id] == 1 and s.phase == Sim.Phase.PLAY, "the " + id)
		if id == "combo": ok(s.balls.size() == 2, "bua doi")
		if id == "gate": ok(s.hearts == 4, "hoi 2 tim")
		if id == "area": ok(s.head() > Sim.HEAD, "bua to")
		if id == "chain": ok(s.balls[0].len > Sim.LEN, "xich dai")
		ok(FileAccess.file_exists("res://assets/ui/card_%s.png" % id) or ResourceLoader.exists("res://assets/ui/card_%s.png" % id), "co hinh the " + id)


func _levels() -> void:
	var res := {}
	for kind: String in ["idle", "casual", "good"]:
		var wins := 0
		var far := 0.0
		for k in 8:
			var s := Bot.play(data, kind, k)
			wins += int(s.phase == Sim.Phase.WON)
			far += (s.wave + 1) / 8.0
			if s.phase == Sim.Phase.WON:
				ok(s.tick < 60 * 220, "mot van khong qua dai (%ds)" % (s.tick / 60))
		res[kind] = [wins, far]
	print("thang/8, dot trung binh: ", res)
	ok(res.idle[0] == 0 and res.idle[1] < 1.5, "dung im thi thua ngay")
	ok(res.good[0] >= 6, "choi tot thi thang (%s)" % [res.good])
	ok(res.casual[1] >= 3.0, "choi thuong cung toi duoc dot 3 (%s)" % [res.casual])


# --- choi that bang ngon tay
func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = down
	root.push_input(e, true)


func shot(id: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/h_%s.png" % [a.get_slice("=", 1), id])


func _hands() -> void:
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(540, 960)
	var p := root.get_node("Progress")
	p.keep = false; p.sound = false; p.music = false
	change_scene_to_file("res://game/flail/flail.tscn")
	for i in 6: await process_frame
	var g: Node = current_scene
	var s: Sim = g.sim
	ok(g.hud.guide > 0.0 and s.tick == 0, "vao tran thi chi cach xoay truoc, linh cho")
	await create_timer(0.3).timeout
	await shot("hoc")
	var mid := root.get_visible_rect().size * Vector2(0.5, 0.8)
	touch(mid + Vector2(110, 0), true)
	var was := mid + Vector2(110, 0)
	var t := 0.0
	var last := Time.get_ticks_usec()
	var top := 0.0
	var began := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 9000 and not g._ended:
		await process_frame
		var now := Time.get_ticks_usec()
		t += (now - last) / 1e6
		last = now
		var at := mid + Vector2.from_angle(t * TAU * 1.5) * 110.0
		var e := InputEventScreenDrag.new()
		e.position = at
		e.relative = at - was
		was = at
		root.push_input(e, true)
		top = maxf(top, s.balls[0].vel.length())
	ok(g.hud.guide == 0.0 and s.tick > 60, "xoay mot luc thi het huong dan, linh ra")
	ok(top > Sim.SMASH, "xoay ngon tay that lam bua du nhanh (%.1f)" % top)
	ok(s.kills > 0, "danh trung linh bang ngon tay that (%d)" % s.kills)
	ok(g.view._views.size() == s.foes.size(), "so hinh linh khop luat")
	g.pause()
	var tick := s.tick
	for i in 8: await process_frame
	ok(s.tick == tick and g.hud._modal != null, "tam dung thi tran dung")
	await shot("dung")
	g.resume()
	var till := Time.get_ticks_msec() + 5000
	while s.tick == tick and Time.get_ticks_msec() < till: await process_frame
	ok(s.tick > tick, "choi tiep")
	touch(was, false)
	# het dot thi chon the
	s.foes.clear(); s._queue.clear()
	while g.hud._modal == null and Time.get_ticks_msec() < till + 4000: await process_frame
	ok(s.phase == Sim.Phase.CARDS and g.hud._modal != null, "het dot thi mo bang the")
	await create_timer(0.2).timeout
	await shot("the")
	g._pick(0)
	for i in 3: await process_frame
	ok(s.wave == 1 and g.hud._modal == null, "lay the thi sang dot 2")
	s.hearts = 1; s.safe = 0.0; s._hurt_an(Sim.Foe.new()); g._flush()
	await create_timer(1.6).timeout
	ok(g._ended and g.hud._modal != null, "het tim thi ket thuc")
	await shot("thua")
	print("%d dat, %d hong" % [passed, failed])
	quit(1 if failed else 0)
