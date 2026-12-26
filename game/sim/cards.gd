class_name Cards
## The nang cap trong tran: hien sau dot 1-4, chon mot trong ba hoac bo qua, het hieu luc khi xong man.

const ALL := {
	"chain":  {"name": "Xích dày", "text": "Chịu thêm 1 điểm tải", "max": 3, "icon": 0},
	"ready":  {"name": "Chốt nhạy", "text": "Mức chốt bẫy thấp hơn 10%", "max": 1, "icon": 1},
	"area":   {"name": "Đầu búa rộng", "text": "Vùng búa rộng thêm 15%", "max": 2, "icon": 2},
	"damage": {"name": "Đòn nặng", "text": "Mọi bẫy mạnh thêm 15%", "max": 2, "icon": 3},
	"combo":  {"name": "Cầu nối búa", "text": "Búa mạnh gấp rưỡi lên địch vừa bị cầu hất", "max": 1, "icon": 4},
	"repair": {"name": "Thợ xích", "text": "Xích hết căng và thêm một lần nối nhanh", "max": 9, "icon": 5},
	"gate":   {"name": "Vá cổng", "text": "Hồi 20% máu cổng", "max": 9, "icon": 6},
	"cool":   {"name": "Dầu máy", "text": "Bẫy hồi nhanh hơn 20%", "max": 2, "icon": 7},
}


## Ba the khac nhau, chi moi the con tac dung. Cung man + cung dot = cung thu tu, khong can may rui ngoai mo phong.
static func offer(sim: BattleSim) -> Array[String]:
	var pool: Array[String] = []
	for id: String in ALL:
		if sim.taken.count(id) < int(ALL[id].max) and useful(sim, id):
			pool.append(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/%d" % [int(sim.level.get("id", 0)), sim.wave])
	var out: Array[String] = []
	while out.size() < 3 and not pool.is_empty():
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out


static func useful(sim: BattleSim, id: String) -> bool:
	var kinds := sim.machines.map(func(m: BattleSim.Machine) -> String: return m.kind)
	match id:
		"area": return "hammer" in kinds
		"combo": return "hammer" in kinds and "bridge" in kinds
		"gate": return sim.gate_hp < sim.gate_max - BattleSim.EPS
	return true
