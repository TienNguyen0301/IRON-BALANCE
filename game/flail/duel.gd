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
const Ads := preload("res://game/core/ads.gd")
const Juice := preload("res://game/core/juice.gd")
const SLOW := 0.25                       ## luc ha guc thoi gian con mot phan tu
const SLOW_FOR := 1.0                    ## giay that
const SHOW_KO := 2.7                     ## sau cu ha guc bao lau (giay that) thi hien bang ket qua
const SHOW_TIME := 2.0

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
var _over := -1.0                        ## >= 0: da phan thang thua, dem giay that
var _shown := false                      ## bang ket qua da hien
var _left := false                       ## dang roi canh: bam them khong tinh nua
var _away := false                       ## app dang bi che, vao tran thi dung cho nguoi choi quay lai
var _was := 0                            ## diem truoc tran
var _got := {}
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
	if not await hud.search(0.4 if auto != "" else randf_range(1.6, 2.8)):
		if is_inside_tree():
			_leave()
		return
	Sfx.play("ready")
	Sfx.music("battle")
	await hud.versus()
	if not is_inside_tree():
		return
	_resume = 1.8
	going = true
	if _away:
		pause()


func Crew_hero() -> String:
	return Meta.Crew.hero()


func _fit() -> void:
	view.place_camera()
	_scale = view.per_pixel() * REACH


func _busy() -> bool:
	return not going or _paused or _resume > 0.0 or duel.done


func _process(delta: float) -> void:
	var real := minf(delta / maxf(Engine.time_scale, 0.01), 0.1)      # giao dien va dong ho ket tran chay theo gio that
	delta = minf(delta, 0.1)
	if _over >= 0.0:
		_finale(delta, real)
		return
	if _resume > 0.0 and not _paused:
		_resume -= delta
		hud.countdown(str(ceili(_resume / 0.6)) if _resume > 0.0 else "")
		if _resume <= 0.0 and duel.clock == 0.0:
			hud.banner("ĐẤU!")
			Sfx.play("wave")
	var running := not _busy()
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
			if not duel.done:
				duel.step()
				_flush()
	view.tick(delta, clampf(_acc / Sim.DT, 0.0, 1.0), running)
	if running and _finger >= 0:
		duel.a.s.want += view.slid * 0.35
	var at := view.camera.unproject_position(view.an.position)
	hud.shy = move_toward(hud.shy, 1.0 if at.distance_to(hud.slam_at) < 210.0 else 0.0, delta * 5.0)
	hud.update(delta)


## Sau cu cuoi: thoi gian cham lai roi tra ve, luat van chay phan da (bua, xich, nguoi bay), het canh thi hien ket qua.
func _finale(delta: float, real: float) -> void:
	_over += real
	Engine.time_scale = _speed()
	_acc += delta
	while _acc >= Sim.DT:
		_acc -= Sim.DT
		duel.step()
	view.tick(delta, clampf(_acc / Sim.DT, 0.0, 1.0), true)
	hud.update(real)
	if not _shown and _over >= (SHOW_TIME if duel.how == "time" else SHOW_KO):
		_result()


func _speed() -> float:
	if duel.how == "time" or _shown or _left:
		return 1.0
	if _over < 0.07:                     # khung lai mot thoang ngay luc bua cham
		return 0.04
	return lerpf(SLOW, 1.0, smoothstep(SLOW_FOR, SLOW_FOR + 0.4, _over))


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
				hud.warn(not ev.mine)
			"closing":
				hud.banner("VÒNG LỬA KHÉP LẠI", UiKit.RED)
				Sfx.music("boss")
			"over":
				_finish(ev.won)
				return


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
		elif event.pressed and _over > SLOW_FOR + 0.4 and not _shown:
			_result()                    # xem du roi thi cham de sang bang ket qua
		elif event.pressed and _finger < 0:
			_finger = event.index
		elif not event.pressed and event.index == _finger:
			_finger = -1
	elif event is InputEventScreenDrag and not _busy():
		if _finger < 0:                  # ngon tay da dat san tu luc dem nguoc hay tam dung: nhan luon, khong bat nhac len cham lai
			_finger = event.index
		if event.index == _finger:
			_pending += event.relative * _scale


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			if auto == "":
				_away = true
				Engine.time_scale = 1.0
				pause()
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED:
			_away = false
		NOTIFICATION_WM_GO_BACK_REQUEST:
			back()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Sfx.duck(false)


## Nut quay lai cua may: dang tim thi huy, dang danh thi tam dung, dang tam dung thi choi tiep, xem ket qua thi ve.
func back() -> void:
	if hud == null:
		return
	if hud.searching:
		hud.cancel()
	elif _shown:
		if not _asking:
			_leave()
	elif _paused:
		resume()
	else:
		pause()


func pause() -> void:
	if _paused or not going or duel.done:
		return
	_paused = true
	_finger = -1
	hud.countdown("")
	hud.modal("TẠM DỪNG", UiKit.BONE, [UiKit.center(UiKit.label("Rời trận sẽ tính là thua", 40))] as Array[Control], [
		["Tiếp tục", resume, true, "play"],
		["Bỏ cuộc", _quit, false, "home"]])


func resume() -> void:
	if not _paused or _left:
		return
	_paused = false
	hud.close_modal()
	_resume = 1.2


func _quit() -> void:
	if _left:
		return
	Ranks.finish(false, foe)
	_leave()


func _leave() -> void:
	if _left:
		return
	_left = true
	Engine.time_scale = 1.0
	Progress.open_screen = "arena"
	Veil.go(MENU)


func _again() -> void:
	if _left:
		return
	_left = true
	Engine.time_scale = 1.0
	Veil.go(SELF)


## Phan thang thua: ghi so ngay (thoat app giua canh ket cung khong mat), roi chieu canh ket.
func _finish(won: bool) -> void:
	_over = 0.0
	_stop = 0.0
	_acc = 0.0
	_finger = -1
	_was = Ranks.cups()
	_got = Ranks.finish(won, foe)
	Meta.carry = {"iron": _got.iron, "gems": _got.gems, "core": _got.core}
	hud.countdown("")
	if duel.how == "time":
		hud.knock("HẾT GIỜ!", UiKit.BONE, "Bạn còn %s máu, đối thủ còn %s" % [UiKit.num(ceili(duel.a.hp)), UiKit.num(ceili(duel.b.hp))])
		Sfx.play("ready")
		_buzz(60)
	else:
		hud.knock("CÙNG GỤC!" if duel.how == "both" else "HẠ GỤC!" if won else "BẠN ĐÃ GỤC!", UiKit.AMBER if won else UiKit.RED)
		Engine.time_scale = _speed()
		_buzz(220)
		Sfx.duck(true)
		Sfx.play("ko")
	if auto != "":
		print("dau xong: ", "thang" if won else "thua", " (", duel.how, ") sau %.0f giay" % duel.clock)


## Mot dong noi vi sao thang hay thua, bang so that.
func _why() -> String:
	if duel.how == "time":
		return "Hết giờ: bạn còn %s máu, đối thủ còn %s" % [UiKit.num(ceili(duel.a.hp)), UiKit.num(ceili(duel.b.hp))]
	if duel.how == "both":
		if is_equal_approx(duel._left.x, duel._left.y):
			return "Cùng gục, phần thắng thuộc về bạn"
		return "Cùng gục, trước cú cuối %s còn nhiều máu hơn" % ("bạn" if duel.won else "đối thủ")
	return "Bạn còn %s máu" % UiKit.num(ceili(duel.a.hp)) if duel.won else "Đối thủ còn %s máu" % UiKit.num(ceili(duel.b.hp))


var _asking := false                     ## dang xem quang cao giu diem


func _result() -> void:
	_shown = true
	Engine.time_scale = 1.0
	var won := duel.won
	Sfx.duck(false)
	Sfx.play("win" if won else "lose")
	Sfx.music("menu")
	hud.unknock()
	var from := Ranks.of(_was)
	var to := Ranks.of(Ranks.cups())
	var body: Array[Control] = []
	body.append(UiKit.outline(UiKit.center(UiKit.label(_why(), 36, UiKit.BONE))))
	var lost: int = _was - Ranks.cups()
	var keeps := not won and lost > 0 and Ads.left("shield") > 0
	var badge := UiKit.icon("arena/rank_%d" % from, (116 if keeps else 170) if get_viewport().get_visible_rect().size.y < 2100.0 else 230)      # them mot nut hoac may 9:16 thi huy hieu nho lai cho vua
	badge.resized.connect(func() -> void: badge.pivot_offset = badge.size * 0.5)
	body.append(badge)
	var head := UiKit.outline(UiKit.center(UiKit.label("Hạng %s" % Ranks.RANKS[from][0], 50, Ranks.RANKS[from][2], true)))
	body.append(head)
	var n := UiKit.outline(UiKit.center(UiKit.label("", 46, UiKit.BONE, true)))
	body.append(n)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(640, 40)
	var show := {"v": float(_was), "rank": from}
	bar.draw.connect(func() -> void:
		var w := bar.size.x
		bar.draw_style_box(UiKit.box(UiKit.INK, 18, 3, UiKit.IRON_LIGHT), Rect2(0, 0, w, 40))
		bar.draw_style_box(UiKit.box(Ranks.RANKS[Ranks.of(roundi(show.v))][2], 14), Rect2(5, 5, maxf(30.0, (w - 10) * Ranks.toward(roundi(show.v))), 30)))
	body.append(bar)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	for o: Array in [["icon_iron", _got.iron], ["relic/gem", _got.gems], ["shop/core", _got.core]]:
		if o[1] > 0:
			row.add_child(UiKit.icon(o[0], 64))
			row.add_child(UiKit.label("+%d  " % o[1], 48, UiKit.AMBER, true))
	body.append(row)
	if int(Ranks.book().run) >= 2:
		body.append(UiKit.center(UiKit.label("Chuỗi thắng: %d trận" % int(Ranks.book().run), 38, UiKit.AMBER, true)))
	# diem chay tu so cu sang so moi; qua moc hang thi doi huy hieu ngay luc do
	var count := func(v: float) -> void:
		show.v = v
		var by: int = Ranks.cups() - _was
		n.text = "%s điểm  (%s)" % [UiKit.num(roundi(v)), "%+d" % by if by != 0 else "không đổi"]
		var r := Ranks.of(roundi(v))
		if r != show.rank:
			var rise: bool = r > show.rank
			show.rank = r
			badge.texture = UiKit.tex("arena/rank_%d" % r)
			head.text = "LÊN HẠNG %s!" % String(Ranks.RANKS[r][0]).to_upper() if rise and r > from else "Hạng %s" % Ranks.RANKS[r][0] if r == from else "Xuống hạng %s" % Ranks.RANKS[r][0]
			head.add_theme_color_override("font_color", Ranks.RANKS[r][2])
			badge.scale = Vector2.ONE * (1.9 if rise else 0.6)
			badge.create_tween().tween_property(badge, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if rise and r > from:
				Juice.rays(badge, Ranks.RANKS[r][2].darkened(0.55))      # tia cong sang: de nguyen mau thi nuot mat chu
				Juice.burst(badge, badge.size * 0.5, "paper")
				Sfx.play("rankup")
				_buzz(80)
		bar.queue_redraw()
	count.call(float(_was))
	if keeps:
		var keep := UiKit.button("Giữ lại điểm" if Ads.free_pass() else "Xem quảng cáo giữ điểm", func() -> void: pass)
		keep.name = "Keep"
		keep.add_theme_font_size_override("font_size", 42)
		keep.pressed.connect(func() -> void:
			if _asking or _left:
				return
			_asking = true
			keep.disabled = true
			var ok: bool = await Ads.watch("shield")
			if not is_inside_tree():
				return
			_asking = false
			if not ok:
				keep.disabled = false
				return
			Ranks.give_back(lost)
			keep.queue_free()
			Sfx.play("heart")
			create_tween().tween_method(count, float(_was - lost), float(_was), 0.7))
		body.append(keep)
	hud.modal("CHIẾN THẮNG!" if won else "THẤT BẠI", UiKit.AMBER if won else UiKit.RED, body, [
		["Đấu tiếp", _again, true, "play"],
		["Về Đấu hạng", _leave, false, "home"]], "bg_arena")
	if won:
		Juice.burst(badge, badge.size * 0.5, "star")
	create_tween().tween_method(count, float(_was), float(Ranks.cups()), 0.9).set_delay(0.45)
