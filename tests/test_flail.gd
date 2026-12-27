extends SceneTree
## Luat, do kho va thao tac cua Bua Xich. Chay ca ba phan, hoac tung phan de chay song song:
##   godot --headless --path . -s tests/test_flail.gd [-- --part=rules|hands|levels:1-8] [--shots=DIR]

const Sim := preload("res://game/flail/flail_sim.gd")
const Bot := preload("res://tests/flail_bot.gd")
const Rope := preload("res://game/flail/rope.gd")
var failed := 0
var passed := 0
var data: Dictionary
var Campaign: GDScript


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("HONG: ", what)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Campaign = load("res://game/flail/campaign.gd")
	var p := root.get_node("Progress")
	p.keep = false
	p.sound = false
	p.music = false
	data = Campaign.level(1)
	var part := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = a.get_slice("=", 1)
	if part in ["", "rules"]:
		_rules()
		_new_rules()
		_physics()
		_campaign(p)
	if part == "" or part.begins_with("levels"):
		var span := part.get_slice(":", 1).split("-") if ":" in part else PackedStringArray(["1", "30"])
		_levels(int(span[0]), int(span[1]))
	if part in ["", "hands"]:
		await _hands(p)
	print("%d dat, %d hong" % [passed, failed])
	quit(1 if failed else 0)


## San trong, khong ai ra, An dung giua.
func field() -> Sim:
	var s := Sim.new(data, 1)
	s._queue.clear()
	s._queue.append({"t": 1e9, "type": "foot", "side": "top"})
	s._clock = -1e9
	s.barrels.clear()
	s.an = Vector2.ZERO
	s.want = Vector2.ZERO
	return s


func put(s: Sim, type: String, at: Vector2) -> Sim.Foe:
	var f := s.add(type)
	f.at = at
	f.speed = 0.0
	f.doing = Sim.Do.WALK
	return f


func hit(s: Sim, f: Sim.Foe, v: float) -> Array[String]:
	var b := s.balls[0]
	b.at = f.at + Vector2(-1.1, 0)
	s.an = b.at + Vector2(0, 2.0)
	s.want = s.an
	b.vel = Vector2(v, 0)
	var seen: Array[String] = []
	for i in 12:
		s.step()
		for e in s.events:
			seen.append(e.name)
	return seen


func _rules() -> void:
	# xoay ngon tay vong nho thi bua quay nhanh, dung tay thi bua cham lai
	var s := field()
	for i in 90:
		s.drag(Vector2.from_angle(i * Sim.DT * TAU * 1.5) * 8.0 * Sim.DT)
		s.step()
	var fast := s.balls[0].vel.length()
	ok(fast > Sim.SMASH, "xoay 1,5 giay la du suc dap manh (%.1f)" % fast)
	ok(s.balls[0].at.distance_to(s.an) <= s.balls[0].len + 0.05, "bua khong roi khoi xich")
	for i in 300: s.step()
	ok(s.balls[0].vel.length() < 4.0, "bo tay thi bua dung dan")
	# mot cai vuot ngang cung quang duoc bua
	s = field(); s.balls[0].at = Vector2(0, 2.4)
	for i in 12:
		s.drag(Vector2(0.28, 0)); s.step()
	var top := 0.0
	for i in 20:
		s.step(); top = maxf(top, s.balls[0].vel.length())
	ok(top > Sim.SOFT, "vuot mot cai la bua van di (%.1f)" % top)
	# ve vong deu tay: bua quay deu quanh An, An khong chay long vong theo ngon tay
	s = field(); s.balls[0].at = Vector2(0, 2.4); var spin: Array[float] = []; var far_off := 0.0; var mid := Vector2.ZERO
	for i in 240:
		var a := i * Sim.DT * TAU * 1.4
		s.drag(Vector2(-sin(a), cos(a)) * 1.6 * TAU * 1.4 * Sim.DT)
		var old := s.balls[0].at - s.an
		s.step()
		if i >= 120:
			spin.append(absf(old.angle_to(s.balls[0].at - s.an)) / Sim.DT)
			mid += s.an / 120.0
	for i in 60:
		var a := (240 + i) * Sim.DT * TAU * 1.4
		s.drag(Vector2(-sin(a), cos(a)) * 1.6 * TAU * 1.4 * Sim.DT); s.step(); far_off = maxf(far_off, s.an.distance_to(mid))
	ok(spin.max() < spin.min() * 1.25, "ve vong thi bua quay deu (%.1f..%.1f rad/giay)" % [spin.min(), spin.max()])
	ok(far_off < 1.2, "ve vong thi An dung gan tam (%.2f)" % far_off)
	# cham thi chi day, nhanh thi ha va hat bay
	s = field(); var f := put(s, "foot", Vector2(1, -2)); hit(s, f, 3.0)
	ok(f.hp == f.max_hp, "bua cham thi khong dau")
	s = field(); f = put(s, "foot", Vector2(1, -2)); var seen := hit(s, f, 20.0)
	ok(f.dead and "smash" in seen and s.kills == 1, "bua nhanh thi ha linh")
	# bay trung nguoi khac thi ca hai nga
	s = field(); f = put(s, "foot", Vector2(1, -2)); var g := put(s, "foot", Vector2(2.6, -2)); seen = hit(s, f, 20.0)
	for i in 20: s.step()
	ok(g.hp < g.max_hp, "linh bay xo trung dong bon")
	# giap
	s = field(); f = put(s, "armored", Vector2(1, -2)); seen = hit(s, f, 10.0)
	ok("clang" in seen and f.hp == f.max_hp and f.shell > 0.0, "giap: cham thi doi ra")
	s = field(); f = put(s, "armored", Vector2(1, -2)); seen = hit(s, f, 22.0)
	ok("cracked" in seen and f.hp < f.max_hp, "giap: du nhanh thi vo")
	# thung than
	s = field(); var o := Sim.Barrel.new(); o.at = Vector2(1, -2); s.barrels.append(o)
	f = put(s, "armored", Vector2(4.0, -2)); s.an = Vector2(0, 0); s.want = s.an; s.balls[0].at = Vector2(-0.2, -2); s.balls[0].vel = Vector2(15, 0)
	for i in 50: s.step()
	ok(s.barrels.is_empty() and f.dead, "thung than bay vao giap thi no ha luon")
	# An trung don: mat mot tim, duoc yen mot luc, ca dam bi bat ra
	s = field(); s.an = Vector2.ZERO; s.balls[0].at = Vector2(0, 2)
	f = put(s, "foot", Vector2(0, -1.0)); g = put(s, "foot", Vector2(1.0, 0))
	for i in 40: s.step()
	ok(s.hearts == s.hearts_max - 1 and s.safe > 0.0, "bi danh thi mat dung mot tim (%d)" % s.hearts)
	# lot vao trong vong quay: xich quat van ra, khong nam yen trong do mai
	s = field(); f = put(s, "runner", Vector2(1.0, 0)); f.hp = 999.0; f.max_hp = 999.0; s.balls[0].at = Vector2(2.5, 0); s.balls[0].len = 3.6; s.balls[0].at = Vector2(0, 3.6)
	var out_by := 0.0
	for i in 90:
		var a := i * Sim.DT * TAU * 1.4
		s.safe = 1.0; s.drag(Vector2(-sin(a), cos(a)) * 12.0 * Sim.DT); s.step(); out_by = maxf(out_by, f.at.distance_to(s.an))
	ok(out_by > 2.0, "xich quat linh trong vong ra ngoai (%.1f)" % out_by)
	# trum: gianh bua thi keo ra xa moi lay lai duoc
	s = field(); f = put(s, "warden", Vector2(1, -2)); f.wait = 99.0; seen = hit(s, f, 9.0)
	ok("grabbed" in seen and s.balls[0].held == f, "danh nhe vao trum thi bi gianh bua")
	for i in 90:
		if s.balls[0].held: s.drag((s.an - f.at).normalized() * 0.12)
		s.step()
	ok(s.balls[0].held == null and f.doing == Sim.Do.DAZE and s.hearts == s.hearts_max, "giat lai duoc thi trum choang")
	var hp := f.hp; hit(s, f, 20.0); ok(hp - f.hp > 80.0, "trum choang thi an du don (%d)" % (hp - f.hp))
	s = field(); f = put(s, "warden", Vector2(1, -2)); f.wait = 99.0; hit(s, f, 9.0)
	for i in 230: s.step()
	ok(s.hearts < s.hearts_max and s.balls[0].held == null, "khong giat thi an don roi duoc tra bua")
	# trum huc vao tuong thi choang
	s = field(); f = put(s, "warden", Vector2(0, -5)); f.wait = 0.01; s.an = Vector2(3.5, -5); s.want = s.an; s.step()
	ok(f.doing == Sim.Do.TELL, "trum bao truoc khi huc")
	s.want = Vector2(3.5, -1); s.an = s.want
	for i in 80: s.step()
	ok(f.doing == Sim.Do.DAZE and s.hearts == s.hearts_max, "ne duoc thi trum dam tuong va choang")
	# the
	for id: String in data.cards:
		s = field(); s.phase = Sim.Phase.CARDS; s.cards.assign([id]); s.hearts = 2; s.pick(0)
		ok(s.taken[id] == 1 and s.phase == Sim.Phase.PLAY, "the " + id)
		if id == "combo": ok(s.balls.size() == 2, "bua doi")
		if id == "gate": ok(s.hearts == 4, "hoi 2 tim")
		if id == "area": ok(s.head() > Sim.HEAD, "bua to")
		if id == "chain": ok(s.balls[0].len > Sim.LEN, "xich dai")
		ok(FileAccess.file_exists("res://assets/ui/card_%s.png" % id) or ResourceLoader.exists("res://assets/ui/card_%s.png" % id), "co hinh the " + id)


func steps(s: Sim, n: int) -> Array[String]:
	var seen: Array[String] = []
	for i in n:
		s.step()
		for e in s.events:
			seen.append(e.name)
	return seen


func _new_rules() -> void:
	# lop giap cua trum: phai nhanh moi vo, het giap thi choang
	var s := field(); var f := put(s, "bronze", Vector2(1, -2)); f.wait = 99.0
	hit(s, f, 15.0); ok(f.plates == 3 and f.hp > f.max_hp * 0.97, "giap dong: cham thi khong vo")
	for i in 3:
		steps(s, 30); hit(s, f, 25.0)
	ok(f.plates == 0 and f.doing == Sim.Do.DAZE, "ba cu manh thi het giap va choang (%d)" % f.plates)
	# nhay dap: dung yen thi trung, chay thi thoat
	for run: bool in [false, true]:
		s = field(); f = put(s, "bronze", Vector2(0, -5)); f.wait = 0.0
		s.balls[0].at = Vector2(0, 2)
		var seen: Array[String] = []
		for i in 110:
			if run and f.doing == Sim.Do.LEAP: s.drag(Vector2(0.16, 0))
			s.step()
			for e in s.events: seen.append(e.name)
		ok("pound" in seen and (s.hurts == 0) == run, "nhay dap: %s (%d)" % ["chay thi thoat" if run else "dung yen thi trung", s.hurts])
	# giam dat, mua than, xoay riu deu co bao truoc bang vong do
	s = field(); f = put(s, "overseer", Vector2(0, -2.5)); f.wait = 0.0; f.turn = 3; s.step()
	ok(f.move == "stomp" and s.warnings().size() == 1, "giam dat co vong bao")
	s = field(); f = put(s, "overseer", Vector2(0, -6)); f.wait = 0.0; steps(s, 50)
	ok(s.shots.size() == 6 and s.warnings().size() >= 6, "mua than co vong bao (%d)" % s.shots.size())
	steps(s, 130); ok(s.shots.is_empty() and not s.pools.is_empty(), "than roi de lai lua")
	steps(s, 200); ok(s.pools.size() < 6, "lua tat dan")
	s = field(); f = put(s, "shatter", Vector2(1, -2)); f.wait = 99.0; f.doing = Sim.Do.WHIRL; f.left = 2.0; var hp := f.hp
	hit(s, f, 15.0); ok(f.hp == hp, "trum dang xoay riu thi bua doi ra")
	# dut xich roi nhat lai
	s = field(); f = put(s, "breaker", Vector2(0.2, 1.0)); s.an = Vector2.ZERO; s.balls[0].at = Vector2(0, 2)
	var seen2 := steps(s, 70)
	ok("sawing" in seen2 and "snapped" in seen2 and s.balls[0].loose, "bua dung yen thi bi cua dut xich")
	for i in 90:
		if s.balls[0].loose: s.drag((s.balls[0].at - s.an).limit_length(0.15))
		s.step()
	ok(not s.balls[0].loose, "chay toi thi nhat lai duoc bua")
	s = field(); f = put(s, "breaker", Vector2(0.2, 1.0)); s.balls[0].at = Vector2(0, 2); s.balls[0].vel = Vector2(20, 0)
	ok("snapped" not in steps(s, 40), "bua quay nhanh thi khong cua duoc")
	# linh om thung, linh than, linh trong
	s = field(); f = put(s, "bomber", Vector2(1, -2)); var g := put(s, "armored", Vector2(4.0, -2)); seen2 = hit(s, f, 20.0); seen2 += steps(s, 40)
	ok("blast" in seen2 and g.dead, "linh om thung bay vao dong bon thi no")
	s = field(); s.balls[0].at = Vector2(0, 2); put(s, "bomber", Vector2(0, -1.0)); steps(s, 50)
	ok(s.hurts == 1, "linh om thung toi gan thi no trung An")
	s = field(); f = put(s, "stoker", Vector2(0, -5.6)); g = put(s, "foot", Vector2(4, -8)); f.wait = 0.0; s.step(); ok(s.shots.size() == 1, "linh than nem lua")
	s = field(); f = put(s, "support", Vector2(0, -6)); g = put(s, "foot", Vector2(1, -6)); steps(s, 2); ok(g.haste > 0.0, "linh trong thuc dong doi")
	s = field(); f = s.add("support"); f.at = Vector2(0, -5); s._queue.clear(); var far := f.at.distance_to(s.an); steps(s, 60)
	ok(f.at.distance_to(s.an) < far - 0.8, "con mot minh thi linh trong tu xong vao, khong keo dai man")
	# thu huc
	s = field(); f = put(s, "siege", Vector2(0, -6)); f.wait = 0.0; steps(s, 60); ok(f.doing in [Sim.Do.CHARGE, Sim.Do.DAZE], "thu cong thanh biet huc")
	# bay san trung ca hai phe
	var d2 := data.duplicate(); d2.traps = [["spikes", 0.0, -3.0, 4.0, 0.0]]
	s = Sim.new(d2, 1); s._queue.clear(); s._queue.append({"t": 1e9, "type": "foot", "side": "top"}); s._clock = -1e9
	f = put(s, "foot", Vector2(0, -3.9)); s.an = Vector2(0, -2.1); s.want = s.an; s.balls[0].at = Vector2(0, 0); seen2 = steps(s, 260)
	ok("trap" in seen2 and f.dead and s.tally.get("trap", 0) == 1 and s.hurts == 1, "chong trung ca linh lan An")
	# nen
	s = field(); for k in 6: put(s, "foot", Vector2.from_angle(k) * 2.5)
	ok(not s.slam(), "chua day no thi khong nen duoc"); s.fury = 1.0
	ok(s.slam() and s.kills == 6 and s.fury == 0.0 and s.tally.slam == 6, "nen ha ca vong quanh An")
	# roi do
	s = field(); s.hearts = 2; s.kills = Sim.HEART_EVERY - 1; f = put(s, "foot", Vector2(1, -2)); hit(s, f, 20.0); ok(s.picks.size() == 1 or s.hearts == 3, "ha du so thi roi tim")
	for i in 120: s.drag((Vector2(1, -2) - s.an).limit_length(0.1)); s.step()
	ok(s.hearts == 3, "nhat tim thi hoi mau")
	# bon loai bua
	for id: String in Campaign.WEAPONS:
		s = Sim.new(data, 1, Campaign.WEAPONS[id]); s._clock = -1e9
		for i in 150: s.drag(Vector2.from_angle(i * Sim.DT * TAU * 1.5) * 8.0 * Sim.DT); s.step()
		ok(s.balls[0].vel.length() > Sim.PLATE, "quay duoc %s (%.0f)" % [id, s.balls[0].vel.length()])
		ok(ResourceLoader.exists("res://assets/ui/kit/arm_%s.png" % id), "co hinh " + id)


func _campaign(p: Node) -> void:
	var foes: Dictionary = data.foes
	var all: Array = Campaign.levels()
	ok(all.size() == Campaign.COUNT, "du 30 man")
	var names := {}
	for n in range(1, 31):
		var l: Dictionary = all[n - 1]
		names[l.title] = true
		ok(l.barrels.size() == l.waves.size() and l.waves.size() >= 2, "man %d du so dot" % n)
		ok(Campaign.cast(n).all(func(id: String) -> bool: return foes.has(id)), "man %d dung loai linh co that" % n)
		ok(l.goal.type in ["combo", "time", "hurt", "bowl", "blast", "slam", "trap", "whip"] and str(int(l.goal.value)) in l.goal.text or int(l.goal.value) == 0, "man %d: sao phu ghi dung so" % n)
		ok((n % 5 == 0) == Campaign.cast(n).any(func(id: String) -> bool: return foes[id].get("boss", false)), "man %d: trum dung cho" % n)
	ok(names.size() == 30, "ten man khong trung")
	var story: Dictionary = Campaign.story()
	var names_of: Dictionary = (load("res://game/battle/story_view.gd") as GDScript).get_script_constant_map().NAMES
	for id: String in story:
		ok(int(id.get_slice("_", 1)) in range(1, 31), "canh truyen " + id)
		for l: Array in story[id]:
			ok(names_of.has(l[0]) and l[1].length() < 170, "cau thoai trong " + id)
	# luu
	p.war = {"stars": {}, "up": {}, "weapon": "gear", "best": 0, "seen": []}; p.iron = 0
	ok(Campaign.weapon() == "hammer", "chua mo thi khong dung duoc bua do")
	p.war_record(5, 2, 150); ok(p.iron == 150 and p.war_open(6) and not p.war_open(7), "thang man 5 thi mo man 6")
	p.war_record(5, 0, 10); ok(p.war_stars(5) == 2, "thua sau do khong mat sao")
	p.war.weapon = "mace"; ok(Campaign.weapon() == "mace", "qua man 5 thi dung duoc chuy")
	ok(p.war_buy("power", Campaign.price("power", 0)) and p.iron == 40 and not p.war_buy("len", 120), "mua o xuong")
	ok(Campaign.kit().power > Campaign.WEAPONS.mace.power, "do da mua co tac dung")
	p.war_record(0, 9, 0); var copy: Dictionary = JSON.parse_string(JSON.stringify(p.to_dict())); p.war = {"stars": {}, "up": {}, "weapon": "hammer", "best": 0, "seen": []}
	ok(p.load_from(copy) and p.war_stars(5) == 2 and int(p.war.best) == 9 and p.war.weapon == "mace", "luu roi doc lai giong nhau")
	ok(p.load_from({"schemaVersion": 2, "stars": {"1": 3}}) and p.stars_of(1) == 3, "ban luu truoc day van doc duoc")
	p.war = {"stars": {}, "up": {}, "weapon": "hammer", "best": 0, "seen": []}; p.iron = 0; p.stars = {}
	# vo tan
	var e := Bot.play(Campaign.endless(), "casual", 3)
	ok(e.wave >= 4 and e.wave < 25 and not e.won(), "vo tan: bot thuong qua duoc dot 5 (dot %d)" % (e.wave + 1))
	print("vo tan: dot ", e.wave + 1, ", ", e.tick / 60, " giay")


## Do cua mot nguoi choi binh thuong mua duoc khi toi man n.
func gear(n: int) -> Dictionary:
	var u := clampi(n / 5, 0, 4)
	return {"power": 1.0 + 0.08 * u, "len": 1.0 + 0.05 * mini(u, 3), "hearts": mini(3, (n + 5) / 10), "fury": 1.0 + 0.12 * mini(u, 3)}


func _levels(from: int, to: int) -> void:
	for n in range(from, to + 1):
		var line := "man %02d" % n
		for kind: String in ["idle", "casual", "good"]:
			var wins := 0
			var secs := 0
			var tries := 1 if kind == "idle" else 3
			for k in tries:
				var s := Bot.play(Campaign.level(n), kind, k, {} if kind == "good" and n < 20 else gear(n))
				ok(s.over(), "man %d khong bi ket (%s, dot %d, con %d)" % [n, kind, s.wave + 1, s.foes.size()])
				wins += int(s.won())
				secs = maxi(secs, s.tick / 60)
			line += "  %s %d/%d %ds" % [kind, wins, tries, secs]
			if kind == "idle":
				ok(wins == 0 and secs < 40, "man %d: dung im thi thua" % n)
			else:
				ok(wins >= 2, "man %d: %s thang duoc (%d/3)" % [n, kind, wins])
				ok(secs <= 220, "man %d khong qua dai (%ds)" % [n, secs])
		print(line)


## Va cham va day xich phai theo dung dinh luat.
func _physics() -> void:
	var s := field(); var b := s.balls[0]
	for mass: float in [0.6, 1.0, 2.0, 4.0]:
		b.vel = Vector2(20, 3); var before := b.vel * Sim.IRON
		var got := s._collide(b, Vector2(0.8, 0.6), mass, 0.3)
		ok((b.vel * Sim.IRON + got * mass).distance_to(before) < 0.01, "dong luong truoc va sau va cham bang nhau (nang %.1f)" % mass)
		ok(b.vel.length_squared() * Sim.IRON + got.length_squared() * mass <= 20.0 * 20.0 * Sim.IRON + 9.0 * Sim.IRON + 0.01, "va cham khong tu sinh them nang luong (nang %.1f)" % mass)
	var flown := {}
	var lost := {}
	for type: String in ["runner", "foot", "siege"]:
		s = field(); var f := put(s, type, Vector2(0, -2)); f.hp = 1.0; f.shell = 0.0; f.bomb = false
		s.an = Vector2(-1.4, 0); s.want = s.an; s.balls[0].at = Vector2(-1.9, -2); s.balls[0].vel = Vector2(18, 0)
		var x := f.at.x
		for i in 6:
			s.step()
			if f.doing == Sim.Do.FLY: break
		lost[type] = 18.0 - s.balls[0].vel.length(); flown[type] = f.vel.length()
		ok(f.vel.x > 0.0, "%s bi hat theo huong bua danh" % type)
	ok(flown.runner > flown.foot and flown.foot > flown.siege, "nguoi nhe bay nhanh hon nguoi nang %s" % str(flown))
	ok(lost.siege > lost.foot, "dap nguoi nang thi bua mat da nhieu hon %s" % str(lost))
	# van vao tuong thi doi lai, roi xuong thi nay
	s = field(); var g := put(s, "foot", Vector2(4.0, -2)); g.hp = 999.0; s._launch(g, Vector2(14, 0), 5.0); var seen: Array[String] = []
	for i in 90:
		s.step()
		for e in s.events: seen.append(e.name)
	ok(g.at.x < Sim.WALL and seen.count("bump") >= 2, "van vao tuong thi doi lai va nay tren san (x %.1f, %d lan)" % [g.at.x, seen.count("bump")])
	# dut xich: bua bay tiep theo da dang co
	s = field(); b = s.balls[0]; b.at = Vector2(0, 2.4); b.vel = Vector2(8, 0); s._cut(b, put(s, "breaker", Vector2(-3, -3)))
	ok(b.loose and b.vel.normalized().dot(Vector2.RIGHT) > 0.99, "dut xich thi bua vang theo phuong tiep tuyen")
	# day xich: cang thi thang, chung thi cham dat, khong gian qua do dai
	var r := Rope.new(); r.reset(Vector3(0, 1.4, 0), Vector3(2.0, 0.5, 0))
	for i in 120: r.pull(Vector3(0, 1.4, 0), Vector3(1.2, 0.5, 0), 2.4, 0.08, 1.0 / 60.0)
	var low := 9.0; var long := 0.0
	for i in Rope.N + 1: low = minf(low, r.points[i].y)
	for i in Rope.N: long += r.points[i].distance_to(r.points[i + 1])
	ok(low < 0.35 and long < 2.4 * 1.06, "xich chung thi vong xuong san, khong gian ra (thap %.2f, dai %.2f)" % [low, long])
	var worst := 0.0
	for i in 240:
		var a := i / 60.0 * 9.0
		var tip := Vector3(sin(a) * 2.2, 0.9, cos(a) * 2.2)
		r.pull(Vector3(0, 1.4, 0), tip, 2.4, 0.08, 1.0 / 60.0)
		if i > 60:
			for k in Rope.N: worst = maxf(worst, r.points[k].distance_to(r.points[k + 1]))
	ok(worst < 2.4 / Rope.N * 1.25, "quay nhanh xich khong gian (%.2f)" % worst)


# --- choi that bang ngon tay
func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = down
	root.push_input(e, true)


func shot(id: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/h_%s.png" % [a.get_slice("=", 1), id])


func _hands(p: Node) -> void:
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(540, 960)
	p.war = {"stars": {}, "up": {}, "weapon": "hammer", "best": 0, "seen": []}; p.iron = 130
	await _menu(p)
	for i in 6: await process_frame
	var g: Node = current_scene
	ok(g.story != null and g.sim.tick == 0, "man 1 mo dau bang canh truyen")
	await shot("truyen")
	for i in 14:
		if g.story: g.story.next()
	for i in 4: await process_frame
	var s: Sim = g.sim
	ok(g.hud.guide > 0.0 and s.tick == 0, "vao tran thi chi cach xoay truoc, linh cho")
	await create_timer(0.3).timeout
	await shot("hoc")
	var mid := root.get_visible_rect().size * Vector2(0.5, 0.8)
	touch(mid + Vector2(110, 0), true)
	var was := mid + Vector2(110, 0)
	var t := 0.0
	var last := Time.get_ticks_usec()
	var top := 0.0
	var began := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 9000 and not g._ended:
		await process_frame
		var now := Time.get_ticks_usec()
		t += (now - last) / 1e6
		last = now
		var at := mid + Vector2.from_angle(t * TAU * 1.5) * 110.0
		var e := InputEventScreenDrag.new()
		e.position = at
		e.relative = at - was
		was = at
		root.push_input(e, true)
		top = maxf(top, s.balls[0].vel.length())
	ok(g.hud.guide == 0.0 and s.tick > 60, "xoay mot luc thi het huong dan, linh ra")
	ok(top > Sim.SMASH, "xoay ngon tay that lam bua du nhanh (%.1f)" % top)
	s.fury = 0.5; var at_slam: Vector2 = g.hud.slam_at; touch2(at_slam); ok(s.fury == 0.5, "chua day thi nut NEN khong an")
	s.fury = 1.0; touch2(at_slam); ok(s.fury == 0.0, "ngon thu hai bam NEN trong luc ngon kia van keo")
	ok(s.kills > 0, "danh trung linh bang ngon tay that (%d)" % s.kills)
	ok(g.view._views.size() == s.foes.size(), "so hinh linh khop luat")
	g.pause()
	var tick := s.tick
	for i in 8: await process_frame
	ok(s.tick == tick and g.hud._modal != null, "tam dung thi tran dung")
	await shot("dung")
	g.resume()
	var till := Time.get_ticks_msec() + 5000
	while s.tick == tick and Time.get_ticks_msec() < till: await process_frame
	ok(s.tick > tick, "choi tiep")
	touch(was, false)
	# het dot thi chon the
	s.foes.clear(); s._queue.clear()
	while g.hud._modal == null and Time.get_ticks_msec() < till + 4000: await process_frame
	ok(s.phase == Sim.Phase.CARDS and g.hud._modal != null, "het dot thi mo bang the")
	await create_timer(0.2).timeout
	await shot("the")
	g._pick(0)
	for i in 3: await process_frame
	ok(s.wave == 1 and g.hud._modal == null, "lay the thi sang dot 2")
	s.hearts = 1; s.safe = 0.0; s._hurt_an(Sim.Foe.new()); g._flush()
	await create_timer(1.6).timeout
	ok(g._ended and g.hud._modal != null, "het tim thi ket thuc")
	await shot("thua")
	# thang thi ghi sao, tra Sat, sang man sau
	var flail: GDScript = load("res://game/flail/flail.gd")
	flail.current = 5
	change_scene_to_file("res://game/flail/flail.tscn")
	for i in 6: await process_frame
	g = current_scene
	for i in 8:
		if g.story: g.story.next()
	for i in 4: await process_frame
	ok(g.hud.guide == 0.0, "tu man 2 khong day lai cach xoay")
	var iron: int = p.iron
	g.sim.phase = Sim.Phase.WON; g._finish()
	await create_timer(1.4).timeout
	ok(p.war_stars(5) >= 1 and p.iron > iron, "thang thi co sao va Sat")
	for i in 12:
		if g.story: g.story.next()
	for i in 4: await process_frame
	ok(g.hud._modal != null, "het truyen thi hien bang ket qua")
	await shot("thang")
	g._next()
	for i in 6: await process_frame
	ok(flail.current == 6 and current_scene != g, "sang man tiep theo")
	flail.current = 0
	change_scene_to_file("res://game/flail/flail.tscn")
	for i in 6: await process_frame
	g = current_scene
	ok(g.sim.endless() and g.story == null, "vao vo tan")
	for i in 30:
		Bot.act(g.sim, "good"); await process_frame
	g.sim.hearts = 1; g.sim.safe = 0.0; g.sim._hurt_an(null); g._flush()
	await create_timer(1.6).timeout
	ok(p.war.best == 1 and g.hud._modal != null, "vo tan ghi ky luc")
	flail.current = 1


func touch2(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = at
		e.pressed = down
		e.index = 1
		root.push_input(e, true)


func _menu(p: Node) -> void:
	p.open_screen = "home"
	change_scene_to_file("res://game/menu/menu.tscn")
	for i in 4: await process_frame
	var m: Node = current_scene
	for id: String in ["map", "chapter", "workshop", "settings", "home"]:
		m.show_screen(id)
		for i in 2: await process_frame
		ok(m.screen == id and m._root.get_child_count() > 1, "mo man hinh " + id)
	ok((m._root.find_child("Endless", true, false) as Button).disabled, "nguoi moi chua vao duoc vo tan")
	m.show_screen("workshop")
	for i in 2: await process_frame
	ok((m._root.find_child("Arm_mace", true, false) as Button).disabled, "bua moi con khoa")
	(m._root.find_child("Buy_power", true, false) as Button).pressed.emit()
	for i in 2: await process_frame
	ok(p.iron == 10 and int(p.war.up.power) == 1, "mua nang cap tru dung Sat")
	ok((m._root.find_child("Buy_len", true, false) as Button).disabled, "thieu Sat thi khong mua duoc")
	m.back()
	for i in 2: await process_frame
	ok(m.screen == "home" and m._next_level() == 1, "nut lui ve sanh")
	for n in range(1, 31):
		m._open_level(n)
		ok(m._pop != null, "bang man %d" % n)
	m.back()
	ok(m._pop == null and m.screen == "home", "nut lui dong bang truoc")
	m._play(1)
	for i in 6: await process_frame
