extends RefCounted
## Luat che do THU THANH (ban choi thu). Khong dinh hinh anh, buoc co dinh 30 Hz, cung thao tac = cung ket qua.
## Dich di tren hai lan toi cong. Nguoi choi mua bay, dat len 10 be hai ben duong, keo hai bay giong nhau
## chong len nhau de ghep, va bam HAT khi san giua duong da du suc nang.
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
	return [won, won and gate_hp >= gate_max * 0.7 - EPS, won and flung >= int(level.fling_goal)]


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


## San bat len: linh trong vung bay khoi thanh, trum bi day lui va mat mau.
func fling() -> bool:
	if charge < 1.0 - EPS or phase != Phase.WAVE:
		return false
	var hit := on_plate()
	if hit.is_empty():
		return false
	var gone: Array[BattleSim.Enemy] = []
	for e in hit:
		if not e.boss:
			gone.append(e)
	var bonus := maxi(0, gone.size() - 2) * 2
	# bao HAT truoc khi bao tung ten guc, de hinh cho ho bay di chu khong nga tai cho
	_emit("fling", {"gone": gone, "hit": hit, "bonus": bonus})
	for e in hit:
		if e.boss:
			_damage(e, e.max_hp * 0.12, true)
			e.s = maxf(0.5, e.s - 2.5)
		else:
			_kill(e)
	charge = 0.0
	flung += gone.size()
	best_fling = maxi(best_fling, gone.size())
	iron += bonus
	return true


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
	_land_shots()
	for t in pads:
		if t:
			_work(t)
	if enemies.is_empty() and _queue.is_empty():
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
	enemies.append(e)
	_emit("spawn", {"enemy": e})


func _move() -> void:
	for e: BattleSim.Enemy in enemies.duplicate():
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


func _load(weight: float) -> void:
	var was := charge
	charge = minf(1.0, charge + weight * charge_up / float(level.charge))
	if was < 1.0 - EPS and charge >= 1.0 - EPS:
		_emit("charged")


func _damage(e: BattleSim.Enemy, amount: float, pierce := false) -> void:
	if e.hp <= 0.0:
		return
	e.hp -= amount * (1.0 if pierce else e.armor) * (caged_up if held.has(e.id) else 1.0)
	if e.hp <= EPS:
		e.hp = 0.0
		_kill(e)


func _kill(e: BattleSim.Enemy) -> void:
	kills += 1
	enemies.erase(e)
	held.erase(e.id)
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
