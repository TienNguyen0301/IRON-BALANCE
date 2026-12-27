extends RefCounted
## Nguoi choi gia lap cho che do Thu Thanh.
## idle: khong lam gi. good: mua, ghep, hat dung luc. casual: cham hon va dat be bua. nomerge / nofling: nhu good nhung bo mot thao tac.
## tap: nhu good nhung chi cham HAT, khong ngam.

const Sim := preload("res://game/siege/siege_sim.gd")
const WHERE := {"ballista": [6, 7, 8, 9, 2, 3, 4, 5], "hammer": [4, 5, 6, 7, 2, 3], "spikes": [6, 7, 4, 5, 8, 9], "stone": [8, 9, 6, 7, 2, 3], "bridge": [8, 9, 6, 7], "cage": [6, 7, 4, 5]}


static func play(data: Dictionary, n: int, kind: String, shuffle := 0) -> Sim:
	var sim := Sim.new(data, n, shuffle)
	while not sim.over() and sim.tick * Sim.DT < 500.0:
		act(sim, kind)
		sim.step()
	return sim


## Cho nem trung nhieu suc nang nhat; trum con khien duoc uu tien.
static func best_aim(sim: Sim) -> Vector2:
	var best := Sim.AIM_HOME
	var top := 0.0
	for i in range(1, 31):
		for x: float in [-Sim.LANE, 0.0, Sim.LANE]:
			var at := Vector2(x, i * 0.5)
			var got := 0.0
			for e in sim.in_reach(sim.volley(at)):
				got += (12.0 if sim.guard.has(e.id) else e.weight) * (1.0 + e.s / 40.0)
			if got > top + 0.01:
				top = got
				best = at
	return best


static func act(sim: Sim, kind: String) -> void:
	if sim.phase == Sim.Phase.CARDS:
		sim.pick(-1 if kind == "idle" else 0)
	if kind == "idle":
		return
	var slow := kind == "casual"
	if sim.tick % (45 if slow else 12) != 0:
		return
	if kind != "nofling" and sim.charge >= 1.0:
		var worth := 0.0
		for e in sim.on_plate():
			worth += e.weight
		if worth >= (2.0 if slow else 4.0) or sim.boss() and worth > 0.0:
			if kind == "tap":
				sim.fling()
			else:
				var at := best_aim(sim)
				# chua co ai dang nem thi cho, tru khi dam tren san sap di qua
				if not slow and sim.in_reach(sim.volley(at)).size() < 3 and not sim.on_plate().any(func(e: BattleSim.Enemy) -> bool: return e.s > Sim.PLATE + 1.5 or e.boss):
					return
				if slow:                 # tay thuong ngam lech
					at += Vector2(sin(sim.tick) * 0.9, cos(sim.tick * 1.7) * 1.0)
				sim.fling(at)
	if kind != "nomerge":
		for a in Sim.PADS:
			for b in Sim.PADS:
				if sim.pads[a] and a != b and sim.fits(sim.pads[a].kind, sim.pads[a].level, b, a) == "merge":
					sim.move(a, b)
					return
	for i in 3:
		if kind != "nomerge" and sim.iron >= sim.price(sim.shop[i]):
			for p in Sim.PADS:
				if sim.fits(sim.shop[i], 1, p) == "merge" and sim.buy(i, p):
					return
	for i in 3:
		if sim.iron < sim.price(sim.shop[i]):
			continue
		var spots: Array = range(Sim.PADS)
		if slow:
			spots = [3, 0, 7, 4, 9, 2, 5, 8, 1, 6]
		else:
			spots = WHERE[sim.shop[i]] + spots
		for p: int in spots:
			if sim.pads[p] == null and sim.buy(i, p):
				return
