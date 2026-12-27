extends RefCounted
## Nguoi choi gia lap cho che do Thu Thanh.
## idle: khong lam gi. good: mua, ghep, hat dung luc. casual: cham hon va dat be bua. nomerge / nofling: nhu good nhung bo mot thao tac.

const Sim := preload("res://game/siege/siege_sim.gd")
const WHERE := {"ballista": [6, 7, 8, 9, 2, 3, 4, 5], "hammer": [4, 5, 6, 7, 2, 3], "spikes": [6, 7, 4, 5, 8, 9], "stone": [8, 9, 6, 7, 2, 3], "bridge": [8, 9, 6, 7], "cage": [6, 7, 4, 5]}


static func play(data: Dictionary, n: int, kind: String, shuffle := 0) -> Sim:
	var sim := Sim.new(data, n, shuffle)
	while not sim.over() and sim.tick * Sim.DT < 500.0:
		act(sim, kind)
		sim.step()
	return sim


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
			sim.fling()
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
