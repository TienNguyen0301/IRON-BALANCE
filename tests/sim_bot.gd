class_name SimBot
## Nguoi choi gia lap de do do kho.
## idle: khong lam gi. basic: khong bao gio phanh, danh ngay khi co muc tieu.
## good: khoa san khi lech nguoc, cho dia dich dong nhat roi moi danh, trong moi cum cung luc.
## guided: chi giu / nha phanh theo loi bao tren nut. nobrake: danh gioi nhu good nhung khong bao gio cham phanh.
## casual: nghi nhu good nhung moi 0,3 giay moi ngo toi mot cum, giong nguoi co mot ngon tay.


static func play(level: Dictionary, types: Dictionary, kind: String, max_seconds := 420.0, stop_below := 0.0) -> BattleSim:
	var sim := BattleSim.new(level, types)
	while not sim.over() and sim.tick * BattleSim.DT < max_seconds and sim.gate_hp >= sim.gate_max * stop_below:
		act(sim, kind)
		sim.step()
	return sim


static func act(sim: BattleSim, kind: String) -> void:
	if sim.phase == BattleSim.Phase.CARDS:
		sim.pick(-1 if kind == "idle" else 0)
	if kind == "idle":
		return
	for m in sim.machines:
		if kind == "casual" and (sim.tick % 9 != 0 or (sim.tick / 9) % sim.machines.size() != m.id):
			continue
		if m.broken:
			sim.repair(m.id)
		if kind == "basic":
			for e in sim.struck(m):
				if absf(e.s - m.strike) < 0.6 or m.kind == "ballista":
					sim.fire(m.id)
		else:
			_run(sim, m, kind)


static func _run(sim: BattleSim, m: BattleSim.Machine, kind: String) -> void:
	var dir := 1.0 if m.side == BattleSim.LEFT else -1.0
	var push: float = (m.loads[0] - m.loads[1]) * dir
	var x := m.x * dir
	var full: bool = m.loads[0] + m.loads[1] > sim.load_limit
	if sim.diverter and push < -0.5 and x <= 0.1 and m.trap in [BattleSim.Trap.IDLE, BattleSim.Trap.CHARGING] and sim.flip_side(m.id):
		return
	var waiting := m.trap in [BattleSim.Trap.READY, BattleSim.Trap.FIRING, BattleSim.Trap.COOLDOWN, BattleSim.Trap.RESET]
	var hold := (push > 0.0 and x >= 0.0) if waiting else (push < 0.0 and x <= 0.0)
	if m.tension > 0.5 and full:
		hold = false
	if m.trap == BattleSim.Trap.READY:
		hold = push > 0.0 and x >= 0.97 or push < 0.0 and m.power < 0.97
		_aim(sim, m)
	if m.warned > 0.0 and m.warned < 0.7:
		hold = true
	if kind == "guided":
		var say := sim.advice(m)[0]
		hold = say == "hold" or say == "" and m.braked
	elif kind == "nobrake":
		hold = false
	sim.set_brake(hold, m.id)


static func _aim(sim: BattleSim, m: BattleSim.Machine) -> void:
	var fall: float = sim.spec(m).fall
	if m.kind == "ballista":
		var hit := sim.struck(m)
		if not hit.is_empty() and (hit.size() >= 2 or hit[0].hp > 80.0 or hit[0].s > m.strike - 3.0):
			sim.fire(m.id)
		return
	var big := sim.boss()
	if big and not sim.spec(m).has("light") and big.s < m.strike - sim.reach_back(m) and big.s > m.strike - 7.0:
		return                                             # trum sap toi: de danh don
	var now := _targets_in(sim, m, fall)
	var best := 0
	for i in range(1, 16):
		best = maxi(best, _targets_in(sim, m, fall + i * 0.2))
	if now > 0 and now >= best:
		sim.fire(m.id)


static func _targets_in(sim: BattleSim, m: BattleSim.Machine, t: float) -> int:
	var n := 0
	for e in sim.enemies:
		var s := e.s + sim.pace(e) * t
		n += int(s >= m.strike - sim.reach_back(m) + 0.03 and s <= m.strike + sim.reach_front(m) - 0.03) * (4 if e.boss else 1)
	return n
