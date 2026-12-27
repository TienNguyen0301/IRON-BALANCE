extends Node3D
## Che do BUA XICH: noi ngon tay, luat (flail_sim) va hinh (flail_view, flail_hud).

const Sim := preload("res://game/flail/flail_sim.gd")
const View := preload("res://game/flail/flail_view.gd")
const Hud := preload("res://game/flail/flail_hud.gd")
const SELF := "res://game/flail/flail.tscn"
const MENU := "res://game/menu/menu.tscn"
const REACH := 1.35                      ## An di xa hon ngon tay chung nay lan, de vong tay nho cung du

var sim: Sim
var view: View
var hud: Hud
var _acc := 0.0
var _stop := 0.0                         ## khung lai mot nhip khi dap manh
var _slow := 0.0                         ## cham lai sau cu ket lieu trum
var _paused := false
var _resume := 0.0
var _cards_in := 0.0
var _ended := false
var _finger := -1
var _scale := Vector2.ONE
var _taught := 0.0                       ## da xoay duoc bao nhieu trong luc hoc
var _bot: Script
var _shots: PackedFloat64Array = []


func _ready() -> void:
	var demo := OS.is_debug_build() and BattleDemo.wanted()
	if demo:
		_bot = load("res://tests/flail_bot.gd")
		_shots = BattleDemo.arg("at", "").split_floats(",", false)
		Engine.time_scale = float(BattleDemo.arg("speed", "1"))
	sim = Sim.new(GameData._read("res://data/flail.json"), 0 if demo else randi() % 1000)
	view = View.new()
	add_child(view)
	view.open(sim)
	hud = Hud.new()
	add_child(hud)
	hud.open(sim, view.sim)
	hud.pause_pressed.connect(pause)
	hud.card_picked.connect(_pick)
	get_viewport().size_changed.connect(_fit)
	_fit()
	if not demo:
		hud.guide = 1.0
	else:
		hud.banner("ĐỢT 1")
	Sfx.music("battle")
	_flush()
	view.tick(0.0, 0.0, false)
	hud.update(0.0)


func _fit() -> void:
	view.place_camera()
	_scale = view.per_pixel() * REACH


func _busy() -> bool:
	return _paused or _ended or _resume > 0.0 or sim.phase != Sim.Phase.PLAY


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	if _resume > 0.0:
		_resume -= delta
		hud.countdown(str(ceili(_resume / 0.5)) if _resume > 0.0 else "")
	if _cards_in > 0.0 and not _paused:
		_cards_in -= delta
		if _cards_in <= 0.0:
			hud.show_cards(sim.cards, sim.data.cards)
			if _bot:
				_bot_card()
	var running := not _busy()
	_slow = maxf(0.0, _slow - delta)
	if _stop > 0.0:
		_stop -= delta
	elif running:
		_acc += delta * (0.35 if _slow > 0.0 else 1.0)
		while _acc >= Sim.DT and not _busy() and _stop <= 0.0:
			_acc -= Sim.DT
			if _bot:
				_bot.act(sim, BattleDemo.arg("bot"))
			if hud.guide > 0.0:              # dang hoc: chi An va bua chay, linh cho
				_practice()
			else:
				sim.step()
			_flush()
	view.tick(delta, clampf(_acc / Sim.DT, 0.0, 1.0) if running else 0.0, running)
	hud.update(delta)
	if _bot and not _shots.is_empty() and sim.tick * Sim.DT >= _shots[0]:
		_shot("%05.1f" % _shots[0])
		_shots.remove_at(0)


## Quay bua du nhanh trong mot giay la hieu, linh moi ra.
func _practice() -> void:
	sim.events.clear()
	sim._move_an()
	for b in sim.balls:
		sim._swing(b)
	if sim.balls[0].vel.length() > 9.0:
		_taught += Sim.DT
	if _taught > 0.9:
		hud.guide = 0.0
		hud.banner("ĐỢT 1")
		Sfx.play("ready")


func _flush() -> void:
	for ev in sim.events.duplicate():
		view.react(ev)
		match ev.name:
			"smash":
				hud.bump()
				if ev.v >= Sim.SMASH:
					_stop = maxf(_stop, 0.035 if not ev.foe.boss else 0.06)
					_buzz(12)
			"clang":
				_buzz(25)
			"blast":
				if ev.big:
					_stop = maxf(_stop, 0.05)
					_buzz(45)
			"hurt":
				hud.hurt()
				_stop = 0.09
				_buzz(130)
			"tug_won":
				_stop = 0.08
				_buzz(90)
			"wave":
				if hud.guide <= 0.0 and sim.wave > 0:
					hud.banner("ĐỢT %d" % (sim.wave + 1) if sim.wave + 1 < sim.wave_count() else "TRÙM: CAI XÍCH", UiKit.AMBER if sim.wave + 1 < sim.wave_count() else UiKit.RED)
					Sfx.play("wave")
					if sim.wave + 1 == sim.wave_count():
						Sfx.music("boss")
			"spawn":
				_first(ev.foe.type)
			"cards":
				_cards_in = 0.9
			"boss_down":
				_slow = 0.9
				_buzz(200)
			"won", "lost":
				_finish()
	sim.events.clear()


## Lan dau gap mot loai dich moi thi nhac mot dong ngan.
func _first(type: String) -> void:
	var tip: String = {"armored": "LÍNH GIÁP\nquay thật nhanh mới vỡ", "siege": "THÚ CÔNG THÀNH\nđập liên tục!", "warden": "TRÙM: CAI XÍCH\nné cú húc rồi đập"}.get(type, "")
	if tip == "" or sim.taken.has("_" + type):
		return
	sim.taken["_" + type] = 1
	hud.banner(tip, UiKit.TEAL)


func _buzz(ms: int) -> void:
	if Progress.shake:
		Input.vibrate_handheld(ms)


func _pick(i: int) -> void:
	if _paused or sim.phase != Sim.Phase.CARDS or _cards_in > 0.0:
		return
	Sfx.play("card")
	if i >= 0:
		var c: Dictionary = sim.data.cards[sim.cards[i]]
		hud.close_modal()
		sim.pick(i)
		_flush()
		view.popup(c.name.to_upper() + "!", view.spot(sim.an, 2.6), BattleView.TEAL, 130)
	else:
		hud.close_modal()
		sim.pick(-1)
		_flush()


# --- ngon tay: cham dau cung duoc, An di theo do doi cua ngon tay
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger < 0:
			_finger = event.index
		elif not event.pressed and event.index == _finger:
			_finger = -1
	elif event is InputEventScreenDrag and event.index == _finger and not _busy():
		sim.drag(event.relative * _scale)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if sim and hud and not _ended and _bot == null:
			pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and not _ended:
		pause()


func pause() -> void:
	if _paused or _ended:
		return
	_paused = true
	_resume = 0.0
	_finger = -1
	hud.countdown("")
	var body: Array[Control] = []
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


func _finish() -> void:
	_ended = true
	var won := sim.phase == Sim.Phase.WON
	await get_tree().create_timer(1.1).timeout
	Sfx.play("win" if won else "lose")
	var body: Array[Control] = [
		BattleHud.goal_row("Hạ Cai Xích" if won else "Tới đợt %d trên %d" % [sim.wave + 1, sim.wave_count()], won),
		BattleHud.goal_row("Còn từ 3 tim (còn %d)" % sim.hearts, sim.hearts >= 3),
		BattleHud.goal_row("Hạ liên tiếp 30 tên (cao nhất %d)" % sim.best_combo, sim.best_combo >= 30),
		UiKit.center(UiKit.label("Hạ %d tên trong %d giây" % [sim.kills, sim.tick / 60], 38, UiKit.MUTED))]
	hud.modal("THẮNG RỒI!" if won else "AN GỤC MẤT RỒI", UiKit.AMBER if won else UiKit.RED, body, [
		["Chơi lại", restart, true, "restart"],
		["Về sảnh", _to_menu, false, "home"]], "bg_win" if won else "bg_lose")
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
	get_viewport().get_texture().get_image().save_png("%s/f_%s.png" % [dir, id])
