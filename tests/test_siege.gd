extends SceneTree
## Luat va do kho cua che do Thu Thanh: godot --headless --path . -s tests/test_siege.gd [-- --verbose --man=N]
## --man=N: chi do man N, de chay ba man cung luc cho nhanh.

const Sim := preload("res://game/siege/siege_sim.gd")
const Bot := preload("res://tests/siege_bot.gd")
var failed := 0
var passed := 0
var data: Dictionary
var only := 0


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("HONG: ", what)


func field(iron := 500) -> Sim:
	var s := Sim.new(data, 3)
	s.iron = iron
	s.phase = Sim.Phase.WAVE
	s._queue.append({"t": 1e9, "type": "foot", "lane": 0})
	return s


func put(s: Sim, type: String, lane: int, at: float) -> BattleSim.Enemy:
	s._spawn({"type": type, "lane": lane})
	var e: BattleSim.Enemy = s.enemies.back()
	e.s = at
	return e


func trap(s: Sim, kind: String, pad: int) -> void:
	s.shop[0] = kind
	ok(s.buy(0, pad), "mua " + kind)
	s.pads[pad].cool = 0.0


func _init() -> void:
	data = GameData._read("res://data/siege.json")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--man="):
			only = int(a.get_slice("=", 1))
	_rules()
	_levels()
	print("%d dat, %d hong" % [passed, failed])
	quit(1 if failed else 0)


func _rules() -> void:
	var s := field(0)
	ok(not s.buy(0, 0) and s.pads[0] == null, "het Sat khong mua duoc")
	s = field()
	trap(s, "ballista", 0)
	var cost := 500 - s.iron
	ok(cost == 10, "tru dung gia")
	s.shop[1] = "hammer"; ok(not s.buy(1, 0) and s.pads[0].level == 1, "khong dat de len bay khac loai")
	s.shop[1] = "ballista"; ok(s.buy(1, 0) and s.pads[0].level == 2, "mua chong len cung loai thi ghep")
	s.shop[1] = "ballista"; ok(not s.buy(1, 0), "khac cap khong ghep")
	trap(s, "ballista", 1); trap(s, "hammer", 2)
	ok(s.move(1, 0) and s.pads[1].level == 2 and s.pads[0].level == 1, "khac cap thi doi cho")
	ok(s.pads[0].pad == 0 and s.pads[1].pad == 1, "doi cho thi so be dung")
	ok(s.move(2, 5) and s.pads[2] == null and s.pads[5].pad == 5, "doi sang be trong")
	var before := s.iron
	var got := s.sell(5); ok(got > 0 and s.iron == before + got and s.pads[5] == null, "ban duoc tien")
	# tung bay
	s = field(); trap(s, "ballista", 4)
	var a := put(s, "foot", 0, 5.0); var b := put(s, "foot", 1, 9.0); s.step()
	ok(b.hp < b.max_hp and a.hp == a.max_hp, "no ban ten di dau")
	s = field(); trap(s, "hammer", 4); a = put(s, "foot", 0, 8.0); b = put(s, "foot", 1, 9.0); var c := put(s, "foot", 0, 12.0); s.step()
	ok(a.hp < a.max_hp and b.hp < b.max_hp and c.hp == c.max_hp, "bua danh ca hai lan trong tam")
	s = field(); trap(s, "spikes", 4); a = put(s, "armored", 0, 8.0); b = put(s, "foot", 1, 8.0); s.step()
	ok(is_equal_approx(a.max_hp - a.hp, 14.0) and b.hp == b.max_hp, "chong xuyen giap, chi lan sat ben")
	s = field(); trap(s, "bridge", 4); a = put(s, "foot", 0, 8.0); s.step(); ok(a.s < 6.0, "cau day lui")
	s = field(); trap(s, "cage", 4); a = put(s, "foot", 0, 8.0); b = put(s, "armored", 1, 8.0); s.step()
	var at := b.s
	for i in 30: s.step()
	ok(s.held.has(b.id) and b.s == at and a.s > 8.5, "long nhot ten khoe nhat")
	for i in 90: s.step()
	ok(b.s > at, "het gio thi di tiep")
	s = field(); trap(s, "stone", 8); a = put(s, "foot", 0, 8.0); b = put(s, "foot", 1, 8.6); s.step()
	ok(a.hp == a.max_hp, "da con dang bay")
	for i in 24: s.step()
	ok(a.hp < a.max_hp and b.hp < b.max_hp, "da roi trung dam dang di")
	# san hat
	s = field(); ok(not s.fling(), "chua day khong hat")
	for i in 14: put(s, "foot", i % 2, Sim.PLATE - Sim.PLATE_HALF - 0.01)
	s.step(); s.step(); ok(s.charge > 0.999, "linh giam len thi day")
	var iron := s.iron
	var boss := put(s, "bronze", 0, Sim.PLATE); var hp := boss.hp
	ok(s.fling() and s.enemies == [boss] and boss.hp == hp and s.guard[boss.id] < s.guard_max and boss.s < 5.0, "hat sach linh, trum lui va mon khien")
	ok(s.charge == 0.0 and s.flung == 14 and s.iron == iron + 14 * 2 + 24, "hat duoc thuong Sat")
	s.charge = 1.0; boss.s = 12.0; ok(not s.fling() and s.charge == 1.0, "khong co ai tren san thi khong phi suc")
	_throw()
	s = field(); s.gate_hp = 5.0; put(s, "foot", 0, 15.99); s.step(); ok(s.phase == Sim.Phase.LOST, "cong vo thi thua")


## Cho moi thu bay va lan xong.
func settle(s: Sim) -> Array[String]:
	var seen: Array[String] = []
	for i in 40:
		s.step()
		for e in s.events:
			seen.append(e.name)
	return seen


func _throw() -> void:
	# nhe bay xa, nang roi gan, khong ai bay khoi duong
	var s := field()
	var light := put(s, "runner", 1, Sim.PLATE); put(s, "siege", 1, Sim.PLATE)
	var far := s.volley(Vector2(1.2, 1.0))
	ok(far.size() == 2 and far[0].enemy == light and far[0].s < far[1].s - 1.0, "nhe bay xa hon nang")
	for at: Vector2 in [Vector2(-9, -9), Vector2(9, 99)]:
		for q in s.volley(at):
			ok(absf(q.x) <= 2.0 and q.s > 0.0 and q.s < Sim.GATE, "ngam qua tay van roi tren duong")
	# nem vao dam sau: ten bi trung lan nguoc, xo nga ten dung sau nua
	s = field()
	for i in 4: put(s, "foot", 1, Sim.PLATE)
	var hit := put(s, "armored", 1, 3.2); var next := put(s, "foot", 1, 1.3); var other := put(s, "foot", 0, 3.2)
	s.charge = 1.0
	var aim := Vector2(1.2, 3.5)
	var told := s.in_reach(s.volley(aim))
	ok(hit in told and not other in told, "vong ngam bao dung ai se trung")
	var iron := s.iron
	ok(s.fling(aim) and s.thrown.size() == 4 and s.enemies.size() == 3 and hit.hp == hit.max_hp, "dan con dang bay thi chua ai dau")
	var seen := settle(s)
	ok(seen.count("crash") == 4 and hit.hp < hit.max_hp and hit.s < 3.0, "roi trung thi dau va lan nguoc")
	ok("bump" in seen and next.hp < next.max_hp, "lan trung ten dung sau thi ten do cung nga")
	ok(other.hp == other.max_hp and other.s > 3.2, "lan ben kia khong sao")
	ok(s.felled == 2 and s.best_chain == 2 and s.iron > iron, "dem dung so ten nga (%d)" % s.felled)
	ok(s.rolling.is_empty() and s.thrown.is_empty(), "nga xong thi dung day")
	var stood := hit.s
	settle(s); ok(hit.s > stood, "het choang thi di tiep")
	# keo thang (nhu huong dan chi) phai trung ca hai lan, khong roi vao khe giua
	s = field()
	for i in 4: put(s, "foot", i % 2, Sim.PLATE)
	var left := put(s, "foot", 0, 3.0); var right := put(s, "foot", 1, 3.0)
	told = s.in_reach(s.volley(Vector2(0, 3.2)))
	ok(left in told and right in told, "ngam thang thi trung ca hai lan")
	for x: float in [-1.0, -0.6, -0.3, 0.3, 0.6, 1.0]:
		ok(not s.in_reach(s.volley(Vector2(x, 3.2))).is_empty(), "ngam lech %.1f van trung it nhat mot lan" % x)
	# dang bi nhot ma trung dan thi vang khoi long
	s = field(); put(s, "armored", 0, Sim.PLATE); hit = put(s, "armored", 0, 3.5); s.held[hit.id] = 9.0; s.charge = 1.0
	s.fling(Vector2(-1.2, 3.0)); settle(s); ok(not s.held.has(hit.id), "trung dan thi vang khoi long")
	# khien trum: bay gan nhu vo dung, linh nem vao moi vo
	s = field(); s._spawn({"type": "bronze", "lane": 1}); var boss: BattleSim.Enemy = s.enemies.back(); boss.s = 3.0
	ok(s.guard.has(boss.id), "trum ra tran co khien")
	s._damage(boss, 100.0, true); ok(is_equal_approx(boss.max_hp - boss.hp, 100.0 * Sim.GUARDED), "con khien thi bay chi an mot phan tu")
	var hp := boss.hp
	for i in 10: put(s, "foot", i % 2, Sim.PLATE)
	s.charge = 1.0; s.fling(Vector2(1.2, 3.0)); seen = settle(s)
	ok("guard_broken" in seen and not s.guard.has(boss.id) and boss.hp < hp + 1.0, "nem du suc nang thi vo khien")
	hp = boss.hp; s._damage(boss, 100.0, true); ok(is_equal_approx(hp - boss.hp, 100.0), "vo khien thi an du don")
	# trum con khien ma het dan thi goi them linh
	s = field(); s._spawn({"type": "bronze", "lane": 1}); s.enemies.back().s = 1.0
	for i in int(Sim.CALL_TIME / Sim.DT) + 60: s.step()
	ok(s.enemies.size() > 3, "trum tu goi them linh, luc nao cung co dan")
	# chua roi het thi chua xong dot
	s = Sim.new(data, 1, 0); s.phase = Sim.Phase.WAVE; s._queue.clear(); put(s, "foot", 0, Sim.PLATE); s.charge = 1.0; s.fling()
	s.step(); ok(s.phase == Sim.Phase.WAVE, "dan con bay thi dot chua xong")
	settle(s); ok(s.phase != Sim.Phase.WAVE, "roi het thi xong dot")


func _levels() -> void:
	for n in range(1, 4):
		if only > 0 and n != only:
			continue
		var res := {}
		for kind: String in ["idle", "nomerge", "nofling", "tap", "casual", "good"]:
			var line := "man %d %-8s" % [n, kind]
			var wins := 0
			var hp := 0.0
			var three := 0
			var tries := 1 if kind == "idle" else 6
			for k in tries:
				var s := Bot.play(data, n, kind, k)
				wins += int(s.phase == Sim.Phase.WON)
				hp += s.gate_hp / tries
				three += int(s.stars().count(true) == 3)
				line += " | %s %3.0f%% d%d %3.0fs nga%d ghep%d mua%d" % ["T" if s.phase == Sim.Phase.WON else "x", s.gate_hp, s.wave + 1, s.tick * Sim.DT, s.felled, s.merges, s.bought]
				if kind == "good":
					ok(s.tick * Sim.DT > 80 and s.tick * Sim.DT < 290, "man %d dai 1,3-4,8 phut (%d)" % [n, s.tick * Sim.DT])
			res[kind] = [wins, hp, three]
			if OS.get_cmdline_user_args().has("--verbose"):
				print(line)
		ok(res.idle[0] == 0, "man %d: khong lam gi phai thua" % n)
		ok(res.good[0] == 6 and res.good[2] >= 4, "man %d: choi tot thang ca, da so 3 sao (%s)" % [n, res.good])
		ok(res.casual[0] >= 5, "man %d: choi thuong van thang (%s)" % [n, res.casual])
		ok(n < 3 or res.nomerge[1] <= res.good[1] - 40.0, "man %d: khong ghep phai thiet ro (%s)" % [n, res.nomerge])
		ok(n < 2 or res.nofling[1] <= res.good[1] - 15.0, "man %d: khong hat phai thiet ro (%s)" % [n, res.nofling])
		ok(n < 2 or res.tap[2] <= res.good[2] - 3, "man %d: khong ngam thi mat sao (%s)" % [n, res.tap])
