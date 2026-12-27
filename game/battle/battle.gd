extends Node3D
## Noi thao tac cua nguoi choi, mo phong va hinh anh. Moi luat nam trong BattleSim.

const QUIET_PACE := 2.2                 ## dich con o xa va khong may nao dang nap thi cho qua nhanh
const SWIPE := 90.0                     ## quang vuot xuong toi thieu, theo diem giao dien
const TAP := 0.25                        ## cham nhanh hon muc nay = khoa / mo phanh (khi co nhieu cum)
const MENU := "res://game/menu/menu.tscn"
const SELF := "res://game/battle/battle.tscn"

var sim: BattleSim
var view: BattleView
var hud: BattleHud
var _acc := 0.0
var _hit_stop := 0.0
var _pace := 1.0                         ## toc do troi thoi gian, nhanh hon khi san con trong
var _paused := false
var _resume := 0.0
var _ended := false
var selected := 0
var _latch := {}                        ## cum -> dang khoa phanh bang mot cham
var _reward := 0
var _story: StoryView
var _touches := {}                      ## ngon tay -> {start, brake, used, m, at, was, field}
var _key_brake := false
var _steps: Array = []
var _step := {}
var _lock_tap := 0.0
var _seen := {}
var _demo: BattleDemo


func _ready() -> void:
	var demo := OS.is_debug_build() and BattleDemo.wanted()
	if demo:
		Progress.current_level = int(BattleDemo.arg("level", "1"))
	var level := GameData.level(Progress.current_level)
	sim = BattleSim.new(level, GameData.enemies(), {} if demo else Progress.workshop)
	view = BattleView.new()
	add_child(view)
	view.setup(sim)
	hud = BattleHud.new()
	add_child(hud)
	hud.setup(sim)
	hud.pause_pressed.connect(pause)
	hud.skip_pressed.connect(sim.skip_prep)
	hud.flip_pressed.connect(flip)
	hud.card_picked.connect(_pick)
	get_viewport().size_changed.connect(view.place_camera)
	_steps = level.get("tutorial", []).duplicate()
	if Progress.stars_of(Progress.current_level) > 0:
		_steps.clear()
	hud.banner("Màn %d: %s" % [level.id, level.title])
	Sfx.music("battle")
	if not demo:
		_tell("before_%d" % level.id)
	if demo:
		_demo = BattleDemo.new()
		_demo.battle = self
		add_child(_demo)


## Canh truyen ngan, moi canh chi hien mot lan; tran dung cho toi khi doc xong.
func _tell(id: String) -> void:
	var lines: Array = GameData.story().get(id, [])
	if lines.is_empty() or id in Progress.seen:
		return
	_story = StoryView.new()
	add_child(_story)
	_story.start(lines, GameData.chapter(Progress.current_level))
	await _story.finished
	Progress.mark_seen(id)
	_story = null


func select(i: int) -> void:
	if i < 0 or i >= sim.machines.size() or i == selected:
		return
	selected = i
	view.selected = i
	hud.select(i)
	Sfx.play("tap", 1.0 + 0.15 * i)


func flip() -> void:
	if _busy():
		return
	Sfx.play("brake" if sim.flip_side(selected) else "tap", 0.8)


func _pick(i: int) -> void:
	hud.close_modal()
	sim.pick(i)
	Sfx.play("card" if i >= 0 else "tap")
	if i >= 0:
		hud.banner(Cards.ALL[sim.taken.back()].name, UiKit.TEAL)


func _busy() -> bool:
	return _paused or _ended or _resume > 0.0 or _story != null or sim.phase == BattleSim.Phase.CARDS


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_lock_tap = maxf(0.0, _lock_tap - delta)
	if _resume > 0.0:
		_resume -= delta
		hud.countdown(str(ceili(_resume / 0.5)) if _resume > 0.0 else "")
	var running := not (_paused or _ended or _resume > 0.0 or _story != null or not _step.is_empty())
	for m in sim.machines:
		var brake := _braking(m.id)
		if brake != m.braked:
			Sfx.play("brake", 1.0 if brake else 1.25)
		sim.set_brake(brake, m.id)
	if not _step.is_empty() and not _paused:
		_check_step_done()
	if _hit_stop > 0.0:
		_hit_stop -= delta
	elif running:
		_pace = move_toward(_pace, QUIET_PACE if sim.quiet() else 1.0, delta * 4.0)
		delta *= _pace
		_acc += delta
		while _acc >= BattleSim.DT and _step.is_empty() and not _ended and _hit_stop <= 0.0:
			_acc -= BattleSim.DT
			if _demo:
				_demo.before_step()
			sim.step()
			for ev in sim.events:
				view.on_event(ev)
				_on_event(ev)
			_check_tutorial()
	view.render(delta, clampf(_acc / BattleSim.DT, 0.0, 1.0) if running else 0.0, running)
	hud.update(delta)


func _on_event(ev: Dictionary) -> void:
	_seen[ev.name] = true
	match ev.name:
		"spawn":
			_seen[ev.enemy.type] = true
			if ev.enemy.boss:
				Sfx.music("boss")
				hud.banner(sim.enemy_types[ev.enemy.type].name.to_upper(), UiKit.RED)
		"cards":
			_touches.clear()
			hud.show_cards(sim.cards)
			if _demo:
				_demo.cards()
		"wave_start":
			Sfx.play("wave", 1.0, -4.0)
			hud.banner("ĐỢT %d" % (ev.wave + 1) if ev.wave + 1 < sim.wave_count() else "ĐỢT CUỐI")
		"not_ready":
			_deny(ev.machine)
		"strike":
			if not ev.hit.is_empty():
				_hit_stop = 0.06 + 0.015 * mini(ev.dead.size(), 5)
			_buzz(40)
		"gate_hit", "broken":
			_buzz(70)
		"won", "lost":
			_finish()


## Bam khi chua danh duoc: bao ngay bang tieng, rung va lac nut de khong tuong nut hong.
func _deny(i: int) -> void:
	Sfx.play("deny")
	hud.deny(i)
	_buzz(20)


func _buzz(ms: int) -> void:
	if Progress.shake:
		Input.vibrate_handheld(ms)


# --- huong dan: dung mo phong toi khi nguoi choi lam dung thao tac
func _check_tutorial() -> void:
	if _steps.is_empty() or _ended:
		return
	var s: Dictionary = _steps[0]
	var hit := false
	match s.when:
		"load": hit = sim.machine.loads[sim.load_side] >= float(s.value)
		"ready": hit = sim.machine.trap == BattleSim.Trap.READY
		"targets": hit = sim.machine.trap == BattleSim.Trap.READY and sim.targets() >= int(s.value)
		"enemy": hit = _seen.has(s.value)
		"hold", "release": hit = sim.advice()[0] == s.when
		_: hit = _seen.has(s.when)
	if not hit:
		return
	_steps.pop_front()
	if s.wait == "hold" and _braking() or s.wait == "release" and not _braking():
		return
	_step = s
	_lock_tap = 0.5
	hud.show_card(s)


func _check_step_done() -> void:
	if _step.wait == "hold" and _braking() or _step.wait == "release" and not _braking():
		_close_step()


func _close_step() -> void:
	_step = {}
	hud.hide_card()


# --- thao tac
func _braking(i := selected) -> bool:
	if _demo:
		return sim.machines[i].braked
	if _latch.get(i, false) or _key_brake and i == selected:
		return true
	for t: Dictionary in _touches.values():
		if t.brake and t.m == i:
			return true
	return false


func fire(i := selected) -> void:
	if _busy():
		return
	if not _step.is_empty():
		if _step.wait != "fire":
			return
		_close_step()
	if sim.machines[i].broken:
		if sim.machines[i].repairing or sim.quick_repairs < 1:
			_deny(i)
		sim.repair(i)
	else:
		sim.fire(i)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touch(event)
	elif event is InputEventScreenDrag and _touches.has(event.index):
		var t: Dictionary = _touches[event.index]
		var move: Vector2 = event.position - t.start
		# mot lan cham chi ra mot lenh danh
		if not t.used and not t.field and move.y > SWIPE and move.y > absf(move.x) * 1.2:
			t.used = true
			t.brake = false
			if not sim.machines[t.m].broken:
				fire(t.m)
	elif event is InputEventKey and not event.echo:
		match event.keycode:
			KEY_SPACE:
				_key_brake = event.pressed
				if event.pressed:
					_tap_step()
			KEY_DOWN, KEY_ENTER, KEY_S:
				if event.pressed:
					fire()
			KEY_1, KEY_2, KEY_3:
				select(event.keycode - KEY_1)
			KEY_F:
				if event.pressed:
					flip()
			KEY_ESCAPE:
				if event.pressed and not _ended:
					if _paused:
						resume()
					else:
						pause()


func _touch(event: InputEventScreenTouch) -> void:
	if not event.pressed:
		_release(event)
		return
	if _paused or _ended or _story != null or sim.phase == BattleSim.Phase.CARDS:
		return
	if _tap_step():
		return
	var t := {"start": event.position, "brake": false, "used": false, "m": selected, "at": Time.get_ticks_msec(), "was": false, "field": false}
	_touches[event.index] = t
	if not hud.panel_rect.has_point(event.position):
		t.field = true
		return
	for i in hud.tab_rects.size():
		if hud.tab_rects[i].grow(8.0).has_point(event.position):
			t.m = i
			select(i)
			return
	if hud.fire_rect.has_point(event.position):
		t.used = true
		fire()
	elif hud.brake_rect.has_point(event.position):
		t.brake = true
		t.was = _latch.get(selected, false)


func _release(event: InputEventScreenTouch) -> void:
	if not _touches.has(event.index):
		return
	var t: Dictionary = _touches[event.index]
	_touches.erase(event.index)
	var quick: bool = Time.get_ticks_msec() - t.at < TAP * 1000.0
	if sim.machines.size() < 2:
		return
	if t.brake:
		_latch[t.m] = quick and not t.was
	elif t.field and quick and event.position.distance_to(t.start) < 40.0:
		select(view.machine_at(event.position))


func _tap_step() -> bool:
	if _step.is_empty() or _step.wait != "tap" or _lock_tap > 0.0:
		return false
	_close_step()
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_key_brake = false
		_touches.clear()
		if sim and not _ended and _demo == null:
			pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and not _ended:
		pause()


# --- tam dung, ket thuc
func pause() -> void:
	if _paused or _ended:
		return
	_paused = true
	_resume = 0.0
	hud.countdown("")
	_touches.clear()
	_show_pause()


func _show_pause() -> void:
	var body: Array[Control] = [BattleHud.goal_row(sim.level.goal.text, sim.goal_met())]
	for o: Array in [["sound", "Âm thanh", "sound"], ["music", "Nhạc nền", "music"], ["vibrate", "Rung", "shake"]]:
		body.append(UiKit.switch_row(o[0], o[1], func() -> bool: return Progress.get(o[2]), func() -> void:
			Progress.set(o[2], not Progress.get(o[2]))
			Progress.save()
			Sfx.refresh_music()))
	hud.modal("TẠM DỪNG", UiKit.BONE, body, [
		["Tiếp tục", resume, true, "play"],
		["Chơi lại", restart, false, "restart"],
		["Bản đồ", _to_menu, false, "map"]])


func resume() -> void:
	_paused = false
	hud.close_modal()
	if sim.phase == BattleSim.Phase.CARDS:
		hud.show_cards(sim.cards)
	else:
		_resume = 1.5


func restart() -> void:
	get_tree().change_scene_to_file(SELF)


func _to_menu() -> void:
	Progress.open_screen = "chapter"
	get_tree().change_scene_to_file(MENU)


func _next() -> void:
	Progress.current_level += 1
	restart()


func _finish() -> void:
	_ended = true
	_touches.clear()
	hud.hide_card()
	var won := sim.phase == BattleSim.Phase.WON
	var stars := sim.stars()
	if won and _demo == null:
		_reward = Progress.record(Progress.current_level, stars.count(true))
	await get_tree().create_timer(0.8).timeout
	if won and _demo == null:
		await _tell("after_%d" % Progress.current_level)
	Sfx.play("win" if won else "lose")
	var goals: Array[Control] = []
	goals.append(BattleHud.goal_row("Giữ được cổng" if won else "Giữ cổng qua 5 đợt", stars[0]))
	goals.append(BattleHud.goal_row("Cổng còn từ 70%% máu (còn %d%%)" % roundi(100.0 * sim.gate_hp / sim.gate_max), stars[1]))
	# man 3 lay chinh mau cong lam muc tieu, ghi ro de khong tuong la lap loi
	goals.append(BattleHud.goal_row(sim.level.goal.text, stars[2]))
	var info := UiKit.label("Hạ %d địch · combo cao nhất ×%d" % [sim.kills, sim.best_combo], 38, UiKit.MUTED)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goals.append(info)
	if _reward > 0:
		var pay := HBoxContainer.new()
		pay.alignment = BoxContainer.ALIGNMENT_CENTER
		pay.add_theme_constant_override("separation", 16)
		pay.add_child(UiKit.icon("icon_iron", 64))
		pay.add_child(UiKit.label("+%d Sắt" % _reward, 46, UiKit.AMBER, true))
		goals.append(pay)
		Sfx.play("coin")
	var buttons := []
	if won and Progress.current_level < GameData.LEVEL_COUNT:
		buttons.append(["Màn tiếp theo", _next, true, "play"])
	buttons.append(["Chơi lại", restart, not won, "restart"])
	buttons.append(["Bản đồ", _to_menu, false, "map"])
	hud.modal("GIỮ ĐƯỢC CỔNG!" if won else "CỔNG ĐÃ VỠ", UiKit.AMBER if won else UiKit.RED, goals, buttons, "bg_win" if won else "bg_lose")
