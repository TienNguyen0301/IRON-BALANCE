extends RefCounted
## Luat che do BUA XICH. An chay theo ngon tay, keo theo qua bua tren day xich.
## Moi don danh deu tu vat ly: bua quet cang nhanh thi dap cang dau va hat cang xa,
## nguoi bi hat van vao nguoi khac thi ca hai cung nga. Khong dung toi hinh hay tieng.
## San la mat phang x (ngang), y (xuong duoi man hinh).

const DT := 1.0 / 60.0
const HALF := 4.5                        ## nua be ngang san
const TOP := -9.0
const BOTTOM := 4.6
const AN_R := 0.45
const LEN := 2.55
const HEAD := 0.78                       ## ban kinh dau bua
const SOFT := 4.5                        ## cham hon the nay thi bua chi day nguoi ra
const SMASH := 13.0                      ## tu day tro len la cu dap that su
const FAST := 27.0
const CROWD := 30                        ## nhieu nhat chung nay ten cung luc tren san
const FALL := 24.0

enum Phase {PLAY, CARDS, WON, LOST}
enum Do {WALK, WIND, FLY, DOWN, TELL, CHARGE, DAZE}


class Foe extends BattleSim.Enemy:
	var at := Vector2.ZERO
	var vel := Vector2.ZERO
	var high := 0.0
	var rise := 0.0
	var size := 0.5
	var doing := Do.WALK
	var left := 0.0                      ## con bao lau trong viec dang lam
	var cool_hit := 0.0                  ## vua an don thi mot nhip sau moi an tiep
	var shell := 0.0                     ## giap: bua phai nhanh hon chung nay moi vo
	var dead := false
	var face := Vector2.DOWN
	var walked := 0.0
	var grip := 0.0                      ## trum: bao lau nua moi duoc gianh bua lan nua
	var called := 0


class Ball:
	var at := Vector2.ZERO
	var vel := Vector2.ZERO
	var len := LEN
	var held: Foe = null                 ## dang bi trum giu


class Barrel:
	var at := Vector2.ZERO
	var vel := Vector2.ZERO
	var high := 0.0
	var fuse := -1.0                     ## >= 0: dang bay, het gio thi no
	var id := 0


var data: Dictionary
var an := Vector2(0, -0.5)
var an_vel := Vector2.ZERO
var want := Vector2(0, -0.5)
var finger := Vector2.ZERO               ## toc do ngon tay (da lam muot), ke ca khi An da sat tuong
var curl := 0.0                          ## ngon tay dang xoay chieu nao, nhanh the nao (rad/giay)
var _moved := Vector2.ZERO
var balls: Array[Ball] = []
var foes: Array[Foe] = []
var barrels: Array[Barrel] = []
var hearts := 5
var hearts_max := 5
var safe := 0.0                          ## vua trung don thi duoc yen mot luc
var phase := Phase.PLAY
var wave := -1
var rest := 0.0
var tick := 0
var kills := 0
var combo := 0
var best_combo := 0
var combo_left := 0.0
var taken := {}                          ## the -> so lan da lay
var cards: Array[String] = []
var tug := 0.0                           ## da giat duoc bao nhieu khi trum giu bua
var tug_left := 0.0
var events: Array[Dictionary] = []
var _queue: Array[Dictionary] = []
var _clock := 0.0
var _ids := 0
var _rng := RandomNumberGenerator.new()


func _init(d: Dictionary, seed_by := 0) -> void:
	data = d
	hearts_max = int(d.hearts)
	hearts = hearts_max
	_rng.seed = 77 + seed_by
	balls.append(Ball.new())
	balls[0].at = an + Vector2(0.4, LEN * 0.8)
	_next_wave()


func wave_count() -> int:
	return data.waves.size()


func head() -> float:
	return HEAD * (1.0 + 0.3 * taken.get("area", 0))


func over() -> bool:
	return phase == Phase.WON or phase == Phase.LOST


func boss() -> Foe:
	for f in foes:
		if f.boss and not f.dead:
			return f
	return null


func _emit(id: String, more := {}) -> void:
	more["name"] = id
	events.append(more)


# --- dieu khien
## Ngon tay vua di them `by` (don vi san).
func drag(by: Vector2) -> void:
	for b in balls:                      # dang gianh bua: dem quang keo ra xa trum, dung sat mep san van keo duoc
		if b.held:
			tug += maxf(0.0, by.dot((an - b.held.at).normalized()))
	_moved += by
	want += by
	want = Vector2(clampf(want.x, -HALF, HALF), clampf(want.y, TOP + 0.6, BOTTOM))
	if want.distance_to(an) > 3.0:       # ngon tay di truoc qua xa thi khong nho no nua
		want = an + (want - an).limit_length(3.0)


func pick(i: int) -> void:
	if phase != Phase.CARDS:
		return
	if i >= 0:
		var id := cards[i]
		taken[id] = taken.get(id, 0) + 1
		if id == "gate":
			hearts = mini(hearts_max, hearts + 2)
		elif id == "combo":
			var b := Ball.new()
			b.at = an - (balls[0].at - an)
			balls.append(b)
		for b in balls:
			b.len = LEN * (1.0 + 0.25 * taken.get("chain", 0))
	phase = Phase.PLAY
	_next_wave()


func _deal() -> void:
	var pool: Array[String] = []
	for id: String in data.cards:
		if taken.get(id, 0) < int(data.cards[id].max) and (id != "gate" or hearts < hearts_max):
			pool.append(id)
	cards.clear()
	while cards.size() < 3 and not pool.is_empty():
		cards.append(pool.pop_at(_rng.randi() % pool.size()))


# --- mot nhip
func step() -> void:
	events.clear()
	if phase != Phase.PLAY:
		return
	tick += 1
	safe = maxf(0.0, safe - DT)
	_move_an()
	for b in balls:
		_swing(b)
	_strike()
	_chain_hurts()
	_roll_barrels()
	for f: Foe in foes.duplicate():
		_live(f)
	_spread()
	_spawn()
	if combo > 0:
		combo_left -= DT
		if combo_left <= 0.0:
			_emit("combo_end", {"n": combo})
			combo = 0
	if phase == Phase.PLAY and _queue.is_empty() and foes.is_empty():
		if wave + 1 >= wave_count():
			phase = Phase.WON
			_emit("won")
		else:
			hearts = mini(hearts_max, hearts + 1)      # qua dot thi lai suc
			_deal()
			phase = Phase.CARDS
			_emit("cards")


func _move_an() -> void:
	var was := finger
	finger = finger.lerp(_moved / DT, 1.0 - exp(-22.0 * DT))
	_moved = Vector2.ZERO
	var turn := was.angle_to(finger) / DT if was.length() > 1.0 and finger.length() > 1.0 else 0.0
	curl = lerpf(curl, clampf(turn, -25.0, 25.0), 1.0 - exp(-9.0 * DT))
	var top := 17.0 * (1.2 if taken.has("cool") else 1.0)
	var to := (want - an) * minf(1.0, 26.0 * DT)
	an_vel = to.limit_length(top * DT) / DT
	an += an_vel * DT


## Bua keo le theo xich: tu do bay, het xich thi bi giat lai. Chay vong tron la bua xoay nhanh dan.
func _swing(b: Ball) -> void:
	if b.held:
		_tug_of_war(b)
		return
	for k in 2:
		var h := DT * 0.5
		var before := b.at
		var v := b.vel.length()
		var loss := (0.55 if v > 5.0 else 2.6) * (0.6 if taken.has("cool") else 1.0)
		b.vel *= exp(-loss * h)
		# tay An keo xich ve khi dang chay: nho vay ve vong tron nho cung quay duoc bua
		var pull_by := an - b.at
		var gap := pull_by.length()
		var effort := clampf(an_vel.length() / 5.0, 0.0, 1.0)
		if gap > b.len * 0.6:
			b.vel += pull_by / gap * (gap - b.len * 0.6) * 34.0 * effort * h
			var across := Vector2(-pull_by.y, pull_by.x) / gap
			var along := an_vel.dot(across)
			b.vel += across * along * (5.5 if along * b.vel.dot(across) >= 0.0 else 2.2) * h
		# ngon tay dang ve vong: bua quay theo dung chieu do, vong to nho hay sat tuong deu an
		if absf(curl) > 3.0 and finger.length() > 2.0 and gap > 0.05:
			var round_way := Vector2(pull_by.y, -pull_by.x) / gap * signf(curl)
			var goal := clampf(finger.length() * 3.0, 9.0, FAST)
			b.vel += round_way * clampf(goal - b.vel.dot(round_way), 0.0, FAST) * 5.0 * h
		b.at += b.vel * h
		var arm := b.at - an
		var away := arm.length()
		if away > b.len:
			var out := arm / away
			b.at = an + out * b.len
			# phan van toc doc theo xich an theo An, phan quet ngang giu nguyen da
			var side := Vector2(-out.y, out.x)
			var turn := b.vel.dot(side)
			var pull := (b.at - before).dot(out) / h
			b.vel = side * turn + out * minf(b.vel.dot(out), pull)
		b.vel = b.vel.limit_length(FAST)


func _tug_of_war(b: Ball) -> void:
	var big := b.held
	b.at = big.at + (an - big.at).normalized() * (big.size + 0.35)
	b.vel = Vector2.ZERO
	an += (big.at - an).normalized() * 2.4 * DT
	want += (big.at - an).normalized() * 2.4 * DT
	var arm := an - b.at
	if arm.length() > b.len:
		an = b.at + arm.normalized() * b.len
		want = an
	tug_left -= DT
	if tug >= 5.0:
		b.held = null
		b.vel = (an - big.at).normalized() * 9.0
		_daze(big, 2.8)
		_emit("tug_won", {"foe": big})
	elif tug_left <= 0.0:
		b.held = null
		big.doing = Do.WALK
		_emit("tug_lost", {"foe": big})
		_hurt_an(big)


# --- va cham
func _strike() -> void:
	var r := head()
	for b in balls:
		if b.held:
			continue
		var v := b.vel.length()
		for f: Foe in foes.duplicate():
			if f.dead or f.high > 1.6 or b.held:
				continue
			var d := f.at - b.at
			if d.length() > r + f.size:
				continue
			var out := d.normalized() if d.length() > 0.01 else Vector2.UP
			if v < SOFT:
				f.at += out * (r + f.size - d.length()) * (0.0 if f.boss else 0.5)
				continue
			if f.cool_hit > 0.0:
				continue
			_blow(b, f, v, out)
			v = b.vel.length()
		for o: Barrel in barrels:
			if o.fuse < 0.0 and v > SOFT and o.at.distance_to(b.at) < r + 0.45:
				o.fuse = 0.55
				o.vel = b.vel * 0.75
				_emit("barrel_hit", {"barrel": o})


func _blow(b: Ball, f: Foe, v: float, out: Vector2) -> void:
	f.cool_hit = 0.22
	var way := (b.vel.normalized() + out * 0.7).normalized()
	var spot := b.at + out * head()
	if f.boss:
		f.cool_hit = 0.38
		var weak := f.doing == Do.DAZE
		if not weak and v < 15.0 and f.grip <= 0.0 and f.doing == Do.WALK:
			b.held = f
			tug = 0.0
			tug_left = 3.2
			f.grip = 9.0
			_emit("grabbed", {"foe": f})
			return
		b.vel = b.vel.bounce(out) * 0.75 if b.vel.dot(out) > 0.0 else b.vel
		_emit("smash" if weak else "clang", {"foe": f, "v": v, "at": spot})
		_damage(f, v * 3.6 * (1.5 if weak else 0.35), way * v * 0.1, 0.0)
		return
	if f.shell > 0.0 and v < f.shell:
		b.vel = b.vel.bounce(out) * 0.6 if b.vel.dot(out) > 0.0 else b.vel * 0.7
		f.vel = way * 3.0
		_emit("clang", {"foe": f, "v": v, "at": spot})
		return
	if f.shell > 0.0:
		f.shell = 0.0
		_emit("cracked", {"foe": f})
	b.vel *= 1.0 - 0.09 * f.weight
	_emit("smash", {"foe": f, "v": v, "at": spot})
	_damage(f, v * 3.2, way * v * 0.95 / sqrt(f.weight), 3.5 + v * 0.2)
	if taken.has("damage") and v >= SMASH:
		_explode(spot, 1.5 + 0.4 * taken.damage, 22.0 * taken.damage, false)


func _damage(f: Foe, amount: float, vel: Vector2, rise: float) -> void:
	if f.dead:
		return
	f.hp -= amount
	if f.hp <= 0.0:
		f.dead = true
		kills += 1
		combo += 1
		combo_left = 1.6
		best_combo = maxi(best_combo, combo)
		_emit("kill", {"foe": f})
		if combo % 5 == 0:
			_emit("combo", {"n": combo})
		if f.boss:                       # trum nga thi ca dam tan theo
			f.left = 1.0
			_emit("boss_down", {"foe": f})
			_queue.clear()
			for o: Foe in foes:
				if o != f and not o.dead:
					o.hp = 0.0
					o.dead = true
					_launch(o, (o.at - f.at).normalized() * 9.0, 7.0)
			for b in balls:
				b.held = null
			return
	if not f.boss and rise > 0.0:
		_launch(f, vel, rise)


func _launch(f: Foe, vel: Vector2, rise: float) -> void:
	f.vel = vel
	f.rise = rise
	f.doing = Do.FLY


func _explode(at: Vector2, r: float, amount: float, big := true) -> void:
	_emit("blast", {"at": at, "r": r, "big": big})
	for f: Foe in foes.duplicate():
		var d := f.at - at
		if f.dead or d.length() > r + f.size * 0.5:
			continue
		if big:
			f.shell = 0.0
		_damage(f, amount * (0.5 if f.boss else 1.0), d.normalized() * 8.0 / sqrt(f.weight), 6.5)
	if big:
		for o: Barrel in barrels:
			if o.fuse < 0.0 and o.at.distance_to(at) < r:
				o.fuse = 0.16
				o.vel = Vector2.ZERO


func _chain_hurts() -> void:
	if not taken.has("ready"):
		return
	for b in balls:
		if b.held or b.vel.length() < 5.0:
			continue
		for f: Foe in foes.duplicate():
			if f.dead or f.cool_hit > 0.0 or f.doing == Do.FLY:
				continue
			var near := Geometry2D.get_closest_point_to_segment(f.at, an, b.at)
			if near.distance_to(f.at) < f.size + 0.1 and near.distance_to(an) > 0.5:
				f.cool_hit = 0.3
				_emit("whip", {"foe": f})
				_damage(f, 14.0 * taken.ready, b.vel.normalized() * 4.0 / sqrt(f.weight), 0.0 if f.boss else 2.5)


func _roll_barrels() -> void:
	for o: Barrel in barrels.duplicate():
		if o.fuse < 0.0:
			continue
		o.fuse -= DT
		o.at += o.vel * DT
		o.high = sin(clampf(o.fuse / 0.55, 0.0, 1.0) * PI) * 1.1
		var bump := o.vel.length() > 2.0 and o.fuse < 0.42 and foes.any(func(f: Foe) -> bool: return not f.dead and f.at.distance_to(o.at) < f.size + 0.4)
		if o.fuse <= 0.0 or bump:
			barrels.erase(o)
			_emit("barrel_gone", {"barrel": o})
			_explode(o.at, 2.6, 70.0)


# --- dich
func _live(f: Foe) -> void:
	f.cool_hit = maxf(0.0, f.cool_hit - DT)
	f.grip = maxf(0.0, f.grip - DT)
	if f.dead and f.boss:
		f.left -= DT
		if f.left <= 0.0:
			_bury(f)
		return
	var to := an - f.at
	var far := to.length()
	match f.doing:
		Do.FLY:
			_fly(f)
			return
		Do.DOWN, Do.DAZE:
			f.left -= DT
			if f.left <= 0.0:
				f.doing = Do.WALK
				f.left = 2.2
			return
		Do.WIND:
			f.left -= DT
			if f.left <= 0.0:
				f.doing = Do.WALK
				if far < f.size + AN_R + 0.65:
					_hurt_an(f)
				else:
					_emit("missed", {"foe": f})
			return
		Do.TELL:
			f.left -= DT
			if f.left <= 0.0:
				f.doing = Do.CHARGE
				f.left = 1.1
				f.vel = f.face * 13.0
				_emit("charge", {"foe": f})
			return
		Do.CHARGE:
			f.left -= DT
			f.at += f.vel * DT
			f.walked += 0.2
			for o: Foe in foes:          # huc bay ca linh nha
				if o != f and not o.dead and o.doing != Do.FLY and o.at.distance_to(f.at) < f.size + o.size:
					_damage(o, 40.0, (o.at - f.at).normalized() * 9.0, 6.0)
			if far < f.size + AN_R + 0.1:
				_hurt_an(f)
				f.left = minf(f.left, 0.12)
			var wall := absf(f.at.x) > HALF or f.at.y < TOP + 0.4 or f.at.y > BOTTOM
			if wall or f.left <= 0.0:
				f.at = Vector2(clampf(f.at.x, -HALF, HALF), clampf(f.at.y, TOP + 0.4, BOTTOM))
				_daze(f, 3.0 if wall else 2.2)
				_emit("dazed", {"foe": f, "wall": wall})
			return
	# di toi An
	var dir := to / maxf(far, 0.01)
	f.face = f.face.lerp(dir, 1.0 - exp(-9.0 * DT)).normalized()
	f.vel *= exp(-6.0 * DT)
	if f.boss:
		_scheme(f, far)
		if f.doing != Do.WALK:
			return
	f.at += (dir * f.speed * (1.0 if far > f.size + AN_R + 0.2 else 0.0) + f.vel) * DT
	f.walked += f.speed * DT
	if far < f.size + AN_R + 0.35 and safe <= 0.0:
		f.doing = Do.WIND
		f.left = 0.62
		_emit("wind", {"foe": f})


## Trum: di toi, bao truoc, huc thang mot dong. Huc hut thi choang, luc do moi an du don.
func _scheme(f: Foe, _far: float) -> void:
	var due := 1 if f.hp < f.max_hp * 0.66 else 0
	due += 1 if f.hp < f.max_hp * 0.33 else 0
	if f.called < due:
		f.called = due
		_emit("called", {"foe": f})
		for i in 10:
			_queue.append({"t": _clock + i * 0.2, "type": "foot" if due == 1 else "runner", "side": "any"})
		_drop_barrels(1)
	if balls.any(func(b: Ball) -> bool: return b.held == f):
		return
	f.left -= DT
	if f.left <= 0.0:
		f.doing = Do.TELL
		f.left = 0.85
		f.face = (an - f.at).normalized()
		_emit("tell", {"foe": f})


func _daze(f: Foe, time: float) -> void:
	f.doing = Do.DAZE
	f.left = time
	f.vel = Vector2.ZERO


func _fly(f: Foe) -> void:
	f.at += f.vel * DT
	f.high += f.rise * DT
	f.rise -= FALL * DT
	var v := f.vel.length()
	if f.high < 1.5 and v > 4.0:         # van vao ai thi nguoi do cung bay
		for o: Foe in foes.duplicate():
			if o == f or o.dead or o.doing == Do.FLY or o.cool_hit > 0.0 or o.at.distance_to(f.at) > f.size + o.size:
				continue
			o.cool_hit = 0.2
			_emit("bowl", {"foe": o, "by": f, "v": v})
			if o.boss:
				_damage(o, v * 1.5, Vector2.ZERO, 0.0)
				f.vel = f.vel * -0.3
			else:
				_damage(o, v * 2.2 * sqrt(f.weight), f.vel * 0.75 * minf(1.3, sqrt(f.weight / o.weight)), 2.5 + v * 0.18)
				f.vel *= 0.7
	if f.high > 0.0:
		return
	f.high = 0.0
	if f.dead:
		_bury(f)
		return
	f.vel = Vector2.ZERO
	f.doing = Do.DOWN
	f.left = 0.55
	_emit("land", {"foe": f})


func _bury(f: Foe) -> void:
	foes.erase(f)
	_emit("gone", {"foe": f})


func _hurt_an(f: Foe) -> void:
	if safe > 0.0:
		return
	hearts -= 1
	safe = 1.6
	_emit("hurt", {"foe": f})
	for o: Foe in foes:                  # bat ca dam ra de con duong chay
		var d := o.at - an
		if not o.dead and not o.boss and d.length() < 2.6 and o.doing != Do.FLY:
			_launch(o, d.normalized() * 7.0, 4.0)
	if hearts <= 0:
		phase = Phase.LOST
		_emit("lost")


## Khong dung chong len nhau.
func _spread() -> void:
	for i in foes.size():
		var a := foes[i]
		if a.dead or a.doing == Do.FLY:
			continue
		for k in range(i + 1, foes.size()):
			var b := foes[k]
			if b.dead or b.doing == Do.FLY:
				continue
			var d := b.at - a.at
			var gap := (a.size + b.size) * 0.95
			if d.length_squared() >= gap * gap or d == Vector2.ZERO:
				continue
			var push := d.normalized() * (gap - d.length()) * 0.25
			var share := b.weight / (a.weight + b.weight)
			a.at -= push * share * 2.0
			b.at += push * (1.0 - share) * 2.0


# --- dot linh
func _next_wave() -> void:
	wave += 1
	_clock = -1.2                        ## cho doc ten dot
	_queue.clear()
	var w: Dictionary = data.waves[wave]
	for g: Dictionary in w.groups:
		for i in int(g.n):
			_queue.append({"t": g.t + i * g.gap, "type": g.type, "side": g.side})
	_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t < b.t)
	_drop_barrels(int(w.get("barrels", 0)))
	_emit("wave", {"wave": wave})


func _drop_barrels(n: int) -> void:
	for i in mini(n, 4 - barrels.size()):
		for tries in 12:
			var p := Vector2(_rng.randf_range(-3.4, 3.4), _rng.randf_range(-6.0, 2.5))
			if p.distance_to(an) < 2.4 or barrels.any(func(o: Barrel) -> bool: return o.at.distance_to(p) < 2.4):
				continue
			var o := Barrel.new()
			o.at = p
			_ids += 1
			o.id = _ids
			barrels.append(o)
			_emit("barrel", {"barrel": o})
			break


func _spawn() -> void:
	_clock += DT
	# het ban tren san ma dot sau chua toi thi goi luon, khong bat nguoi choi dung doi
	if foes.is_empty() and not _queue.is_empty() and _queue[0].t > _clock + 0.6 and _clock > 0.0:
		_clock = _queue[0].t - 0.6
	while not _queue.is_empty() and _queue[0].t <= _clock and foes.size() < CROWD:
		add(_queue[0].type, _queue[0].side)
		_queue.pop_front()


func add(type: String, side := "top") -> Foe:
	var d: Dictionary = data.foes[type]
	var f := Foe.new()
	_ids += 1
	f.id = _ids
	f.type = type
	f.max_hp = d.hp
	f.hp = f.max_hp
	f.speed = d.speed * _rng.randf_range(0.92, 1.08)
	f.weight = d.weight
	f.size = d.size
	f.shell = d.get("shell", 0.0)
	f.boss = d.get("boss", false)
	f.left = 1.6
	if side == "any":
		side = ["top", "top", "left", "right"][_rng.randi() % 4]
	if side == "top":
		f.at = Vector2(_rng.randf_range(-1.6, 1.6) if not f.boss else 0.0, TOP - 1.2)
	else:                                # nhay qua tuong vao
		var s := -1.0 if side == "left" else 1.0
		f.at = Vector2(s * (HALF + 1.5), _rng.randf_range(TOP + 2.0, 1.5))
		f.high = 1.6
		_launch(f, Vector2(-s * 4.2, 0), 6.0)
	foes.append(f)
	_emit("spawn", {"foe": f})
	return f
