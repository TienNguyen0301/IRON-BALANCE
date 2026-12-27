extends SceneTree
## Ngon tay that tren che do Thu Thanh: godot --headless --path . -s tests/test_siege_input.gd [-- --shots=DIR khi co man hinh]
## Khong ghi vao tien trinh cua nguoi choi.

const Sim := preload("res://game/siege/siege_sim.gd")
var failed := 0
var passed := 0
var g: Node
var sim: Sim


func _initialize() -> void:
	_run.call_deferred()


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("HONG: ", what)


func frames(n := 3) -> void:
	for i in n:
		await process_frame


## Cho toi khi dieu kien dung, khong phu thuoc may nhanh hay cham.
func until(cond: Callable, seconds := 4.0) -> void:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while not cond.call() and Time.get_ticks_msec() < end:
		await process_frame


func shot(id: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/t_%s.png" % [a.get_slice("=", 1), id])


func touch(at: Vector2, down: bool, finger := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = down
	e.index = finger
	root.push_input(e, true)


func move(from: Vector2, to: Vector2, finger := 0) -> void:
	for i in range(1, 7):
		var e := InputEventScreenDrag.new()
		e.position = from.lerp(to, i / 6.0)
		e.relative = (to - from) / 6.0
		e.index = finger
		root.push_input(e, true)
		await frames(2)


## Keo tu mot diem toi be: ngon tay dung duoi be mot doan vi bay hien cao hon ngon tay.
func pad(i: int) -> Vector2:
	return g.view.camera.unproject_position(g.view.pad_at(i) + Vector3(0, 0.5, 0)) - g.LIFT


func card(i: int) -> Vector2:
	return g.hud.card_rects[i].get_center()


func drag(from: Vector2, to: Vector2) -> void:
	touch(from, true)
	await move(from, to)
	touch(to, false)
	await frames(3)
	same()


## Hinh tren be phai dung voi luat.
func same() -> void:
	for i in Sim.PADS:
		var t: Variant = sim.pads[i]
		var v: Variant = g.view.traps[i]
		ok((t == null) == (v == null) and (t == null or v.kind == t.kind and v.level == t.level and v.visible), "hinh be %d khop luat" % i)


func open(n: int) -> void:
	(load("res://game/siege/siege.gd") as GDScript).current = n
	change_scene_to_file("res://game/siege/siege.tscn")
	await frames(5)
	g = current_scene
	sim = g.sim


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(540, 960)
	var progress := root.get_node("Progress")
	progress.keep = false
	progress.sound = false
	progress.music = false
	progress.seen.clear()
	await open(1)
	# huong dan man 1
	ok(g._frozen() and g._steps.size() == 3, "man 1 co ba buoc huong dan")
	var before := sim.tick
	await create_timer(0.4).timeout
	await shot("hd_dat")
	ok(sim.tick == before, "tran dung cho nguoi moi dat bay")
	touch(g.hud.fling_rect.get_center(), true); touch(g.hud.fling_rect.get_center(), false); await frames()
	ok(sim.flung == 0, "chua day thi HAT khong an")
	await drag(card(0), pad(4))
	ok(sim.pads[4] != null and sim.pads[4].kind == "ballista", "keo the len be thi dat duoc")
	ok(sim.iron == 20, "tru Sat")
	await create_timer(0.4).timeout
	await shot("hd_ghep")
	ok(g._steps[0] == "merge" and g._frozen(), "sang buoc ghep")
	await drag(card(1), pad(5))
	ok(sim.pads[5] == null, "buoc ghep thi khong dat le duoc")
	var again: int = sim.shop.find("ballista")
	await drag(card(again), pad(4))
	ok(sim.pads[4].level == 2, "keo chong len thi ghep cap 2")
	ok(not g._frozen(), "xong thi tran chay")
	sim.skip_prep(); await until(func() -> bool: return sim.phase == Sim.Phase.WAVE)
	ok(sim.tick > before and sim.phase == Sim.Phase.WAVE, "dich ra")
	# san day lan dau thi day nguoi choi bam HAT
	for i in 9:
		sim._spawn({"type": "foot", "lane": i % 2}); sim.enemies.back().s = Sim.PLATE - Sim.PLATE_HALF - 0.05 - 0.02 * i; sim.enemies.back().hp = 999.0
	for i in 4:
		sim._spawn({"type": "foot", "lane": 0}); sim.enemies.back().s = 1.6 + 0.4 * i
	await until(func() -> bool: return g.hud.hint == "fling")
	ok(sim.charge > 0.999 and g._frozen() and g.hud.hint == "fling", "san day thi dung lai chi nut HAT")
	await shot("hd_hat")
	var nut: Vector2 = g.hud.fling_rect.get_center()
	touch(nut, true); touch(nut, false); await frames()
	ok(sim.flung == 0 and g.hud.hint == "fling", "chi cham thi chua nem: phai hoc keo")
	touch(nut, true); await move(nut, nut + Vector2(120, 170)); await frames(4)
	ok(g.view.aim.visible and g.hud.aiming.hits >= 2, "keo xuong thi hien duong ngam (%s)" % g.hud.aiming)
	ok(g._aim.to.x < -0.5 and g._aim.to.y < Sim.PLATE - 2.0, "keo xuong phai thi ngam len trai (%s)" % g._aim.to)
	await shot("ngam")
	await move(nut + Vector2(120, 170), nut + Vector2(4, 6)); await frames()
	ok(not g.view.aim.visible, "keo ve cho cu thi tat duong ngam")
	touch(nut, false); await frames()
	ok(sim.flung == 0 and g._aim.is_empty(), "tha o cho cu la huy")
	touch(nut, true); await move(nut, nut + Vector2(120, 170)); touch(nut + Vector2(120, 170), false)
	await frames(1)
	ok(not g.view.aim.visible and g.view._flying.size() >= 9, "tha tay thi bay")
	var flying := 0
	for c in g.view.get_children():
		flying += int(c.get("lane_x") != null and c.rotation != Vector3.ZERO or c.get("lane_x") != null and not sim.enemies.has(c.data) and c.scale.y > 0.5)
	ok(flying >= 9, "linh bi hat dang bay, khong nga tai cho (%d)" % flying)
	await create_timer(0.3).timeout
	await shot("hat")
	ok(sim.flung >= 9 and g._steps.is_empty(), "bam HAT thi linh bay va xong huong dan")
	ok("siege_taught" in progress.seen, "lan sau khong day lai")
	ok("siege_aim" in progress.seen, "buoc ngam cung nho rieng")
	await until(func() -> bool: return sim.thrown.is_empty() and sim.rolling.is_empty())
	ok(sim.felled >= 2 and g.view._flying.is_empty(), "nem trung dam sau (%d)" % sim.felled)
	await shot("nga")
	# cham the roi cham be
	sim.iron = 300
	sim.shop[0] = "hammer"
	touch(card(0), true); touch(card(0), false); await frames()
	ok(g._picked == 0, "cham the thi chon")
	var spot: Vector2 = pad(7) + g.LIFT
	touch(spot, true); touch(spot, false); await frames()
	ok(sim.pads[7] != null and sim.pads[7].kind == "hammer" and g._picked == -1, "cham be thi dat")
	# doi cho, keo ra ngoai, ban
	touch(pad(4) + g.LIFT, true); await move(pad(4) + g.LIFT, pad(7)); await frames(4)
	ok(g.view.ghost != null, "dang cam bay")
	await shot("keo")
	touch(pad(7), false); await frames()
	ok(sim.pads[7].kind == "ballista" and sim.pads[4].kind == "hammer" and g.view.ghost == null, "keo len bay khac loai thi doi cho"); same()
	await drag(pad(7) + g.LIFT, Vector2(540, 420))
	ok(sim.pads[7] != null, "tha ra ngoai thi ve cho cu")
	var iron := sim.iron
	touch(pad(7) + g.LIFT, true); await move(pad(7) + g.LIFT, card(1)); await frames(4)
	ok(g.hud.selling > 0, "hien o ban")
	await shot("ban")
	touch(card(1), false); await frames()
	ok(sim.pads[7] == null and sim.iron > iron, "tha xuong bang thi ban"); same()
	# hai ngon: dang keo van HAT duoc
	sim.charge = 1.0
	for i in 5:
		sim._spawn({"type": "foot", "lane": i % 2}); sim.enemies.back().s = Sim.PLATE
	var was := sim.flung
	touch(card(0), true); await move(card(0), pad(2))
	touch(g.hud.fling_rect.get_center(), true, 1); await frames(); touch(g.hud.fling_rect.get_center(), false, 1); await frames()
	ok(sim.flung >= was + 5, "ngon thu hai bam HAT khi dang keo")
	touch(pad(2), false); await frames()
	ok(sim.pads[2] != null, "keo van tha duoc sau do")
	# keo thang tu san cung nem duoc
	sim.charge = 1.0
	for i in 5:
		sim._spawn({"type": "foot", "lane": i % 2}); sim.enemies.back().s = Sim.PLATE
	was = sim.flung
	var san: Vector2 = g.view.camera.unproject_position(Vector3(0, 0, g.view.z_of(Sim.PLATE)))
	touch(san, true); await move(san, san + Vector2(0, 160)); touch(san + Vector2(0, 160), false); await frames()
	ok(sim.flung >= was + 5, "keo thang tu san cung nem duoc")
	# dang ngam ma tam dung thi huy, khong nem bay
	sim.charge = 1.0
	sim._spawn({"type": "foot", "lane": 0}); sim.enemies.back().s = Sim.PLATE
	was = sim.flung
	touch(nut, true); await move(nut, nut + Vector2(0, 170)); g.pause(); await frames()
	touch(nut + Vector2(0, 170), false); await frames()
	ok(sim.flung == was and g._aim.is_empty() and not g.view.aim.visible, "tam dung luc dang ngam thi huy")
	g.resume(); sim.charge = 0.0
	await until(func() -> bool: return sim.thrown.is_empty() and sim.rolling.is_empty())
	sim.enemies.clear(); await frames()
	# het tien
	sim.iron = 0; await drag(card(0), pad(9)); ok(sim.pads[9] == null, "het Sat thi khong dat")
	sim.iron = 50; var old := sim.shop.duplicate(); g.hud._reroll.pressed.emit(); await frames(); ok(sim.iron == 45 and old.size() == 3, "doi the ton 5 Sat")
	g.hud._speed.pressed.emit(); ok(g.speed == 2, "tang toc"); g.hud._speed.pressed.emit()
	# tam dung
	touch(card(0), true); await move(card(0), pad(9))
	g.pause(); await frames(); before = sim.tick; await frames(10)
	ok(g._paused and sim.tick == before and g.view.ghost == null and g.hud._modal != null, "tam dung giua luc keo: tha bay, dung tran")
	g.resume(); await until(func() -> bool: return sim.tick > before); ok(sim.tick > before, "choi tiep")
	# the nang cap
	sim.wave = 1; sim.enemies.clear(); sim._queue.clear(); await until(func() -> bool: return g.hud._modal != null); await create_timer(0.2).timeout
	ok(sim.phase == Sim.Phase.CARDS and g.hud._modal != null, "sau dot 2 co the"); await shot("the")
	g._pick(0); await frames(); ok(sim.taken.size() == 1 and g.hud._modal == null, "lay the")
	# thang
	sim.skip_prep(); await until(func() -> bool: return sim.phase == Sim.Phase.WAVE); sim.wave = sim.wave_count() - 1; sim.enemies.clear(); sim._queue.clear(); await until(func() -> bool: return g.hud._modal != null); await create_timer(0.2).timeout
	ok(g._ended and g.hud._modal != null and "siege_won_1" in progress.seen, "thang thi hien ket qua"); await shot("thang")
	g._next(); await frames(5); ok(current_scene.sim.level.title == "Đoàn xe xích", "sang man 2")
	g = current_scene; sim = g.sim; ok(g._steps.is_empty(), "man 2 khong day lai")
	sim.gate_hp = 1.0; sim.skip_prep(); await until(func() -> bool: return sim.phase == Sim.Phase.WAVE); sim._spawn({"type": "foot", "lane": 0}); sim.enemies.back().s = 15.95; await until(func() -> bool: return g.hud._modal != null)
	ok(g._ended and sim.phase == Sim.Phase.LOST, "thua")
	g._to_menu(); await frames(5); ok(current_scene.name == "Menu" and current_scene.screen == "home", "ve sanh"); await shot("sanh")
	current_scene._trial(); await create_timer(0.3).timeout; await shot("chon")
	var go: Array = current_scene._pop.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.begins_with("Màn 3"))
	go[0].pressed.emit(); await process_frame; await shot("tai")
	await until(func() -> bool: return current_scene != null and current_scene.name == "Siege")
	ok(current_scene.name == "Siege" and current_scene.sim.level.title == "Giáp Đồng", "bam man 3 o sanh thi vao man 3")
	await frames(3)
	print("%d dat, %d hong" % [passed, failed])
	quit(1 if failed else 0)
