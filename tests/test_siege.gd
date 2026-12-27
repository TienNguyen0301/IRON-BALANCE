extends SceneTree
## Luat va do kho cua che do Thu Thanh: godot --headless --path . -s tests/test_siege.gd [-- --verbose]

const Sim := preload("res://game/siege/siege_sim.gd")
const Bot := preload("res://tests/siege_bot.gd")
var failed := 0
var passed := 0
var data: Dictionary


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
	ok(s.fling() and s.enemies == [boss] and boss.hp < hp and boss.s < 5.0, "hat sach linh, trum lui")
	ok(s.charge == 0.0 and s.flung == 14 and s.iron == iron + 14 * 2 + 24, "hat duoc thuong Sat")
	s.charge = 1.0; boss.s = 12.0; ok(not s.fling() and s.charge == 1.0, "khong co ai tren san thi khong phi suc")
	s = field(); s.gate_hp = 5.0; put(s, "foot", 0, 15.99); s.step(); ok(s.phase == Sim.Phase.LOST, "cong vo thi thua")


func _levels() -> void:
	for n in range(1, 4):
		var res := {}
		for kind: String in ["idle", "nomerge", "nofling", "casual", "good"]:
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
				line += " | %s %3.0f%% d%d %3.0fs hat%d ghep%d mua%d" % ["T" if s.phase == Sim.Phase.WON else "x", s.gate_hp, s.wave + 1, s.tick * Sim.DT, s.flung, s.merges, s.bought]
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
