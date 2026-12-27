extends SceneTree
## Luong tran, danh tiep, nhan doi thuong, cu ket va cac cho ket cua Bua Xich.
##   godot --headless --path . -s tests/test_trandanh.gd [-- --part=map|sim|flow]

const Sim := preload("res://game/flail/flail_sim.gd")
const Maps := preload("res://game/flail/maps.gd")
const Land := preload("res://game/flail/land.gd")
const FLAIL := "res://game/flail/flail.tscn"
var failed := 0
var passed := 0
var Campaign: GDScript
var Meta: GDScript
var Ads: GDScript
var Flail: GDScript
var p: Node


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("HONG: ", what)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	p = root.get_node("Progress")
	p.keep = false
	p.sound = false
	p.music = false
	Campaign = load("res://game/flail/campaign.gd")
	Meta = load("res://game/flail/meta.gd")
	Ads = load("res://game/core/ads.gd")
	Flail = load("res://game/flail/flail.gd")
	var part := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = a.get_slice("=", 1)
	if part in ["", "map"]:
		_maps()
	if part in ["", "sim"]:
		_rules()
	if part in ["", "flow"]:
		await _flow()
	print("%d dat, %d hong" % [passed, failed])
	quit(1 if failed else 0)


## Moi ban do: cong, dich, cua, chot linh, thung no deu di toi duoc tu cho dung dau.
func _maps() -> void:
	var list := {}
	for n in range(1, 31):
		list["man %d" % n] = Campaign.level(n)
	for id: String in Maps.PARTS:
		for flip: String in ["", "'"]:
			for r in 6:
				list["khuc %s%s vung %d" % [id, flip, r]] = {"id": r * 5 + 1, "road": {"task": "march", "parts": [id + flip]}, "land": Campaign.levels()[r * 5].get("land", {})}
	for id: String in Maps.YARDS:
		for r in 6:
			list["san %s vung %d" % [id, r]] = {"id": 0, "region": r, "yard": id, "land": Campaign.levels()[r * 5].get("land", {})}
	for name: String in list:
		var plan := Maps.build(list[name])
		var land := Land.new(list[name].get("land", {}), plan)
		var spots := []
		for k: String in ["doors", "squads", "goals", "barrels"]:
			for o: Array in plan[k]: spots.append([k, o[0]])
		for at: Vector2 in plan.tops: spots.append(["cua tren", at])
		for k: String in ["gate", "keep", "lair"]:
			if plan.has(k) and (plan[k] as Vector2).is_finite(): spots.append([k, plan[k]])
		var lost := spots.filter(func(o: Array) -> bool: return land.code(land.cell(o[1])) != 0 or land.steps(plan.start, o[1]) >= 9999)
		ok(lost.is_empty(), "%s: khong toi duoc %s" % [name, lost])


func bare(n: int, kit := {}) -> Sim:
	var s := Sim.new(Campaign.level(n), 1, kit)
	s._queue.clear()
	s._backup.clear()
	s.foes.clear()
	s.barrels.clear()
	return s


func _rules() -> void:
	# dut xich luc bua dang o tren dau tuong: van nhat lai duoc
	for n: int in [1, 9, 26]:
		var s := bare(n)
		s._queue.append({"t": 1e9, "type": "foot", "side": "top"}); s._clock = -1e9
		for k in 12:
			s.safe = 9.0
			var b := s.balls[0]
			b.at = s.an + Vector2.from_angle(k * TAU / 12) * b.len; b.vel = Vector2.from_angle(k) * 6.0
			s._cut(b, Sim.Foe.new())
			for i in 60 * 12:
				if not b.loose: break
				s.want = s.an + (s.land.toward(s.an, b.at) - s.an).limit_length(1.0); s.step()
			ok(not b.loose, "man %d huong %d: bua dut xich nhat lai duoc" % [n, k])
	# lua chi len khi khong con linh dung sat
	var s := bare(1); var g := s.goals[0]
	s.an = g.at + Vector2(0, 1.0); s.want = s.an; s._backup.clear()
	var f := s.add("foot"); f.at = g.at + Vector2(0.5, 0); f.frost = 99.0; f.doing = Sim.Do.WALK
	for i in 120: s.want = s.an; s.safe = 1.0; f.at = g.at + Vector2(0.5, 0); f.hp = 30.0; s.balls[0].vel = Vector2.ZERO; s.step()
	ok(g.heat < 0.05, "con linh sat dai thi lua khong len (%.2f)" % g.heat)
	s.foes.clear()
	for i in 300: s.want = s.an; s.step()
	ok(g.done, "het linh thi lua chay va cong mo")
	# trum chang sau khong bi danh qua cong
	s = Sim.new(Campaign.level(5), 1)
	for i in 3: s._station(i)
	var big := s.boss(); s._damage(big, 500.0, Vector2.ZERO, 0.0)
	ok(big.hp == big.max_hp and big.doing == Sim.Do.POST, "trum con sau cong thi chua danh duoc")
	# linh khong co duong tu ve cho di duoc
	s = Sim.new(Campaign.level(3), 1); s._queue.clear(); s.safe = 999.0
	f = s.add("foot"); f.doing = Sim.Do.WALK; f.at = Vector2(-6.0, 3.8)
	s.an = s.land.plan.start; s.want = s.an
	for i in 60 * 8: s.safe = 9.0; s.mercy = 9.0; s.step()
	ok(not is_instance_valid(f) or f.dead or s.land.steps(f.at, s.an) < 9999, "linh roi vao cho kin van ve lai san")
	# danh tiep: co khoang an toan that, bua ve tay, trum khung lai, vat phai giu duoc yen
	for n: int in [3, 10, 15, 24, 29]:
		s = Sim.new(Campaign.level(n), 2)
		var o := s.ward()
		for i in 12: s.add("foot").at = s.an + Vector2.from_angle(i) * 1.2
		s.balls[0].loose = true; s.life = 1; s.safe = 0.0; s._hurt_an(null, 50)
		if s.phase != Sim.Phase.LOST: s.safe = 0.0; s._hurt_an(null, 50)
		ok(s.phase == Sim.Phase.LOST, "man %d guc" % n)
		s.settle(); s.settle(); s.rise()
		var had := s.life
		for i in 170: s.step()
		ok(s.phase != Sim.Phase.LOST and s.life >= had and not s.balls[0].loose, "man %d: dung day xong ba giay khong mat mau (%d, %d)" % [n, had, s.life])
		ok(o == null or o.hp >= o.max_hp * 0.5, "man %d: vat phai giu duoc yen" % n)
	# tran xong thi khong ai chet them, trum khong nga sau khi An guc
	s = Sim.new(Campaign.level(5), 1); big = s.add("captain"); big.doing = Sim.Do.WALK; big.hp = 1.0; big.at = s.an + Vector2(0, -3)
	s.life = 1; s.safe = 0.0; s._hurt_an(null, 50); s._damage(big, 50.0, Vector2.ZERO, 0.0)
	ok(s.phase == Sim.Phase.LOST and not big.dead, "An guc roi thi trum khong nga nua")
	# ten cuoi cung bao mot lan
	s = Sim.new(Campaign.level(3), 1); s._queue.clear(); s.foes.clear(); s.wave = s.wave_count() - 1
	var a := s.add("foot"); var b2 := s.add("foot"); s.events.clear()
	s._damage(a, 999.0, Vector2.ZERO, 0.0); ok(not s.events.any(func(e: Dictionary) -> bool: return e.name == "last"), "con mot ten thi chua phai cu ket")
	s._damage(b2, 999.0, Vector2.ZERO, 0.0); ok(s.events.filter(func(e: Dictionary) -> bool: return e.name == "last").size() == 1, "ten cuoi cung thi bao cu ket")
	_walls()


## Keo tay sat tuong: ep vao roi keo nguoc lai la di duoc ngay, keo cheo thi truot doc tuong, khong xuyen, bua van quay.
func _walls() -> void:
	for n: int in [1, 6, 11, 13, 17, 23, 27]:
		var late := 0.0
		var lost := false
		for k in 24:
			var s := bare(n)
			s._queue.append({"t": 1e9, "type": "foot", "side": "top"}); s._clock = -1e9
			s.land.gust = Vector2.ZERO
			var dir := Vector2.from_angle(k * TAU / 24.0)
			for t in 180:
				s.safe = 9.0
				if t < 150: s.drag(dir * 0.1)
				s.step()
				lost = lost or s.land.keep(s.an, 0.2).distance_to(s.an) > 0.01
			var from := s.an
			var gone := 0.0
			while (from - s.an).dot(dir) < 0.1 and gone < 4.0:
				s.safe = 9.0; s.drag(-dir * 0.1); s.step(); gone += 0.1
			late = maxf(late, gone)
		ok(late <= 1.25, "man %d: ep tuong roi keo nguoc la di ngay (tre %.1f)" % [n, late])
		ok(not lost, "man %d: khong lun vao tuong" % n)
	var s := bare(3)                     # san giu lo: ep mep phai, keo cheo len
	s._queue.append({"t": 1e9, "type": "foot", "side": "top"}); s._clock = -1e9
	for t in 120: s.safe = 9.0; s.drag(Vector2(0.1, 0)); s.step()
	var low := s.an.y
	for t in 30: s.safe = 9.0; s.drag(Vector2(0.1, -0.05)); s.step()
	ok(absf(s.an.y - low) > 1.2, "keo cheo vao tuong van truot doc tuong (%.2f)" % absf(s.an.y - low))
	var fast := 0.0
	for t in 240:
		s.safe = 9.0; s.drag(Vector2.from_angle(t * TAU / 40.0) * 0.12); s.step()
		if t > 120: fast += s.balls[0].vel.length() / 119.0
	ok(fast > 9.0, "ve vong sat tuong bua van quay nhanh (%.1f)" % fast)


# --- canh that
func wait(n: int) -> void:
	for i in n: await process_frame


func enter(n: int, mode := "", take := [], hard := false) -> Node:
	Flail.current = n
	Flail.mode = mode
	Flail.hard = hard
	Flail.take = take
	change_scene_to_file(FLAIL)
	await wait(6)
	var g := current_scene
	for i in 20:
		if g.story: g.story._end()
	await wait(3)
	g.hud.guide = 0.0
	return g


func till(cond: Callable, seconds := 6.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while not cond.call() and Time.get_ticks_msec() < end: await process_frame
	return cond.call()


func die(g: Node) -> void:
	g._resume = 0.0
	g.sim.kit.erase("dodge")
	g.sim.life = 1; g.sim.safe = 0.0; g.sim.shield = false; g.sim._hurt_an(null, 50); g._flush()


func press(g: Node, text: String) -> bool:
	for b: Node in g.hud._modal.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with(text):
			b.pressed.emit()
			return true
	return false


func fresh() -> void:
	p.war = {"stars": {}, "up": {}, "weapon": "hammer", "best": 0, "seen": []}; p.iron = 0; Meta.w()
	for i in 30: p.war.stars[str(i + 1)] = 1


func _flow() -> void:
	fresh()
	# danh tiep bang quang cao
	for t: Array in [[1, "", false], [2, "", true], [12, "", true], [0, "", true], [0, "daily", true], [0, "hunt", true]]:
		fresh()
		var g := await enter(t[0], t[1])
		die(g)
		ok(Engine.time_scale < 1.0 or g._slow > 0.0, "An guc thi thoi gian cham lai %s" % [t])
		await till(func() -> bool: return g.hud._modal != null)
		ok(g._asking == t[2] and g._paid != t[2], "hoi danh tiep dung cho %s" % [t])
		if not t[2]: continue
		ok(is_equal_approx(Engine.time_scale, 1.0), "bang hien thi thoi gian da ve nhu cu")
		var had: int = Ads.left("rise")
		ok(press(g, "Đứng dậy"), "co nut xem quang cao")
		await wait(2)
		ok(g.sim.phase == Sim.Phase.PLAY and g.sim.life >= mini(300, g.sim.life_max) and Ads.left("rise") == had - 1 and g.hud._modal == null, "xem xong thi dung day %s" % [t])
		ok(await till(func() -> bool: return g.view.me.down == 0.0), "An dung thang lai")
		die(g)
		await till(func() -> bool: return g.hud._modal != null)
		ok(g._paid and not g._asking, "lan guc thu hai thi vao ket qua %s" % [t])
	# het luot va het tien: khong hoi; co goi bo quang cao: chu khac
	fresh(); p.war.ads = {"day": Meta.today(), "seen": {"rise": 99}}
	var g := await enter(7); die(g); await till(func() -> bool: return g.hud._modal != null); ok(g._paid, "het luot va thieu Pha Le thi vao thang ket qua")
	fresh(); p.war.gems = 20; p.war.ads = {"day": Meta.today(), "seen": {"rise": 99}}
	g = await enter(7); die(g); await till(func() -> bool: return g.hud._modal != null)
	ok(g._asking and not g.hud._modal.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "Đứng dậy"), "het luot thi khong hien nut quang cao")
	ok(press(g, "Đứng dậy: 15") and int(p.war.gems) == 5 and g.sim.phase == Sim.Phase.PLAY, "tra Pha Le thi dung day")
	g._rise(); ok(int(p.war.gems) == 5, "bam lan nua khong mat them Pha Le")
	fresh(); p.war.orders = [{"sku": "noads", "state": "given", "id": "x"}]
	g = await enter(7); die(g); await till(func() -> bool: return g.hud._modal != null); ok(press(g, "Đứng dậy"), "co goi bo quang cao thi dung day mien phi")
	# nut quay lai cua may
	fresh(); Flail.current = 1; Flail.mode = ""; p.war.stars = {}; change_scene_to_file(FLAIL); await wait(6); g = current_scene
	ok(g.story != null, "man 1 co truyen"); g.back(); await wait(3); ok(g.story == null and not g._paused, "dang truyen: nut lui bo qua truyen")
	fresh(); g = await enter(7)
	g.back(); ok(g._paused and g.hud._modal != null, "dang danh: nut lui thi tam dung"); g.back(); ok(not g._paused and g.hud._modal == null, "nut lui lan nua thi choi tiep")
	g._resume = 0.0
	g.sim.goals[0].done = true; g.sim.safe = 99.0
	await till(func() -> bool: return g.sim.phase == Sim.Phase.CARDS)
	g.back(); ok(g._paused, "sap chon the: nut lui thi tam dung"); await create_timer(1.0).timeout; g.back(); await wait(2)
	ok(g.hud._modal != null and g.sim.phase == Sim.Phase.CARDS, "choi tiep thi bang the hien lai"); g._pick(0); g._pick(0); await wait(2); ok(g.sim.wave == 1 and g.sim.phase == Sim.Phase.PLAY, "bam hai lan vao the chi lay mot")
	die(g); await till(func() -> bool: return g.hud._modal != null); ok(g._asking, "dang hoi danh tiep")
	var xp := int(p.war.xp); g.back(); g.back(); ok(g._paid and int(p.war.xp) > xp or g._left, "nut lui o bang danh tiep thi ve ket qua")
	await wait(4); ok(is_equal_approx(Engine.time_scale, 1.0), "roi tran thi thoi gian binh thuong")
	# thang: bam lien tuc khong nhay hai man, thuong cong mot lan, nhan doi dung mot lan
	fresh(); p.war.seen = ["after_7"]; g = await enter(7)
	var iron: int = p.iron
	g.sim.iron = 50; g.sim.phase = Sim.Phase.WON; g._finish(); g._finish()
	await till(func() -> bool: return g.hud._modal != null)
	var pay: int = p.iron - iron
	g._result(true); ok(p.iron - iron == pay and int(Meta.carry.iron) == pay, "thuong chi cong mot lan (%d)" % pay)
	var b: Button = g.hud._modal.find_child("Double", true, false)
	ok(b != null, "co nut nhan doi")
	b.pressed.emit(); b.pressed.emit(); await wait(2); b.pressed.emit(); await wait(2)
	ok(p.iron - iron == pay * 2 and int(Meta.carry.iron) == pay * 2 and Ads.left("double") == Ads.PLACES.double - 1, "nhan doi dung mot lan (%d)" % (p.iron - iron))
	g._next(); g._next(); await wait(4); ok(Flail.current == 8, "bam hai lan Man tiep theo chi sang mot man (%d)" % Flail.current)
	# do mang theo khong dung thi tra lai
	fresh(); p.war.bag = {"potion": 1, "keg": 1}; g = await enter(7, "", ["potion", "keg"])
	ok(Meta.stock("potion") == 0 and int(g.sim.kit.revive) == 1, "mang thuoc vao tran"); g._to_menu(); await wait(3)
	ok(Meta.stock("potion") == 1 and Meta.stock("keg") == 1, "roi tran khi chua danh thi tra lai do")
	fresh(); p.war.bag = {"potion": 1, "keg": 1}; g = await enter(7, "", ["potion", "keg"]); g.sim.kills = 5
	die(g); await wait(2); ok(g.sim.phase == Sim.Phase.PLAY, "thuoc cuu mot lan"); g._to_menu(); await wait(3)
	ok(Meta.stock("potion") == 0 and Meta.stock("keg") == 0, "dung roi thi khong tra lai")
	# cu ket: trum nga thi cham roi ve nhu cu, va thang
	fresh(); p.war.seen = ["after_5"]; g = await enter(5)
	g.sim.foes.clear(); g.sim.wave = 2; for o: Variant in g.sim.goals: o.done = true
	var big: Variant = g.sim.add("captain"); big.doing = Sim.Do.WALK; big.at = g.sim.an + Vector2(0, -3); g.sim.safe = 99.0; g._flush()
	g.sim._damage(big, 99999.0, Vector2.ZERO, 0.0); g._flush(); await wait(2)
	ok(Engine.time_scale < 0.3, "trum nga thi thoi gian cham han (%.2f)" % Engine.time_scale)
	ok(root.get_node("Sfx")._duck, "cu ket thi nhac nho lai")
	await till(func() -> bool: return g.hud._modal != null)
	ok(g._paid and is_equal_approx(Engine.time_scale, 1.0), "roi ve nhu cu va hien bang thang")
	await wait(2); ok(not root.get_node("Sfx")._duck, "hien bang thi nhac tro lai")
	# roi canh giua luc cham
	fresh(); g = await enter(7); die(g); await wait(2); g._left = false; g._to_menu(); await wait(4)
	ok(is_equal_approx(Engine.time_scale, 1.0), "roi canh giua luc cham thi thoi gian van dung"); ok(not root.get_node("Sfx")._duck, "roi canh giua luc cham thi nhac tro lai"); await create_timer(2.0).timeout
	# may yeu: 20 khung mot giay van chay dung toc do
	Flail.current = 1
