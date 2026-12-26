extends SceneTree
## Tao man 6-30: godot --headless --path . -s tools/make_levels.gd -- 6 7 8
## Moi man co de bai ve tay (cum may, bay, loai dich, muc tieu); nhip quan do may sinh roi cho nguoi choi gia lap thu.
## Lay luong quan dong nhat ma "good" van 3 sao, "casual" van thang va dung yen thi thua.

const POINTS := {"foot": 1.0, "runner": 0.8, "armored": 2.6, "support": 1.3, "breaker": 1.7, "siege": 4.0}
const SWELL := [0.6, 0.8, 1.0, 1.1, 1.3]
const LAYOUT := {
	1: {"at": [[7.0, 12.0]], "gate": 16.0, "pace": 1.0},
	2: {"at": [[5.5, 9.2], [12.7, 16.4]], "gate": 19.5, "pace": 1.15},
	3: {"at": [[4.5, 7.9], [11.0, 14.4], [17.5, 20.9]], "gate": 24.0, "pace": 1.3},
}
# so: [ten, bay:ben nap..., loai dich {loai: ti le}, muc tieu, trum, co them, huong dan]
const PLAN := {
	6: ["Luống chông", ["spikes:L"], {"foot": 5, "runner": 3, "armored": 0.5}, "fires", "", {}, [["wave_start", 0, "Màn này dùng BẪY CHÔNG: chốt rất nhanh, đánh dài cả hai làn.\nĐòn nhẹ nên Lính giáp chỉ chịu một nửa."]]],
	7: ["Hai cỗ máy", ["spikes:L", "hammer:R"], {"foot": 5, "runner": 2, "armored": 1.5}, "gate", "", {}, [["wave_start", 0, "Có hai cụm máy A và B. Chạm thẻ A hoặc B để chọn cụm đang điều khiển.\nVuốt xuống trên thẻ để đánh ngay cụm đó."], ["load", 1, "Khi có nhiều cụm: chạm nhanh PHANH để KHÓA sàn rồi sang cụm khác, chạm lần nữa để mở."]]],
	8: ["Đập nối đập", ["hammer:L", "hammer:R"], {"foot": 5, "runner": 1, "armored": 2}, "combo", "", {}, []],
	9: ["Thú húc cổng", ["spikes:R", "hammer:L"], {"foot": 5, "runner": 2, "armored": 1, "siege": 0.8}, "misses", "", {}, [["siege", 0, "Thú công thành nặng tới 4 và rất trâu.\nĐể nó kéo sàn hết cỡ rồi thả búa."]]],
	10: ["Giáp Đồng", ["hammer:L", "hammer:R"], {"foot": 5, "runner": 1, "armored": 1.2}, "gate", "bronze", {}, [["bronze", 0, "GIÁP ĐỒNG đổi làn và lùi lại sau mỗi lần thủng giáp.\nNhìn xem hắn sẽ bước lên sàn bên nào."]]],
	11: ["Cầu hất ngược", ["bridge:L", "hammer:L"], {"foot": 5, "runner": 1.5, "armored": 1.5}, "fires", "", {}, [["wave_start", 0, "CẦU RÚT hất địch lùi lại và làm chúng choáng váng.\nHất về đúng sàn cân để mượn sức nặng thêm lần nữa."]]],
	12: ["Kẻ gỡ mắt xích", ["hammer:R", "spikes:L"], {"foot": 5, "runner": 1, "breaker": 1.6, "armored": 1}, "breaks", "", {}, [["breaker", 0, "Lính phá xích gồng 1 giây trên sàn rồi GIẬT XÍCH.\nTránh để xích đang căng khi hắn bước lên."]]],
	13: ["Nước rút", ["hammer:L", "bridge:R"], {"foot": 5, "runner": 4, "armored": 0.8, "breaker": 0.6}, "combo", "", {}, []],
	14: ["Trống trận", ["spikes:L", "hammer:R"], {"foot": 5, "support": 1.4, "runner": 1.5, "armored": 1}, "gate", "", {}, [["support", 0, "Lính trống khiến đồng đội xung quanh chạy nhanh hơn.\nHạ hắn trước, hoặc chờ cả đám đi qua."]]],
	15: ["Cai Xích", ["hammer:L", "hammer:R"], {"foot": 5, "support": 0.6, "breaker": 0.8, "armored": 0.8}, "misses", "warden", {}, [["warden", 0, "CAI XÍCH khóa cứng phanh của sàn mà hắn đang đứng.\nHãy nạp xong trước khi hắn tới."]]],
	16: ["Mũi tên sắt", ["hammer:R", "ballista:L"], {"foot": 5, "runner": 1, "armored": 1.6, "siege": 0.5}, "fires", "", {}, [["wave_start", 0, "NỎ CÔNG THÀNH bắn rất xa và rất đau, trúng kẻ đi đầu.\nĐể dành cho Lính giáp và Thú công thành."]]],
	17: ["Giữ khoảng cách", ["ballista:R", "spikes:L"], {"foot": 5, "armored": 1.2, "support": 0.6}, "gate", "", {}, []],
	18: ["Hành lang gió", ["bridge:R", "hammer:R"], {"foot": 5, "runner": 3, "armored": 0.8, "breaker": 1}, "combo", "", {}, []],
	19: ["Bầy thú", ["ballista:R", "hammer:L"], {"foot": 5, "siege": 1.4, "support": 0.6, "breaker": 0.6}, "breaks", "", {}, []],
	20: ["Kẻ Phá Xích", ["hammer:L", "hammer:R"], {"foot": 5, "breaker": 0.8, "armored": 1, "runner": 1}, "breaks", "shatter", {}, [["warn", 0, "KẺ PHÁ XÍCH sắp đánh vào cụm có dấu đỏ!\nGiữ PHANH cụm đó đúng lúc đếm về 0 để đỡ đòn."]]],
	21: ["Bộ chia lực", ["hammer:L", "hammer:L"], {"foot": 5, "runner": 1.5, "armored": 1.5, "support": 0.5}, "fires", "", {"diverter": true}, [["wave_start", 0, "Có BỘ CHIA LỰC: chạm nút ĐỔI BÊN để chọn sàn nào đi xuống thì nạp bẫy.\nKhông đổi được khi bẫy đã chốt."]]],
	22: ["Ba tầng lửa", ["spikes:L", "hammer:R", "ballista:L"], {"foot": 5, "runner": 2, "armored": 1.6, "breaker": 0.6}, "gate", "", {}, []],
	23: ["Liên hoàn", ["hammer:L", "bridge:R", "hammer:R"], {"foot": 5, "runner": 1, "armored": 1.4, "support": 0.8}, "combo", "", {"link": true}, [["wave_start", 0, "Bẫy đã NỐI LIÊN HOÀN: đánh trúng bằng bẫy khác trong 3 giây thì đòn sau mạnh hơn 30%."]]],
	24: ["Mẻ gang", ["hammer:R", "spikes:L", "hammer:R"], {"foot": 5, "runner": 1, "armored": 1.5, "siege": 0.8, "breaker": 0.6}, "misses", "", {"link": true}, []],
	25: ["Quản Lò", ["hammer:L", "spikes:R", "ballista:L"], {"foot": 5, "armored": 1.2, "support": 0.6, "breaker": 0.6}, "gate", "overseer", {"link": true}, [["overseer", 0, "QUẢN LÒ hun nóng cả đám lính quanh hắn, chúng đi nhanh hơn hẳn.\nTách hắn khỏi đàn rồi dồn bẫy."]]],
	26: ["Khói che trời", ["spikes:L", "ballista:R", "hammer:L"], {"foot": 5, "runner": 3, "armored": 1.4, "support": 0.8}, "fires", "", {"diverter": true}, []],
	27: ["Gọng kìm", ["hammer:L", "hammer:R", "bridge:L"], {"foot": 5, "breaker": 1.4, "armored": 1.4, "runner": 1}, "breaks", "", {"diverter": true}, []],
	28: ["Bánh răng cuối", ["ballista:L", "spikes:R", "hammer:L"], {"foot": 5, "siege": 1.4, "support": 0.8, "runner": 1}, "gate", "", {"link": true}, []],
	29: ["Trước giờ sập cổng", ["hammer:R", "bridge:L", "hammer:R"], {"foot": 5, "siege": 1, "breaker": 1, "armored": 1.4, "support": 0.8}, "combo", "", {"diverter": true, "link": true}, []],
	30: ["Cự Thú Thành", ["hammer:L", "ballista:R", "hammer:R"], {"foot": 5, "armored": 1.2, "siege": 0.5, "runner": 1}, "gate", "fortress", {"diverter": true, "link": true}, [["fortress", 0, "CỰ THÚ THÀNH lúc ghì xuống nặng 7, lúc nhổm lên chỉ nặng 2.\nKhi nhổm, hắn hở bụng: đòn trúng mạnh gấp rưỡi."]]],
}

var types := GameData.enemies()


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for n in a:
		_make(int(n))
	quit()


func _make(n: int) -> void:
	var best := {}
	var note := ""
	var top := -1.0
	var began := Time.get_ticks_msec()
	var bad := 0
	for size in 14:
		var budget: float = (7.0 + 0.28 * n) * (0.5 + 0.14 * size)
		var found := false
		for seed_no in 24:
			var level := _level(n, budget, n * 1000 + size * 10 + seed_no)
			if PLAN[n][4] != "":
				level.boss_hp = [1.0, 0.85, 0.7, 0.55][seed_no % 4]
			var good := SimBot.play(level, types, "good", 285.0, 0.72)
			if good.phase != BattleSim.Phase.WON or good.gate_hp < good.gate_max * 0.72:
				continue
			_goal(level, PLAN[n][3], good)
			if good.stars().count(true) < 3 or good.tick * BattleSim.DT > 285:
				continue
			var casual := SimBot.play(level, types, "casual")
			if casual.phase != BattleSim.Phase.WON or SimBot.play(level, types, "idle").phase != BattleSim.Phase.LOST:
				continue
			# cung luong quan thi lay ban kho hon mot chut cho nguoi choi thuong
			if found and casual.gate_hp > good.gate_hp:
				continue
			var score := budget * 100.0 * float(level.get("boss_hp", 1.0)) + good.gate_max - casual.gate_hp
			found = true
			if score > top:
				top = score
				best = level
				note = "%3ds good %d/%d combo %d dap %d-%d dut %d | casual %ds %d sao %d" % [good.tick * BattleSim.DT, good.gate_hp, good.gate_max, good.best_combo, good.fires, good.misses, good.breaks, casual.tick * BattleSim.DT, casual.gate_hp, casual.stars().count(true)]
		bad = 0 if found else bad + 1
		if bad >= 2 and not best.is_empty() or Time.get_ticks_msec() - began > 26000:
			break
	if best.is_empty():
		print("man %d: KHONG TIM DUOC" % n)
		return
	var f := FileAccess.open("res://data/levels/level_%02d.json" % n, FileAccess.WRITE)
	f.store_string(_pretty(best))
	print("man %d %s: diem %.0f %s" % [n, best.title, top / 100.0, note])


func _goal(level: Dictionary, kind: String, good: BattleSim) -> void:
	match kind:
		"fires":
			var v := maxi(5, int((good.fires - good.misses) * 0.75))
			level.goal = {"type": kind, "value": v, "text": "Đánh trúng %d lần" % v}
		"combo":
			var v := clampi(good.best_combo - 1, 3, 5)
			level.goal = {"type": kind, "value": v, "text": "Hạ %d địch trong một lần đánh" % v}
		"gate":
			var v := 0.85 if good.gate_hp >= good.gate_max * 0.85 else 0.75
			level.goal = {"type": kind, "value": v, "text": "Cổng còn từ %d%% máu" % roundi(v * 100)}
		"breaks":
			level.goal = {"type": kind, "value": mini(good.breaks, 1), "text": "Không để đứt xích" if good.breaks == 0 else "Không để đứt xích lần thứ hai"}
		"misses":
			var v := maxi(good.misses, 1)
			level.goal = {"type": kind, "value": v, "text": "Đánh trượt nhiều nhất %d lần" % v}


func _level(n: int, budget: float, seed_no: int) -> Dictionary:
	var p: Array = PLAN[n]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_no
	var plan: Dictionary = LAYOUT[p[1].size()]
	var machines := []
	for i in p[1].size():
		var t: PackedStringArray = p[1][i].split(":")
		machines.append({"platform": plan.at[i][0], "strike": plan.at[i][1], "trap": t[0], "side": t[1]})
	var level := {"id": n, "title": p[0], "gate_hp": 200, "gate_at": plan.gate, "pace": plan.pace, "cards": true,
		"machines": machines, "goal": {"type": "fires", "value": 0, "text": ""}, "tutorial": [], "waves": []}
	level.merge(p[5])
	for t: Array in p[6]:
		level.tutorial.append({"when": t[0] if t[0] in ["wave_start", "load", "warn"] else "enemy", "value": t[1] if t[0] in ["wave_start", "load", "warn"] else t[0], "wait": "tap", "text": t[2]})
	var main: String = machines[0].side
	var other := "R" if main == "L" else "L"
	for w in 5:
		var left: float = budget * SWELL[w] * (0.55 if p[4] != "" and w == 4 else 1.0)
		var wave := []
		var t := 0.0
		if p[4] != "" and w == 4:
			wave.append({"t": 1.0, "type": p[4], "lane": main, "n": 1, "gap": 1.0})
			t = 4.0
		while left > 0.4:
			var kind: String = "foot" if wave.size() == int(p[4] != "" and w == 4) else _roll(rng, p[2], w)
			var each: float = POINTS[kind]
			var count := clampi(roundi(rng.randf_range(2.4, 4.4) / each), 1, 4)
			count = mini(count, maxi(2 if each <= 1.3 else 1, roundi(left / each)))
			var gap := 0.45 if kind == "runner" else 0.75 if kind == "foot" else 1.3
			wave.append({"t": snappedf(t, 0.1), "type": kind, "lane": main if wave.is_empty() or rng.randf() < 0.6 else other, "n": count, "gap": gap})
			left -= each * count
			t += rng.randf_range(2.2, 4.6) + count * gap * 0.5
		level.waves.append(wave)
	return level


func _roll(rng: RandomNumberGenerator, mix: Dictionary, w: int) -> String:
	var sum := 0.0
	var weights := {}
	for k: String in mix:
		weights[k] = 0.0 if w == 0 and k in ["siege", "armored"] else float(mix[k]) * (1.0 if k == "foot" else 0.6 + 0.25 * w)
		sum += weights[k]
	var r := rng.randf() * sum
	for k: String in weights:
		r -= weights[k]
		if r <= 0.0:
			return k
	return "foot"


## Moi nhom quan mot dong cho de doc va sua tay.
func _pretty(level: Dictionary) -> String:
	var out := "{\n"
	for k: String in level:
		if k not in ["waves", "tutorial", "machines"]:
			out += "  %s: %s,\n" % [JSON.stringify(k), JSON.stringify(level[k])]
	for k: String in ["machines", "tutorial"]:
		out += "  %s: [\n%s\n  ],\n" % [JSON.stringify(k), ",\n".join(level[k].map(func(d: Dictionary) -> String: return "    " + JSON.stringify(d)))] if not level[k].is_empty() else "  %s: [],\n" % JSON.stringify(k)
	out += "  \"waves\": [\n%s\n  ]\n}\n" % ",\n".join(level.waves.map(func(w: Array) -> String: return "    [" + ",\n     ".join(w.map(func(g: Dictionary) -> String: return JSON.stringify(g))) + "]"))
	return out
