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
		if b.loose and kind != "idle":   # dut xich: chay toi nhat
			sim.drag((sim.land.toward(sim.an, b.at) - sim.an).limit_length(0.12))
			return
		if b.held:                       # trum giu bua: giat nguoc lai
			sim.drag((sim.an - b.held.at).normalized() * 0.12)
			return
	# ne: tranh ten gan nhat va duong huc cua trum
	var home := Vector2(0, 1.0)
	if sim.stage:                        # ban do dai: di theo mui ten nhu nguoi choi that
		home = sim.aim()
		if not sim.things.is_empty() and sim.mission.type == "camps" and sim.an.distance_to(home) < 4.0:
			home += Vector2(0, 1.9)      # dung canh leu cho bua quat trung, khong dung len no
	elif sim.land.plan and not sim.ward():
		home = sim.land.plan.start
	elif sim.ward():                       # canh vat phai giu, dung chan phia dich toi
		home = sim.ward().at + Vector2(0, -1.4)
	elif not sim.things.is_empty():      # toi dap trai
		home = sim.things[0].at + Vector2(0, 1.9)
	elif sim.mission.type == "line":
		home = Vector2(0, 0.4)
	var push := sim.land.toward(sim.an, home) - sim.an
	push = push.limit_length(1.5) if sim.stage else push * 0.12
	for f in sim.foes:
		if f.dead:
			continue
		var d := sim.an - f.at
		var room := 2.4 if not f.boss else 2.2 + f.size
		if d.length() < room:
			push += d.normalized() * (room - d.length()) * 0.9
	if big and big.doing in [Sim.Do.TELL, Sim.Do.CHARGE]:
		var side := big.face.orthogonal()
		push += side * (2.2 if (sim.an - big.at).dot(side) >= 0.0 else -2.2)
	elif big and big.doing == Sim.Do.DAZE:
		push += (big.at - sim.an) * (0.5 if sim.an.distance_to(big.at) > 2.6 else 0.0)
	for w: Array in sim.warnings():
		var d := sim.an - (w[0] as Vector2)
		if d.length() < w[1] + 0.8:
			push += (d.normalized() if d.length() > 0.1 else Vector2.DOWN) * 2.4
	for p in sim.pools:
		if sim.an.distance_to(p.at) < p.r + 0.7:
			push += (sim.an - p.at).normalized() * 2.0
	for o in sim.traps:
		if (o.warning() > 0.0 or o.hot()) and sim.an.distance_to(o.at) < o.r + 0.9:
			push += (sim.an - o.at).normalized() * 2.4
	if big and big.doing == Sim.Do.WHIRL:
		push += (sim.an - big.at).normalized() * 2.0
	if kind != "idle" and sim.fury >= 1.0:
		var near := sim.foes.filter(func(f: Sim.Foe) -> bool: return f.at.distance_to(sim.an) < 4.0).size()
		if near >= (6 if kind == "good" else 9) or big and big.at.distance_to(sim.an) < 4.0:
			sim.slam()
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


static func play(data: Dictionary, kind: String, seed_by := 0, kit := {}) -> Sim:
	var s := Sim.new(data, seed_by, kit)
	while not s.over() and s.tick < 60 * 400:
		act(s, kind)
		s.step()
	return s
