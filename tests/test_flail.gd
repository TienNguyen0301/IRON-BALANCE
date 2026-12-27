extends SceneTree
## Luat, do kho va thao tac cua Bua Xich. Chay ca ba phan, hoac tung phan (rules, shop, skills, modes[:a|b|hunt], hands, levels:1-8) de chay song song:
##   godot --headless --path . -s tests/test_flail.gd [-- --part=rules] [--shots=DIR]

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
	data.erase("road")                   # luat thu tren san trong, khong phai ban do dai
	data.mission = {"type": "wipe"}
	var part := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = a.get_slice("=", 1)
	if part in ["", "rules"]:
		_rules()
		_new_rules()
		_physics()
		_lands()
	if part in ["", "shop"]:
		_meta(p)
		_trade(p)
		_campaign(p)
	if part in ["", "skills"]:
		_skills(p)
	if part == "" or part.begins_with("modes"):
		_modes(p, part.get_slice(":", 1) if ":" in part else "")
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
	ok(s.life == s.life_max - int(data.foes.foot.hit) and s.safe > 0.0, "bi danh thi mat dung so mau cua don (%d)" % s.life)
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
	ok(s.balls[0].held == null and f.doing == Sim.Do.DAZE and s.life == s.life_max, "giat lai duoc thi trum choang")
	var hp := f.hp; hit(s, f, 20.0); ok(hp - f.hp > 80.0, "trum choang thi an du don (%d)" % (hp - f.hp))
	s = field(); f = put(s, "warden", Vector2(1, -2)); f.wait = 99.0; hit(s, f, 9.0)
	for i in 230: s.step()
	ok(s.life < s.life_max and s.balls[0].held == null, "khong giat thi an don roi duoc tra bua")
	# trum huc vao tuong thi choang
	s = field(); f = put(s, "warden", Vector2(0, -5)); f.wait = 0.01; s.an = Vector2(3.5, -5); s.want = s.an; s.step()
	ok(f.doing == Sim.Do.TELL, "trum bao truoc khi huc")
	s.want = Vector2(3.5, -1); s.an = s.want
	for i in 80: s.step()
	ok(f.doing == Sim.Do.DAZE and s.life == s.life_max, "ne duoc thi trum dam tuong va choang")
	# the
	for id: String in data.cards:
		s = field(); s.phase = Sim.Phase.CARDS; s.cards.assign([id]); s.life = 200; s.pick(0)
		ok(s.taken[id] == 1 and s.phase == Sim.Phase.PLAY, "the " + id)
		if id == "combo": ok(s.balls.size() == 2, "bua doi")
		if id == "gate": ok(s.life == 400, "hoi 2 tim")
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
	s = field(); s.life = 200; s.kills = Sim.HEART_EVERY - 1; f = put(s, "foot", Vector2(1, -2)); hit(s, f, 20.0); ok(s.picks.size() == 1 or s.life == 300, "ha du so thi roi tim")
	for i in 120: s.drag((Vector2(1, -2) - s.an).limit_length(0.1)); s.step()
	ok(s.life == 300, "nhat tim thi hoi mau")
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
		ok(l.goal.type in ["combo", "time", "hurt", "bowl", "blast", "slam", "trap", "whip", "fall", "freeze", "core", "leak"] and (str(int(l.goal.value)) in l.goal.text or int(l.goal.value) == 0 or "nửa máu" in l.goal.text), "man %d: sao phu ghi dung so" % n)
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
	ok(is_equal_approx(Campaign.kit().power, 44.0 / 40.0), "do da mua co tac dung")
	var way := func(kit: Dictionary) -> Array:      # [An chay duoc bao xa, bua quet duoc bao nhieu goc] trong mot giay, tay lam y nhu nhau
		var q := Sim.new(Campaign.level(1), 1, kit)
		q.foes.clear()
		var from: Vector2 = q.an
		for i in 60:
			q.drag(Vector2(0, -20.0) * Sim.DT); q._move_an()
		var far: float = q.an.distance_to(from)
		q = Sim.new(Campaign.level(1), 1, kit)
		var turn := 0.0
		for i in 120:
			q.drag(Vector2.from_angle(i * Sim.DT * 14.0) * 12.0 * Sim.DT); q._move_an()
			var had: Vector2 = q.balls[0].at - q.an
			q._swing(q.balls[0])
			if i >= 60: turn += absf(had.angle_to(q.balls[0].at - q.an))
		return [far, turn]
	var g := Sim.new(Campaign.level(1), 1, {}); var gate: Vector2 = g.land.plan.gate      # cong dich
	var stand := func(at: Vector2) -> Array:
		g.foes.clear(); g._queue.clear(); g.an = at; g.want = at; g.step(); return g.events.map(func(e: Dictionary) -> String: return e.name)
	ok("shut" in stand.call(gate + Vector2(0, 1.0)) and not g.over(), "chua thap du dai thi cong nhac")
	for o in g.goals: o.done = true
	g.wave = g.wave_count() - 1
	ok("leave" in stand.call(gate + Vector2(0, 1.5)) and not g.over(), "cham vong thi An bat dau buoc vao")
	for i in 70:
		if not g.over():
			g.foes.clear(); g.step()
	ok(g.won() and g.an.distance_to(gate) < 0.3, "thang khi An da dung giua vong")
	var slow: Array = way.call({}); var quick: Array = way.call({"spin": 1.4, "run": 1.4})
	ok(quick[0] > slow[0] * 1.2, "nang toc chay thi An chay xa hon (%.1f, %.1f)" % [slow[0], quick[0]])
	ok(quick[1] > slow[1] * 1.2, "nang toc quay thi bua quay nhanh hon (%.1f, %.1f)" % [slow[1], quick[1]])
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
	var k := {}; var Crew: GDScript = load("res://game/flail/crew.gd")
	Crew.fill(k, "an", Crew.extra("an", {}, 0, {"power": u, "spin": u, "run": mini(u, 4), "len": mini(u, 3), "heart": mini(3, (n + 5) / 10), "fury": mini(u, 3)}, false))
	return k


func _levels(from: int, to: int) -> void:
	for n in range(from, to + 1):
		var line := "man %02d" % n
		if Campaign.levels()[n - 1].has("road"):       # ban do dai: linh giu cho, dung im thi khong thang duoc
			var q := Sim.new(Campaign.level(n), 1)
			for i in 600: q.step()
			ok(not q.won() and q.wave == 0, "man %d: dung im thi khong qua duoc chang nao" % n)
		for kind: String in ["idle", "casual", "good"]:
			if kind == "idle" and Campaign.levels()[n - 1].has("road"):
				continue
			var wins := 0
			var secs := 0
			var tries := 1 if kind == "idle" else 3
			for k in tries * 3:
				if k >= tries and (wins > 0 or kind != "casual" or n <= 9):      # thua ca ba thi cho thu them, de khong bao hong vi xui
					break
				var s := Bot.play(Campaign.level(n), kind, k, {} if kind == "good" and n < 20 else gear(n))
				ok(s.over(), "man %d khong bi ket (%s, lan %d, dot %d, con %s)" % [n, kind, k, s.wave + 1, str(s.foes.map(func(f: Sim.Foe) -> Array: return [f.type, f.at, f.doing, f.hp]) + s.things.map(func(o: Sim.Thing) -> Array: return [o.kind, o.at, o.hp, o.gone]))])
				wins += int(s.won())
				secs = maxi(secs, s.tick / 60)
			line += "  %s %d/%d %ds" % [kind, wins, tries, secs]
			if kind == "idle":
				ok(wins == 0 and secs < 40, "man %d: dung im thi thua" % n)
			else:
				ok(wins >= (1 if kind == "casual" and n > 9 else 2), "man %d: %s thang duoc (%d/3)" % [n, kind, wins])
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
	ok(not s.land.wall(g.at) and seen.count("bump") >= 2, "van vao tuong thi doi lai va nay tren san (x %.1f, %d lan)" % [g.at.x, seen.count("bump")])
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


# --- sau vung dat va cac kieu nhiem vu
## San that cua man n, khong linh, chi con dia hinh va vat nhiem vu.
func place(n: int, relics := []) -> Sim:
	var s := Sim.new(Campaign.level(n), 1, {"relics": relics})
	s._queue.clear()
	s._queue.append({"t": 1e9, "type": "foot", "side": "top"})
	s._clock = -1e9
	s.foes.clear()
	s.barrels.clear()
	s.events.clear()
	return s


func go_on(s: Sim, n: int) -> Array[String]:
	var seen: Array[String] = []
	for i in n:
		s.step()
		for e in s.events:
			seen.append(e.name)
		s.events.clear()
	return seen


func _lands() -> void:
	for n: int in [7, 2]:
		var s := place(n)
		s.traps.clear()
		var f := put(s, "foot", Vector2(3.6, -1.0))
		s._launch(f, Vector2(11, 0), 4.0)
		go_on(s, 70)
		ok((s.tally.get("fall", 0) == 1) == (n == 7), "man %d: vang ra mep %s" % [n, "thi roi xuong vuc" if n == 7 else "co tuong thi khong roi"])
	var s := place(11)
	var ice: Variant = s.land.posts.filter(func(o: Variant) -> bool: return o.kind == "ice")[0]
	var f := put(s, "armored", ice.at + Vector2(1.0, 0))
	s._shatter(ice)
	ok(f.frost > 0.0 and ice.gone > 0.0 and s.tally.get("freeze", 0) >= 1, "cot bang vo thi dong bang linh dung gan")
	s = place(17)
	s._shatter(s.land.posts.filter(func(o: Variant) -> bool: return o.kind == "crystal")[0])
	ok(go_on(s, 90).count("shatter") >= 1, "pha le no keo theo vien ben canh")
	s = place(16)
	var cap: Variant = s.land.posts.filter(func(o: Variant) -> bool: return o.kind == "shroom")[0]
	f = put(s, "foot", cap.at + Vector2(-1.6, 0))
	s._launch(f, Vector2(9, 0), 2.0)
	ok("boing" in go_on(s, 40), "linh vang trung nam thi nay lai")
	s = place(21)
	var belt: Array = s.land.belts[0]
	var at: Vector2 = (belt[0] as Rect2).get_center()
	f = put(s, "armored", at); f.wait = 99.0
	s.an = Vector2(0, 4.0); s.want = s.an
	go_on(s, 20)
	ok((f.at - at).dot(belt[1]) > 0.0, "bang chuyen dua linh di")
	# nhiem vu
	s = place(3)
	s.an = Vector2(-4, 4); s.want = s.an; s.balls[0].at = Vector2(-4, 4)
	for i in 5:
		s.add("foot").at = s.ward().at + Vector2.from_angle(i * 1.2) * 2.0
	go_on(s, 200)
	ok(s.ward() == null or s.ward().hp < s.ward().max_hp, "linh dap lo ren")
	s._harm(s.ward(), 9999.0) if s.ward() else null
	ok(s.phase == Sim.Phase.LOST and s.life > 0, "lo vo thi thua du con tim")
	s = place(8)
	var cart: Variant = s.ward()
	s.an = Vector2(-4, -8); s.want = s.an
	go_on(s, 60)
	var still: float = cart.gone
	s.an = cart.at + Vector2(1.5, 0); s.want = s.an
	go_on(s, 60)
	ok(still < 0.01 and cart.gone > 0.3, "co An di canh thi xe moi lan (%.2f, %.2f)" % [still, cart.gone])
	s = place(4)
	var tents := s.things.size()
	s._bash(s.things[0], 9999.0)
	ok(tents > 0 and s.things.size() == tents - 1, "dap nat duoc leu trai")
	s = place(13)
	s.left = 0.05
	put(s, "armored", Vector2(0, -6))
	go_on(s, 90)
	ok(s.phase == Sim.Phase.CARDS, "het gio cam cu thi qua dot du con linh")
	# di vat va do dung mot lan
	s = place(7, ["boots"]); s.land.gust = Vector2(4, 0); s.an = Vector2.ZERO; s.want = Vector2.ZERO; s._move_an()
	ok(s.an.length() < 0.01, "giay dinh: gio khong day duoc An")
	s = place(1, ["stone"]); var hp := s.life
	s._hurt_an(Sim.Foe.new()); s.safe = 0.0
	ok(s.life == hp, "bua da do don dau")
	s._hurt_an(Sim.Foe.new()); ok(s.life < hp, "don sau van dau")
	s = Sim.new(data, 1, {"revive": 1}); s.life = 100; s._hurt_an(Sim.Foe.new())
	ok(s.life == 200 and s.phase == Sim.Phase.PLAY, "thuoc hoi suc dung day mot lan")
	s.life = 100; s.safe = 0.0; s._hurt_an(Sim.Foe.new()); ok(s.phase == Sim.Phase.LOST, "lan sau thi thua")


# --- di vat, nhiem vu ngay, cho, lo trinh
func _meta(p: Node) -> void:
	var Meta: GDScript = load("res://game/flail/meta.gd")
	p.war = {"stars": {}, "up": {}, "weapon": "hammer", "best": 0, "seen": []}; p.iron = 0
	ok(Meta.relics().size() + Meta.gems() == 0 and Meta.slots() == 1, "nguoi moi chua co gi")
	for i in 5: p.war.stars[str(i + 1)] = 2
	ok(Meta.relics() == (["boots"] as Array[String]), "ha trum thi co di vat trum")
	for i in 5: p.war.stars[str(i + 1)] = 3
	ok(Meta.has_relic("stone") and Meta.fresh([]).size() == 2 and Meta.worn().size() == 1, "du 15 sao thi co them; tu deo vao cho trong")
	Meta.wear("stone"); ok(Meta.worn() == ["stone"], "het cho thi doi mon")
	Meta.wear("fang"); ok(Meta.worn() == ["stone"], "chua co thi khong deo duoc")
	# nhiem vu
	var t: Dictionary = Meta.day()
	ok(t.q.size() == 3 and Meta.day().q == t.q, "moi ngay ba viec, khong doi trong ngay")
	ok(not Meta.quest_claim(t.q[0]), "chua xong thi chua nhan duoc")
	for q: String in t.q: t.n[Meta.QUESTS[q][1]] = 9999
	var won := 0
	for q: String in t.q: won += int(Meta.quest_claim(q))
	ok(won == 3 and p.iron == 120 and not Meta.quest_claim(t.q[0]) and Meta.quest_claim("all") and not Meta.quest_claim("all"), "moi viec chi nhan mot lan")
	ok(Meta.gems() == 20 and Meta.stock("keg") == 1, "thuong dung so")
	# lo trinh
	p.war.xp = Meta.road_cost(0) + Meta.road_cost(1) + 3
	ok(Meta.road()[0] == 2 and Meta.road()[1] == 3 and Meta.road_ready() == 2, "tinh cap dung")
	ok(Meta.road_claim(1) and not Meta.road_claim(1) and not Meta.road_claim(3) and p.iron == 180, "moi bac nhan mot lan, chua toi thi thoi")
	for step: Dictionary in Meta.ROAD:
		ok(String(Meta.describe(step)) != "" and step.keys().all(func(k: String) -> bool: return ResourceLoader.exists("res://assets/ui/%s.png" % Meta.picture(k, step[k]))), "bac thuong co ten va hinh")
	# cho
	p.iron = 85
	ok(Meta.good_buy("potion") and p.iron == 5 and Meta.stock("potion") == 1 and not Meta.good_buy("potion"), "mua do tru dung Sat, het tien thi thoi")
	ok(Meta.deal_buy(0) and not Meta.deal_buy(0), "qua moi ngay lay mot lan")
	p.war.gems = 100
	ok(Meta.skin_buy("fire") and Meta.gems() == 20 and p.war.skin == "fire" and not Meta.skin_buy("fire") and not Meta.skin_buy("gold"), "mua vet bua bang Pha Le")
	p.war.gems = 45; p.iron = 0
	var box: Dictionary = Meta.chest_open("chest_gold")
	ok(int(box.iron) == 250 and p.iron == 250 and Meta.gems() in [0, 40] and Meta.chest_open("chest_gold").is_empty(), "ruong vang")
	var kit: Dictionary = Campaign.kit()
	var had: int = Meta.stock("potion")
	Meta.spend(["potion", "cards"], kit)
	ok(kit.revive == 1 and Meta.stock("potion") == had - 1, "mang do vao tran thi tru mot mon")
	# sau tran
	var s := Sim.new(data, 1); s.kills = 30; s.best_combo = 12; s.tally = {"blast": 4}
	var was: int = p.war.xp
	var got: Dictionary = Meta.after(s, 6, true, 3)
	ok(got.gems == 3 and int(p.war.xp) == was + 60 and Meta.feat_have("kills") == 30 and Meta.feat_have("combo") == 12, "sau tran cong so do va kinh nghiem")
	var copy: Dictionary = JSON.parse_string(JSON.stringify(p.to_dict()))
	p.war = {"stars": {}, "up": {}, "weapon": "hammer", "best": 0, "seen": [], "gems": 0, "xp": 0, "worn": [], "skins": [], "skin": "", "bag": {}, "stats": {}, "claimed": [], "day": {}}
	ok(p.load_from(copy) and Meta.got("r1") and Meta.worn() == ["stone"] and "fire" in p.war.skins and Meta.feat_have("kills") == 30 and Meta.deals()[0][3], "luu roi doc lai con du")
	p.war = {"stars": {}, "up": {}, "weapon": "hammer", "best": 0, "seen": []}; p.iron = 0


## Kho bau, nhan vat, ren bua, hang vang, che do Kho va danh tiep.
func _trade(p: Node) -> void:
	var Meta: GDScript = load("res://game/flail/meta.gd"); var Shop: GDScript = load("res://game/flail/shop.gd"); var Crew: GDScript = Meta.Crew
	var blank := func() -> void: p.war = {"stars": {}, "up": {}, "weapon": "hammer", "best": 0, "seen": []}; p.iron = 0; Meta.w()
	blank.call()
	# gia: goi to phai loi hon, goi ghep phai re hon mua le
	var rate := 9999.0
	for i in range(1, 7):
		var d: Dictionary = Shop.PACKS["gem_%d" % i]; var r: float = float(d.price) / d.what.gems
		ok(r < rate, "goi Pha Le %d loi hon goi nho hon" % i); rate = r
	for sku: String in Shop.PACKS:
		var d: Dictionary = Shop.PACKS[sku]
		ok(ResourceLoader.exists("res://assets/ui/%s.png" % d.pic) and String(Meta.describe(d.what)) != "", "goi %s co hinh va mo ta" % sku)
		for k: String in d.what: ok(ResourceLoader.exists("res://assets/ui/%s.png" % Meta.picture(k, d.what[k])), "hinh mon %s" % k)
		if d.get("once", false) and sku != "gold": ok(Shop.worth(sku) > d.price * 1.25, "goi %s re hon mua le (%d / %d)" % [sku, d.price, Shop.worth(sku)])
	ok(Shop.money(1234567) == "1.234.567đ" and Shop.money(900) == "900đ" and Shop.money(22000) == "22.000đ", "viet so tien")
	# mua
	ok(Shop.buy("starter").is_empty() and Shop.star_offer() == "", "chua qua man 3 thi chua ban goi khoi dau")
	ok(Shop.first_open() and Shop.buy("gem_1") == {"gems": 120, "arm": "dragon", "core": 5} and not Shop.first_open() and Meta.gems() == 120 and Shop.buy("gem_1") == {"gems": 60} and Meta.gems() == 180, "lan dau gap doi va co qua nap dau, lan sau thuong")
	p.war.stars = {"3": 1}
	ok(Shop.star_offer() == "starter" and not Shop.buy("starter").is_empty() and p.iron == 400 and Crew.cores() == 9 and Crew.outfit() == "dawn", "goi khoi dau giao du do")
	ok(Shop.buy("starter").is_empty() and Meta.gems() == 260, "goi mot lan khong mua lai duoc")
	# don tra roi ma chua giao: mo game lai thi giao dung mot lan
	var o: Dictionary = Shop.open_order("gem_2"); ok(Shop.settle(o.id).is_empty() and Meta.gems() == 260, "chua tra thi khong giao")
	o.state = "paid"
	var copy: Dictionary = JSON.parse_string(JSON.stringify(p.to_dict())); blank.call(); p.war.merge({"orders": [], "outfits": [], "card": {}}, true)
	for k: String in Meta.FRESH: p.war[k] = Meta.FRESH[k]
	ok(p.load_from(copy) and Meta.gems() == 260 and Shop.resume() == 1 and Meta.gems() == 560 and Shop.resume() == 0 and Meta.gems() == 560, "don do dang duoc giao dung mot lan")
	# gioi han
	Shop.set_cap(200000); var spent: int = Shop.month_spent()
	ok(spent == 22000 * 2 + 29000 + 49000 and Shop.refuse("gem_3") != "" and Shop.buy("gem_3").is_empty() and Shop.refuse("gem_1") == "", "gioi han nap moi thang")
	Shop.set_cap(0)
	# the thang
	var had: int = Meta.gems(); Shop.buy("card")
	ok(Meta.gems() == had + 80 and Shop.card_left() == 30 and Shop.card_due() == 1 and Shop.card_claim() == {"gems": 15} and Shop.card_claim().is_empty(), "the thang: nhan ngay va moi ngay mot lan")
	p.war.card.from = Meta.today() - 3; p.war.card.until = Meta.today() + 5
	ok(Shop.card_due() == 4 and Shop.card_claim().gems == 60, "quen may ngay thi nhan bu")
	Shop.buy("card"); ok(Shop.card_left() == 36, "gia han cong them ngay")
	p.war.card = {"from": Meta.today() - 10, "until": Meta.today() - 6}; had = Meta.gems(); Shop.buy("card")
	ok(Meta.gems() == had + 75 + 80 and Shop.card_left() == 30 and Shop.card_due() == 1, "the cu het han van tra not ngay chua nhan")
	# hang vang
	p.war.xp = 400; var at: int = Meta.road()[0]
	ok(not Meta.gold_claim(1) and Meta.GOLD.size() == Meta.ROAD.size(), "chua mua thi hang vang khoa")
	Shop.buy("gold"); ok(Meta.has_gold() and Meta.gold_claim(1) and not Meta.gold_claim(1) and not Meta.gold_claim(at + 1) and Shop.refuse("gold") != "", "mua roi thi nhan duoc cac bac da qua")
	# nhan vat, trang phuc
	blank.call()
	ok(Crew.hero() == "an" and not Meta.hero_buy("linh"), "chua co tien thi chua co Linh")
	p.war.stars = {}; for i in 15: p.war.stars[str(i + 1)] = 3
	ok(Crew.has_hero("linh") and Shop.refuse("linh") != "", "du 45 sao thi co Linh mien phi, khong moi mua nua")
	p.war.gems = 420 + 80; ok(Meta.hero_buy("thiet") and Crew.hero() == "thiet" and Meta.outfit_buy("forest") and Meta.gems() == 0 and not Meta.outfit_buy("royal"), "mua nhan vat va ao bang Pha Le")
	var kit: Dictionary = Campaign.kit(); ok(kit.life == 160 and kit.burst == 1 and kit.power > 1.1 and kit.spin < 0.8, "Thiet trau va manh nhung quay cham")
	p.war.hero = "linh"; kit = Campaign.kit(); ok(kit.life == -20 and is_equal_approx(kit.len, 290.0 / 255.0), "Linh xich dai, it mau hon")
	var s := field(); s.kit = {"slam_frost": 1}; var f := put(s, "siege", Vector2(1.5, 0)); f.hp = 900.0; s.fury = 1.0; s.slam()
	ok(f.frost > 2.0 and s.tally.freeze == 1, "Linh nen thi dong bang")
	# ren
	p.war.hero = "an"; p.iron = 80; p.war.bag = {}
	ok(not Crew.forge("hammer"), "thieu Loi ren thi khong ren duoc"); p.war.bag = {"core": 1}
	ok(Crew.forge("hammer") and p.iron == 0 and Crew.cores() == 0 and is_equal_approx(Campaign.kit().power, 41.0 / 40.0), "ren cap 1 them 1 suc dap")
	p.war.forge.hammer = 10; ok(Crew.forge_price("hammer").is_empty() and is_equal_approx(Campaign.kit().power, 50.0 / 40.0) and is_equal_approx(Campaign.kit().head, 1.12), "ren toi da")
	# che do Kho
	blank.call(); ok(not Campaign.hard_open(0), "chua ha trum thi chua co Kho"); p.war.stars = {"5": 1}; ok(Campaign.hard_open(0), "ha trum thi mo Kho")
	s = Sim.new(data, 1); s.kills = 9; var got: Dictionary = Meta.after(s, 1, true, 3, true); p.war_record(1, 3, 50, true)
	ok(got.core == 2 and got.gems == 5 and p.war_stars(1, true) == 3 and p.war_stars(1) == 0 and Meta.after(s, 1, true, 3, true).core == 0, "sao Kho dem rieng, thuong mot lan")
	ok(is_equal_approx(Campaign.level(3, true).tough, Campaign.level(3).tough * Campaign.HARD.tough), "Kho thi linh trau hon")
	# ruong vang: rương thu 6 chac chan co vet bua
	for turn in 4:
		p.war.dry = 0; p.war.skins = []; p.war.gems = 45 * 6; var hit := false
		for i in 6: hit = Meta.chest_open("chest_gold").has("skin") or hit
		ok(hit, "sau ruong vang the nao cung co vet bua")
	# danh tiep
	for n: int in [3, 23, 29]:
		s = Sim.new(Campaign.level(n), 1)
		for i in 60 * 90:
			if s.over(): break
			s.step()
		ok(s.phase == Sim.Phase.LOST, "dung im thi thua man %d" % n); s.rise()
		ok(s.phase == Sim.Phase.PLAY and s.life >= 300 and (s.ward() == null or s.ward().hp >= s.ward().max_hp * 0.5), "danh tiep duoc man %d" % n)
		for i in 120: s.step()
		ok(s.phase != Sim.Phase.LOST, "danh tiep xong khong thua ngay man %d" % n)
	blank.call()


func _skills(p: Node) -> void:
	var Meta: GDScript = load("res://game/flail/meta.gd"); var Crew: GDScript = Meta.Crew
	p.war = {"stars": {}, "up": {}, "weapon": "hammer", "best": 0, "seen": []}; Meta.w()
	ok(Crew.tiers("an") == 0 and not Crew.choose("an", 0, 0) and Crew.train("an", 70) == 1 and Crew.unspent("an") == 1, "choi du thi mo bac ky nang")
	ok(Crew.choose("an", 0, 1) and Campaign.kit().life == 100 and Crew.choose("an", 0, 0) and Campaign.kit().traits == ["spring"] and Campaign.kit().life == 0, "doi nhanh ky nang")
	for id: String in Crew.SKILLS:
		for tier: Array in Crew.SKILLS[id]:
			for o: Array in tier:
				ok(ResourceLoader.exists("res://assets/ui/%s.png" % o[2]), "hinh ky nang %s" % o[0])
				var k: Dictionary = {"head": 1.0}; for x: String in o[3]: if x != "plus": Crew._add(k, x, o[3][x])
				var s := Bot.play(Campaign.level(2), "good", 1, k); ok(s.over(), "ky nang %s choi het man" % o[0])
	# Vong gio
	var s := field(); s.kit = {"gale": 1}; var f := put(s, "foot", Vector2(3.2, 0)); f.hp = 500.0; f.max_hp = 500.0
	s.balls[0].vel = Vector2(0, 20); s._spun = TAU * 4.0; s._gale(); ok(f.vel.x > 3.0 and s._spun == 0.0, "vong gio day linh ra")
	# Lay lai suc, Bao tuyet
	s = field(); s.kit = {"mend_slam": 1, "wide_slam": 1}; s.life = 200; f = put(s, "foot", Vector2(5.6, 0)); s.fury = 1.0; s.slam()
	ok(s.life == 280 and f.hp < f.max_hp, "nen hoi tim va nen rong hon")
	# Bang vo
	s = field(); s.kit = {"shatter": 1}; f = put(s, "foot", Vector2(3, 0)); var g := put(s, "siege", Vector2(4, 0)); f.frost = 2.0; s._damage(f, 9999.0, Vector2.ZERO, 0.0)
	ok(g.frost > 1.0 and g.hp < g.max_hp, "bang vo lan sang ten ben canh")
	# Con loc
	s = field(); s.kit = {"whirl": 1}; s.fury = 1.0; s.slam(); for i in 120: s.step()
	ok(s.balls[0].vel.length() > Sim.SMASH, "con loc: khong cam tay bua van quay (%.1f)" % s.balls[0].vel.length())
	# Phan don, Khong guc
	s = field(); s.kit = {"burst": 2, "revive": 1}; s.life = 50; f = put(s, "foot", Vector2(1, 0)); s._hurt_an(f)
	ok(s.phase == Sim.Phase.PLAY and s.life == 200 and s.fury >= 0.5 and s.kit.revive == 0, "khong guc thi dung day mot lan")


## `half`: "a" va "b" la hai nua cua cac luat ngay, "hunt" la san trum; bo trong thi chay het.
func _modes(p: Node, half := "") -> void:
	var Meta: GDScript = load("res://game/flail/meta.gd"); var Modes: GDScript = load("res://game/flail/modes.gd")
	p.war = {"stars": {}, "up": {}, "weapon": "hammer", "best": 0, "seen": []}; p.iron = 0; Meta.w()
	ok(not Modes.daily_open() and not Modes.hunt_open(), "nguoi moi chua co che do phu")
	for i in 30: p.war.stars[str(i + 1)] = 2
	var seen := {}
	for d in 72:
		var t: Array = Modes.daily(d); seen[t[0]] = true; seen[t[1]] = true
	ok(seen.size() == Modes.TWISTS.size() + Modes.GROUNDS.size(), "du moi luat va moi san deu toi luot")
	for d in Modes.TWISTS.size():
		if half == "hunt" or half in ["a", "b"] and (half == "a") != (d % 2 == 0):
			continue
		var wins := 0; var line := ""
		for k in 3:
			var kit := gear(20); Modes.daily_kit(kit, d + 40)
			var s := Bot.play(Modes.daily_data(d + 40), "good", k, kit); wins += int(s.won()); line += " %ds/%d mau" % [s.tick / 60, s.life]
			ok(s.over(), "thu thach khong bi ket")
		print("thu thach %s san %d: %d/3%s" % [Modes.daily(d + 40)[0], Modes.daily(d + 40)[1], wins, line])
		ok(wins >= 1, "thu thach %s thang duoc" % Modes.daily(d + 40)[0])
	if half in ["a", "b"]:
		return
	var regions := []
	for k in 3:
		var kit := gear(22); var s := Sim.new(Modes.hunt_data(), k, kit); regions = [0]
		while not s.over() and s.tick < 60 * 600:
			Bot.act(s, "good"); s.step()
			for ev: Dictionary in s.events: if ev.name == "moved": regions.append(ev.region)
		print("san trum: %d/6 trum, %d giay, thang %s" % [s.wave + int(s.won()), s.tick / 60, s.won()])
		ok(s.over() and regions == range(regions.size()), "moi trum mot san")
	var s := Sim.new(Modes.hunt_data(), 1); s.wave = 3; var got: Dictionary = Modes.finish("hunt", s)
	ok(got.what == {"iron": 180, "gems": 12, "core": 3} and Modes.finish("hunt", s).what.is_empty() and Meta.gems() == 12, "san trum: moi trum thuong mot lan trong tuan")
	s.wave = 5; s.phase = Sim.Phase.WON; s.tick = 60 * 200; ok(Modes.finish("hunt", s).what.gems == 12 and Modes.hunt_log().best == 200 and Meta.feat_have("hunt") == 6, "ha du sau thi ghi ky luc")
	ok(Modes.finish("daily", s).what == Modes.DAILY_PAY and Modes.finish("daily", s).what.is_empty() and Modes.daily_done(), "thu thach ngay thuong mot lan")
	var best: int = p.war.best; Meta.after(s, -1, true, 0, false, 6); ok(p.war.best == best and int(p.war.stats.boss) == 6 and Meta.Crew.skill_xp("an") == 50, "che do phu cong so do, khong dung ky luc vo tan")
	p.war = {"stars": {}, "up": {}, "weapon": "hammer", "best": 0, "seen": []}; p.iron = 0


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
	var fed := false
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
		if not fed and top > Sim.SMASH and s.tick > 120:      # linh giu chang dung cho o xa: dua vai ten toi sat ben
			fed = true
			for i in 4: s.add("foot").at = s.an + Vector2.from_angle(i * 1.5) * 2.4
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
	s.goals[0].done = true
	s.an = s.goals[0].at + Vector2(0, -1.0); s.want = s.an
	var gate_till := Time.get_ticks_msec() + 9000
	while g.hud._modal == null and Time.get_ticks_msec() < gate_till:      # chay qua cong cua chang
		s.drag((s.aim() - s.an).limit_length(0.2)); await process_frame
	while g.hud._modal == null and Time.get_ticks_msec() < till + 4000: await process_frame
	ok(s.phase == Sim.Phase.CARDS and g.hud._modal != null, "het dot thi mo bang the")
	await create_timer(0.2).timeout
	await shot("the")
	g._pick(0)
	for i in 3: await process_frame
	ok(s.wave == 1 and g.hud._modal == null, "lay the thi sang dot 2")
	s.life = 40; s.safe = 0.0; s._hurt_an(Sim.Foe.new()); g._flush()
	ok(s.life == 200 and not g._ended, "thuoc mang theo cuu mot lan")
	s.life = 40; s.safe = 0.0; s._hurt_an(Sim.Foe.new()); g._flush()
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
	g.sim.life = 40; g.sim.safe = 0.0; g.sim._hurt_an(null); g._flush()
	await create_timer(1.6).timeout
	ok(int(p.war.best) == 0 and g.hud._modal != null, "thua thi hoi danh tiep truoc khi tinh ket qua")
	p.war.gems = 20; g._rise()
	ok(int(p.war.gems) == 5 and g.sim.phase == g.Sim.Phase.PLAY and g.hud._modal == null, "tra 15 Pha Le thi danh tiep")
	g._resume = 0.0; g.sim.life = 40; g.sim.safe = 0.0; g.sim._hurt_an(null); g._flush()
	await create_timer(1.6).timeout
	ok(p.war.best == 1 and g.hud._modal != null, "vo tan ghi ky luc, khong hoi lan hai")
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
	for id: String in ["map", "chapter", "workshop", "settings", "market", "road", "quests", "relics", "treasury", "crew", "offers", "arena", "board", "modes", "home"]:
		m.show_screen(id)
		for i in 2: await process_frame
		ok(m.screen == id and m._root.get_child_count() > 1, "mo man hinh " + id)
	ok((m._root.find_child("Nav_modes", true, false) as Button).disabled, "nguoi moi chua vao duoc cac che do")
	var Me: GDScript = load("res://game/flail/me.gd")      # ho so
	(m._root.find_child("Me", true, false) as Button).pressed.emit()
	ok(m._pop.find_child("Road", true, false) != null and Me.title() == "Bạn", "o ho so mo bang thong tin")
	(m._pop.find_child("Me_name", true, false) as Button).pressed.emit()
	(m._pop.find_child("Name", true, false) as LineEdit).text = "   "
	(m._pop.find_child("Name_save", true, false) as Button).pressed.emit(); ok(Me.title() == "Bạn", "ten trong thi khong luu")
	(m._pop.find_child("Name", true, false) as LineEdit).text = " Cọp  Mê Búa"
	(m._pop.find_child("Name_save", true, false) as Button).pressed.emit(); ok(Me.title() == "Cọp Mê Búa", "doi ten")
	ok(Me.clean("x".repeat(50)).length() == Me.LONGEST and Me.clean(" a \n  b ") == "a b", "ten dai thi cat bot")
	(m._pop.find_child("Me_look", true, false) as Button).pressed.emit()
	(m._pop.find_child("Pic_fortress", true, false) as Button).pressed.emit(); ok(Me.pic() == "hero/an", "anh con khoa thi khong doi")
	(m._pop.find_child("Pic_elder", true, false) as Button).pressed.emit(); ok(Me.pic() == "face_elder", "doi anh dai dien")
	(m._pop.find_child("Look_frames", true, false) as Button).pressed.emit()
	(m._pop.find_child("Frame_legend", true, false) as Button).pressed.emit(); ok(Me.frame() == "iron", "khung con khoa thi khong doi")
	for pic: Array in Me.pics(): ok(ResourceLoader.exists("res://assets/ui/%s.png" % pic[1]), "anh dai dien %s" % pic[0])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(p.to_dict())); p.war.me = {}
	ok(p.load_from(saved) and Me.title() == "Cọp Mê Búa" and Me.pic() == "face_elder", "ho so luu roi doc lai duoc")
	m._close_pop()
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
	for id: String in ["stone", "fang"]:
		m.pages._relic(id)
		ok(m._pop != null, "bang di vat " + id)
	m._close_pop()
	m.pages.feats = true; m.show_screen("quests")
	for i in 2: await process_frame
	ok(m._root.find_child("Feat_kills", true, false) != null, "trang thanh tich")
	m.show_screen("market")
	for i in 2: await process_frame
	(m._root.find_child("Deal_0", true, false) as Button).pressed.emit()
	for i in 2: await process_frame
	ok(m._pop != null and (m._root.find_child("Deal_0", true, false) as Button).disabled, "lay qua moi ngay o cho")
	# mua mot goi, xem thu roi mac ao, chon ky nang
	var had := int(p.war.gems)
	m.show_screen("treasury")
	for i in 2: await process_frame
	(m._root.find_child("Pack_gem_1", true, false) as Button).pressed.emit()
	ok(m._pop != null and int(p.war.gems) == had, "bam gia thi hoi lai truoc, chua giao gi")
	(m._pop.find_child("Buy_now", true, false) as Button).pressed.emit()
	for i in 2: await process_frame
	ok(int(p.war.gems) == had + 120 and p.war.orders.size() == 1 and m._pop != null, "xac nhan roi moi giao")
	m.vault.history(); ok(m._pop.find_child("Cap_200000", true, false) != null, "bang lich su nap")
	p.war.skill_xp = {"an": 60}; m.vault.page = "wear"; m.show_screen("crew")
	for i in 2: await process_frame
	(m._root.find_child("Wear_forest", true, false) as Button).pressed.emit()
	for i in 2: await process_frame
	ok(p.war.outfit == "forest" and int(p.war.gems) == had + 40, "mua ao bang Pha Le")
	(m._root.find_child("Page_skills", true, false) as Button).pressed.emit()
	for i in 2: await process_frame
	(m._root.find_child("Skill_0_0", true, false) as Button).pressed.emit()
	for i in 2: await process_frame
	ok(int(p.war.skills.an_0) == 0 and (m._root.find_child("Skill_1_0", true, false) as Button).disabled, "chon ky nang bac 1, bac 2 con khoa")
	(m._root.find_child("Hero_linh", true, false) as Button).pressed.emit()
	for i in 2: await process_frame
	(m._root.find_child("Hero_go", true, false) as Button).pressed.emit()
	for i in 2: await process_frame
	ok(m._pop != null and p.war.hero == "an", "thieu Pha Le thi bao thieu, khong giao")
	m.show_screen("home")
	p.iron = 100; m._open_level(1)
	var take := m._pop.find_child("Take_potion", true, false) as Button
	take.pressed.emit()
	ok(m._take == (["potion"] as Array[String]) and p.iron == 20, "mua va mang thuoc vao tran")
	m._play(1)
	for i in 6: await process_frame
