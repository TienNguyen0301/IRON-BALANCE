class_name BattleSim
extends RefCounted
## Luat choi, khong dinh hinh anh. Buoc co dinh 30 Hz, cung du lieu + cung thao tac = cung ket qua.
## Moi tick: di chuyen + vung can -> ky nang dich -> thao tac -> tai / xich -> nap / danh -> su kien.
## Mot man co 1-3 cum may; moi cum = cap san can + mot bay o phia sau. `machine` la cum dau tien.
## Lop hien thi doc trang thai va `events`, khong tu quyet dinh sat thuong hay tai trong.

enum Phase { PREP, WAVE, CARDS, BREAK, WON, LOST }
enum Trap { IDLE, CHARGING, READY, FIRING, COOLDOWN, RESET }

const DT := 1.0 / 30.0
const LEFT := 0
const RIGHT := 1
const EPS := 1e-6

# Duong di mac dinh cua man mot cum (met tinh tu cho xuat hien)
const PLATFORM := 7.0
const PLATFORM_HALF := 1.15
const STRIKE := 12.0
const GATE := 16.0

const K := 0.16
const MAX_SPEED := 0.8
const DEAD_ZONE := 0.5
const RETURN_SPEED := 0.6
const RESET_AT := 0.1
const LOAD_LIMIT := 8.0
const TENSION_UP := 0.25
const TENSION_DOWN := 0.20
const QUICK_REPAIR := 2.5
const SLOW_REPAIR := 10.0
const PREP_TIME := 3.5
const BREAK_TIME := 2.5
const LINK_WINDOW := 3.0          ## danh noi tiep bay khac trong khoang nay thi duoc cong luc
const LINK_BONUS := 1.3
const BOSS_KNOCK := 5.5
const FLIP_TIME := 1.0            ## bo chia luc doi ben mat 1 giay

## ready: muc chot; low/high: sat thuong khi vua chot / keo het co; back/front: vung danh quanh diem dat bay.
const TRAPS := {
	"hammer": {"name": "Búa đối trọng", "short": "BÚA", "ready": 0.7, "low": 90.0, "high": 120.0, "back": 1.7, "front": 1.7, "fall": 0.2, "cool": 2.0},
	"spikes": {"name": "Bẫy chông", "short": "CHÔNG", "ready": 0.5, "low": 45.0, "high": 60.0, "back": 2.1, "front": 2.1, "fall": 0.12, "cool": 1.2, "light": true},
	"bridge": {"name": "Cầu rút", "short": "CẦU", "ready": 0.6, "low": 12.0, "high": 24.0, "back": 1.8, "front": 1.8, "fall": 0.2, "cool": 2.4, "light": true, "push": 3.4, "slow": 3.0},
	"ballista": {"name": "Nỏ công thành", "short": "NỎ", "ready": 0.7, "low": 130.0, "high": 180.0, "back": 9.0, "front": 1.2, "fall": 0.12, "cool": 2.4, "line": true},
}
# hang so cua bua, con dung o bai kiem tra va hinh anh
const READY_AT := 0.7
const HAMMER_RADIUS := 1.7
const HAMMER_FALL := 0.2
const HAMMER_COOLDOWN := 2.0


class Enemy:
	var id: int
	var type: String
	var lane: int
	var s := 0.0
	var hp: float
	var max_hp: float
	var weight: float
	var speed: float
	var gate_damage: float
	var boss: bool
	var armor := 1.0             ## he so nhan voi don nhe
	var ability := ""
	var on_platform := false
	var pad := -1                ## cum may dang dung len
	var slow := 0.0
	var cast := 0.0              ## dem nguoc don bao truoc
	var cool := 0.0
	var phase := 0
	var hasted := false
	var stance := 0
	var mark := -1               ## cum may dang bi nham


class Machine:
	var id := 0
	var platform := PLATFORM
	var strike := STRIKE
	var kind := "hammer"
	var side := LEFT             ## san phai di xuong thi bay moi duoc nap
	var x := 0.0                 ## -1..1, duong = san trai di xuong
	var braked := false
	var locked := false          ## Cai xich dung tren san: phanh khong an
	var tension := 0.0
	var broken := false
	var repair_left := 0.0
	var repairing := false       ## dang sua nhanh do nguoi choi goi
	var overloaded := false
	var loads := [0.0, 0.0]
	var power := 0.0             ## do cao lon nhat da chot, 0 khi chua READY
	var trap := Trap.IDLE
	var timer := 0.0
	var flip := 0.0              ## dang doi ben nap
	var warned := 0.0            ## trum sap danh vao cum nay


var level: Dictionary
var enemy_types: Dictionary
var phase := Phase.PREP
var tick := 0
var wave := 0                    ## dot hien tai, tu 0
var timer := PREP_TIME
var enemies: Array[Enemy] = []
var machines: Array[Machine] = []
var machine: Machine
var gate_at := GATE
var diverter := false            ## man co bo chia luc
var link := false                ## man co bay lien hoan
var load_side: int:
	get: return machine.side
var gate_max := 100.0
var gate_hp := 100.0
var quick_repairs := 1
var events: Array[Dictionary] = []

# nang cap: xuong (truoc tran) + the (trong tran)
var load_limit := LOAD_LIMIT
var ready_cut := 0.0
var damage_up := 1.0
var area_up := 1.0
var cool_up := 1.0
var charge_up := 1.0
var tension_up := 1.0
var slow_bonus := 1.0            ## bua danh dich dang loang choang
var cards: Array[String] = []    ## ba the dang moi chon
var taken: Array[String] = []

var fires := 0
var misses := 0
var best_combo := 0
var kills := 0
var breaks := 0
var boss_killed := false

var _queue: Array = []           ## [thoi diem, loai, lan] cua dot dang chay
var _wave_time := 0.0
var _next_id := 1
var _want_fire := {}
var _want_repair := {}
var _last_hit := -99.0
var _last_trap := -1


func _init(level_data: Dictionary, types: Dictionary, workshop := {}) -> void:
	level = level_data
	enemy_types = types
	load_limit += 0.5 * int(workshop.get("chain", 0))
	tension_up -= 0.08 * int(workshop.get("brake", 0))
	# duong dai thi dich di nhanh hon, san cung phai nghieng nhanh tuong ung
	charge_up = float(level.get("pace", 1.0)) + 0.06 * int(workshop.get("machine", 0))
	gate_max = float(level.get("gate_hp", 100.0)) + 10.0 * int(workshop.get("gate", 0))
	gate_hp = gate_max
	gate_at = level.get("gate_at", GATE)
	diverter = level.get("diverter", false)
	link = level.get("link", false)
	for d: Dictionary in level.get("machines", [{"side": level.get("load_side", "L")}]):
		var m := Machine.new()
		m.id = machines.size()
		m.platform = d.get("platform", PLATFORM)
		m.strike = d.get("strike", STRIKE)
		m.kind = d.get("trap", "hammer")
		m.side = RIGHT if d.get("side", "L") == "R" else LEFT
		machines.append(m)
	machine = machines[0]


# --- thao tac cua nguoi choi
func set_brake(on: bool, i := 0) -> void:
	machines[i].braked = on


func fire(i := 0) -> void:
	_want_fire[i] = true


func repair(i := 0) -> void:
	_want_repair[i] = true


## Bo chia luc: doi san nao di xuong thi nap bay. Khong doi duoc khi bay da chot hoac dang danh.
func flip_side(i := 0) -> bool:
	var m := machines[i]
	if not diverter or m.flip > 0.0 or m.broken or m.trap in [Trap.READY, Trap.FIRING]:
		return false
	m.side = 1 - m.side
	m.flip = FLIP_TIME
	return true


func skip_prep() -> void:
	if phase == Phase.PREP or phase == Phase.BREAK:
		timer = 0.0


## Chon the thu `i`, hoac -1 de bo qua.
func pick(i: int) -> void:
	if phase != Phase.CARDS:
		return
	if i >= 0 and i < cards.size():
		_take(cards[i])
	cards.clear()
	phase = Phase.BREAK
	timer = BREAK_TIME


# --- doc trang thai
func over() -> bool:
	return phase == Phase.WON or phase == Phase.LOST


func wave_count() -> int:
	return level.waves.size()


func spec(m: Machine = machine) -> Dictionary:
	return TRAPS[m.kind]


func ready_at(m: Machine = machine) -> float:
	return spec(m).ready - ready_cut


func cooldown(m: Machine = machine) -> float:
	return spec(m).cool * cool_up


## Do nang cua bay 0..1 theo chieu nap dung.
func lift(m: Machine = machine) -> float:
	return clampf(m.x * (1.0 if m.side == LEFT else -1.0), 0.0, 1.0)


func damage(m: Machine = machine) -> float:
	var t := spec(m)
	return lerpf(t.low, t.high, clampf((m.power - ready_at(m)) / (1.0 - ready_at(m)), 0.0, 1.0)) * damage_up


## Luc nay phanh co ich khong: "hold" / "release" / "" va ly do, de nut PHANH tu bao cho nguoi choi.
func advice(m: Machine = machine) -> Array[String]:
	if m.broken or m.locked or phase != Phase.WAVE:
		return ["", ""]
	var dir := 1.0 if m.side == LEFT else -1.0
	var push: float = (m.loads[LEFT] - m.loads[RIGHT]) * dir
	var x := m.x * dir
	if m.warned > 0.0 and m.warned < 1.2:
		return ["hold", "ĐỠ ĐÒN"]
	if m.overloaded and m.tension > 0.4:
		return ["release", "XÍCH SẮP ĐỨT"]
	match m.trap:
		Trap.IDLE, Trap.CHARGING:
			if push >= DEAD_ZONE:
				return ["release", "BẪY ĐANG LÊN"]
			if push <= -DEAD_ZONE:
				return ["hold", "BẪY BỊ KÉO TỤT"]
		Trap.COOLDOWN, Trap.RESET:
			if push >= DEAD_ZONE and x >= 0.0:
				return ["hold", "ĐỢI BẪY HỒI"]
			return ["release", "CHO SÀN VỀ GIỮA"]
		Trap.READY:
			if push >= DEAD_ZONE and m.power < 0.97:
				return ["release", "CÒN MẠNH THÊM"]
	return ["", ""]


func reach_back(m: Machine) -> float:
	return spec(m).back * (area_up if m.kind == "hammer" else 1.0)


func reach_front(m: Machine) -> float:
	return spec(m).front * (area_up if m.kind == "hammer" else 1.0)


func in_strike(e: Enemy, m: Machine = machine) -> bool:
	return e.s >= m.strike - reach_back(m) and e.s <= m.strike + reach_front(m)


## Nhung dich se trung don neu danh luc nay. No: ten dung dau, xuyen toi hai ten sau no cung lan.
func struck(m: Machine = machine) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in enemies:
		if in_strike(e, m):
			out.append(e)
	if spec(m).has("line") and not out.is_empty():
		out.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.s > b.s if a.s != b.s else a.id < b.id)
		var lane := out[0].lane
		out = out.filter(func(e: Enemy) -> bool: return e.lane == lane)
		out.resize(mini(out.size(), 3))
	return out


func targets(m: Machine = machine) -> int:
	return struck(m).size()


func enemies_left() -> int:
	return enemies.size() + _queue.size()


func boss() -> Enemy:
	for e in enemies:
		if e.boss:
			return e
	return null


## 3 sao: hoan thanh / cong >= 70% / muc tieu phu cua man.
func stars() -> Array[bool]:
	var won := phase == Phase.WON
	return [won, won and gate_hp >= gate_max * 0.7 - EPS, won and goal_met()]


func goal_met() -> bool:
	var g: Dictionary = level.goal
	match g.type:
		"fires": return fires - misses >= int(g.value)
		"combo": return best_combo >= int(g.value)
		"gate": return gate_hp >= gate_max * float(g.value) - EPS
		"breaks": return breaks <= int(g.value)
		"misses": return misses <= int(g.value)
	push_error("Muc tieu la: %s" % g.type)
	return false


# --- mot buoc mo phong
func step() -> void:
	events.clear()
	if over() or phase == Phase.CARDS:
		return
	tick += 1
	_move_enemies()
	if phase == Phase.LOST:
		return
	_abilities()
	for m in machines:
		_apply_input(m)
		_move_machine(m)
		_update_trap(m)
	_want_fire.clear()
	_want_repair.clear()
	_update_phase()


func _emit(name: String, data := {}) -> void:
	data.name = name
	events.append(data)


func pace(e: Enemy) -> float:
	return e.speed * (1.35 if e.hasted else 1.0) * (0.5 if e.slow > 0.0 else 1.0)


func _move_enemies() -> void:
	var stay: Array[Enemy] = []
	for e in enemies:
		e.hasted = false
		if not e.boss:
			for o in enemies:
				if o != e and o.ability in ["haste", "heat"] and absf(o.s - e.s) < (2.5 if o.ability == "haste" else 4.0):
					e.hasted = true
					break
	for e in enemies:
		e.slow = maxf(0.0, e.slow - DT)
		e.s += pace(e) * DT
		if e.s >= gate_at:
			gate_hp = maxf(0.0, gate_hp - e.gate_damage)
			_emit("gate_hit", {"enemy": e, "damage": e.gate_damage})
			continue
		_place(e)
		stay.append(e)
	enemies = stay
	_sum_loads()
	if gate_hp <= 0.0:
		phase = Phase.LOST
		_emit("lost")


func _place(e: Enemy) -> void:
	var was := e.pad
	e.pad = -1
	for m in machines:
		if absf(e.s - m.platform) <= PLATFORM_HALF:
			e.pad = m.id
	e.on_platform = e.pad >= 0
	if e.on_platform and e.pad != was:
		_emit("step_on", {"enemy": e, "machine": e.pad})


## Tai luon duoc cong lai tu dau nen khong the dem hai lan hoac am khi dich chet / roi san.
func _sum_loads() -> void:
	for m in machines:
		m.loads = [0.0, 0.0]
		m.locked = false
	for e in enemies:
		if e.on_platform:
			machines[e.pad].loads[e.lane] += e.weight
			machines[e.pad].locked = machines[e.pad].locked or e.ability == "lock"


# --- ky nang cua dich va trum
func _abilities() -> void:
	for m in machines:
		m.warned = maxf(0.0, m.warned - DT)
		m.flip = maxf(0.0, m.flip - DT)
	for e in enemies:
		match e.ability:
			"strain":            # Linh pha xich: gong 1,2 giay tren san roi giat xich mot lan
				if e.on_platform and e.phase == 0:
					e.phase = 1
					e.cast = 1.2
					e.mark = e.pad
					_emit("cast", {"enemy": e, "machine": e.pad})
				elif e.phase == 1:
					e.cast -= DT
					if e.cast <= EPS:
						e.phase = 2
						if e.pad == e.mark:
							_strain(machines[e.mark], 0.35, e)
			"shatter":           # Ke Pha Xich: bao truoc 3 giay, giu phanh dung luc thi do duoc
				if e.cast > 0.0:
					e.cast -= DT
					if e.cast <= EPS:
						e.cast = 0.0
						e.cool = 8.0
						var m := machines[e.mark]
						var parried := m.braked and not m.broken
						_strain(m, 0.1 if parried else 0.6, e, parried)
				else:
					e.cool -= DT
					if e.cool <= 0.0 and e.s > 2.0:
						e.mark = (e.mark + 1) % machines.size()
						e.cast = 3.0
						machines[e.mark].warned = 3.0
						_emit("warn", {"enemy": e, "machine": e.mark})
			"stance":            # Cu Thu Thanh: 6 giay ghim nang, 6 giay nhom nhe
				e.cool -= DT
				if e.cool <= 0.0:
					e.cool = 6.0
					e.stance = 1 - e.stance
					e.weight = 7.0 if e.stance == 0 else 2.0
					_sum_loads()
					_emit("stance", {"enemy": e})


func _strain(m: Machine, amount: float, e: Enemy, parried := false) -> void:
	if m.broken:
		return
	m.tension = minf(1.0, m.tension + amount * tension_up)
	_emit("strain", {"enemy": e, "machine": m.id, "parried": parried})
	if m.tension >= 1.0 - EPS:
		_break(m)


func _break(m: Machine) -> void:
	m.broken = true
	m.overloaded = false
	m.repair_left = SLOW_REPAIR
	m.trap = Trap.RESET
	m.power = 0.0
	breaks += 1
	_emit("broken", {"machine": m.id})


func _apply_input(m: Machine) -> void:
	if _want_fire.has(m.id):
		if m.trap == Trap.READY and not m.broken:
			m.trap = Trap.FIRING
			m.timer = spec(m).fall
			fires += 1
			_emit("fire", {"machine": m.id})
		elif m.trap != Trap.FIRING:
			_emit("not_ready", {"machine": m.id})
	if _want_repair.has(m.id) and m.broken and not m.repairing and quick_repairs > 0:
		quick_repairs -= 1
		m.repairing = true
		m.repair_left = minf(m.repair_left, QUICK_REPAIR)
		_emit("repair_start", {"machine": m.id})


func _move_machine(m: Machine) -> void:
	var delta: float = m.loads[LEFT] - m.loads[RIGHT]
	var total: float = m.loads[LEFT] + m.loads[RIGHT]
	if m.broken:
		m.x = move_toward(m.x, 0.0, RETURN_SPEED * DT)
		m.repair_left -= DT
		if m.repair_left <= EPS:
			m.broken = false
			m.repairing = false
			m.tension = 0.0
			_emit("repaired", {"machine": m.id})
		return
	if not m.braked or m.locked:
		if total <= 0.0:
			m.x = move_toward(m.x, 0.0, RETURN_SPEED * DT)
		elif absf(delta) >= DEAD_ZONE - EPS:
			m.x = clampf(m.x + clampf(K * charge_up * delta, -MAX_SPEED, MAX_SPEED) * DT, -1.0, 1.0)
	# San cham day thi de do tai, xich duoc nghi. Giu phanh lung chung khi qua tai la nguy hiem.
	var over_now := total > load_limit + EPS and absf(m.x) < 1.0 - EPS
	if over_now and not m.overloaded:
		_emit("overload", {"machine": m.id})
	m.overloaded = over_now
	m.tension = clampf(m.tension + (TENSION_UP * tension_up if over_now else -TENSION_DOWN) * DT, 0.0, 1.0)
	if m.tension >= 1.0 - EPS:
		_break(m)


func _update_trap(m: Machine) -> void:
	match m.trap:
		Trap.IDLE, Trap.CHARGING:
			if m.broken:
				return
			if lift(m) >= ready_at(m) - EPS and m.flip <= 0.0:
				m.trap = Trap.READY
				m.power = lift(m)
				_emit("ready", {"machine": m.id})
			else:
				m.trap = Trap.CHARGING if lift(m) > RESET_AT else Trap.IDLE
		Trap.READY:
			m.power = maxf(m.power, lift(m))
		Trap.FIRING:
			m.timer -= DT
			if m.timer <= EPS:
				_strike(m)
				m.power = 0.0
				m.trap = Trap.COOLDOWN
				m.timer = cooldown(m)
		Trap.COOLDOWN:
			m.timer -= DT
			if m.timer <= EPS:
				m.trap = Trap.RESET
		Trap.RESET:
			if not m.broken and absf(m.x) <= RESET_AT + EPS:
				m.trap = Trap.IDLE
				_emit("reset", {"machine": m.id})


func _strike(m: Machine) -> void:
	var t := spec(m)
	var hit := struck(m)
	var dead: Array[Enemy] = []
	var now := tick * DT
	var linked := link and _last_trap >= 0 and _last_trap != m.id and now - _last_hit <= LINK_WINDOW and not hit.is_empty()
	for i in hit.size():
		var e := hit[i]
		var d := damage(m) * (LINK_BONUS if linked else 1.0)
		if t.has("light"):
			d *= e.armor
		if t.has("line") and i > 0:
			d *= 0.5
		if m.kind == "hammer" and e.slow > 0.0:
			d *= slow_bonus
		if e.ability == "stance" and e.stance == 1:
			d *= 1.5                                   # nhom day thi ho bung
		e.hp -= d
		if e.hp <= EPS:
			dead.append(e)
			continue
		if t.has("push"):
			e.s = maxf(0.0, e.s - float(t.push) * (0.35 if e.boss else 1.0))
			e.slow = t.slow
			_place(e)
		if e.boss:
			if not t.has("light") and enemy_types[e.type].has("phases"):
				e.s = maxf(0.5, e.s - BOSS_KNOCK)          # van lui qua san can: muon chinh suc nang cua trum
				_place(e)
			_boss_phase(e)
	for e in dead:
		enemies.erase(e)
		kills += 1
		boss_killed = boss_killed or e.boss
	_sum_loads()
	best_combo = maxi(best_combo, dead.size())
	misses += int(hit.is_empty())
	if not hit.is_empty():
		_last_hit = now
		_last_trap = m.id
	_emit("strike", {"machine": m.id, "hit": hit, "dead": dead, "linked": linked})


## Trum tut mau qua moc thi lui lai, doi lan va goi linh.
func _boss_phase(e: Enemy) -> void:
	var d: Dictionary = enemy_types[e.type]
	var marks: Array = d.get("phases", [])
	if e.phase >= marks.size() or e.hp > e.max_hp * float(marks[e.phase]):
		return
	e.phase += 1
	e.lane = 1 - e.lane
	e.s = maxf(1.0, e.s - float(d.get("retreat", 6.0)))
	_place(e)
	_emit("phase", {"enemy": e})
	var call: Array = d.get("summon", [])
	for i in call.size():
		_queue.append([_wave_time + 0.6 + 0.8 * i, call[i], 1 - e.lane])
	_queue.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


## Chua co gi de lam: dich con xa san dau tien va khong bay nao dang nap hay dang cho danh.
func quiet() -> bool:
	if phase != Phase.WAVE:
		return false
	for m in machines:
		if m.trap in [Trap.CHARGING, Trap.READY, Trap.FIRING]:
			return false
	for e in enemies:
		if e.s > machines[0].platform - PLATFORM_HALF - 1.0:
			return false
	return true


func _update_phase() -> void:
	match phase:
		Phase.PREP, Phase.BREAK:
			timer -= DT
			if timer <= EPS:
				_start_wave()
		Phase.WAVE:
			_wave_time += DT
			while not _queue.is_empty() and _queue[0][0] <= _wave_time + EPS:
				var q: Array = _queue.pop_front()
				_spawn(q[1], q[2])
			if _queue.is_empty() and enemies.is_empty():
				if wave + 1 >= wave_count():
					phase = Phase.WON
					_emit("won")
				else:
					wave += 1
					phase = Phase.BREAK
					timer = BREAK_TIME
					_emit("wave_clear", {"next": wave})
					if level.get("cards", false):
						cards = Cards.offer(self)
						if not cards.is_empty():
							phase = Phase.CARDS
							_emit("cards")


func _take(id: String) -> void:
	taken.append(id)
	match id:
		"chain": load_limit += 1.0
		"ready": ready_cut += 0.1
		"area": area_up += 0.15
		"damage": damage_up += 0.15
		"cool": cool_up -= 0.2
		"combo": slow_bonus = 1.5
		"repair":
			quick_repairs += 1
			for m in machines:
				m.tension = 0.0
				if m.broken:
					m.repair_left = 0.0
		"gate": gate_hp = minf(gate_max, gate_hp + gate_max * 0.2)
	_emit("card", {"id": id})


func _start_wave() -> void:
	phase = Phase.WAVE
	_wave_time = 0.0
	_queue.clear()
	for g: Dictionary in level.waves[wave]:
		for i in int(g.get("n", 1)):
			_queue.append([float(g.t) + i * float(g.get("gap", 1.0)), g.type, RIGHT if g.lane == "R" else LEFT])
	_queue.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_emit("wave_start", {"wave": wave})


func _spawn(type: String, lane: int) -> void:
	var d: Dictionary = enemy_types[type]
	var e := Enemy.new()
	e.id = _next_id
	_next_id += 1
	e.type = type
	e.lane = lane
	e.hp = float(d.hp) * (float(level.get("boss_hp", 1.0)) if d.get("boss", false) else 1.0)
	e.max_hp = e.hp
	e.weight = d.weight
	e.speed = float(d.speed) * float(level.get("pace", 1.0))
	e.gate_damage = d.gate_damage
	e.boss = d.get("boss", false)
	e.armor = d.get("armor", 1.0)
	e.ability = d.get("ability", "")
	e.cool = 4.0 if e.ability == "shatter" else 6.0
	enemies.append(e)
	_emit("spawn", {"enemy": e})
