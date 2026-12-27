extends Node3D
## Che do THU THANH: noi ngon tay, luat (siege_sim) va hinh (siege_view, siege_hud).

const Sim := preload("res://game/siege/siege_sim.gd")
const View := preload("res://game/siege/siege_view.gd")
const Hud := preload("res://game/siege/siege_hud.gd")
const SELF := "res://game/siege/siege.tscn"
const MENU := "res://game/menu/menu.tscn"
const LIFT := Vector2(0, -90)            ## bay hien cao hon ngon tay de khong bi che
const CARRY_PACE := 0.45                 ## dang cam bay thi tran cham lai cho de tha
const AIM_PACE := 0.18                   ## dang keo na thi tran gan nhu dung lai
const PULL := 210.0                      ## keo xa chung nay la het co
const PULL_MIN := 40.0                   ## keo it hon thi tha ra la huy
const COUNT := 3
const CARDS_WAIT := 1.2                  ## het dot thi cho chung nay giay roi moi mo bang the

static var current := 1                  ## man choi thu dang chon

var sim: Sim
var view: View
var hud: Hud
var speed := 1
var _acc := 0.0
var _stop := 0.0
var _paused := false
var _resume := 0.0
var _cards_in := 0.0                     ## con bao lau thi mo bang chon the
var _ended := false
var _finger := -1
var _hold := {}                          ## dang cam: {kind, level, card, from, at, start, moved}
var _aim := {}                           ## dang keo HAT: {finger, start, at, moved, to, hits}
var _picked := -1                        ## the da cham chon, cho cham be de dat
var _steps: Array[String] = []
var _bot: Script                         ## chi dung khi phat trien
var _shots: PackedFloat64Array = []


func _ready() -> void:
	var demo := OS.is_debug_build() and BattleDemo.wanted()
	if demo:
		current = int(BattleDemo.arg("level", "1"))
		_bot = load("res://tests/siege_bot.gd")
		_shots = BattleDemo.arg("at", "").split_floats(",", false)
		Engine.time_scale = float(BattleDemo.arg("speed", "1"))
	sim = Sim.new(GameData._read("res://data/siege.json"), current)
	view = View.new()
	add_child(view)
	view.open(sim)
	hud = Hud.new()
	add_child(hud)
	hud.open(sim, view.sim)
	hud.pause_pressed.connect(pause)
	hud.skip_pressed.connect(sim.skip_prep)
	hud.card_picked.connect(_pick)
	hud.reroll_pressed.connect(func() -> void:
		if not _busy() and _steps.size() <= 1:
			sim.reroll())
	hud.speed_pressed.connect(func() -> void:
		speed = 3 - speed
		hud.set_speed(speed))
	get_viewport().size_changed.connect(view.place_camera)
	if current == 1 and not demo and "siege_taught" not in Progress.seen:
		_steps = ["place", "merge", "fling"]
	elif not demo and "siege_aim" not in Progress.seen:
		_steps = ["fling"]
	if _steps.size() <= 1:
		hud.banner("Màn %d: %s" % [current, sim.level.title])
	view.paint()
	Sfx.music("battle")
	_teach()
	view.tick(0.0, 0.0, false)           # khung hinh dau tien da phai dung cho
	hud.update(0.0)


func _busy() -> bool:
	return _paused or _ended or _resume > 0.0 or sim.phase == Sim.Phase.CARDS


## Huong dan dung tran o hai buoc dau, va o luc bam HAT duoc lan dau.
func _frozen() -> bool:
	return not _steps.is_empty() and (_steps[0] != "fling" or hud.hint == "fling")


func _teach() -> void:
	hud.glide = []
	if _steps.is_empty():
		hud.hide_card()
		return
	match _steps[0]:
		"place":
			view.paint("ballista")
			hud.tell("KÉO thẻ Nỏ thả lên một ô sáng bên đường.\nBẫy sẽ tự bắn lính đi qua.", "")
			hud.glide = [hud.card_rects[0].get_center(), view.camera.unproject_position(view.pad_at(4)), "ballista"]
		"merge":
			var pad := 0
			var card := maxi(0, sim.shop.find("ballista"))
			for i in Sim.PADS:
				if sim.pads[i]:
					pad = i
			view.paint("ballista", 1)
			hud.tell("Giờ kéo thẻ Nỏ nữa CHỒNG LÊN cái vừa đặt.\nHai bẫy giống nhau ghép thành bẫy mạnh hơn hẳn!", "")
			hud.glide = [hud.card_rects[card].get_center(), view.camera.unproject_position(view.pad_at(pad)), "ballista"]
		"fling":
			hud.hide_card()


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_flush()                             # thao tac giua hai khung hinh; step() se xoa danh sach nay
	if _resume > 0.0:
		_resume -= delta
		hud.countdown(str(ceili(_resume / 0.5)) if _resume > 0.0 else "")
	if _cards_in > 0.0 and not _paused:
		_cards_in -= delta
		if _cards_in <= 0.0:
			hud.show_cards(sim.cards, sim.data.cards)
			if _bot:
				_bot_card()
	if not _aim.is_empty():
		_draw_aim(delta)
	var running := not _busy() and not _frozen()
	if _stop > 0.0:
		_stop -= delta
	elif running:
		_acc += delta * speed * (AIM_PACE if not _aim.is_empty() and _aim.moved else CARRY_PACE if not _hold.is_empty() and _hold.moved else 1.0)
		while _acc >= Sim.DT and not _busy() and not _frozen() and _stop <= 0.0:
			_acc -= Sim.DT
			if _bot:
				_bot.act(sim, BattleDemo.arg("bot"))
				_flush()
			sim.step()
			_flush()
	_flush()
	if not _hold.is_empty() and _hold.moved:
		_carry()
	view.tick(delta, clampf(_acc / Sim.DT, 0.0, 1.0) if running else 0.0, running)
	hud.update(delta)
	if _bot and not _shots.is_empty() and sim.tick * Sim.DT >= _shots[0]:
		_shot("%05.1f" % _shots[0])
		_shots.remove_at(0)


## Dua moi su kien vua xay ra sang hinh, tieng va giao dien, moi su kien mot lan.
func _flush() -> void:
	var list := sim.events.duplicate()
	sim.events.clear()
	for ev: Dictionary in list:
		view.react(ev)
		match ev.name:
			"spawn":
				if ev.enemy.boss:
					Sfx.music("boss")
					hud.banner(view.sim.enemy_types[ev.enemy.type].name.to_upper(), UiKit.RED)
			"wave_start":
				Sfx.play("wave", 1.0, -4.0)
				hud.banner("ĐỢT %d" % (ev.wave + 1) if ev.wave + 1 < sim.wave_count() else "ĐỢT CUỐI")
			"dead":
				hud.coin(view.camera.unproject_position(view.at(ev.enemy, 1.0)))
			"placed":
				_learn("place")
			"merged":
				_learn("merge")
				_buzz(30)
			"fling":
				_stop = 0.09
				_buzz(60)
				_learn("fling")
			"crash":
				_buzz(25)
			"bowled":
				_buzz(90)
			"guard_broken":
				_stop = 0.12
				_buzz(120)
			"gate_hit":
				_buzz(70)
			"cards":
				_cancel()
				_drop_aim()
				_cards_in = CARDS_WAIT       # de kip xem cu danh cuoi cua dot
			"won", "lost":
				_finish()
		if ev.name in ["placed", "merged", "moved", "sold"] and not (_steps.size() > 1):
			view.paint()
	# day nem khi co ca dan tren san lan bia phia sau
	if not _steps.is_empty() and _steps[0] == "fling" and hud.hint == "" and sim.charge >= 0.999 and sim.phase == Sim.Phase.WAVE and sim.on_plate().size() >= 3:
		var behind := sim.enemies.filter(func(e: BattleSim.Enemy) -> bool: return e.s > 1.0 and e.s < Sim.PLATE - Sim.FLING_REACH - 0.3)
		if behind.size() >= 2:
			_cancel()
			hud.hint = "fling"
			hud.tell("Lính đứng đầy sàn: chúng là ĐẠN của bạn!\nKÉO nút HẤT xuống như kéo ná, ngắm vào đám phía sau rồi THẢ.", "")
			var from := hud.fling_rect.get_center()
			hud.glide = [from, from + Vector2(0, 200), ""]


func _learn(step: String) -> void:
	if _steps.is_empty() or _steps[0] != step:
		return
	_steps.pop_front()
	hud.hint = ""
	if _steps.is_empty():
		Progress.mark_seen("siege_taught")
		Progress.mark_seen("siege_aim")
	_teach()


func _buzz(ms: int) -> void:
	if Progress.shake:
		Input.vibrate_handheld(ms)


func _deny() -> void:
	Sfx.play("deny")
	_buzz(20)


func _pick(i: int) -> void:
	hud.close_modal()
	sim.pick(i)
	Sfx.play("card" if i >= 0 else "tap")
	if i >= 0:
		hud.banner(sim.data.cards[sim.taken.back()].name, UiKit.TEAL)


func fling(aim := Sim.AIM_HOME) -> void:
	if _busy():
		return
	if not sim.fling(aim):
		hud.deny(0)
		_deny()


# --- keo na
## Keo nguoc huong muon nem: keo xuong thi nem len phia dich ra, keo len thi nem ve phia cong.
func _draw_aim(delta: float) -> void:
	var p: Vector2 = _aim.at - _aim.start
	if not _aim.moved or p.length() < PULL_MIN:
		view.hide_aim()
		hud.aiming = {"from": _aim.start, "at": _aim.at, "hits": -1} if _aim.moved else {}
		return
	# nut nam sat day: keo xuong thi het co truoc khi ngon tay cham mep man hinh
	var room := clampf(hud.panel_rect.end.y - 50.0 - _aim.start.y, 90.0, PULL) if p.y > 0.0 else PULL
	var want := Sim.clamp_aim(Vector2(-p.x / 170.0 * Sim.LANE, Sim.PLATE - p.y / room * (6.2 if p.y > 0.0 else 8.6)))
	_aim.to = want if _aim.to == null else (_aim.to as Vector2).lerp(want, 1.0 - exp(-22.0 * delta))
	var hits := view.show_aim(_aim.to, delta)
	if hits != _aim.hits:
		_aim.hits = hits
		Sfx.play("tap", 0.8 + 0.06 * hits, -8.0)
	view.pull = minf(1.0, p.length() / room)
	hud.aiming = {"from": _aim.start, "at": _aim.at, "hits": hits}


func _drop_aim() -> void:
	_aim = {}
	view.hide_aim()
	hud.aiming = {}


func _release() -> void:
	var a := _aim
	var far: bool = a.moved and (a.at as Vector2).distance_to(a.start) >= PULL_MIN
	_draw_aim(1.0)                       # tha nhanh: lay dung cho ngon tay dang o
	var to: Vector2 = a.to if a.to != null else Sim.AIM_HOME
	_drop_aim()
	if a.moved and not far:
		return                           # keo ve cho cu la huy
	if not a.moved and not _steps.is_empty():
		_deny()
		hud.banner("KÉO nút HẤT để ngắm", UiKit.TEAL)
		return
	fling(to)


# --- ngon tay
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_down(event)
		elif not _aim.is_empty() and event.index == _aim.finger:
			_aim.at = event.position
			_release()
		elif event.index == _finger:
			_up(event.position)
	elif event is InputEventScreenDrag and not _aim.is_empty() and event.index == _aim.finger:
		_aim.at = event.position
		if not _aim.moved and event.position.distance_to(_aim.start) > 24.0:
			_aim.moved = true
			hud.hush()
			Sfx.play("creak", 1.2, -4.0)
	elif event is InputEventScreenDrag and event.index == _finger and not _hold.is_empty():
		_hold.at = event.position
		if not _hold.moved and event.position.distance_to(_hold.start) > 24.0:
			_hold.moved = true
			_picked = -1
			hud.held_card = _hold.card
			hud.selling = sim.sell_value(_hold.from) if _hold.from >= 0 else -1
			view.lift(_hold.kind, _hold.level, _hold.from)
			view.paint(_hold.kind, _hold.level, _hold.from)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				fling()
			KEY_ESCAPE:
				if _paused:
					resume()
				else:
					pause()


func _down(event: InputEventScreenTouch) -> void:
	if _busy():
		return
	# ngon thu hai van keo HAT duoc trong khi ngon kia dang keo bay; san day thi keo thang tu san cung duoc
	var armed := sim.charge >= 1.0 - Sim.EPS and sim.phase == Sim.Phase.WAVE
	if hud.fling_rect.has_point(event.position) or armed and _picked < 0 and view.on_deck(event.position):
		if not _aim.is_empty():
			return
		if armed:
			_aim = {"finger": event.index, "start": event.position, "at": event.position, "moved": false, "to": null, "hits": -1}
		else:
			fling()
		return
	if _finger >= 0:
		return
	var h := {}
	for i in 3:
		if hud.card_rects[i].has_point(event.position):
			h = {"kind": sim.shop[i], "level": 1, "card": i, "from": -1}
	if h.is_empty() and not hud.panel_rect.has_point(event.position):
		var pad := view.pad_near(event.position, 130.0)
		if _picked >= 0:
			_buy(_picked, pad)
			_unpick()
			return
		if pad >= 0 and sim.pads[pad] and _steps.size() <= 1:
			h = {"kind": sim.pads[pad].kind, "level": sim.pads[pad].level, "card": -1, "from": pad}
	if h.is_empty():
		_unpick()
		return
	h.merge({"at": event.position, "start": event.position, "moved": false})
	_hold = h
	_finger = event.index


## Be ngon tay dang nham toi: tinh theo cho bay dang hien, khong phai dau ngon tay.
func _target() -> int:
	return view.pad_near(_hold.at + LIFT)


func _carry() -> void:
	var pad := _target()
	var good := pad >= 0 and sim.fits(_hold.kind, _hold.level, pad, _hold.from) != ""
	view.carry(_hold.at + LIFT, pad, good)


func _up(point: Vector2) -> void:
	var h := _hold
	if h.is_empty():
		_finger = -1
		return
	h.at = point
	if not h.moved:
		_cancel()
		if h.card >= 0:                  # cham the: chon, roi cham be de dat
			_picked = h.card if _picked != h.card else -1
			hud.held_card = _picked
			if _picked >= 0:
				if sim.iron < sim.price(h.kind):
					_poor()
					_unpick()
					return
				view.paint(h.kind, 1)
				hud.banner(sim.spec(h.kind).text, UiKit.BONE)
			else:
				view.paint()
			Sfx.play("tap")
		else:
			view.show_range(h.kind, h.from)
			hud.banner("%s cấp %d" % [sim.spec(h.kind).name, h.level], UiKit.BONE)
			get_tree().create_timer(1.4).timeout.connect(func() -> void:
				if _hold.is_empty():
					view.show_range("", -1))
		return
	var pad := _target()
	var over_panel := hud.panel_rect.has_point(point)
	_cancel()
	if h.card >= 0:
		if not over_panel:
			_buy(h.card, pad)
	elif over_panel:
		sim.sell(h.from)
	elif pad >= 0 and pad != h.from:
		if not sim.move(h.from, pad):
			_deny()


func _buy(card: int, pad: int) -> void:
	if pad < 0:
		return
	if not _steps.is_empty() and _steps[0] == "merge" and sim.fits(sim.shop[card], 1, pad) != "merge":
		_deny()
		return
	if sim.iron < sim.price(sim.shop[card]):
		_poor()
	elif not sim.buy(card, pad):
		_deny()


func _poor() -> void:
	hud.poor()
	_deny()


func _unpick() -> void:
	_picked = -1
	hud.held_card = -1
	view.paint()


func _cancel() -> void:
	_hold = {}
	_finger = -1
	hud.selling = -1
	view.drop()
	if _picked < 0:
		hud.held_card = -1
	if _steps.size() > 1:
		_teach()
	else:
		view.paint()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if sim and hud and not _ended and _bot == null:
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
	_cancel()
	_drop_aim()
	var body: Array[Control] = [BattleHud.goal_row("Ném ngã %d lính (đã ngã %d)" % [sim.level.fling_goal, sim.felled], sim.felled >= int(sim.level.fling_goal))]
	for o: Array in [["sound", "Âm thanh", "sound"], ["music", "Nhạc nền", "music"], ["vibrate", "Rung", "shake"]]:
		body.append(UiKit.switch_row(o[0], o[1], func() -> bool: return Progress.get(o[2]), func() -> void:
			Progress.set(o[2], not Progress.get(o[2]))
			Progress.save()
			Sfx.refresh_music()))
	hud.modal("TẠM DỪNG", UiKit.BONE, body, [
		["Tiếp tục", resume, true, "play"],
		["Chơi lại", restart, false, "restart"],
		["Về sảnh", _to_menu, false, "home"]])


func resume() -> void:
	_paused = false
	hud.close_modal()
	if sim.phase == Sim.Phase.CARDS:
		_cards_in = 0.0
		hud.show_cards(sim.cards, sim.data.cards)
	else:
		_resume = 1.5


func restart() -> void:
	get_tree().change_scene_to_file(SELF)


func _to_menu() -> void:
	Progress.open_screen = "home"
	get_tree().change_scene_to_file(MENU)


func _next() -> void:
	current += 1
	restart()


func _finish() -> void:
	_ended = true
	_cancel()
	_drop_aim()
	hud.hide_card()
	var won := sim.phase == Sim.Phase.WON
	var stars := sim.stars()
	if won and _bot == null:
		Progress.mark_seen("siege_won_%d" % current)
	await get_tree().create_timer(1.0).timeout
	Sfx.play("win" if won else "lose")
	var body: Array[Control] = [
		BattleHud.goal_row("Giữ được cổng" if won else "Giữ cổng qua %d đợt" % sim.wave_count(), stars[0]),
		BattleHud.goal_row("Cổng còn từ 70%% máu (còn %d%%)" % roundi(100.0 * sim.gate_hp / sim.gate_max), stars[1]),
		BattleHud.goal_row("Ném ngã %d lính (đã ngã %d)" % [sim.level.fling_goal, sim.felled], stars[2]),
		UiKit.center(UiKit.label("Hạ %d địch · ghép %d lần · cú ném to nhất ngã %d" % [sim.kills, sim.merges, sim.best_chain], 36, UiKit.MUTED))]
	if won and current == COUNT:
		body.append(UiKit.center(UiKit.label("Hết 3 màn thử. Bạn thấy vui không?", 40, UiKit.TEAL, true)))
	var buttons := []
	if won and current < COUNT:
		buttons.append(["Màn tiếp theo", _next, true, "play"])
	buttons.append(["Chơi lại", restart, not won, "restart"])
	buttons.append(["Về sảnh", _to_menu, false, "home"])
	hud.modal("GIỮ ĐƯỢC CỔNG!" if won else "CỔNG ĐÃ VỠ", UiKit.AMBER if won else UiKit.RED, body, buttons, "bg_win" if won else "bg_lose")
	if _bot:
		await get_tree().create_timer(1.0).timeout
		await _shot("ket_thuc")
		print("xong: ", "thang" if won else "thua")
		get_tree().quit()


func _bot_card() -> void:
	await get_tree().create_timer(0.6).timeout
	await _shot("the_%d" % sim.wave)
	_pick(0)


func _shot(id: String) -> void:
	var dir := BattleDemo.arg("shots")
	if dir == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/s%d_%s.png" % [dir, current, id])
