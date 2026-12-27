extends RefCounted
## Luat dau tay doi: hai nguoi, moi nguoi mot flail_sim rieng (cung kieu di, cung kieu quay bua), chung mot san.
## File nay chi lo cho hai ben cham nhau: bua trung nguoi, bua cham bua, no, qua giua san, vong lua khep lai.

const Sim := preload("res://game/flail/flail_sim.gd")
const HP := 3100.0
const TIME := 75.0                       ## het gio thi ai con nhieu mau hon thang
const SHRINK := 40.0                     ## tu giay nay vong lua khep dan
const TIGHT := 2.6
const HIT := 5.0                         ## bua cham hon muc nay thi khong dau
const MEND := 250.0                      ## ky nang hoi mau khi dung no; mau o day gap may lan trong man
const EMPTY := {"life": 400, "waves": [{"groups": []}], "foes": {}, "cards": {}}


class Fighter:
	var s: Sim
	var hp := HP
	var full := HP
	var shove := Vector2.ZERO            ## dang bi hat di
	var cold := 0.0                      ## dong cung, khong di duoc
	var cool := 0.0                      ## vua an don, chua an tiep
	var moon_cool := 0.0
	var trace: Array[Vector2] = []       ## cho dung nua giay truoc: set danh vao day
	var hits := 0
	var bolts := 0
	var fire := 0.0
	var best := 0.0                      ## cu dau nhat da danh
	var blow := Vector2.ZERO             ## cu cuoi cung trung vao nguoi: huong va luc, de nga theo dung huong do
	# wielder doc bon thu nay
	var at: Vector2:
		get: return s.an
	var was: Vector2:
		get: return s.an_was
	var vel: Vector2:
		get: return s.an_vel
	var balls: Array:
		get: return s.balls


var a: Fighter                              ## nguoi choi
var b: Fighter                              ## doi thu
var land: RefCounted
var clock := 0.0
var middle := Vector2.ZERO
var ring := 99.0                         ## ban kinh vong lua
var orb := {}                            ## {at, kind, age}
var events: Array[Dictionary] = []
var done := false
var won := false
var how := ""                            ## "ko": mot ben gap, "both": hai ben guc cung nhip, "time": het gio
var _left := Vector2.ONE                 ## phan mau hai ben o dau nhip nay, de phan xu khi ca hai cung guc
var _orb_in := 9.0
var _rng := RandomNumberGenerator.new()


## yard: ten san trong Maps.YARDS. mine/yours: do mang theo cua hai ben (Crew.equip da cong).
func _init(yard: String, region: int, mine: Dictionary, yours: Dictionary, seed_by := 0) -> void:
	_rng.seed = 5 + seed_by
	var d := EMPTY.duplicate(true)
	d.yard = yard
	d.region = region
	d.id = 0
	a = _side(d, mine)
	b = _side(d, yours)
	land = a.s.land
	b.s.land = land
	var plan: Dictionary = land.plan
	middle = Vector2(0, (land.top + land.bottom) * 0.5)
	middle = land.keep(middle)
	_place(a, land.keep(Vector2(0, land.bottom - 2.2)))
	_place(b, land.keep(Vector2(0, land.top + 2.8)))
	ring = maxf(land.half, (land.bottom - land.top) * 0.5) + 3.0
	plan.traps = []
	for x: Fighter in [a, b]:
		x.s.traps.clear()
		x.s.barrels.clear()


func _side(d: Dictionary, kit: Dictionary) -> Fighter:
	var x := Fighter.new()
	x.s = Sim.new(d, 0, kit)
	x.full = HP + 1.9 * int(kit.get("life", 0))
	x.hp = x.full
	return x


func _place(x: Fighter, at: Vector2) -> void:
	x.s.an = at
	x.s.an_was = at
	x.s.want = at
	for q in x.s.balls:
		q.at = at + Vector2(0.5, 1.4 if x == a else -1.4)
		q.was = q.at


func other(x: Fighter) -> Fighter:
	return b if x == a else a


func _tell(name: String, more := {}) -> void:
	more.name = name
	events.append(more)


func step() -> void:
	events.clear()
	if done:
		_settle()
		return
	clock += Sim.DT
	_left = Vector2(a.hp / a.full, b.hp / b.full)
	for x: Fighter in [a, b]:
		_move(x)
	for x: Fighter in [a, b]:            # hai ben cung ra don trong mot nhip thi ca hai don deu tinh
		_attack(x, other(x))
	_clash()
	_apart()
	_fire()
	_judge()
	if done:                             # mau ve 0 la xong ngay, qua hoi mau khong cuu lai duoc
		return
	_orb()
	if clock >= TIME:
		_end("time", roundi(a.hp) >= roundi(b.hp))


## Tru mau. Con duoi mot giot thi coi nhu het, de so tren thanh va luat luon khop nhau.
func _drain(x: Fighter, amount: float) -> void:
	x.hp -= amount
	if x.hp < 1.0:
		x.hp = 0.0


## Goi ngay sau moi lan tru mau, ke ca don no nam ngoai nhip.
## Hai ben cung ve 0 trong mot nhip: ai con nhieu mau hon ngay truoc do thi thang, bang nhau thi nguoi choi thang.
func _judge() -> void:
	if done or a.hp > 0.0 and b.hp > 0.0:
		return
	if a.hp <= 0.0 and b.hp <= 0.0:
		_end("both", _left.x >= _left.y)
	else:
		_end("ko", a.hp > 0.0)


func _end(why: String, win: bool) -> void:
	done = true
	won = win
	how = why
	orb = {}
	for x: Fighter in [a, b]:
		x.shove = Vector2.ZERO
		x.cold = 0.0
		x.bolts = 0
		x.s.bolts = 0
		x.s.moon = 0.0
		x.s.storm = 0.0
		x.s.safe = 0.0
		x.s.curl = 0.0
	if why != "time":
		var y := b if win else a
		var way := y.blow.normalized() if y.blow.length() > 0.5 else Vector2.ZERO
		if way != Vector2.ZERO:
			y.shove = open_way(y.at, way, 2.8) * clampf(y.blow.length() * 1.3, 9.0, 15.0)
		for q in other(y).s.balls:       # bua ha guc quet tiep qua cho dich vua dung
			q.vel += way * 7.0
	_tell("over", {"won": win, "how": why, "time": why == "time"})


## Huong gan `way` nhat ma di `far` van chua dung tuong; nam giua goc hep thi dua ve giua san.
func open_way(from: Vector2, way: Vector2, far: float) -> Vector2:
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, 2.6, -2.6]:
		var w := way.rotated(turn)
		if [0.5, 1.0].all(func(k: float) -> bool: return land.keep(from + w * far * k, 0.6).distance_to(from + w * far * k) < 0.05):
			return w
	return (land.toward(from, middle) - from).normalized() if from.distance_to(middle) > 0.1 else way


## Sau khi phan thang thua: khong ai mat hay hoi mau nua, chi con da: nguoi thua vang di, hai qua bua lan cham lai.
func _settle() -> void:
	for x: Fighter in [a, b]:
		var s := x.s
		s.tick += 1
		s.an_was = s.an
		for q in s.balls:
			q.was = q.at
		s.want = s.an
		s._moved = Vector2.ZERO
		s.an += x.shove * Sim.DT
		s.want += x.shove * Sim.DT
		x.shove *= exp(-4.5 * Sim.DT)
		s._move_an()
		for q in s.balls:
			s._swing(q)
		s.events.clear()


func _move(x: Fighter) -> void:
	var s := x.s
	s.events.clear()
	s.tick += 1
	s.an_was = s.an
	for q in s.balls:
		q.was = q.at
	s.safe = maxf(0.0, s.safe - Sim.DT)
	x.cool = maxf(0.0, x.cool - Sim.DT)
	x.moon_cool = maxf(0.0, x.moon_cool - Sim.DT)
	x.cold = maxf(0.0, x.cold - Sim.DT)
	if x.cold > 0.0:
		s.want = s.an
		s._moved = Vector2.ZERO
	s.an += x.shove * Sim.DT
	s.want += x.shove * Sim.DT
	x.shove *= exp(-7.0 * Sim.DT)
	s._move_an()
	for q in s.balls:
		s._swing(q)
	x.bolts = s.bolts
	s._powers()
	s.storm = maxf(0.0, s.storm - Sim.DT)
	s.an = land.keep(s.an)
	var free: Vector2 = land.keep(s.want)          # cho dang nham khong lun sau vao tuong: keo nguoc lai la di duoc ngay, khong bi ket mep
	s.want = free + (s.want - free).limit_length(0.5)
	x.trace.append(s.an)
	if x.trace.size() > 22:
		x.trace.pop_front()
	s.fury = minf(2.0, s.fury + Sim.DT * 0.018 * float(s.kit.get("fury", 1.0)))
	for ev in s.events:
		if ev.name in ["mended"]:
			events.append(ev)
	s.events.clear()


## Bua cua x cham nguoi y.
func _attack(x: Fighter, y: Fighter) -> void:
	for q in x.s.balls:
		var d: Vector2 = y.at - q.at
		var reach: float = x.s.head() + Sim.AN_R
		if d.length() > reach or y.cool > 0.0:
			continue
		var n := d.normalized() if d.length() > 0.05 else Vector2.UP
		var v: float = (q.vel - y.vel * 0.5).dot(n)
		if v < HIT:
			continue
		q.vel -= n * v * 0.9
		var kit := x.s.kit
		var hurt: float = v * 7.4 * x.s.power()
		var push := v * 0.62
		x.hits += 1
		if v >= Sim.SMASH:               # tac dung cua dau bua dac biet
			if kit.has("flame"):
				hurt += 24.0
				_tell("flame", {"at": q.at, "way": n})
			if kit.has("drum"):
				push *= 1.7
				_tell("drum", {"at": q.at, "r": 3.2})
			if kit.has("hook"):
				push *= -0.8
				_tell("hook", {"at": q.at, "r": 3.4})
			if kit.has("burn"):
				hurt += float(kit.burn) * 0.6
			if kit.has("star") and x.hits % 4 == 0:
				hurt += 70.0
				_tell("star", {"at": y.at})
		if kit.has("zap") and x.hits % 4 == 0:
			hurt += 45.0
			_tell("bolt", {"at": y.at, "from": x.at, "arc": false})
		if _hurt(x, y, hurt, n * push, v >= Sim.SMASH):
			_tell("strike", {"at": y.at - n * Sim.AN_R, "way": n, "v": v, "mine": x == a, "hurt": roundi(hurt)})
	if x.s.moon > 0.0 and y.moon_cool <= 0.0:
		for k in 2:
			if x.s.moon_at(k).distance_to(y.at) < 0.85 + Sim.AN_R:
				y.moon_cool = 0.45
				_hurt(x, y, 42.0 * x.s.power(), (y.at - x.at).normalized() * 5.0, false, true)
				_tell("strike", {"at": y.at, "way": (y.at - x.at).normalized(), "v": 9.0, "mine": x == a, "hurt": 42})
	if x.bolts > x.s.bolts:              # moi tia set nham cho y dung truoc do mot thoang: chay la thoat
		var spot: Vector2 = y.trace[0] + Vector2.from_angle(_rng.randf() * TAU) * 0.25
		_tell("bolt", {"at": spot, "from": x.at, "arc": false})
		if spot.distance_to(y.at) < 0.95:
			_hurt(x, y, 64.0 * x.s.power(), Vector2.ZERO, false, true)


## Tra ve false neu y ne duoc.
func _hurt(x: Fighter, y: Fighter, amount: float, push: Vector2, hard: bool, small := false) -> bool:
	if not small and y.s.kit.has("dodge") and y.s._dodge_in <= 0.0:
		y.s._dodge_in = 9.0 if int(y.s.kit.dodge) < 2 else 6.0
		y.cool = 0.5
		_tell("dodge", {"at": y.at})
		return false
	if not small and y.s.shield:         # ky nang "Giap lot": do gium don dau tien
		y.s.shield = false
		y.cool = 0.5
		_tell("block", {"at": y.at})
		return false
	if y.cold > 0.0:
		amount *= 1.4
	_drain(y, amount)
	y.shove += push
	y.blow = push if push != Vector2.ZERO else (y.at - x.at).normalized() * 6.0
	x.best = maxf(x.best, amount)
	if not small:
		y.cool = 0.55
		y.s.safe = 0.25
	x.s.fury = minf(2.0, x.s.fury + amount / HP * 1.5 * float(x.s.kit.get("fury", 1.0)))
	y.s.fury = minf(2.0, y.s.fury + amount / HP * 1.1 * float(y.s.kit.get("fury", 1.0)))
	_tell("ouch", {"mine": y == a, "hard": hard, "hurt": amount})
	return true


## Hai qua bua dung nhau: van toc doi cho cho nhau, toe lua.
func _clash() -> void:
	for p in a.s.balls:
		for q in b.s.balls:
			var d: Vector2 = q.at - p.at
			var reach: float = a.s.head() + b.s.head()
			if d.length() > reach or d.length() < 0.01:
				continue
			var n := d.normalized()
			var v: float = (p.vel - q.vel).dot(n)
			if v <= 0.5:
				continue
			var heavy: float = a.s.power() * a.s.head() / (a.s.power() * a.s.head() + b.s.power() * b.s.head())
			p.vel -= n * v * 1.7 * (1.0 - heavy)
			q.vel += n * v * 1.7 * heavy
			if v > 4.0:
				_tell("clash", {"at": p.at + d * 0.5, "v": v})


func _apart() -> void:
	var d := b.at - a.at
	var room := Sim.AN_R * 2.2
	if d.length() < room:
		var n := d.normalized() if d.length() > 0.01 else Vector2.UP
		a.s.an = land.keep(a.at - n * (room - d.length()) * 0.5)
		b.s.an = land.keep(b.at + n * (room - d.length()) * 0.5)


## Thinh thoang co qua roi giua san: ai toi truoc thi duoc.
func _orb() -> void:
	if orb.is_empty():
		_orb_in -= Sim.DT
		if _orb_in <= 0.0:
			orb = {"at": land.keep(middle + Vector2(_rng.randf_range(-1, 1) * minf(3.0, ring), _rng.randf_range(-1, 1) * minf(2.0, ring))), "kind": "heal" if _rng.randf() < 0.5 else "fury", "age": 0.0}
			_tell("orb")
		return
	orb.age += Sim.DT
	for x: Fighter in [a, b]:
		if x.at.distance_to(orb.at) < 0.95:
			_tell("took", {"at": orb.at, "kind": orb.kind, "mine": x == a})
			if orb.kind == "heal":
				_mend(x, x.full * 0.14)
			else:
				x.s.fury = minf(2.0, x.s.fury + 0.6)
			orb = {}
			_orb_in = 10.0
			return


## Nua sau tran, vong lua khep lai, dung ngoai la bong.
func _fire() -> void:
	if clock < SHRINK:
		return
	if clock - Sim.DT < SHRINK:
		_tell("closing")
	ring = maxf(TIGHT, ring - Sim.DT * 0.36)
	for x: Fighter in [a, b]:
		if x.at.distance_to(middle) > ring:
			x.fire += Sim.DT
			_drain(x, 130.0 * Sim.DT)
			x.blow = Vector2.ZERO        # guc vi lua thi quy tai cho
			if x.fire >= 0.5:
				x.fire = 0.0
				_tell("burnt", {"mine": x == a, "at": x.at})
		else:
			x.fire = 0.4


## x dung no. Mot phan (bua than, trang anh, mua set) do flail_sim dem, phan con lai tinh o day.
func fury(x: Fighter) -> bool:
	if done or x.hp <= 0.0 or x.cold > 0.0 or not x.s.slam():
		return false
	var y := other(x)
	var big := 1.0
	var who := String(x.s.kit.get("hero", "an"))
	for ev in x.s.events:
		if ev.name == "fury":
			big = 1.5 if ev.big else 1.0
			ev.mine = x == a
			events.append(ev)
		elif ev.name == "slam":
			events.append(ev)
	x.s.events.clear()
	if x.s.kit.has("mend_slam"):         # ky nang "Lay lai suc", "Trong tran"
		_mend(x, MEND)
	var d := y.at - x.at
	match who:
		"an":
			if d.length() < Sim.SLAM_R + 0.5:
				_hurt(x, y, 330.0 * big, d.normalized() * 13.0, true, true)
		"linh":
			if d.length() < (7.4 if x.s.kit.has("wide_slam") else 5.6):
				_hurt(x, y, 190.0 * big, d.normalized() * 4.0, true, true)
				y.cold = 1.5 * big
				_tell("iced", {"at": y.at, "mine": y == a})
		"thiet":
			if d.length() < 3.0:
				_hurt(x, y, 140.0 * big, d.normalized() * 10.0, true, true)
	_judge()                             # don no nam ngoai nhip: ha guc thi xong luon, khong doi nhip sau
	return true


func _mend(x: Fighter, amount: float) -> void:
	if x.hp <= 0.0:
		return
	var had := x.hp
	x.hp = minf(x.full, x.hp + amount)
	_tell("healed", {"at": x.at, "mine": x == a, "hp": roundi(x.hp - had)})


# --- may choi
class Bot:
	var skill := 0.5                     ## 0..1
	var t := 0.0
	var mood := 0.0                      ## con lan toi bao lau; am: dang lui
	var side := 1.0
	var wait := 0.0
	var rng := RandomNumberGenerator.new()

	func act(d: RefCounted, me: Fighter) -> void:
		var dt := Sim.DT
		t += dt
		var y: Fighter = d.other(me)
		var s := me.s
		var seen: Vector2 = y.s.ghost if y.s.moon > 0.0 else y.at       # mat dau khi doi thu dung Trang Anh
		var to := seen - me.at
		mood -= dt
		if mood < -lerpf(1.5, 0.6, skill):
			mood = rng.randf_range(1.4, 3.0)
			side = 1.0 if rng.randf() < 0.5 else -1.0
		var reach: float = s.balls[0].len
		var room := reach * (0.92 if mood > 0.0 else 1.9)
		var way: Vector2 = d.land.toward(me.at, seen) - me.at
		var push := way.limit_length(1.0) * clampf(to.length() - room, -1.5, 1.5) * 2.2
		push += to.orthogonal().normalized() * side * 1.1
		for q in y.s.balls:              # bua cua doi thu dang lao toi thi lach
			var gap: Vector2 = me.at - q.at
			if gap.length() < 1.9 and q.vel.dot(gap) > 0.0 and q.vel.length() > 7.0:
				push += gap.normalized() * 4.5 * skill
		if not d.orb.is_empty() and rng.randf() < 0.3 + 0.7 * skill and me.at.distance_to(d.orb.at) < 5.0:
			push += (d.land.toward(me.at, d.orb.at) - me.at).limit_length(1.0) * 3.2
		var out: Vector2 = me.at - d.middle
		if out.length() > d.ring - 0.9:
			push -= out.normalized() * 6.0
		var ahead := me.at + push.limit_length(1.0) * 1.3
		if d.land.keep(ahead).distance_to(ahead) > 0.5:      # sap ep vao tuong hay goc: vong ra phia giua san
			var home: Vector2 = (d.land.toward(me.at, d.middle) - me.at).limit_length(1.0)
			side = 1.0 if to.orthogonal().dot(home) >= 0.0 else -1.0
			push = home * 3.5 + to.orthogonal().normalized() * side * 1.8
		var turn := t * TAU * lerpf(1.05, 1.45, skill)
		s.drag((Vector2.from_angle(turn) * lerpf(4.6, 7.8, skill) + push * 1.9) * dt)
		if s.fury >= 1.0:
			wait -= dt
			var near: float = {"an": 3.4, "linh": 4.8, "thiet": 3.6, "loi": 7.0, "da": 4.0}[String(s.kit.get("hero", "an"))]
			if wait <= 0.0 and to.length() < near:
				d.fury(me)
				wait = lerpf(3.0, 0.5, skill) * rng.randf_range(0.6, 1.4)
