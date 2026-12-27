extends Node3D
## Che do BUA XICH: noi ngon tay, luat (flail_sim) va hinh (flail_view, flail_hud).

const Sim := preload("res://game/flail/flail_sim.gd")
const View := preload("res://game/flail/flail_view.gd")
const Hud := preload("res://game/flail/flail_hud.gd")
const Campaign := preload("res://game/flail/campaign.gd")
const Meta := preload("res://game/flail/meta.gd")
const Modes := preload("res://game/flail/modes.gd")
const Gfx := preload("res://game/flail/gfx.gd")
const SELF := "res://game/flail/flail.tscn"
const MENU := "res://game/menu/menu.tscn"
const REACH := 1.15                      ## An di xa hon ngon tay chung nay lan, de vong tay nho cung du

## Loi nhac khi gap lan dau
const FIRST := {
	"runner": "Lính nhanh: yếu nhưng chạy tới rất lẹ.",
	"armored": "Lính giáp: xoay búa thật nhanh mới vỡ.",
	"siege": "Thú công thành: thấy vệt đỏ thì né sang bên.",
	"support": "Lính trống làm cả đám chạy nhanh: hạ nó trước.",
	"breaker": "Lính phá xích: búa chậm là nó cưa xích ngay.",
	"slinger": "Lính ném đá: chạy khỏi vòng tròn đỏ, rồi áp sát nó.",
	"lancer": "Lính húc: thấy vệt đỏ thì né sang bên.",
	"bomber": "Lính ôm thùng: đập nó văng vào đồng bọn.",
	"stoker": "Lính ném than: chạy khỏi vòng tròn đỏ.",
	"captain": "Né cú húc. Nó đâm tường sẽ choáng, lúc đó đập.",
	"bronze": "Ba lớp giáp: búa thật nhanh hoặc thùng nổ mới vỡ.",
	"warden": "Đập nhẹ thì nó giành búa. Kéo ngược ra xa để giật lại.",
	"shatter": "Nó xoay rìu thì tránh xa. Xoay xong mới đập.",
	"overseer": "Đừng đứng yên dưới mưa than.",
	"fortress": "Đợi nó giậm hoặc húc xong rồi hãy đập.",
}

static var current := 1                  ## 0 = vo tan
static var mode := ""                    ## "daily" thu thach ngay, "hunt" san trum; rong = chien dich hoac vo tan
static var hard := false                 ## che do Kho, chi cho chien dich
static var take: Array = []              ## do dung mot lan da chon o bang truoc tran

var story: StoryView
var sim: Sim
var view: View
var hud: Hud
var _acc := 0.0
var _stop := 0.0                         ## khung lai mot nhip, chi cho don lon va hiem
var _dip := 0.0                          ## cham lai mot thoang khi dap vo giap hay trung trum
var _dip_gap := 0.0
var _pending := Vector2.ZERO             ## quang ngon tay da di ma luat chua nhan
var _lag := 0.0                          ## quang do di trong bao lau
var _heavy := 0.0
var _slow := 0.0                         ## cham lai sau cu ket lieu trum
var _paused := false
var _resume := 0.0
var _cards_in := 0.0
var _ended := false
var _risen := false                      ## da tra Pha Le de danh tiep trong tran nay
var _finger := -1
var _scale := Vector2.ONE
var _land := ""                          ## vung vua sang, cho hien cung so dot
var _taught := 0.0                       ## da xoay duoc bao nhieu trong luc hoc
var _bot: Script
var _shots: PackedFloat64Array = []


func _ready() -> void:
	var demo := OS.is_debug_build() and BattleDemo.wanted()
	if demo:
		_bot = load("res://tests/flail_bot.gd")
		_shots = BattleDemo.arg("at", "").split_floats(",", false)
		Engine.time_scale = float(BattleDemo.arg("speed", "1"))
	if demo:
		current = int(BattleDemo.arg("level", "1"))
	var gear := Campaign.kit()
	var arm: String = BattleDemo.arg("arm", Campaign.weapon()) if demo else Campaign.weapon()
	gear.relics = Meta.worn()
	Meta.spend(take, gear)
	take = []
	if demo:
		gear.merge(Campaign.WEAPONS[arm], true)
	if mode == "daily":
		Modes.daily_kit(gear)
	var field: Dictionary = Campaign.level(current, hard) if current > 0 else Modes.daily_data() if mode == "daily" else Modes.hunt_data() if mode == "hunt" else Campaign.endless()
	sim = Sim.new(field, 0 if demo else randi() % 1000, gear)
	view = View.new()
	view.tones = Meta.tones()
	view.hero = Meta.Crew.hero()
	view.outfit = Meta.Crew.outfit()
	add_child(view)
	view.open(sim, Campaign.region(current) if current > 0 else int(sim.data.region), arm)
	Gfx.apply(get_viewport(), view.sun)
	hud = Hud.new()
	add_child(hud)
	hud.open(sim, view.sim)
	hud.pause_pressed.connect(pause)
	hud.card_picked.connect(_pick)
	get_viewport().size_changed.connect(_fit)
	_fit()
	Sfx.music("battle")
	_flush()
	view.tick(0.0, 0.0, false)
	hud.update(0.0)
	if not demo:
		await _tell("before_%d" % current)
	if not demo and current == 1 and Progress.war_stars(1) == 0:
		hud.guide = 1.0
	else:
		_begin()


func _begin() -> void:
	if mode != "":
		var twist: Array = Modes.TWISTS[Modes.daily()[0]]
		hud.banner("SĂN TRÙM" if mode == "hunt" else "THỬ THÁCH NGÀY\n" + String(twist[0]).to_upper())
		_note("Sáu trùm liên tiếp. Giữ máu cho trùm cuối!" if mode == "hunt" else twist[1] + ".", 5.0)
		return
	hud.banner("VÔ TẬN" if current == 0 else String(Campaign.MISSIONS[Campaign.mission(current)][0]).to_upper() + ("\nCHẾ ĐỘ KHÓ" if hard else ""))
	if current > 0:
		_note(sim.data.tip)


func _note(text: String, seconds := 4.5) -> void:
	hud.note = text
	hud.note_left = seconds


## Canh truyen, moi canh chi hien mot lan.
func _tell(id: String) -> void:
	var lines: Array = Campaign.story().get(id, [])
	if lines.is_empty() or Progress.war_seen(id):
		return
	story = StoryView.new()
	add_child(story)
	story.start(lines, 0, Campaign.REGIONS[Campaign.region(maxi(1, current))].bg)
	await story.finished
	story = null


func _fit() -> void:
	view.place_camera()
	_scale = view.per_pixel() * REACH


func _busy() -> bool:
	return _paused or _ended or story != null or _resume > 0.0 or sim.phase != Sim.Phase.PLAY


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
	_dip = maxf(0.0, _dip - delta)
	_dip_gap = maxf(0.0, _dip_gap - delta)
	if running:
		_lag += delta
		_ease_load(delta)
	else:
		_pending = Vector2.ZERO
		_lag = 0.0
	if _stop > 0.0:
		_stop -= delta
	elif running:
		_acc = minf(_acc + delta * (0.35 if _slow > 0.0 else 0.6 if _dip > 0.0 else 1.0), Sim.DT * 3.0)      # khung qua dai thi bo bot, khong tinh don lam khung sau cham them
		while _acc >= Sim.DT and not _busy() and _stop <= 0.0:
			_feed(minf(1.0, Sim.DT / _acc))
			_acc -= Sim.DT
			if _bot:
				_bot.act(sim, BattleDemo.arg("bot"))
			if hud.guide > 0.0:              # dang hoc: chi An va bua chay, linh cho
				_practice()
			else:
				sim.step()
			_flush()
	view.tick(delta, clampf(_acc / Sim.DT, 0.0, 1.0), running)
	if running and _finger >= 0:             # camera troi theo thi ngon tay dang dat cung keo An di them, do phai nhac tay nhieu lan
		sim.want += view.slid * 0.35
	var at := view.camera.unproject_position(view.an.position)
	duty_marks()
	hud.shy = move_toward(hud.shy, 1.0 if at.distance_to(hud.slam_at) < 210.0 else 0.0, delta * 5.0)
	hud.update(delta)
	if _bot and not _shots.is_empty() and sim.tick * Sim.DT >= _shots[0]:
		_shot("%05.1f" % _shots[0])
		_shots.remove_at(0)


## Thanh mau noi tren dau lo, xe va trai.
func duty_marks() -> void:
	hud.marks.clear()
	for o in sim.things:
		hud.marks.append([view.camera.unproject_position(view.spot(o.at, 2.9 if o.kind == "camp" else 2.4)), clampf(o.hp / o.max_hp, 0.0, 1.0), o.kind != "camp"])


## Chia deu quang ngon tay vua di cho tung nhip cua luat. Man hinh va luat khong chay cung nhip,
## don het vao mot nhip thi An luc vot luc khung.
func _feed(share: float) -> void:
	var by := _pending * share
	var time := _lag * share
	_pending -= by
	_lag -= time
	if by != Vector2.ZERO:
		sim.drag(by, minf(1.6, Sim.DT / maxf(time, 0.001)))


## May yeu: cu bon khung co mot khung cham thi ha do hoa mot nac (chu va nut giu nguyen).
func _ease_load(delta: float) -> void:
	_heavy = lerpf(_heavy, 1.0 if delta > 0.0215 else 0.0, 1.0 - exp(-0.8 * delta))
	if _heavy > 0.25 and not _bot and sim.tick > 60 and Gfx.lower():
		_heavy = -0.5
		Gfx.apply(get_viewport(), view.sun)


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
		_begin()
		Sfx.play("ready")


func _flush() -> void:
	for ev in sim.events.duplicate():
		view.react(ev)
		match ev.name:
			"smash":
				hud.bump()
				if ev.v >= Sim.SMASH:
					if ev.foe.boss:
						_soften(0.06)
					_buzz(12)
			"clang":
				_buzz(25)
			"blast":
				if ev.big:
					_soften(0.06)
					_buzz(45)
			"hurt":
				hud.hurt()
				_soften(0.06)
				_buzz(130)
			"tug_won":
				_stop = 0.08
				_buzz(90)
			"wave":
				if hud.guide <= 0.0 and sim.wave > 0:
					hud.banner(("CHẶNG %d" if sim.stage else "ĐỢT %d") % (sim.wave + 1) + ("" if _land == "" else "\n" + _land))
					_land = ""
					Sfx.play("wave")
					Sfx.music("battle")
			"harmed":
				_buzz(20)
			"kill":
				if sim.fury < 2.0 and sim.kills % 2 == 0:
					hud.fly("spark", view.camera.unproject_position(view.spot(ev.foe.at, 0.7)))
			"picked":
				hud.fly(ev.kind, view.camera.unproject_position(view.spot(ev.at, 0.5)))
			"moved":
				_land = String(Campaign.REGIONS[ev.region].name).to_upper()
			"woke":
				if ev.squad % 10 == 9 and sim.boss():
					_hail(sim.boss())
			"goal":
				_buzz(60)
			"spawn":
				if ev.foe.boss and ev.foe.doing != Sim.Do.POST:
					_hail(ev.foe)
				if _bot == null and FIRST.has(ev.foe.type) and not Progress.war_seen("foe_" + ev.foe.type):
					_note(FIRST[ev.foe.type], 5.0)
			"slam":
				_stop = 0.1
				_buzz(160)
			"snapped":
				_stop = 0.06
				_buzz(110)
			"pound", "plate":
				_buzz(60)
			"cards":
				_cards_in = 0.9
			"boss_down":
				_slow = 0.9
				_buzz(200)
			"won", "lost":
				_finish()
	sim.events.clear()


func _hail(big: Sim.Foe) -> void:
	hud.banner("TRÙM: " + String(view.sim.enemy_types[big.type].name).to_upper(), UiKit.RED)
	Sfx.music("boss")


## Nhan luc bang cach cham lai mot thoang, va cach nhau du xa: dap lien tuc khong thanh giat cuc.
func _soften(time: float) -> void:
	if _dip_gap <= 0.0:
		_dip = time
		_dip_gap = 1.2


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
		if event.pressed and hud.guide <= 0.0 and hud.on_slam(event.position):
			if not _busy():
				slam()
		elif event.pressed and _finger < 0:
			_finger = event.index
		elif not event.pressed and event.index == _finger:
			_finger = -1
	elif event is InputEventScreenDrag and event.index == _finger and not _busy():
		_pending += event.relative * _scale


func slam() -> void:
	if sim.slam():
		_flush()
	else:
		hud.refuse()
		Sfx.play("deny", 1.0, -8.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if sim and hud and not _ended and _bot == null:
			pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and not _ended:
		pause()


func pause() -> void:
	if _paused or _ended or story != null:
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
		["Rời trận", _to_menu, false, "home"]])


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
	Progress.open_screen = "chapter" if current > 0 else "modes"
	get_tree().change_scene_to_file(MENU)


## Con man ke de danh khong; o che do Kho thi vung ke phai mo Kho roi.
func _has_next() -> bool:
	return current > 0 and current < Campaign.COUNT and (not hard or Campaign.hard_open(Campaign.region(current + 1)))


func _next() -> void:
	current += 1
	restart()


func _forge() -> void:
	Progress.open_screen = "workshop"
	get_tree().change_scene_to_file(MENU)


func _finish() -> void:
	_ended = true
	var won := sim.phase == Sim.Phase.WON
	await get_tree().create_timer(1.1).timeout
	if not won and _can_rise():
		_offer_rise()
		return
	_result(won)


## Thua tu man 4 tro di thi duoc danh tiep mot lan, tra bang Pha Le.
func _can_rise() -> bool:
	return not _risen and _bot == null and mode == "" and (current == 0 or current >= 4)


func _offer_rise() -> void:
	var have := Meta.gems()
	var body: Array[Control] = [
		UiKit.center(UiKit.label("Đang ở đợt %d trên %d" % [sim.wave + 1, sim.wave_count()] if current > 0 else "Đang ở đợt %d" % (sim.wave + 1), 46, UiKit.BONE, true)),
		UiKit.center(UiKit.label("Đứng dậy với 300 máu và đánh tiếp tại đây." if sim.ward() == null else "Đứng dậy với 300 máu, thứ phải giữ được vá lại một nửa.", 38)),
		UiKit.center(UiKit.label("Bạn có %d Pha Lê" % have, 36, UiKit.TEAL if have >= Meta.RISE_COST else UiKit.RED, true))]
	var buttons := []
	if have >= Meta.RISE_COST:
		buttons.append(["Đứng dậy: %d Pha Lê" % Meta.RISE_COST, _rise, true, "play"])
	else:
		body.append(UiKit.center(UiKit.label("Đứng dậy cần %d Pha Lê. Làm nhiệm vụ ngày để kiếm thêm." % Meta.RISE_COST, 34, UiKit.MUTED)))
	buttons.append(["Thôi, kết thúc", _result.bind(false), have < Meta.RISE_COST, "close"])
	hud.modal("ĐÁNH TIẾP?", UiKit.AMBER, body, buttons)


func _rise() -> void:
	if _risen or not Meta.pay("gems", Meta.RISE_COST):
		return
	_risen = true
	Progress.save()
	_ended = false
	hud.close_modal()
	sim.rise()
	view.mend()
	_flush()
	Sfx.music("boss" if sim.foes.any(func(f: Sim.Foe) -> bool: return f.boss) else "battle")
	_resume = 1.5


func _result(won: bool) -> void:
	Sfx.play("win" if won else "lose")
	var got := Campaign.stars(sim) if current > 0 else 0
	var pay := sim.iron + (0 if won else sim.kills / 4)      # thua cung co chut Sat de nang cap
	var body: Array[Control] = []
	var buttons := []
	var extra := {"what": {}}
	if current > 0:
		var goal := Campaign.goal(sim)
		pay += Campaign.reward(current, Progress.war_stars(current, hard), got, hard)
		body = [
			BattleHud.goal_row("Thắng màn %d%s" % [current, " Khó" if hard else ""] if won else "Tới đợt %d trên %d" % [sim.wave + 1, sim.wave_count()], won),
			BattleHud.goal_row("Còn từ %d máu (còn %d)" % [Campaign.strong(sim.life_max), sim.life], won and sim.life >= Campaign.strong(sim.life_max)),
			BattleHud.goal_row(goal[1], won and goal[0])]
		if won and _has_next():
			buttons.append(["Màn tiếp theo", _next, true, "forward"])
		else:
			buttons.append(["Chơi lại", restart, true, "restart"])
	elif mode != "":
		extra = Modes.finish(mode, sim)
		body = [
			UiKit.center(UiKit.label("Hạ %d trên 6 trùm" % (sim.wave + int(won)) if mode == "hunt" else "Thắng thử thách!" if won else "Tới đợt %d trên %d" % [sim.wave + 1, sim.wave_count()], 62, UiKit.AMBER, true)),
			UiKit.center(UiKit.label(extra.note, 40, UiKit.TEAL, true))]
		buttons.append(["Chơi lại", restart, true, "restart"])
	else:
		var best := int(Progress.war.best)
		pay += sim.wave * 14
		body = [
			UiKit.center(UiKit.label("Tới đợt %d" % (sim.wave + 1), 76, UiKit.AMBER, true)),
			UiKit.center(UiKit.label("KỶ LỤC MỚI!" if sim.wave + 1 > best else "Kỷ lục: đợt %d" % best, 44, UiKit.TEAL if sim.wave + 1 > best else UiKit.MUTED, true))]
		buttons.append(["Chơi lại", restart, true, "restart"])
	var first := current > 0 and won and not hard and Progress.war_stars(current) == 0
	var level: int = Meta.road()[0]
	var had := Meta.relics()
	var plus := Meta.after(sim, current if mode == "" else -1, won, got, hard, sim.wave + int(won) if mode == "hunt" else 0)
	var folk := Meta.Crew.HEROES.keys().filter(func(id: String) -> bool: return Meta.Crew.has_hero(id))
	var dress := Meta.Crew.has_outfit("ember")
	if mode != "":
		Progress.iron += pay
		Progress.save()
		pay += int(extra.what.get("iron", 0))
		plus.gems += int(extra.what.get("gems", 0))
		plus.core += int(extra.what.get("core", 0))
	else:
		Progress.war_record(current, got if current > 0 else sim.wave + 1, pay, hard and current > 0)
	Meta.carry = {"iron": pay, "gems": plus.gems, "xp": plus.xp, "core": plus.core}
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	for o: Array in [["icon_iron", pay], ["relic/gem", plus.gems], ["shop/core", plus.core], ["relic/trophy", plus.xp]]:
		if o[1] > 0:
			row.add_child(UiKit.icon(o[0], 64))
			row.add_child(UiKit.label("+%d  " % o[1], 48, UiKit.AMBER, true))
	body.append(row)
	var news := []                       # moi mo khoa: [hinh, chu]
	for id: String in Meta.fresh(had):
		news.append(["relic/" + id, Meta.RELICS[id][0]])
	for id: String in Campaign.WEAPONS:
		if first and Campaign.WEAPONS[id].from == current and current > 0:
			news.append(["arm_" + id, Campaign.WEAPONS[id].name])
	for id: String in Meta.Crew.HEROES:
		if id not in folk and Meta.Crew.has_hero(id):
			news.append([Meta.picture("hero", id), "Nhân vật " + String(Meta.Crew.HEROES[id].name)])
	if not dress and Meta.Crew.has_outfit("ember"):
		news.append(["shop/bundle", "Áo Than hồng"])
	if first and current % 5 == 0:
		news.append(["shop/hard", "Chế độ Khó"])
	if first and current == Campaign.ENDLESS_FROM:
		news.append(["relic/trophy", "Vô tận"])
	if plus.tier > 0:
		news.append(["relic/dust", "Kỹ năng mới"])
	if Meta.road()[0] > level:
		news.append(["relic/chest", "Quà cấp %d" % Meta.road()[0]])
	if not news.is_empty():
		body.append(_news(news))
	if won and _bot == null:
		await _tell("after_%d" % current)
	hud.modal("THẮNG RỒI!" if won else _why() if current > 0 else "KẾT THÚC", UiKit.AMBER if won or current == 0 else UiKit.RED, body, buttons, "bg_win" if won else "bg_lose")
	var bar := HBoxContainer.new()       # nut phu nam chung mot hang cho gon
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 16)
	for o: Array in [["restart", "Chơi lại", restart], ["tools", "Xưởng", _forge], ["map" if current > 0 else "home", "Bản đồ" if current > 0 else "Chế độ", _to_menu]]:
		if o[0] == "restart" and not (won and _has_next()):
			continue
		var b := UiKit.button(o[1], o[2])
		b.add_theme_font_size_override("font_size", 40)
		b.custom_minimum_size = Vector2(0, 112)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.add_child(b)
	row.get_parent().add_child(bar)
	if _bot:
		await get_tree().create_timer(1.0).timeout
		await _shot("ket_thuc")
		print("xong: ", "thang" if won else "thua")
		get_tree().quit()


## Mot hang nho nhung thu vua mo khoa, de bang ket qua khong dai qua man hinh.
func _news(list: Array) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	var wide := minf(132.0, 760.0 / list.size() - 8.0)      # mo khoa nhieu thu cung luc thi thu nho cho khoi tran bang
	for o: Array in list:
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 2)
		var pic := UiKit.slot(o[0], wide)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(pic)
		var t := UiKit.center(UiKit.label(o[1], 30 if list.size() < 6 else 24, UiKit.TEAL, true))
		t.custom_minimum_size.x = minf(190.0, 760.0 / list.size() - 8.0)
		c.add_child(t)
		row.add_child(c)
	return row


func _why() -> String:
	if sim.life > 0:
		return "XE HỎNG RỒI" if sim.mission.type == "cart" else "KHÔNG GIỮ ĐƯỢC"
	return "HẾT MÁU RỒI"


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
