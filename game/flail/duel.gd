extends Node3D
## Dau truong: ghep tran, man VS, dau mot tran voi may, cong tru cup.

const Sim := preload("res://game/flail/flail_sim.gd")
const Duel := preload("res://game/flail/duel_sim.gd")
const View := preload("res://game/flail/duel_view.gd")
const Hud := preload("res://game/flail/duel_hud.gd")
const Ranks := preload("res://game/flail/ranks.gd")
const Campaign := preload("res://game/flail/campaign.gd")
const Meta := preload("res://game/flail/meta.gd")
const SELF := "res://game/flail/duel.tscn"
const MENU := "res://game/menu/menu.tscn"
const REACH := 1.15
const Gfx := preload("res://game/flail/gfx.gd")
const Veil := preload("res://game/core/veil.gd")

static var auto := ""                    ## chi de thu may: kieu choi thay cho ngon tay
static var fixed := -1                   ## chi de thu may: hat giong doi thu

var duel: Duel
var view: View
var hud: Hud
var foe: Dictionary
var going := false
var _bot := Duel.Bot.new()
var _mine: Duel.Bot
var _acc := 0.0
var _stop := 0.0
var _slow := 0.0
var _paused := false
var _resume := 0.0
var _finger := -1
var _scale := Vector2.ONE
var _pending := Vector2.ZERO
var _lag := 0.0


func _ready() -> void:
	foe = Ranks.foe(fixed)
	var kit := Campaign.kit()
	kit.relics = []                      # di vat danh cho linh, dau truong khong dung
	kit.cards = []
	duel = Duel.new(foe.yard, foe.region, kit, Ranks.kit_of(foe, kit), randi() % 1000)
	_bot.skill = foe.skill
	if auto != "":
		_mine = Duel.Bot.new()
		_mine.skill = float(auto)
		_mine.t = 0.4
	view = View.new()
	view.tones = Meta.tones()
	view.hero = Crew_hero()
	view.outfit = Meta.Crew.outfit()
	add_child(view)
	view.begin(duel, foe, Campaign.weapon())
	Gfx.apply(get_viewport(), view.sun)
	hud = Hud.new()
	add_child(hud)
	hud.start(duel, foe, view.sim, Hud.face_of(view.hero, view.outfit))
	hud.pause_pressed.connect(pause)
	get_viewport().size_changed.connect(_fit)
	_fit()
	view.tick(0.0, 0.0, false)
	hud.update(0.0)
	Sfx.music("menu")
	if not await hud.search(0.4 if auto != "" else randf_range(2.4, 5.2)):
		if is_inside_tree():
			_leave()
		return
	Sfx.play("ready")
	Sfx.music("battle")
	await hud.versus()
	_resume = 1.8
	going = true


func Crew_hero() -> String:
	return Meta.Crew.hero()


func _fit() -> void:
	view.place_camera()
	_scale = view.per_pixel() * REACH


func _busy() -> bool:
	return not going or _paused or _resume > 0.0 or duel.done


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	if _resume > 0.0 and not _paused:
		_resume -= delta
		hud.countdown(str(ceili(_resume / 0.6)) if _resume > 0.0 else "")
		if _resume <= 0.0 and duel.clock == 0.0:
			hud.banner("ĐẤU!")
			Sfx.play("wave")
	var running := not _busy()
	_slow = maxf(0.0, _slow - delta)
	if running:
		_lag += delta
	else:
		_pending = Vector2.ZERO
		_lag = 0.0
	if _stop > 0.0:
		_stop -= delta
	elif running:
		_acc += delta
		while _acc >= Sim.DT and not _busy() and _stop <= 0.0:
			_feed(minf(1.0, Sim.DT / _acc))
			_acc -= Sim.DT
			if _mine:
				_mine.act(duel, duel.a)
			_bot.act(duel, duel.b)
			_flush()                         # no cua may nam truoc nhip
			duel.step()
			_flush()
	view.tick(delta, clampf(_acc / Sim.DT, 0.0, 1.0), running)
	if running and _finger >= 0:
		duel.a.s.want += view.slid * 0.35
	var at := view.camera.unproject_position(view.an.position)
	hud.shy = move_toward(hud.shy, 1.0 if at.distance_to(hud.slam_at) < 210.0 else 0.0, delta * 5.0)
	hud.update(delta)


func _feed(share: float) -> void:
	var by := _pending * share
	var time := _lag * share
	_pending -= by
	_lag -= time
	if by != Vector2.ZERO:
		duel.a.s.drag(by, minf(1.6, Sim.DT / maxf(time, 0.001)))


func _flush() -> void:
	var list := duel.events.duplicate()
	duel.events.clear()
	for ev: Dictionary in list:
		view.react(ev)
		match ev.name:
			"ouch":
				hud.ouch(ev.mine)
				if ev.hard:
					_stop = 0.045
				_buzz(90 if ev.mine else 25)
			"clash":
				_buzz(20)
			"fury":
				_stop = 0.12
				if not ev.mine:
					hud.banner(String(foe.name).to_upper() + "\n" + String(Meta.Crew.HEROES[foe.hero].fury[0]), UiKit.RED)
			"closing":
				hud.banner("VÒNG LỬA KHÉP LẠI", UiKit.RED)
				Sfx.music("boss")
			"over":
				_finish(ev.won)


func _buzz(ms: int) -> void:
	if Progress.shake:
		Input.vibrate_handheld(ms)


func fury() -> void:
	if duel.fury(duel.a):
		_flush()
	else:
		hud.refuse()
		Sfx.play("deny", 1.0, -8.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and hud.on_slam(event.position):
			if not _busy():
				fury()
		elif event.pressed and _finger < 0:
			_finger = event.index
		elif not event.pressed and event.index == _finger:
			_finger = -1
	elif event is InputEventScreenDrag and event.index == _finger and not _busy():
		_pending += event.relative * _scale


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if auto == "":
			pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		pause()


func pause() -> void:
	if _paused or not going or duel.done:
		return
	_paused = true
	_finger = -1
	hud.countdown("")
	hud.modal("TẠM DỪNG", UiKit.BONE, [UiKit.center(UiKit.label("Rời trận bây giờ tính là thua.", 40))] as Array[Control], [
		["Tiếp tục", resume, true, "play"],
		["Bỏ cuộc", _quit, false, "home"]])


func resume() -> void:
	_paused = false
	hud.close_modal()
	_resume = 1.2


func _quit() -> void:
	Ranks.finish(false, foe)
	_leave()


func _leave() -> void:
	Progress.open_screen = "arena"
	Veil.go(MENU)


func _again() -> void:
	Veil.go(SELF)


func _finish(won: bool) -> void:
	_buzz(200)
	var was := Ranks.cups()
	var got := Ranks.finish(won, foe)
	(view.rival if won else view.me).topple()
	Meta.carry = {"iron": got.iron, "gems": got.gems, "core": got.core}
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree():
		return
	Sfx.play("win" if won else "lose")
	var r := Ranks.of(Ranks.cups())
	var body: Array[Control] = []
	var badge := UiKit.icon("arena/rank_%d" % r, 230)
	badge.pivot_offset = Vector2(400, 115)
	body.append(badge)
	body.append(UiKit.center(UiKit.label("LÊN HẠNG %s!" % String(Ranks.RANKS[r][0]).to_upper() if got.up >= 0 else "Hạng %s" % Ranks.RANKS[r][0], 50, Ranks.RANKS[r][2], true)))
	var n := UiKit.center(UiKit.label("", 46, UiKit.BONE, true))
	body.append(n)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(640, 40)
	var show := {"v": float(was)}
	bar.draw.connect(func() -> void:
		var w := bar.size.x
		bar.draw_style_box(UiKit.box(UiKit.INK, 18, 3, UiKit.IRON_LIGHT), Rect2(0, 0, w, 40))
		bar.draw_style_box(UiKit.box(Ranks.RANKS[Ranks.of(roundi(show.v))][2], 14), Rect2(5, 5, maxf(30.0, (w - 10) * Ranks.toward(roundi(show.v))), 30)))
	body.append(bar)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	for o: Array in [["icon_iron", got.iron], ["relic/gem", got.gems], ["shop/core", got.core]]:
		if o[1] > 0:
			row.add_child(UiKit.icon(o[0], 64))
			row.add_child(UiKit.label("+%d  " % o[1], 48, UiKit.AMBER, true))
	body.append(row)
	if int(Ranks.book().run) >= 2:
		body.append(UiKit.center(UiKit.label("Thắng liên tiếp %d trận" % int(Ranks.book().run), 38, UiKit.TEAL, true)))
	hud.modal("CHIẾN THẮNG!" if won else "THUA RỒI", UiKit.AMBER if won else UiKit.RED, body, [
		["Đấu trận nữa", _again, true, "play"],
		["Về đấu trường", _leave, false, "home"]], "bg_arena")
	var t := create_tween()
	t.tween_method(func(v: float) -> void:
		show.v = v
		n.text = "%d điểm  (%s%d)" % [roundi(v), "+" if got.cups >= 0 else "", got.cups]
		bar.queue_redraw(), float(was), float(Ranks.cups()), 0.9).set_delay(0.3)
	if auto != "":
		print("dau xong: ", "thang" if won else "thua", " sau %.0f giay" % duel.clock)
