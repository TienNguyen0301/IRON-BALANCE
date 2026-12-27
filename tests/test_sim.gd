extends SceneTree
## godot --headless --path . -s tests/test_sim.gd     (them -- --verbose de xem tung man)
## godot ... -- --only=levels chi chay cac bai co ten do; --skip=levels bo qua

var failed := 0
var passed := 0
var types := GameData.enemies()


func _init() -> void:
	for m in get_method_list():
		if m.name.begins_with("test_") and _chosen(m.name):
			call(m.name)
	print("%d dat, %d hong" % [passed, failed])
	quit(1 if failed else 0)


func _chosen(id: String) -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only=") and not id.contains(a.get_slice("=", 1)) or a.begins_with("--skip=") and id.contains(a.get_slice("=", 1)):
			return false
	return true


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("HONG: ", what)


func near(a: float, b: float, what: String, tol := 0.01) -> void:
	ok(absf(a - b) <= tol, "%s: %.4f, can %.4f" % [what, a, b])


## Tran trong, da vao dot danh, con mot dich cho rat lau moi ra nen tran khong tu ket thuc.
func arena(side := "L") -> BattleSim:
	var s := BattleSim.new({"gate_hp": 100, "load_side": side, "goal": {"type": "fires", "value": 1},
		"waves": [[{"t": 9999, "type": "foot", "lane": "L", "n": 1}]]}, types)
	s.skip_prep()
	s.step()
	return s


func put(s: BattleSim, type: String, lane: int, at: float, frozen := true) -> BattleSim.Enemy:
	s._spawn(type, lane)
	var e: BattleSim.Enemy = s.enemies.back()
	e.s = at
	if frozen:
		e.speed = 0.0
	return e


func run(s: BattleSim, seconds: float) -> Array[String]:
	var names: Array[String] = []
	for i in roundi(seconds / BattleSim.DT):
		s.step()
		for ev in s.events:
			names.append(ev.name)
	return names


func charged(side := "L") -> BattleSim:
	var s := arena(side)
	var e := put(s, "armored", 0 if side == "L" else 1, 7.0)
	run(s, 2.0)
	s.enemies.erase(e)
	return s


func test_loads() -> void:
	var s := arena()
	put(s, "foot", 0, 7.0); put(s, "foot", 0, 7.5); put(s, "armored", 0, 6.5); put(s, "foot", 1, 7.0)
	run(s, 0.1)
	near(s.machine.loads[0], 5.0, "tai trai"); near(s.machine.loads[1], 1.0, "tai phai")
	run(s, 5.0)
	near(s.machine.loads[0], 5.0, "khong dem hai lan")
	s.enemies.clear(); s.step()
	near(s.machine.loads[0] + s.machine.loads[1], 0.0, "dich bien mat thi het tai")


func test_enter_and_leave() -> void:
	var s := arena()
	var e := put(s, "foot", 0, 5.8, false)
	s.step(); near(s.machine.loads[0], 0.0, "chua vao san")
	run(s, 0.2); near(s.machine.loads[0], 1.0, "da vao san")
	e.s = 8.14
	run(s, 0.1); near(s.machine.loads[0], 0.0, "da roi san")


func test_document_example() -> void:
	var s := arena()                            # muc 3: delta 4 -> 0,64/giay, toi 0,7 sau ~1,1 giay
	put(s, "foot", 0, 7.0); put(s, "foot", 0, 7.0); put(s, "armored", 0, 7.0); put(s, "foot", 1, 7.0)
	run(s, 1.0); near(s.machine.x, 0.64, "x sau 1 giay"); ok(s.machine.trap != BattleSim.Trap.READY, "chua READY o 1 giay")
	run(s, 0.1333); ok(s.machine.trap == BattleSim.Trap.READY, "READY sau 1,13 giay")


func test_direction_and_balance() -> void:
	var s := arena()
	put(s, "foot", 1, 7.0); run(s, 1.0); near(s.machine.x, -0.16, "lech phai")
	put(s, "foot", 0, 7.0); run(s, 1.0); near(s.machine.x, -0.16, "can bang thi dung yen")
	s.enemies.clear(); run(s, 1.0); near(s.machine.x, 0.0, "san trong tra ve 0")
	put(s, "armored", 1, 7.0); run(s, 4.0)
	near(s.machine.x, -1.0, "chan o -1"); ok(s.machine.trap != BattleSim.Trap.READY, "nguoc chieu khong nap")
	var r := arena("R")
	put(r, "armored", 1, 7.0); run(r, 2.0); ok(r.machine.trap == BattleSim.Trap.READY, "man nap ben phai")


func test_brake() -> void:
	var s := arena()
	s.set_brake(true); put(s, "armored", 0, 7.0); run(s, 2.0)
	near(s.machine.x, 0.0, "phanh giu vi tri"); ok(s.machine.trap == BattleSim.Trap.IDLE, "phanh khong sinh nang luong")
	s.set_brake(false); run(s, 0.5); near(s.machine.x, 0.24, "nha phanh thi chay")


func test_fire_once() -> void:
	var s := arena()
	s.fire(); ok(run(s, 0.1).has("not_ready") and s.fires == 0, "chua READY khong danh")
	s = charged()
	s.machine.power = BattleSim.READY_AT
	var foot := put(s, "foot", 0, 12.0)
	var guard := put(s, "armored", 1, 12.0)
	var away := put(s, "foot", 0, 14.0)
	s.fire(); s.fire(); s.step(); s.fire()
	var ev := run(s, 1.0)
	ok(s.fires == 1 and ev.count("strike") == 1, "hai lenh trung chi danh mot lan")
	ok(not s.enemies.has(foot) and s.enemies.has(away), "chi trung trong vung danh"); near(guard.hp, 20.0, "linh giap con 20")
	s.fire(); run(s, 0.1); ok(s.fires == 1, "dang hoi khong danh duoc")


func test_power() -> void:
	var s := arena()
	var e := put(s, "armored", 0, 7.0)
	run(s, 1.5); s.set_brake(true); run(s, 0.5); near(s.damage(), 90.0, "vua chot danh 90", 3.0)
	s.set_brake(false); run(s, 1.0); near(s.damage(), 120.0, "keo het co danh 120")
	s.enemies.erase(e); run(s, 3.0); near(s.damage(), 120.0, "chot giu nguyen luc khi san tra ve")
	put(s, "armored", 0, 12.0); s.fire(); run(s, 0.4); ok(s.kills == 1, "du luc ha linh giap mot cu"); near(s.machine.power, 0.0, "danh xong het luc")


func test_reset_required() -> void:
	var s := arena()
	var e := put(s, "armored", 0, 7.0)
	run(s, 3.0); s.fire(); run(s, 6.0)
	ok(s.machine.trap == BattleSim.Trap.RESET, "san van lech thi chua nap lai")
	s.enemies.erase(e); run(s, 2.0); ok(s.machine.trap == BattleSim.Trap.IDLE, "ve tam thi nap lai duoc")


func test_overload() -> void:
	var s := arena()
	s.set_brake(true)
	for i in 3:
		put(s, "armored", 0, 7.0)
	var ev := run(s, 2.0); near(s.machine.tension, 0.5, "cang 25%/giay"); ok(ev.count("overload") == 1, "bao qua tai mot lan")
	s.set_brake(false); run(s, 1.3); var peak := s.machine.tension
	run(s, 1.0); ok(s.machine.tension < peak, "san cham day thi xich nghi")
	s.set_brake(true); s.machine.x = 0.5
	ok(run(s, 5.0).count("broken") == 1 and s.machine.broken, "giu lau thi dut")
	s.fire(); run(s, 0.1); ok(s.fires == 0, "dut xich khong danh duoc")
	s.enemies.clear(); s.repair(); s.repair(); run(s, 2.6)
	ok(not s.machine.broken and s.quick_repairs == 0, "sua nhanh")
	s.machine.tension = 0.999; s.machine.x = 0.0
	for i in 3:
		put(s, "armored", 0, 7.0)
	run(s, 0.1); s.repair(); run(s, 3.0); ok(s.machine.broken, "het luot sua nhanh")
	run(s, 7.5); ok(not s.machine.broken, "tho tu noi sau 10 giay")


func test_gate_and_end() -> void:
	var s := arena()
	put(s, "armored", 0, 15.99, false); run(s, 0.1); near(s.gate_hp, 75.0, "cong mat mau")
	put(s, "captain", 0, 15.99, false)
	ok(run(s, 0.1).has("lost") and s.phase == BattleSim.Phase.LOST, "cong 0 mau thi thua")
	var t := s.tick; run(s, 1.0); ok(s.tick == t, "thua thi dung mo phong")


func test_restart_is_clean() -> void:
	var a := SimBot.play(GameData.level(4), types, "good")
	var b := SimBot.play(GameData.level(4), types, "good")
	ok(a.tick == b.tick and a.kills == b.kills and a.gate_hp == b.gate_hp, "cung thao tac cho cung ket qua")
	var c := BattleSim.new(GameData.level(4), types)
	ok(c.gate_hp == c.gate_max and c.enemies.is_empty() and c.machine.x == 0.0 and c.machine.trap == BattleSim.Trap.IDLE, "choi lai sach")


## Lam dung tung chu cua huong dan man 1 thi dot dau phai dap trung ca ba linh.
func test_tutorial_script() -> void:
	var s := BattleSim.new(GameData.level(1), types)
	while not s.over() and s.wave == 0 and s.kills == 0:
		if s.machine.trap == BattleSim.Trap.READY and s.targets() >= 3:
			s.fire()
		s.step()
	ok(s.kills == 3 and s.gate_hp == s.gate_max, "huong dan man 1 dan toi combo 3 (duoc %d)" % s.kills)
	s = BattleSim.new(GameData.level(2), types)
	var said: Array[String] = []
	while not s.over() and s.wave == 0 and s.kills == 0:
		var say := s.advice()[0]
		if say != "" and (said.is_empty() or said.back() != say):
			said.append(say)
		s.set_brake(say == "hold" or say == "" and s.machine.braked)
		if s.machine.trap == BattleSim.Trap.READY and s.targets() >= 5:
			s.fire()
		s.step()
	ok(said.slice(0, 2) == ["hold", "release"] and s.kills >= 5, "man 2 day giu roi nha, mot bua ha ca dam (duoc %d)" % s.kills)


## Tran nhieu cum dung bo cuc that, dich do tay vao.
func field(traps: Array, extra := {}) -> BattleSim:
	var at := [[5.5, 9.2], [12.7, 16.4]] if traps.size() == 2 else [[4.5, 7.9], [11.0, 14.4], [17.5, 20.9]]
	var machines := []
	for i in traps.size():
		machines.append({"platform": at[i][0], "strike": at[i][1], "trap": traps[i], "side": "L"})
	var level := {"id": 99, "gate_hp": 200, "gate_at": 24.0, "goal": {"type": "misses", "value": 0}, "machines": machines,
		"waves": [[{"t": 9999, "type": "foot", "lane": "L", "n": 1}], [{"t": 9999, "type": "foot", "lane": "L", "n": 1}]]}
	level.merge(extra)
	var s := BattleSim.new(level, types)
	s.skip_prep()
	s.step()
	return s


func arm(s: BattleSim, i := 0) -> void:
	s.machines[i].trap = BattleSim.Trap.READY
	s.machines[i].power = 1.0


func test_machines_are_independent() -> void:
	var s := field(["hammer", "hammer"])
	put(s, "armored", 0, 5.5); put(s, "foot", 1, 12.7)
	s.set_brake(true, 1); run(s, 1.0)
	near(s.machines[0].x, 0.48, "cum A nghieng"); near(s.machines[1].x, 0.0, "cum B bi phanh rieng")
	near(s.machines[1].loads[1], 1.0, "tai dung cum")
	arm(s, 1); s.fire(0); run(s, 0.1); ok(s.fires == 0, "danh cum A chua chot thi khong an sang cum B")
	s.fire(1); run(s, 0.1); ok(s.fires == 1 and s.machines[1].trap == BattleSim.Trap.FIRING, "danh dung cum B")


func test_spikes() -> void:
	var s := field(["spikes", "hammer"]); arm(s)
	var f := put(s, "foot", 0, 8.0); var g := put(s, "foot", 1, 11.0); var a := put(s, "armored", 1, 9.0); var far := put(s, "foot", 0, 12.0)
	s.fire(); run(s, 0.3)
	ok(not s.enemies.has(f) and not s.enemies.has(g) and s.enemies.has(far), "chong danh dai ca hai lan"); near(a.hp, 80.0, "linh giap chiu nua don nhe")


func test_bridge() -> void:
	var s := field(["bridge", "hammer"]); arm(s)
	var f := put(s, "foot", 0, 9.0, false); s.fire(); run(s, 0.3)
	ok(f.s < 6.3 and f.on_platform and f.slow > 0.0, "cau hat dich ve lai san can"); ok(f.hp > 0.0, "cau khong giet"); near(s.machine.loads[0], 1.0, "dich lai de len san")


func test_ballista() -> void:
	var s := field(["ballista", "hammer"]); arm(s)
	var front := put(s, "armored", 0, 9.0); var second := put(s, "armored", 0, 5.0); var other := put(s, "foot", 1, 8.0); var fourth := put(s, "foot", 0, 3.0); var last := put(s, "foot", 0, 1.5)
	s.fire(); run(s, 0.3)
	ok(not s.enemies.has(front) and s.enemies.has(other), "no trung ke di dau, khong sang lan khac"); near(second.hp, 20.0, "xuyen con nua luc")
	ok(not s.enemies.has(fourth) and s.enemies.has(last), "xuyen toi da ba ten")


func test_flip_and_link() -> void:
	var s := field(["hammer", "hammer"])
	ok(not s.flip_side(0), "man khong co bo chia luc thi khong doi ben")
	s = field(["hammer", "hammer"], {"diverter": true, "link": true})
	ok(s.flip_side(0) and s.machines[0].side == 1 and s.machines[1].side == 0, "doi ben dung cum"); ok(not s.flip_side(0), "dang gat can thi chua doi tiep")
	run(s, 1.1); arm(s); ok(not s.flip_side(0), "da chot thi khong doi")
	put(s, "foot", 0, 9.0); var a := put(s, "siege", 0, 16.0); arm(s, 1); s.fire(0); run(s, 0.4); s.fire(1); run(s, 0.4)
	near(a.hp, 160.0 - 120.0 * 1.3, "lien hoan manh hon 30%")


func test_enemy_skills() -> void:
	var s := field(["hammer", "hammer"])
	var near_drum := put(s, "foot", 0, 2.0, false); put(s, "support", 1, 2.0, false); var alone := put(s, "foot", 0, 20.0, false)
	s.step(); ok(near_drum.hasted and not alone.hasted, "linh trong chi thuc dong doi o gan")
	s = field(["hammer", "hammer"]); put(s, "breaker", 0, 5.5)
	run(s, 1.0); near(s.machine.tension, 0.0, "gong truoc khi giat"); var ev := run(s, 0.3); ok(ev.count("strain") == 1 and s.machine.tension > 0.3, "giat xich mot lan")
	ok(run(s, 3.0).count("strain") == 0, "khong giat lan hai")
	s = field(["hammer", "hammer"]); s.set_brake(true); put(s, "warden", 0, 5.5); run(s, 1.0); ok(s.machine.x > 0.3, "Cai Xich lam phanh vo hieu")


func test_shatter_parry() -> void:
	for hold: bool in [false, true]:
		var s := field(["hammer", "hammer"]); var e := put(s, "shatter", 0, 3.0); e.cool = 0.0
		ok(run(s, 0.1).has("warn") and s.machines[0].warned > 2.0, "bao truoc 3 giay")
		run(s, 2.7); s.set_brake(hold, 0); run(s, 0.4)
		ok(s.machines[0].tension < 0.15 if hold else s.machines[0].tension > 0.4, "giu phanh dung luc thi do duoc" if hold else "khong do thi xich cang")


func test_boss_phase() -> void:
	var s := field(["hammer", "hammer"]); arm(s); s.machine.power = 1.0
	var e := put(s, "bronze", 0, 9.0); e.hp = 360.0
	s.fire(); var ev := run(s, 0.4)
	ok(ev.has("phase") and e.lane == 1 and e.s <= 1.01, "vo giap thi doi lan va lui ve dau duong"); ok(s._queue.size() >= 2, "goi them linh")
	s = field(["hammer", "hammer"]); arm(s); e = put(s, "bronze", 0, 9.0); s.fire(); run(s, 0.4); near(e.s, 3.5, "don nang hat trum lui qua san can")
	var b := put(s, "fortress", 1, 5.5); var w := b.weight; run(s, 6.1); ok(b.weight != w, "Cu Thu Thanh doi the thi doi trong luong")


func test_cards() -> void:
	var s := field(["hammer", "bridge"], {"cards": true})
	s._queue.clear(); s.enemies.clear(); run(s, 0.1)
	ok(s.phase == BattleSim.Phase.CARDS and s.cards.size() == 3, "het dot thi hien ba the"); ok(s.cards[0] != s.cards[1] and s.cards[1] != s.cards[2] and s.cards[0] != s.cards[2], "ba the khac nhau")
	var t := s.tick; run(s, 1.0); ok(s.tick == t, "chon the thi dung thoi gian")
	s.pick(-1); ok(s.phase == BattleSim.Phase.BREAK and s.taken.is_empty(), "bo qua duoc")
	for id: String in Cards.ALL:
		var c := field(["hammer", "bridge"], {"cards": true}); c.gate_hp = 100.0; c.machine.tension = 0.5; c._take(id)
		var changed: bool = {"chain": c.load_limit == 9.0, "ready": is_equal_approx(c.ready_at(), 0.6), "area": c.reach_back(c.machine) > 1.9, "damage": c.damage() > 90.0 * 1.1, "cool": c.cooldown() < 1.7, "combo": c.slow_bonus > 1.0, "repair": c.quick_repairs == 2 and c.machine.tension == 0.0, "gate": c.gate_hp == 140.0}[id]
		ok(changed, "the %s co tac dung" % id)
	ok(not Cards.useful(field(["spikes", "ballista"]), "area"), "khong moi the vo dung")


func test_workshop() -> void:
	var s := BattleSim.new(GameData.level(1), types, {"chain": 2, "brake": 1, "machine": 3, "gate": 4})
	near(s.load_limit, 9.0, "xich"); near(s.tension_up, 0.92, "phanh"); near(s.charge_up, 1.18, "may"); near(s.gate_max, float(GameData.level(1).gate_hp) + 40.0, "cong")
	ok(Workshop.reward(1, 0, 1) == 100 and Workshop.reward(1, 0, 3) == 150 and Workshop.reward(1, 3, 3) == 20 and Workshop.reward(1, 0, 0) == 0, "thuong Sat theo sao, choi lai it hon")
	ok(Workshop.price("gate", 0) == 120 and Workshop.price("gate", 4) == -1, "nang cap co tran")


func test_data() -> void:
	var story := GameData.story()
	for id: String in story:
		var n := int(id.get_slice("_", 1)); ok(n >= 1 and n <= GameData.LEVEL_COUNT, "canh truyen %s dung man" % id)
		for l: Array in story[id]:
			ok(l[0] == "" or ResourceLoader.exists("res://assets/ui/face_%s.png" % l[0]), "co chan dung " + l[0])
	for id: String in types:
		ok(ResourceLoader.exists("res://assets/models/%s.glb" % types[id].model), "co model " + id)
	for id: String in Cards.ALL:
		ok(ResourceLoader.exists("res://assets/ui/card_%s.png" % id), "co tranh the " + id)


## Chia nho de chay song song: -- --levels=1-8
func test_levels() -> void:
	var from := 1
	var to := GameData.LEVEL_COUNT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--levels="):
			from = int(a.get_slice("=", 1).get_slice("-", 0))
			to = int(a.get_slice("=", 1).get_slice("-", 1))
	for n in range(from, to + 1):
		var level := GameData.level(n)
		ok(level.id == n and level.waves.size() == 5, "man %d du 5 dot" % n)
		var line := "man %2d" % n
		var res := {}
		for kind in ["idle", "basic", "casual", "good", "guided", "nobrake"]:
			var s := SimBot.play(level, types, kind)
			res[kind] = s
			line += " | %s: %s %3ds cong %3d combo %d dap %d/%d dut %d sao %d" % [kind, "THANG" if s.phase == BattleSim.Phase.WON else "thua ", s.tick * BattleSim.DT, s.gate_hp, s.best_combo, s.fires - s.misses, s.fires, s.breaks, s.stars().count(true)]
		if OS.get_cmdline_user_args().has("--verbose"):
			print(line)
		ok(res.idle.phase == BattleSim.Phase.LOST, "man %d: khong lam gi phai thua" % n)
		ok(n > 1 or res.basic.phase == BattleSim.Phase.WON, "man 1: nguoi moi choi don gian van thang")
		ok(res.casual.phase == BattleSim.Phase.WON, "man %d: nguoi choi thuong thang duoc khi chua nang cap" % n)
		ok(res.good.stars().count(true) == 3, "man %d: choi tot phai duoc 3 sao" % n)
		ok(res.guided.stars().count(true) == 3, "man %d: lam theo loi bao tren nut phanh thi du 3 sao" % n)
		ok(n not in [2, 3, 4, 5] or res.nobrake.gate_hp <= res.guided.gate_hp - 40.0, "man %d: phanh phai co ich ro rang" % n)
		ok(res.good.tick * BattleSim.DT > 90 and res.good.tick * BattleSim.DT < 285, "man %d dai 1,5-4,75 phut" % n)
