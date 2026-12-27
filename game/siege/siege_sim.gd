extends RefCounted
## Luat che do THU THANH (ban choi thu). Khong dinh hinh anh, buoc co dinh 30 Hz, cung thao tac = cung ket qua.
## Dich di tren hai lan toi cong. Nguoi choi mua bay, dat len 10 be hai ben duong, keo hai bay giong nhau
## chong len nhau de ghep. San giua duong du suc nang thi keo HAT nhu keo na: ca dam tren san thanh dan,
## roi xuong dau thi do o do, nguoi do lan nguoc len duong va xo nga nguoi phia sau.
## Khong co class_name de goi cap nhat phat hanh duoc cho APK dang cai.

enum Phase { PREP, WAVE, CARDS, BREAK, WON, LOST }

const DT := 1.0 / 30.0
const EPS := 1e-6
const GATE := 16.0
const ROWS: Array[float] = [2.9, 5.5, 8.1, 10.7, 13.3]     ## be = hang * 2 + ben
const PADS := 10
const PLATE := 6.8                       ## tam san hat
const PLATE_HALF := 1.15
const FLING_REACH := 2.3                 ## hat ca dich sat hai mep san
const MAX_LEVEL := 4
const LANE := 1.2                        ## hai lan cach giua duong
const THROW_R := 1.05                    ## tam nga quanh cho mot ten roi xuong
const THROW_HIT := 0.6                   ## phan mau cua chinh ten bi nem thanh suc dap
const ROLL_HIT := 0.3
const ROLL_DRAG := 14.0
const AIM_HOME := Vector2(0, PLATE - 3.4) ## chi cham nut, khong ngam
const GUARDED := 0.25                    ## trum con khien: bay chi an bay nhieu
const CALL_TIME := 7.0                   ## trum con khien goi them linh
const CAGED := 1.5                       ## dich trong long chiu them don
const REROLL := 5
const PREP_TIME := 6.0
const BREAK_TIME := 5.0


class Trap:
	var kind: String
	var level := 1
	var pad: int
	var cool := 0.4
	var spent := 0                       ## tong Sat da bo vao, de tinh gia ban


var data: Dictionary                     ## data/siege.json
var level: Dictionary
var phase := Phase.PREP
var timer := PREP_TIME
var tick := 0
var wave := 0
var enemies: Array[BattleSim.Enemy] = []
var held := {}                           ## id dich -> giay con bi nhot
var pads: Array[Trap] = []
var iron := 0
var shop: Array[String] = []
var bought := 0
var gate_max := 100.0
var gate_hp := 100.0
var charge := 0.0
var events: Array[Dictionary] = []
var taken: Array[String] = []
var cards: Array[String] = []
var kills := 0
var flung := 0
var merges := 0
var best_fling := 0
var damage_up := 1.0
var speed_up := 1.0
var area_up := 1.0
var charge_up := 1.0
var bolts := 1
var caged_up := CAGED
var guard := {}                          ## id trum -> suc nang con phai nem vao de vo khien
var guard_max := 1.0
var rolling := {}                        ## id dich -> van toc dang lan nguoc
var dazed := {}                          ## id dich -> giay con choang
var felled := 0                          ## tong so ten bi nem nga
var best_chain := 0
var thrown: Array[Dictionary] = []       ## dang bay: {enemy, x, s, fly, t}
var _struck := {}                        ## da nga trong cu nem nay
var _counting := false
var _last_s := 0.0                       ## cho ten cuoi cung roi xuong
var _call := CALL_TIME
var _queue: Array[Dictionary] = []
var _shots: Array[Dictionary] = []       ## da dang bay: {t, s, lane, trap...}
var _crossed := {}
var _clock := 0.0
var _next_id := 0
var _rng := RandomNumberGenerator.new()


func _init(d: Dictionary, n: int, shuffle := 0) -> void:
	data = d
	level = d.levels[n - 1]
	_rng.seed = 1000 + n + shuffle * 7919
	iron = int(level.iron)
	gate_hp = gate_max
	pads.resize(PADS)
	for k: String in level.get("shop", []):
		shop.append(k)
	while shop.size() < 3:
		shop.append(_roll())


# --- doc trang thai
func over() -> bool:
	return phase == Phase.WON or phase == Phase.LOST


func wave_count() -> int:
	return level.waves.size()


func spec(kind: String) -> Dictionary:
	return data.traps[kind]


func price(kind: String) -> int:
	return int(spec(kind).price) + bought / 2


func sell_value(pad: int) -> int:
	return roundi(pads[pad].spent * 0.6)


static func row_s(pad: int) -> float:
	return ROWS[pad / 2]


func power(t: Trap) -> float:
	return float(spec(t.kind).damage) * pow(2.4, t.level - 1) * damage_up


func reach(kind: String) -> float:
	return float(spec(kind).reach) * (area_up if kind == "hammer" else 1.0)


func boss() -> BattleSim.Enemy:
	for e in enemies:
		if e.boss:
			return e
	return null


func on_plate() -> Array[BattleSim.Enemy]:
	var out: Array[BattleSim.Enemy] = []
	for e in enemies:
		if absf(e.s - PLATE) <= FLING_REACH:
			out.append(e)
	return out


## Tha the / bay vao be nay thi sao: "place", "merge", "swap" hoac "".
func fits(kind: String, lv: int, pad: int, from := -1) -> String:
	if pad == from:
		return ""
	var t := pads[pad]
	if t == null:
		return "place"
	if t.kind == kind and t.level == lv and lv < MAX_LEVEL:
		return "merge"
	return "swap" if from >= 0 else ""


func stars() -> Array[bool]:
	var won := phase == Phase.WON
	return [won, won and gate_hp >= gate_max * 0.7 - EPS, won and felled >= int(level.fling_goal)]


# --- thao tac cua nguoi choi
func buy(card: int, pad: int) -> bool:
	var kind := shop[card]
	var how := fits(kind, 1, pad)
	var cost := price(kind)
	if how == "" or iron < cost or phase == Phase.CARDS or over():
		return false
	iron -= cost
	bought += 1
	if how == "merge":
		_merge(pads[pad], cost)
	else:
		var t := Trap.new()
		t.kind = kind
		t.pad = pad
		t.spent = cost
		pads[pad] = t
		_emit("placed", {"pad": pad})
	shop[card] = ""
	shop[card] = _roll()
	return true


func move(from: int, to: int) -> bool:
	var t := pads[from]
	if t == null or over():
		return false
	match fits(t.kind, t.level, to, from):
		"place":
			pads[to] = t
			pads[from] = null
		"swap":
			pads[from] = pads[to]
			pads[from].pad = from
			pads[to] = t
		"merge":
			pads[from] = null
			_merge(pads[to], t.spent)
			return true
		_:
			return false
	t.pad = to
	_emit("moved", {"from": from, "to": to})
	return true


func sell(pad: int) -> int:
	if pads[pad] == null or over():
		return 0
	var got := sell_value(pad)
	iron += got
	pads[pad] = null
	_emit("sold", {"pad": pad, "iron": got})
	return got


func reroll() -> bool:
	if iron < REROLL or over():
		return false
	iron -= REROLL
	for i in 3:
		shop[i] = ""
	for i in 3:
		shop[i] = _roll()
	return true


static func clamp_aim(aim: Vector2) -> Vector2:
	return Vector2(clampf(aim.x, -1.7, 1.7), clampf(aim.y, 0.6, GATE - 0.6))


## Ai se bay va roi xuong dau neu nem ve `aim` (x ngang duong, y doc duong). Nhe bay xa, nang roi gan.
func volley(aim: Vector2) -> Array[Dictionary]:
	aim = clamp_aim(aim)
	var out: Array[Dictionary] = []
	for e in on_plate():
		if e.boss:
			continue
		var i := out.size()
		var far := clampf(1.11 - 0.11 * e.weight, 0.68, 1.05)
		var home := Vector2(0, PLATE)
		# ngam thang: ai o lan nao bay theo lan do, trung ca hai lan; ngam lech: don het vao mot lan
		var focus := clampf((absf(aim.x) - 0.25) / 0.75, 0.0, 1.0)
		var land := Vector2(lerpf(LANE * (e.lane * 2 - 1), aim.x, focus), PLATE + (aim.y - PLATE) * far) + Vector2.from_angle(i * 2.4) * Vector2(0.10, 0.24) * sqrt(i)
		land = Vector2(clampf(land.x, -2.0, 2.0), clampf(land.y, 0.4, GATE - 0.4))
		var fly := 0.5 + 0.045 * land.distance_to(home) + 0.025 * i
		out.append({"enemy": e, "x": land.x, "s": land.y, "fly": fly, "t": fly})
	return out


## Nhung ten dang dung trong tam nga cua cu nem (chua tinh nga day chuyen).
func in_reach(shots: Array[Dictionary]) -> Array[BattleSim.Enemy]:
	var gone := {}
	for q in shots:
		gone[q.enemy.id] = true
	var out: Array[BattleSim.Enemy] = []
	for e in enemies:
		if not gone.has(e.id) and shots.any(func(q: Dictionary) -> bool: return _gap(e, q, q.fly) <= THROW_R):
			out.append(e)
	return out


## Khoang cach toi cho roi; `ahead`: tinh truoc quang duong dich con di trong luc dan bay.
func _gap(e: BattleSim.Enemy, q: Dictionary, ahead := 0.0) -> float:
	var still: bool = held.get(e.id, 0.0) > ahead or dazed.has(e.id) or rolling.has(e.id)
	return Vector2(LANE * (e.lane * 2 - 1) - q.x, e.s + (0.0 if still else e.speed * ahead) - q.s).length()


## Nem ca dam tren san ve cho dang ngam. Trum dung tren san thi bi hat lui.
func fling(aim := AIM_HOME) -> bool:
	if charge < 1.0 - EPS or phase != Phase.WAVE:
		return false
	var hit := on_plate()
	if hit.is_empty():
		return false
	var shots := volley(aim)
	var gone: Array[BattleSim.Enemy] = []
	for q in shots:
		gone.append(q.enemy)
	var bonus := maxi(0, gone.size() - 2) * 2
	_struck.clear()
	_counting = true
	# bao HAT truoc khi bao tung ten guc, de hinh cho ho bay di chu khong nga tai cho
	_emit("fling", {"gone": gone, "hit": hit, "bonus": bonus, "shots": shots, "aim": clamp_aim(aim)})
	for e in hit:
		if e.boss:
			_ram(e, 3.0, e.max_hp * 0.12)
			e.s = maxf(0.5, e.s - 2.5)
		else:
			_kill(e)
	thrown.append_array(shots)
	charge = 0.0
	flung += gone.size()
	best_fling = maxi(best_fling, gone.size())
	iron += bonus
	return true


## Mot khoi nang dap vao dich: khien trum chi vo vi cai nay.
func _ram(e: BattleSim.Enemy, weight: float, amount: float) -> void:
	if guard.has(e.id):
		guard[e.id] -= weight
		if guard[e.id] <= EPS:
			guard.erase(e.id)
			dazed[e.id] = 3.0
			_emit("guard_broken", {"enemy": e})
		else:
			_emit("guard_hit", {"enemy": e})
	else:
		_damage(e, amount, true)


func _land_thrown() -> void:
	for q: Dictionary in thrown.duplicate():
		q.t -= DT
		if q.t > EPS:
			continue
		thrown.erase(q)
		var body: BattleSim.Enemy = q.enemy
		_last_s = q.s
		var hit: Array[BattleSim.Enemy] = []
		for e in enemies:
			if _gap(e, q) <= THROW_R:
				hit.append(e)
		_emit("crash", {"shot": q, "hit": hit.duplicate()})
		for e in hit:
			_knock(e, 7.5 * minf(1.0, sqrt(body.weight)))
			_ram(e, body.weight, body.max_hp * THROW_HIT)
	if _counting and thrown.is_empty() and rolling.is_empty():
		_counting = false
		var n := _struck.size()
		felled += n
		best_chain = maxi(best_chain, n)
		if n > 0:
			var bonus := n / 2
			iron += bonus
			_emit("bowled", {"n": n, "bonus": bonus, "at": _last_s})


## Xo nga: lan nguoc len duong. Xe cong thanh va trum qua nang, chi chiu don.
func _knock(e: BattleSim.Enemy, v: float) -> void:
	_struck[e.id] = true
	if e.boss or e.weight >= 4.0:
		return
	v /= 0.7 + 0.3 * e.weight
	if v < 1.5:
		return
	if held.has(e.id):
		held.erase(e.id)
		_emit("freed", {"enemy": e, "forced": true})
	dazed.erase(e.id)
	rolling[e.id] = maxf(rolling.get(e.id, 0.0), v)


func _roll_back(e: BattleSim.Enemy) -> void:
	var v: float = rolling[e.id]
	e.s = maxf(0.3, e.s - v * DT)
	v -= ROLL_DRAG * DT
	for o: BattleSim.Enemy in enemies.duplicate():
		if o.lane == e.lane and not _struck.has(o.id) and absf(o.s - e.s) < 0.5:
			_emit("bump", {"enemy": o, "by": e})
			_knock(o, v * 1.05)
			_ram(o, e.weight * 0.5, e.max_hp * ROLL_HIT)
			v *= 0.8
	if v <= 0.8 or e.s <= 0.3:
		rolling.erase(e.id)
		dazed[e.id] = 0.6
	else:
		rolling[e.id] = v


func skip_prep() -> void:
	if phase == Phase.PREP or phase == Phase.BREAK:
		timer = 0.0


func pick(i: int) -> void:
	if phase != Phase.CARDS:
		return
	if i >= 0 and i < cards.size():
		_take(cards[i])
	cards.clear()
	phase = Phase.BREAK
	timer = BREAK_TIME


func _take(id: String) -> void:
	taken.append(id)
	match id:
		"damage": damage_up += 0.2
		"area": area_up += 0.3
		"cool": speed_up += 0.18
		"gate": gate_hp = minf(gate_max, gate_hp + gate_max * 0.3)
		"chain": charge_up += 0.4
		"ready": bolts += 1
		"combo": caged_up += 0.5
		"repair": iron += 30


func _merge(t: Trap, extra: int) -> void:
	t.level += 1
	t.spent += extra
	t.cool = minf(t.cool, 0.3)
	merges += 1
	_emit("merged", {"pad": t.pad, "level": t.level})


## The moi: gan nua so lan ra dung loai cap 1 dang co tren san, de luon co cai ma ghep.
func _roll() -> String:
	var pool: Array = level.traps
	if _rng.randf() < 0.45:
		var own: Array[String] = []
		for t in pads:
			if t and t.level == 1:
				own.append(t.kind)
		if not own.is_empty():
			return own[_rng.randi_range(0, own.size() - 1)]
	var k: String = pool[_rng.randi_range(0, pool.size() - 1)]
	return pool[_rng.randi_range(0, pool.size() - 1)] if shop.count(k) >= 2 else k


# --- mot buoc mo phong
func step() -> void:
	events.clear()
	if over() or phase == Phase.CARDS:
		return
	tick += 1
	if phase != Phase.WAVE:
		timer -= DT
		if timer <= EPS:
			_start_wave()
		return
	_clock += DT
	while not _queue.is_empty() and _queue[0].t <= _clock:
		_spawn(_queue.pop_front())
	_move()
	if phase == Phase.LOST:
		return
	_land_thrown()
	_land_shots()
	_call_more()
	for t in pads:
		if t:
			_work(t)
	if enemies.is_empty() and _queue.is_empty() and thrown.is_empty():
		_end_wave()


func _emit(name: String, more := {}) -> void:
	more.name = name
	events.append(more)


func _start_wave() -> void:
	phase = Phase.WAVE
	_clock = 0.0
	_queue.clear()
	for g: Dictionary in level.waves[wave]:
		for i in int(g.n):
			var side: String = g.get("lane", "B")
			_queue.append({"t": g.t + i * g.gap, "type": g.type, "lane": i % 2 if side == "B" else int(side == "R")})
	_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t < b.t)
	_emit("wave_start", {"wave": wave})


func _end_wave() -> void:
	_shots.clear()
	iron += 6
	if wave + 1 >= wave_count():
		phase = Phase.WON
		_emit("won")
		return
	wave += 1
	if wave in [2, 4]:
		var pool: Array = data.cards.keys().filter(func(id: String) -> bool:
			return taken.count(id) < int(data.cards[id].max) and (not data.cards[id].has("needs") or level.traps.any(func(k: String) -> bool: return k in data.cards[id].needs)))
		cards.clear()
		while cards.size() < 3:
			cards.append(pool.pop_at(_rng.randi_range(0, pool.size() - 1)))
		phase = Phase.CARDS
		_emit("cards")
	else:
		phase = Phase.BREAK
		timer = BREAK_TIME


func _spawn(q: Dictionary) -> void:
	var d: Dictionary = data.foes[q.type]
	var e := BattleSim.Enemy.new()
	e.id = _next_id
	_next_id += 1
	e.type = q.type
	e.lane = q.lane
	e.max_hp = float(d.hp) * float(level.tough) * (1.0 + float(level.grow) * wave)
	e.hp = e.max_hp
	e.speed = d.speed
	e.weight = d.weight
	e.armor = d.get("armor", 1.0)
	e.gate_damage = d.gate
	e.boss = d.get("boss", false)
	if d.has("guard"):
		guard_max = float(d.guard)
		guard[e.id] = guard_max
	enemies.append(e)
	_emit("spawn", {"enemy": e})


func _move() -> void:
	for e: BattleSim.Enemy in enemies.duplicate():
		if e.hp <= 0.0:
			continue                     # vua guc vi bi nguoi khac lan trung
		if rolling.has(e.id):
			_roll_back(e)
			continue
		if dazed.has(e.id):
			dazed[e.id] -= DT
			if dazed[e.id] <= 0.0:
				dazed.erase(e.id)
			continue
		if held.has(e.id):
			held[e.id] -= DT
			if held[e.id] <= 0.0:
				held.erase(e.id)
				_emit("freed", {"enemy": e})
			continue
		e.s += e.speed * DT
		if not _crossed.has(e.id) and absf(e.s - PLATE) <= PLATE_HALF:
			_crossed[e.id] = true
			_emit("step_on", {"enemy": e})
			_load(e.weight)
		if e.s >= GATE:
			gate_hp = maxf(0.0, gate_hp - e.gate_damage)
			enemies.erase(e)
			_emit("gate_hit", {"enemy": e, "damage": e.gate_damage})
	if gate_hp <= 0.0:
		phase = Phase.LOST
		_emit("lost")


## Trum con khien thi cu mot luc lai goi them linh, de luc nao cung co cai ma nem vao no.
func _call_more() -> void:
	if guard.is_empty():
		_call = CALL_TIME
		return
	_call -= DT
	if _call <= 0.0:
		_call = CALL_TIME
		_emit("called")
		for i in 6:
			_queue.push_front({"t": _clock, "type": "foot", "lane": i % 2})


func _load(weight: float) -> void:
	var was := charge
	charge = minf(1.0, charge + weight * charge_up / float(level.charge))
	if was < 1.0 - EPS and charge >= 1.0 - EPS:
		_emit("charged")


func _damage(e: BattleSim.Enemy, amount: float, pierce := false) -> void:
	if e.hp <= 0.0:
		return
	if guard.has(e.id):
		amount *= GUARDED
	e.hp -= amount * (1.0 if pierce else e.armor) * (caged_up if held.has(e.id) else 1.0)
	if e.hp <= EPS:
		e.hp = 0.0
		_kill(e)


func _kill(e: BattleSim.Enemy) -> void:
	kills += 1
	enemies.erase(e)
	held.erase(e.id)
	guard.erase(e.id)
	rolling.erase(e.id)
	dazed.erase(e.id)
	var got := int(data.foes[e.type].iron)
	iron += got
	_emit("dead", {"enemy": e, "iron": got})
	_load(e.weight * 0.3)                    # xac dich keo doi trong: day cham hon giam len san


func _work(t: Trap) -> void:
	t.cool -= DT * speed_up
	if t.cool > 0.0:
		return
	var s := row_s(t.pad)
	var lane := t.pad % 2
	var d := spec(t.kind)
	var r := reach(t.kind)
	var near: Array[BattleSim.Enemy] = []
	for e in enemies:
		if absf(e.s - s) <= r and (not d.get("own_lane", false) or e.lane == lane):
			near.append(e)
	if near.is_empty():
		return
	var hit: Array[BattleSim.Enemy] = []
	var more := {}
	match t.kind:
		"ballista":
			near.sort_custom(func(a: BattleSim.Enemy, b: BattleSim.Enemy) -> bool: return a.s > b.s if a.s != b.s else a.id < b.id)
			hit = near.slice(0, bolts)
		"stone":
			var best := 0
			for e in near:
				var at := e.s + (0.0 if held.has(e.id) else e.speed * float(d.fly))
				var n := 0
				for o in enemies:
					n += int(absf(o.s + (0.0 if held.has(o.id) else o.speed * float(d.fly)) - at) <= float(d.splash) * area_up)
				if n > best:
					best = n
					more = {"s": at, "lane": e.lane, "fly": d.fly}
			_shots.append({"t": d.fly, "s": more.s, "damage": power(t), "level": t.level})
		"cage":
			near = near.filter(func(e: BattleSim.Enemy) -> bool: return not held.has(e.id))
			if near.is_empty():
				return
			near.sort_custom(func(a: BattleSim.Enemy, b: BattleSim.Enemy) -> bool: return a.hp > b.hp if a.hp != b.hp else a.id < b.id)
			var time := (float(d.hold) + 0.7 * (t.level - 1)) * (0.5 if near[0].boss else 1.0)
			held[near[0].id] = time
			more.hold = time
			hit = [near[0]]
		"bridge":
			hit = near
			for e in hit:
				if not held.has(e.id) and not e.boss:
					e.s = maxf(0.2, e.s - (float(d.push) + 0.5 * (t.level - 1)))
		_:
			hit = near
	t.cool = d.cool
	more.merge({"pad": t.pad, "kind": t.kind, "level": t.level, "hit": hit.duplicate()})
	_emit("strike", more)
	for e in hit:
		_damage(e, power(t), d.get("pierce", false))


func _land_shots() -> void:
	for q: Dictionary in _shots.duplicate():
		q.t -= DT
		if q.t > EPS:
			continue
		_shots.erase(q)
		var hit: Array[BattleSim.Enemy] = []
		for e in enemies:
			if absf(e.s - q.s) <= float(data.traps.stone.splash) * area_up:
				hit.append(e)
		_emit("land", {"s": q.s, "level": q.level, "hit": hit.duplicate()})
		for e in hit:
			_damage(e, q.damage)
