extends SceneTree
## Gia lap ngon tay that tren canh choi: godot --headless --path . -s tests/test_input.gd
## Khong ghi vao tien trinh cua nguoi choi.

var failed := 0
var passed := 0
var battle: Node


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


func touch(at: Vector2, down: bool, finger := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = down
	e.index = finger
	root.push_input(e, true)


func drag(from: Vector2, to: Vector2, finger := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.position = to
	e.relative = to - from
	e.index = finger
	root.push_input(e, true)


## Chuot that di qua Input, phai duoc doi thanh cham.
func mouse(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = root.get_final_transform() * at
	e.global_position = e.position
	Input.parse_input_event(e)


func open(level: int) -> void:
	root.get_node("Progress").current_level = level
	change_scene_to_file("res://game/battle/battle.tscn")
	await frames(4)
	battle = current_scene


func make_ready() -> void:
	battle.sim.machine.trap = BattleSim.Trap.READY
	battle.sim.machine.power = 1.0


func _run() -> void:
	root.size = Vector2i(540, 960)
	var progress := root.get_node("Progress")
	progress.keep = false
	progress.stars = {"1": 1, "2": 1, "3": 1, "4": 1, "5": 1}      # chi trong bo nho: bo qua huong dan
	for i in range(1, 31):
		progress.seen.append("before_%d" % i)
		progress.seen.append("after_%d" % i)
	await open(3)
	var sim: BattleSim = battle.sim
	var brake: Vector2 = battle.hud.brake_rect.get_center()
	var hammer: Vector2 = battle.hud.fire_rect.get_center()
	var field := Vector2(540, 700)

	touch(brake, true); await frames()
	ok(sim.machine.braked, "giu phanh")
	touch(hammer, true, 1); await frames(); touch(hammer, false, 1); await frames()
	ok(sim.machine.braked, "ngon tay thu hai cham bua khong lam nha phanh")
	touch(brake, false); await frames()
	ok(not sim.machine.braked, "nha phanh")

	mouse(brake, true); await frames(); ok(sim.machine.braked, "giu chuot trai tren o phanh")
	mouse(brake, false); await frames(); ok(not sim.machine.braked, "nha chuot")

	make_ready(); touch(brake, true); drag(brake, brake + Vector2(5, 130)); drag(brake, brake + Vector2(5, 200))
	await frames(8)
	ok(sim.fires == 1, "vuot xuong mot lan danh mot lan")
	touch(brake + Vector2(5, 200), false); await frames()
	ok(not sim.machine.braked, "vuot xong khong ket phanh")

	make_ready(); touch(brake, true); drag(brake, brake + Vector2(0, 40)); drag(brake, brake + Vector2(200, 60)); await frames(8)
	ok(sim.fires == 1, "vuot ngan hoac vuot ngang khong danh"); touch(brake, false)
	touch(field, true); drag(field, field + Vector2(0, 300)); await frames(8); touch(field, false)
	ok(sim.fires == 1, "vuot ngoai bang dieu khien khong danh")
	touch(hammer, true); await frames(8); touch(hammer, false)
	ok(sim.fires == 2, "cham nut bua thi danh")

	await create_timer(0.5).timeout          # cho bua roi xong, dang hoi
	battle.hud._denied = 0.0; touch(hammer, true); await frames(6); touch(hammer, false)
	ok(sim.fires == 2 and battle.hud._denied > 0.0, "bam som khong danh nhung nut lac bao ngay")

	touch(brake, true); await frames()
	battle.pause(); await frames()
	var t := sim.tick
	ok(not sim.machine.braked, "tam dung bo het ngon tay cu")
	make_ready(); touch(hammer, true); await frames(10); touch(hammer, false)
	ok(sim.tick == t and sim.fires == 2, "tam dung thi dung mo phong va khong nhan lenh")
	var rows: Array = battle.hud._modal.find_children("*", "Button", true, false)
	var was: bool = progress.shake
	rows[2].pressed.emit(); ok(progress.shake != was, "cong tac rung trong hop tam dung")
	rows[2].pressed.emit(); ok(progress.shake == was, "bam lai thi tro ve nhu cu")
	battle.resume(); await frames(5)
	ok(sim.tick == t, "dem nguoc truoc khi choi tiep")
	await create_timer(1.7).timeout
	ok(sim.tick > t, "choi tiep")

	for i in 5:
		battle.restart(); await frames(4); battle = current_scene
	ok(battle.sim != sim and battle.sim.fires == 0 and battle.sim.tick < 30, "choi lai nhieu lan van sach")
	ok(battle.view.find_children("*", "EnemyView", false, false).is_empty(), "khong con hinh dich cu")

	battle.sim.gate_hp = 0.0; battle.sim._move_enemies(); battle._finish()
	await create_timer(1.0).timeout
	ok(battle._ended and battle.hud._modal != null, "thua thi hien hop ket thuc")
	battle.pause(); ok(not battle._paused, "ket thuc roi khong tam dung duoc nua")
	battle._to_menu(); await frames(4)
	ok(current_scene.name == "Menu" and current_scene.screen == "chapter", "ve ban do chuong")

	progress.stars = {}
	await open(1)
	ok(battle._steps.size() == 3 and not battle.hud.brake_rect.has_area(), "man 1 chi day danh bua, khong co phanh")
	progress.stars = {"1": 1}
	await open(2)
	ok(battle._steps.size() == 3, "nguoi moi co huong dan")
	battle.sim.skip_prep(); battle.sim.step()
	battle.sim._spawn("armored", 1); battle.sim.enemies.back().s = 7.0
	await frames(6)
	ok(battle._step.get("wait") == "hold", "dung lai cho giu phanh")
	t = battle.sim.tick; await frames(10); ok(battle.sim.tick == t, "huong dan dung thoi gian")
	touch(brake, true); await until(func() -> bool: return battle.sim.tick > t)
	ok(battle._step.is_empty() and battle.sim.tick > t, "giu phanh thi chay tiep")
	touch(brake, false)
	await _many(progress)
	await _menu(progress)
	print("%d dat, %d hong" % [passed, failed])
	quit(1 if failed else 0)


## Nhieu cum: chon the, khoa phanh bang mot cham, vuot tren the, doi ben, chon the nang cap.
func _many(progress: Node) -> void:
	for i in range(1, 31):
		progress.stars[str(i)] = 1
	await open(27)
	var sim: BattleSim = battle.sim
	var hud: CanvasLayer = battle.hud
	var brake: Vector2 = hud.brake_rect.get_center()
	ok(sim.machines.size() == 3 and hud.tab_rects.size() == 3, "man 27 co ba the A B C")
	ok(hud.brake_rect.end.x < hud._flip.position.x + 20 and hud._flip.position.x + hud._flip.size.x < hud.fire_rect.position.x + 20, "nut doi ben khong de len nut khac")
	touch(hud.tab_rects[1].get_center(), true); await frames(); touch(hud.tab_rects[1].get_center(), false); await frames()
	ok(battle.selected == 1 and hud.m == sim.machines[1], "cham the B thi chon B")
	touch(brake, true); touch(brake, false); await frames()
	ok(sim.machines[1].braked and not sim.machines[0].braked, "cham nhanh thi khoa phanh rieng cum B")
	touch(hud.tab_rects[0].get_center(), true); touch(hud.tab_rects[0].get_center(), false); await frames()
	ok(battle.selected == 0 and sim.machines[1].braked, "sang cum A, B van khoa")
	touch(brake, true); await create_timer(0.35).timeout; ok(sim.machines[0].braked, "giu phanh cum A"); touch(brake, false); await frames()
	ok(not sim.machines[0].braked, "giu lau roi tha thi mo phanh")
	touch(hud.tab_rects[1].get_center(), true); touch(hud.tab_rects[1].get_center(), false); touch(brake, true); touch(brake, false); await frames()
	ok(not sim.machines[1].braked, "cham lan nua thi mo khoa")
	sim.machines[2].trap = BattleSim.Trap.READY; sim.machines[2].power = 1.0
	var tab: Vector2 = hud.tab_rects[2].get_center()
	touch(tab, true); drag(tab, tab + Vector2(0, 130)); await frames(6); touch(tab + Vector2(0, 130), false)
	ok(sim.fires == 1 and sim.machines[2].trap != BattleSim.Trap.READY, "vuot xuong tren the C thi danh cum C")
	battle.select(0); var side: int = sim.machines[0].side; battle.flip(); ok(sim.machines[0].side == 1 - side, "doi ben nap")
	var at: Vector2 = battle.view.camera.unproject_position(Vector3(0, 1.6, battle.view.z_of(sim.machines[1].platform)))
	touch(at, true); touch(at, false); await frames(); ok(battle.selected == 1, "cham vao san tren chien truong thi chon cum do")
	sim.skip_prep(); await frames(6); sim._queue.clear(); sim.enemies.clear(); await frames(8)
	ok(sim.phase == BattleSim.Phase.CARDS and hud._modal != null, "het dot hien bang chon the")
	battle.pause(); await frames(); battle.resume(); await frames(); ok(hud._modal != null and sim.phase == BattleSim.Phase.CARDS, "tam dung giua luc chon the roi quay lai van con the")
	hud.card_picked.emit(1); await frames(); ok(sim.taken.size() == 1 and hud._modal == null, "chon the xong thi choi tiep")
	progress.seen.clear(); await open(10); await frames(4)
	ok(battle._story != null, "canh truyen hien truoc man trum"); var t: int = battle.sim.tick; await frames(10); ok(battle.sim.tick == t, "doc truyen thi tran dung")
	for i in 12:
		if battle._story: battle._story.next()
	await frames(6); ok(battle._story == null and battle.sim.tick > t and "before_10" in progress.seen, "doc xong thi vao tran, khong hien lai")


func _menu(progress: Node) -> void:
	progress.open_screen = "home"; progress.stars = {}; progress.iron = 130; progress.workshop = {}
	change_scene_to_file("res://game/menu/menu.tscn"); await frames(4)
	var menu := current_scene
	for id: String in ["map", "chapter", "workshop", "settings", "home"]:
		menu.show_screen(id); await frames(2); ok(menu.screen == id and menu._root.get_child_count() > 1, "mo man hinh " + id)
	menu.show_screen("workshop"); await frames(2)
	var buy: Button = menu._root.find_child("Buy_gate", true, false)
	buy.pressed.emit(); await frames(2); ok(progress.iron == 10 and int(progress.workshop.gate) == 1, "mua nang cap tru dung Sat")
	buy = menu._root.find_child("Buy_chain", true, false); ok(buy.disabled, "thieu Sat thi khong mua duoc")
	menu.back(); await frames(2); ok(menu.screen == "home", "nut lui ve sanh")
	ok(menu._next_level() == 1 and not progress.unlocked(11), "nguoi moi bat dau tu man 1")
	menu._open_level(30); await frames(2); ok(menu._pop != null, "bang thong tin man"); menu.back(); ok(menu._pop == null and menu.screen == "home", "nut lui dong bang truoc")
	# luu, doc lai va nang cap ban luu cu
	var old := {"schemaVersion": 1, "stars": {"1": 3, "2": 1}, "sound": false}
	ok(progress.load_from(old) and progress.stars_of(1) == 3 and progress.iron == 150 + 105 and not progress.sound, "ban luu cu giu sao va duoc bu Sat")
	var copy: Dictionary = JSON.parse_string(JSON.stringify(progress.to_dict())); progress.stars = {}; progress.iron = 0
	ok(progress.load_from(copy) and progress.iron == 255 and progress.stars_of(1) == 3, "luu roi doc lai giong nhau"); ok(not progress.load_from({"schemaVersion": 99}), "ban luu la thi bo qua")
