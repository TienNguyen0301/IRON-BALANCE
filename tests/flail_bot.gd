extends RefCounted
## Nguoi choi gia cho che do Bua Xich.
## good: chay vong tron nho cho bua xoay, ne cho dong. casual: quet qua quet lai, thinh thoang nghi. idle: dung im.

const Sim := preload("res://game/flail/flail_sim.gd")


static func act(sim: Sim, kind: String) -> void:
	if sim.phase == Sim.Phase.CARDS:
		sim.pick(0)
		return
	var t := sim.tick * Sim.DT
	var go := Vector2.ZERO
	var big := sim.boss()
	for b in sim.balls:
		if b.held:                       # trum giu bua: giat nguoc lai
			sim.drag((sim.an - b.held.at).normalized() * 0.12)
			return
	# ne: tranh ten gan nhat va duong huc cua trum
	var push := Vector2(0, 1.0) - sim.an
	push = push * 0.12
	for f in sim.foes:
		if f.dead:
			continue
		var d := sim.an - f.at
		if d.length() < 2.4:
			push += d.normalized() * (2.4 - d.length()) * 0.9
	if big and big.doing in [Sim.Do.TELL, Sim.Do.CHARGE]:
		var side := big.face.orthogonal()
		push += side * (2.2 if (sim.an - big.at).dot(side) >= 0.0 else -2.2)
	elif big and big.doing == Sim.Do.DAZE:
		push += (big.at - sim.an) * (0.5 if sim.an.distance_to(big.at) > 2.6 else 0.0)
	match kind:
		"good":
			go = Vector2.from_angle(t * TAU * 1.5) * 8.0 + push * 2.6
		"casual":
			var beat := fmod(t, 5.0)
			if beat < 3.6:
				go = Vector2(cos(t * TAU * 1.0) * 7.5, sin(t * TAU * 1.0 + 0.6) * 4.0)
			go += push * 1.7
		_:
			return
	sim.drag(go * Sim.DT)


static func play(data: Dictionary, kind: String, seed_by := 0) -> Sim:
	var s := Sim.new(data, seed_by)
	while not s.over() and s.tick < 60 * 400:
		act(s, kind)
		s.step()
	return s
