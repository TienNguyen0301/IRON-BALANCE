extends SceneTree
## Dau hang: mau ve 0 la thua ngay, canh ket, giu diem, luong man hinh. Chay: godot --headless --path . -s tests/test_dauhang.gd

const Duel := preload("res://game/flail/duel_sim.gd")
var Hud: GDScript                       ## nap sau, vi can cac autoload
var Ranks: GDScript
var Camp: GDScript
var Scene: GDScript
var P: Node
var good := 0
var bad := 0


func _initialize() -> void:
	run.call_deferred()


func ok(yes: bool, what: String) -> void:
	if yes:
		good += 1
	else:
		bad += 1
		print("HONG: ", what)


func fresh(cups := 500) -> void:
	P.war.duel = {"cups": cups, "top": cups, "paid": Ranks.of(cups)}
	P.war.hero = "an"
	P.war.outfit = ""
	P.war.ads = {}


func make(yard := "oval", more := {}, theirs := {}) -> Duel:
	var kit: Dictionary = Camp.kit()
	kit.relics = []
	kit.cards = []
	var f: Dictionary = Ranks.foe(5)
	f.hero = theirs.get("hero", "an")
	var yours: Dictionary = Ranks.kit_of(f, kit)
	kit.merge(more, true)
	yours.merge(theirs, true)
	return Duel.new(yard, 0, kit, yours, 3)


func overs(d: Duel) -> int:
	return d.events.filter(func(e: Dictionary) -> bool: return e.name == "over").size()


func run() -> void:
	P = root.get_node("Progress")
	P.keep = false
	P.sound = false
	P.music = false
	Ranks = load("res://game/flail/ranks.gd")
	Camp = load("res://game/flail/campaign.gd")
	Scene = load("res://game/flail/duel.gd")
	Hud = load("res://game/flail/duel_hud.gd")
	for i in range(1, 11):
		P.war.stars[str(i)] = 2
	P.war.heroes = ["linh", "thiet", "loi", "da"]
	fresh()
	rules()
	points()
	bots()
	await flow()
	print("%d dat, %d hong" % [good, bad])
	quit(1 if bad else 0)


func rules() -> void:
	# qua hoi mau khong cuu nguoi da het mau
	for side in 2:
		var d := make()
		var x: Duel.Fighter = [d.a, d.b][side]
		x.hp = 0.0
		d.orb = {"at": x.at, "kind": "heal", "age": 0.0}
		d.step()
		ok(d.done and x.hp == 0.0 and d.won == (side == 1) and d.how == "ko" and overs(d) == 1, "qua hoi mau cuu nguoi het mau, ben %d" % side)
	# ky nang dung day mot lan khong co tac dung trong dau hang
	for side in 2:
		var r := make("oval", {"revive": 1}, {"revive": 1})
		var x: Duel.Fighter = [r.a, r.b][side]
		x.hp = 10.0
		r._hurt(r.other(x), x, 500.0, Vector2.UP, true, true)
		r.step()
		ok(r.done and x.hp == 0.0 and r.won == (side == 1), "dung day cuu nguoi het mau, ben %d" % side)
	# biet danh: vua o ten, khong trung tren bang
	var seen := {}
	for q: Dictionary in Ranks.board("cups"):
		seen[q.name] = true
		if q.name.length() > 14:
			ok(false, "ten dai qua: " + q.name)
	ok(seen.size() == 100, "bang co ten trung: %d" % seen.size())
	# don no ha guc ngoai nhip: xong ngay trong fury(), khong cho nhip sau
	var d := make()
	d.a.s.fury = 1.0
	d.b.hp = 50.0
	d.a.s.an = d.b.at + Vector2(0, 1.2)
	ok(d.fury(d.a) and d.done and d.won and d.b.hp == 0.0 and overs(d) == 1, "don no ha guc ma chua xong tran")
	d.b.s.fury = 2.0
	ok(not d.fury(d.b), "xong tran van dung duoc no")
	# mau le duoi 1 thi coi la het
	d = make()
	d.b.hp = 42.4
	d._hurt(d.a, d.b, 42.0, Vector2.UP, true, true)
	d._judge()
	ok(d.done and d.b.hp == 0.0, "con 0,4 mau ma chua thua")
	# thanh mau: con mau thi phai thay vach, het mau thi trong
	ok(Hud.width(240.0, 0.4 / 3100.0, true) >= 8.0 and Hud.width(240.0, 0.0, false) == 0.0, "thanh mau trong khi con mau")
	# lua dot het mau
	d = make()
	d.clock = 60.0
	d.ring = Duel.TIGHT
	d.a.hp = 1.5
	d.orb = {"at": d.a.at, "kind": "heal", "age": 0.0}
	d.step()
	ok(d.done and not d.won and d.a.hp == 0.0, "lua dot het mau ma chua thua")
	# hai ben cung guc trong mot nhip: ai nhieu mau hon truoc do thi thang, bang nhau thi nguoi choi
	for o: Array in [[2.0, 1.2, true], [1.2, 2.0, false], [1.5, 1.5, true]]:
		d = make()
		d.b.full = d.a.full
		d.clock = 60.0
		d.ring = Duel.TIGHT
		d.a.hp = o[0]
		d.b.hp = o[1]
		d.step()
		ok(d.done and d.how == "both" and d.won == o[2], "cung guc %s: %s, thang %s" % [o, d.how, d.won])
	# het gio: so nao lon hon thi thang, bang nhau thi nguoi choi
	for o: Array in [[900.0, 901.0, false], [901.0, 900.0, true], [800.0, 800.0, true]]:
		d = make()
		d.clock = Duel.TIME - 0.001
		d.ring = 50.0
		d.a.hp = o[0]
		d.b.hp = o[1]
		d.a.fire = 0.0
		d.middle = d.a.at.lerp(d.b.at, 0.5)
		d.step()
		ok(d.done and d.how == "time" and d.won == o[2], "het gio %s: %s, thang %s" % [o, d.how, d.won])
	# sau cu ha guc: mau dung yen, nguoi thua van vang di, bua van chay, khong co them "over"
	d = make()
	d.b.hp = 10.0
	d.a.s.balls[0].at = d.b.at + Vector2(0, 0.9)
	d.a.s.balls[0].vel = Vector2(0, -20.0)
	d._attack(d.a, d.b)
	d._judge()
	var from := d.b.at
	var ball: Vector2 = d.a.s.balls[0].at
	var mine := d.a.hp
	var more := 0
	var far := 0.0
	for i in 240:
		d.step()
		more += overs(d)
		far = maxf(far, d.b.at.distance_to(from))
	ok(d.done and d.b.hp == 0.0 and d.a.hp == mine and more == 0, "sau cu ha guc mau con doi")
	ok(far > 1.2 and d.a.s.balls[0].at.distance_to(ball) > 0.5, "sau cu ha guc khong con chuyen dong: nguoi %.1f" % far)
	# nguoi thua khong nga dam vao tuong
	for yard: String in Ranks.YARDS:
		d = make(yard)
		var stuck := 0
		for i in 60:
			var p: Vector2 = d.land.keep(Vector2(randf_range(-6, 6), randf_range(d.land.top + 1.0, d.land.bottom - 1.0)))
			var w := d.open_way(p, Vector2.from_angle(randf() * TAU), 1.8)
			if d.land.keep(p + w * 1.8, 0.3).distance_to(p + w * 1.8) > 0.7:
				stuck += 1
		ok(stuck <= 3, "san %s: %d/60 cho nga dam vao tuong" % [yard, stuck])
	# keo ngon tay vao tuong: cho nham khong lun sau, keo nguoc la di ngay
	d = make()
	for i in 90:
		d.a.s.drag(Vector2(0.12, 0.12))
		d.step()
	ok(d.land.keep(d.a.s.want).distance_to(d.a.s.want) < 0.75, "cho nham lun sau vao tuong")
	var x0 := d.a.at.x
	for i in 12:
		d.a.s.drag(Vector2(-0.12, 0))
		d.step()
	ok(d.a.at.x < x0 - 0.4, "keo nguoc khoi tuong ma khong di: %.2f" % (x0 - d.a.at.x))
	# ky nang co tac dung trong dau hang
	d = make("oval", {"mend_slam": 1})
	d.a.hp = 1000.0
	d.a.s.fury = 1.0
	d.fury(d.a)
	ok(is_equal_approx(d.a.hp, 1000.0 + Duel.MEND), "ky nang hoi mau khi dung no khong an")
	d = make()
	d.b.s.shield = true
	var had := d.b.hp
	ok(not d._hurt(d.a, d.b, 100.0, Vector2.ZERO, true) and d.b.hp == had and d._hurt(d.a, d.b, 100.0, Vector2.ZERO, true), "ky nang do don dau khong an")


func points() -> void:
	for cups in [0, 60, 300, 705, 2600]:
		fresh(cups)
		var f: Dictionary = Ranks.foe(9)
		var got: Dictionary = Ranks.finish(false, f)
		ok(Ranks.cups() == cups + got.cups and Ranks.cups() >= 0, "tru diem sai o %d" % cups)
		Ranks.give_back(cups - Ranks.cups())
		ok(Ranks.cups() == cups, "giu diem khong tra dung so o %d" % cups)
	fresh(900)
	var twins := 0
	for hero: String in ["an", "linh", "thiet", "loi", "da"]:
		P.war.hero = hero
		for i in 80:
			var f: Dictionary = Ranks.foe(i)
			twins += int(f.hero == hero and f.outfit == "")
			if not Ranks.Crew.fits(f.hero, f.outfit):
				twins += 100
	ok(twins == 0, "doi thu giong het minh: %d" % twins)
	fresh(840)
	for kind: String in ["cups", "endless", "stars"]:
		var list: Array = Ranks.board(kind)
		var names := {}
		var down := true
		for i in list.size():
			names[list[i].name] = true
			down = down and list[i].place == i + 1 and (i == 0 or list[i].value <= list[i - 1].value) and ResourceLoader.exists("res://assets/ui/%s.png" % list[i].get("pic", ""))
		ok(list.size() == 100 and names.size() == 100 and down, "bang %s sai thu tu, trung ten hoac thieu hinh" % kind)


## Moi san mot tran: luon ket thuc, may khong dung im, khong nam lau trong lua.
func bots() -> void:
	for i in 5:
		fresh([0, 300, 900, 1600, 2600][i])
		var f: Dictionary = Ranks.foe(40 + i)
		f.yard = Ranks.YARDS[i]
		var kit: Dictionary = Camp.kit()
		var d := Duel.new(f.yard, 0, kit, Ranks.kit_of(f, kit), i)
		var a := Duel.Bot.new()
		var b := Duel.Bot.new()
		a.skill = 0.5
		b.skill = f.skill
		var home := d.b.at
		var still := 0
		var worst := 0
		var n := 0
		while not d.done and n < 5000:
			a.act(d, d.a)
			b.act(d, d.b)
			d.step()
			n += 1
			if d.b.at.distance_to(home) > 0.5:
				home = d.b.at
				still = 0
			still += 1
			worst = maxi(worst, still)
		ok(d.done and d.clock <= Duel.TIME + 0.1, "tran khong ket thuc o san %s" % f.yard)
		ok(worst < 300, "may dung im %.1f giay o san %s" % [worst / 60.0, f.yard])


func enter(who := "0.5") -> Node:
	fresh(500)
	Scene.auto = who
	Scene.fixed = 4
	change_scene_to_file("res://game/flail/duel.tscn")
	await until(func() -> bool: return current_scene != null and current_scene.get_script() == Scene and current_scene.hud != null)
	return current_scene


func until(what: Callable, seconds := 12.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < seconds * 1000.0:
		if what.call():
			return true
		await process_frame
	return false


func gone(g: Node) -> Callable:
	var id := g.get_instance_id()
	return func() -> bool: return not is_instance_id_valid(id) or not (instance_from_id(id) as Node).is_inside_tree()


func press(id: int, at: Vector2, down: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = at
	e.pressed = down
	return e


func flow() -> void:
	# nut quay lai luc dang tim: huy, ve menu, khong mat diem
	var g: Node = await enter("")
	await process_frame
	g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	ok(await until(gone(g), 4.0) and Ranks.cups() == 500, "nut quay lai luc tim tran khong huy")
	# app bi che trong luc hien VS: vao tran thi dang tam dung
	g = await enter()
	Scene.auto = ""
	await until(func() -> bool: return not g.hud.searching)
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await until(func() -> bool: return g.going)
	ok(g._paused, "bi che luc VS ma tran van chay")
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	ok(not g._paused and g._resume > 0.0, "nut quay lai luc tam dung khong choi tiep")
	await until(func() -> bool: return g.duel.clock > 0.0)
	ok(g.duel.clock > 0.0, "sau tam dung tran khong chay")
	# ngon tay dat san tu luc dem nguoc
	g._finger = -1
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.relative = Vector2(30, 0)
	g._unhandled_input(e)
	ok(g._finger == 0, "ngon tay dat san khong duoc nhan")
	# doi co man giua tran
	root.size = Vector2i(720, 1600)
	await process_frame
	await process_frame
	ok(g._scale.is_finite() and g._scale.x > 0.0, "doi co man lam hong thang keo")
	root.size = Vector2i(1080, 1920)
	# bo cuoc bam hai lan chi mat diem mot lan
	g.pause()
	g._quit()
	var once: int = Ranks.cups()
	g._quit()
	ok(Ranks.cups() == once and once < 500 and int(Ranks.book().lost) == 1, "bo cuoc hai lan mat diem hai lan")
	await until(gone(g), 4.0)
	# thua: cham lai, tra lai toc do, bang ket qua, giu diem mot lan
	g = await enter()
	await until(func() -> bool: return g.duel.clock > 0.1)
	g.duel.a.hp = 0.0
	await until(func() -> bool: return g._over >= 0.0)
	ok(g.duel.done and Ranks.cups() < 500, "het mau ma chua ghi thua")
	await until(func() -> bool: return g._over > 0.4)
	ok(absf(Engine.time_scale - 0.25) < 0.01, "khong cham lai luc ha guc: %.2f" % Engine.time_scale)
	g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	ok(g._over >= 0.0 and not g._paused, "an app giua canh ket lam tam dung")
	await until(func() -> bool: return g._shown)
	ok(g._shown and Engine.time_scale == 1.0, "bang ket qua hien ma thoi gian van cham")
	var keep := g.hud.find_child("Keep", true, false) as Button
	ok(keep != null, "thua mat diem ma khong co nut giu diem")
	if keep:
		keep.pressed.emit()
		await process_frame
		if is_instance_valid(keep):
			keep.pressed.emit()
		await process_frame
		ok(Ranks.cups() == 500, "giu diem sai: %d" % Ranks.cups())
	g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	g._again()
	ok(await until(gone(g), 4.0), "nut quay lai o bang ket qua khong ve")
	await until(func() -> bool: return current_scene != null)
	ok(current_scene.get_script() != Scene, "bam hai nut lien nhau di sai cho")
	# roi canh giua luc cham: toc do phai ve 1
	g = await enter()
	await until(func() -> bool: return g.duel.clock > 0.1)
	g.duel.b.hp = 0.0
	await until(func() -> bool: return Engine.time_scale < 0.9)
	change_scene_to_file("res://game/menu/menu.tscn")
	await until(gone(g), 4.0)
	ok(Engine.time_scale == 1.0, "roi canh giua luc cham ma toc do con %.2f" % Engine.time_scale)
	# het gio: khong cham lai
	g = await enter()
	await until(func() -> bool: return g.duel.clock > 0.1)
	g.duel.clock = Duel.TIME
	g.duel.a.hp = 2000.0
	g.duel.b.hp = 1000.0
	await until(func() -> bool: return g._over > 0.3)
	ok(g.duel.how == "time" and Engine.time_scale == 1.0 and g.duel.won, "het gio ket sai")
	await until(func() -> bool: return g._shown)
	ok(g._shown and g.hud.find_child("Keep", true, false) == null, "thang ma van moi giu diem")
	Scene.auto = ""
	Scene.fixed = -1
