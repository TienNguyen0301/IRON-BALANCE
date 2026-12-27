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
const IRON := 8.0                        ## khoi luong dau bua, linh thuong la 1
const RUB := 0.4                         ## ma sat luc cham: keo nguoi bi quet theo chieu bua
const WALL := HALF + 0.3
const CALM := 0.6                        ## luc ve vong, An bot chay theo ngon tay chung nay phan

enum Phase {PLAY, CARDS, WON, LOST}
enum Do {WALK, WIND, FLY, DOWN, TELL, CHARGE, DAZE, LEAP, WHIRL, CUT}

const TELLS := {"charge": 0.85, "leap": 0.85, "stomp": 1.0, "fire": 0.7, "whirl": 0.75}      ## bao truoc bao lau
const LEAP_R := 2.0
const STOMP_R := 3.4
const SLAM_R := 4.4
const PLATE := 19.0                      ## toc do bua du de lam rot mot lop giap cua trum
const HEART_EVERY := 40                  ## ha chung nay ten thi roi mot trai tim


class Foe extends BattleSim.Enemy:
	var at := Vector2.ZERO
	var was := Vector2.INF               ## cho dung o nhip truoc, de hinh ve noi muot giua hai nhip
	var was_high := 0.0
	var hops := 0                        ## da nay tren san may lan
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
	var moves: Array = []                ## cac chieu, lam lan luot
	var move := ""
	var turn := 0
	var wait := 1.6                      ## bao lau nua ra chieu tiep
	var from := Vector2.ZERO
	var goal := Vector2.ZERO
	var plates := 0                      ## trum: may lop giap con lai
	var def := {}
	var haste := 0.0                     ## dang nghe trong: con bao lau
	var bomb := false
	var full := 0.62                     ## don dang ra dai bao lau


class Ball:
	var at := Vector2.ZERO
	var was := Vector2.INF
	var vel := Vector2.ZERO
	var len := LEN
	var held: Foe = null                 ## dang bi trum giu
	var loose := false                   ## dut xich: nam im cho An chay toi nhat


class Barrel:
	var at := Vector2.ZERO
	var was := Vector2.INF
	var vel := Vector2.ZERO
	var high := 0.0
	var fuse := -1.0                     ## >= 0: dang bay, het gio thi no
	var id := 0


## Than hong / bom sap roi xuong mot cho da bao truoc.
class Shot:
	var from := Vector2.ZERO
	var at := Vector2.ZERO
	var r := 1.2
	var left := 1.0
	var full := 1.0
	var id := 0


class Pool:
	var at := Vector2.ZERO
	var r := 1.0
	var left := 3.0
	var id := 0


## Bay san: chong hoac hong lua, bat theo nhip, trung ai nay chiu.
class Trap:
	var at := Vector2.ZERO
	var kind := "spikes"
	var period := 4.0
	var t := 0.0
	const R := 1.15
	const WARN := 0.9
	const HOT := 0.45

	func hot() -> bool: return t < HOT
	func warning() -> float: return clampf((t - period + WARN) / WARN, 0.0, 1.0)


class Pick:
	var at := Vector2.ZERO
	var kind := "iron"
	var age := 0.0
	var id := 0


var data: Dictionary
var kit := {}                            ## do cua An mang vao tran: power, len, hearts, fury, head, fast, keep, crack, burn
var shots: Array[Shot] = []
var pools: Array[Pool] = []
var traps: Array[Trap] = []
var picks: Array[Pick] = []
var fury := 0.0                          ## day 1.0 thi duoc NEN
var iron := 0                            ## Sat nhat duoc trong tran
var hurts := 0                           ## so lan trung don
var tally := {}                          ## cach ha -> so ten (hit, bowl, blast, slam, trap, whip)
var tough := 1.0
var _cause := "hit"
var an := Vector2(0, -0.5)
var an_vel := Vector2.ZERO
var want := Vector2(0, -0.5)
var finger := Vector2.ZERO               ## toc do ngon tay (da lam muot), ke ca khi An da sat tuong
var curl := 0.0                          ## ngon tay dang xoay chieu nao, nhanh the nao (rad/giay)
var _moved := Vector2.ZERO
var _calm := 0.0                        ## 0..1: ngon tay dang ve vong deu tay
var an_was := Vector2.INF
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


func _init(d: Dictionary, seed_by := 0, gear := {}) -> void:
	data = d
	kit = gear
	tough = float(d.get("tough", 1.0))
	hearts_max = int(d.hearts) + int(kit.get("hearts", 0))
	hearts = hearts_max
	_rng.seed = 77 + seed_by
	balls.append(Ball.new())
	balls[0].at = an + Vector2(0.4, LEN * 0.8)
	for id: String in kit.get("cards", []):
		_take(id)
	for b in balls:
		b.len = reach()
	for a: Array in d.get("traps", []):
		var o := Trap.new()
		o.kind = a[0]
		o.at = Vector2(a[1], a[2])
		o.period = a[3]
		o.t = Trap.HOT + fmod(float(a[4]), o.period - Trap.HOT - Trap.WARN)
		traps.append(o)
	_next_wave()


func wave_count() -> int:
	return data.waves.size()


func endless() -> bool:
	return data.has("endless")


func reach() -> float:
	return LEN * float(kit.get("len", 1.0)) * (1.0 + 0.25 * taken.get("chain", 0))


func power() -> float:
	return float(kit.get("power", 1.0))


func head() -> float:
	return HEAD * float(kit.get("head", 1.0)) * (1.0 + 0.3 * taken.get("area", 0))


func over() -> bool:
	return phase == Phase.WON or phase == Phase.LOST


func won() -> bool:
	return phase == Phase.WON


func boss() -> Foe:
	for f in foes:
		if f.boss and not f.dead:
			return f
	return null


func _emit(id: String, more := {}) -> void:
	more["name"] = id
	events.append(more)


# --- dieu khien
## Ngon tay vua di them `by` (don vi san). `pace`: doi quang duong do ra toc do that cua ngon tay
## khi game dang cham lai mot nhip, de bua khong bi giat manh luc chay lai.
func drag(by: Vector2, pace := 1.0) -> void:
	for b in balls:                      # dang gianh bua: dem quang keo ra xa trum, dung sat mep san van keo duoc
		if b.held:
			tug += maxf(0.0, by.dot((an - b.held.at).normalized()))
	_moved += by * pace
	want += by
	want = Vector2(clampf(want.x, -HALF, HALF), clampf(want.y, TOP + 0.6, BOTTOM))
	if want.distance_to(an) > 3.0:       # ngon tay di truoc qua xa thi khong nho no nua
		want = an + (want - an).limit_length(3.0)


func pick(i: int) -> void:
	if phase != Phase.CARDS:
		return
	if i >= 0:
		_take(cards[i])
	phase = Phase.PLAY
	_next_wave()


func _take(id: String) -> void:
	taken[id] = taken.get(id, 0) + 1
	if id == "gate":
		hearts = mini(hearts_max, hearts + 2)
	elif id == "combo":
		var b := Ball.new()
		b.at = an - (balls[0].at - an)
		balls.append(b)
	for b in balls:
		b.len = reach()


## Nen dat khi no day: hat tung ca dam quanh An, cuu luon bua dang bi giu hay bi dut.
func slam() -> bool:
	if phase != Phase.PLAY or fury < 1.0:
		return false
	fury = 0.0
	safe = maxf(safe, 0.7)
	_emit("slam", {"at": an})
	for b in balls:
		b.held = null
		b.loose = false
		b.at = an + (b.at - an).limit_length(b.len)
	_cause = "slam"
	for f: Foe in foes.duplicate():
		var d := f.at - an
		if f.dead or d.length() > SLAM_R + f.size:
			continue
		f.shell = 0.0
		if f.boss:
			if f.plates > 0:
				_break_plate(f)
			_damage(f, 170.0 * power(), Vector2.ZERO, 0.0)
			if not f.dead and f.doing != Do.LEAP:
				_daze(f, 1.6)
		else:
			_damage(f, 95.0 * power(), d.normalized() * minf(17.0, 15.0 * (1.25 - 0.5 * d.length() / SLAM_R) / f.weight), 8.5 / sqrt(maxf(1.0, f.weight)))
	_cause = "hit"
	pools = pools.filter(func(o: Pool) -> bool: return o.at.distance_to(an) > SLAM_R)
	return true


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
	an_was = an
	for b in balls:
		b.was = b.at
	for f in foes:
		f.was = f.at
		f.was_high = f.high
	for o in barrels:
		o.was = o.at
	safe = maxf(0.0, safe - DT)
	_move_an()
	for b in balls:
		_swing(b)
	_strike()
	_chain_hurts()
	_roll_barrels()
	_floor()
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
			_gather()
			_emit("won")
		else:
			hearts = mini(hearts_max, hearts + 1)      # qua dot thi lai suc
			_deal()
			shots.clear()
			pools.clear()
			_gather()
			if cards.is_empty():
				_next_wave()
			else:
				phase = Phase.CARDS
				_emit("cards")


func _move_an() -> void:
	var was := finger
	finger = finger.lerp(_moved / DT, 1.0 - exp(-22.0 * DT))
	_moved = Vector2.ZERO
	var turn := was.angle_to(finger) / DT if was.length() > 1.0 and finger.length() > 1.0 else 0.0
	curl = lerpf(curl, clampf(turn, -25.0, 25.0), 1.0 - exp(-9.0 * DT))
	var top := 17.0 * (1.2 if taken.has("cool") else 1.0)
	# dang ve vong: An dung gan tam vong va dua nguoi theo, khong chay long vong; nho vay bua quet thanh vong tron deu
	_calm = lerpf(_calm, smoothstep(4.0, 7.5, absf(curl)), 1.0 - exp(-6.0 * DT))
	var aim := want
	if absf(curl) > 1.0:
		aim += (Vector2(-finger.y, finger.x) / curl).limit_length(2.2) * _calm * CALM
		aim = aim.clamp(Vector2(-HALF, TOP + 0.6), Vector2(HALF, BOTTOM))
	var to := (aim - an) * minf(1.0, 26.0 * DT)
	an_vel = to.limit_length(top * DT) / DT
	an += an_vel * DT


## Bua keo le theo xich: tu do bay, het xich thi bi giat lai. Chay vong tron la bua xoay nhanh dan.
func _swing(b: Ball) -> void:
	if b.held:
		_tug_of_war(b)
		return
	if b.loose:
		b.vel *= exp(-3.0 * DT)
		b.at += b.vel * DT
		if absf(b.at.x) > HALF:              # dung tuong thi doi lai
			b.at.x = signf(b.at.x) * HALF
			b.vel.x *= -0.45
		if b.at.y < TOP + 0.6 or b.at.y > BOTTOM:
			b.at.y = clampf(b.at.y, TOP + 0.6, BOTTOM)
			b.vel.y *= -0.45
		if an.distance_to(b.at) < head() + AN_R + 0.15:
			b.loose = false
			_emit("mended", {"at": b.at})
		return
	var fast := FAST * float(kit.get("fast", 1.0))
	for k in 2:
		var h := DT * 0.5
		var before := b.at
		var v := b.vel.length()
		var loss := (0.55 if v > 5.0 else 2.6) * (0.6 if taken.has("cool") else 1.0) * float(kit.get("loss", 1.0))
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
			var goal := clampf(finger.length() * 3.0, 9.0, fast)
			b.vel += round_way * clampf(goal - b.vel.dot(round_way), 0.0, fast) * 5.0 * h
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
		b.vel = b.vel.limit_length(fast)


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
			if f.dead or f.high > 1.6 or b.held or f.doing == Do.LEAP:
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
				o.vel = _collide(b, _normal(b, o.at, r + 0.45), 1.4, 0.3)
				_emit("barrel_hit", {"barrel": o})


## Phap tuyen o dung luc hai vat vua cham nhau, khong phai luc da lun vao nhau.
func _normal(b: Ball, at: Vector2, reach_by: float) -> Vector2:
	var end := b.at
	if b.was.is_finite() and b.was.distance_to(b.at) < 1.5:
		var d := b.at - b.was
		var p := b.was - at
		var aa := d.length_squared()
		var bb := p.dot(d)
		var cc := p.length_squared() - reach_by * reach_by
		var root := bb * bb - aa * cc
		if aa > 0.0001 and cc > 0.0 and root > 0.0:
			end = b.was + d * clampf((-bb - sqrt(root)) / aa, 0.0, 1.0)
	return (at - end).normalized() if at.distance_to(end) > 0.01 else b.vel.normalized()


## Va cham dung dinh luat: dong luong bua mat di bang dong luong nguoi kia nhan duoc.
## `mass` khoi luong ben kia, `spring` do nay (0 = dinh vao nhau, 1 = nay het). Tra ve van toc truyen cho ben kia.
func _collide(b: Ball, n: Vector2, mass: float, spring: float) -> Vector2:
	var iron := IRON / maxf(0.2, float(kit.get("keep", 1.0)))
	var into := maxf(b.vel.dot(n), b.vel.length() * 0.3)
	var push := (1.0 + spring) * into / (1.0 / iron + 1.0 / mass)
	var slide := b.vel - n * b.vel.dot(n)
	var drag_by := minf(RUB * push, slide.length() / (1.0 / iron + 1.0 / mass) * 0.5)
	var whole := n * push + slide.normalized() * drag_by
	b.vel -= whole / iron
	return whole / mass


func _blow(b: Ball, f: Foe, v: float, out: Vector2) -> void:
	f.cool_hit = 0.22
	var n := _normal(b, f.at, head() + f.size)
	var spot := f.at - n * f.size
	if f.boss:
		f.cool_hit = 0.38
		var weak := f.doing == Do.DAZE
		var traits: Array = f.def.get("traits", [])
		if "cut" in traits and not weak and v < 14.0 and f.grip <= 0.0 and f.doing == Do.WALK:
			f.grip = 9.0
			_cut(b, f)
			return
		if f.plates > 0:
			if v >= PLATE or weak and v >= SMASH:
				_break_plate(f)
			else:
				_emit("clang", {"foe": f, "v": v, "at": spot, "way": n})
			_collide(b, n, f.weight * 6.0, 0.65)
			_damage(f, v * 0.4 * power(), Vector2.ZERO, 0.0)
			return
		if f.doing == Do.WHIRL and v < 21.0:
			b.vel = out * -12.0
			_emit("clang", {"foe": f, "v": v, "at": spot, "way": n})
			return
		if "grab" in traits and not weak and v < 15.0 and f.grip <= 0.0 and f.doing == Do.WALK:
			b.held = f
			tug = 0.0
			tug_left = 3.2
			f.grip = 9.0
			_emit("grabbed", {"foe": f})
			return
		_collide(b, n, f.weight * 6.0, 0.65)      # trum dung tru vung: bua doi nguoc ra
		_emit("smash" if weak else "clang", {"foe": f, "v": v, "at": spot, "way": n})
		_damage(f, v * 3.6 * power() * (1.5 if weak else 0.35), Vector2.ZERO, 0.0)
		return
	if f.shell > 0.0 and v < f.shell - float(kit.get("crack", 0.0)):
		f.vel = _collide(b, n, f.weight * 6.0, 0.7).limit_length(4.0)
		_emit("clang", {"foe": f, "v": v, "at": spot, "way": n})
		return
	if f.shell > 0.0:
		f.shell = 0.0
		_emit("cracked", {"foe": f})
	var gained := _collide(b, n, f.weight, 0.3)
	_emit("smash", {"foe": f, "v": v, "at": spot, "way": gained.normalized()})
	_damage(f, v * 3.2 * power(), gained, 2.8 + gained.length() * 0.25)
	if taken.has("damage") and v >= SMASH:
		_explode(spot, 1.5 + 0.4 * taken.damage, 22.0 * taken.damage, false)
	elif kit.get("burn", 0.0) > 0.0 and v >= SMASH:
		_explode(spot, 1.5, kit.burn, false)


func _damage(f: Foe, amount: float, vel: Vector2, rise: float) -> void:
	if f.dead:
		return
	f.hp -= amount
	if f.hp <= 0.0:
		f.dead = true
		kills += 1
		tally[_cause] = tally.get(_cause, 0) + 1
		if _cause != "slam":
			fury = minf(1.0, fury + float(kit.get("fury", 1.0)) * (1.6 if taken.has("repair") else 1.0) / 30.0)
		_drop(f)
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
			shots.clear()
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
	f.high = maxf(f.high, 0.0)
	f.doing = Do.FLY
	f.hops = 0


func _explode(at: Vector2, r: float, amount: float, big := true) -> void:
	_emit("blast", {"at": at, "r": r, "big": big})
	var was := _cause
	_cause = "blast"
	for f: Foe in foes.duplicate():
		var d := f.at - at
		if f.dead or d.length() > r + f.size * 0.5:
			continue
		if big:
			f.shell = 0.0
			if f.plates > 0:
				_break_plate(f)
		_damage(f, amount * (0.5 if f.boss else 1.0), d.normalized() * minf(14.0, 9.5 * (1.3 - 0.6 * d.length() / r) / f.weight), 7.5 / sqrt(maxf(1.0, f.weight)))
	if big:
		for o: Barrel in barrels:
			if o.fuse < 0.0 and o.at.distance_to(at) < r:
				o.fuse = 0.16
				o.vel = Vector2.ZERO
	_cause = was


## Xich dang cang va quay nhanh thi quat linh nhe dang ap sat An vang ra ngoai, dung vao duong bua:
## khong co no thi ten nao lot vao trong vong quay se khong bao gio trung don. The "Xich gai" lam xich dau that.
func _chain_hurts() -> void:
	var spiked: int = taken.get("ready", 0)
	for b in balls:
		if b.held or b.loose or b.vel.length() < (5.0 if spiked else SMASH):
			continue
		for f: Foe in foes.duplicate():
			if f.dead or f.cool_hit > 0.0 or f.doing == Do.FLY:
				continue
			if not spiked and (f.weight >= 2.0 or f.boss or f.at.distance_to(an) > b.len - head() - f.size):
				continue
			var near := Geometry2D.get_closest_point_to_segment(f.at, an, b.at)
			if near.distance_to(f.at) < f.size + 0.1 and near.distance_to(an) > 0.5:
				f.cool_hit = 0.3
				if not spiked:
					_emit("whip", {"foe": f})
					_cause = "whip"
					_damage(f, 5.0 * power(), (f.at - an).normalized() * 6.5 + b.vel.normalized() * 2.0, 2.5)
					_cause = "hit"
					continue
				_emit("whip", {"foe": f})
				_cause = "whip"
				_damage(f, 14.0 * spiked, b.vel.normalized() * 4.0 / sqrt(f.weight), 0.0 if f.boss else 2.5)
				_cause = "hit"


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
	f.haste = maxf(0.0, f.haste - DT)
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
			if f.doing == Do.DOWN:           # truot not tren san roi moi dung
				f.vel *= exp(-7.0 * DT)
				f.at.x = clampf(f.at.x + f.vel.x * DT, -WALL, WALL) if absf(f.at.x) <= WALL else f.at.x
				f.at.y += f.vel.y * DT
			if f.left <= 0.0:
				if f.doing == Do.DOWN:
					f.vel = Vector2.ZERO
				f.doing = Do.WALK
				f.wait = maxf(f.wait, float(f.def.get("rest", 2.2)))
			return
		Do.WIND:
			f.left -= DT
			if f.left <= 0.0:
				f.doing = Do.WALK
				if f.bomb:
					_burst(f)
				elif far < f.size + AN_R + 0.65:
					_hurt_an(f)
				else:
					_emit("missed", {"foe": f})
			return
		Do.TELL:
			f.left -= DT
			if f.move == "leap":
				f.goal = an
			if f.left <= 0.0:
				_act(f)
			return
		Do.LEAP:
			f.left -= DT
			var k := clampf(1.0 - f.left / 0.62, 0.0, 1.0)
			f.at = f.from.lerp(f.goal, k)
			f.high = sin(k * PI) * 3.2
			if f.left <= 0.0:
				f.high = 0.0
				_pound(f, LEAP_R)
				_daze(f, 1.7)
			return
		Do.WHIRL:
			f.left -= DT
			f.at += to / maxf(far, 0.01) * 3.8 * DT
			f.walked += 0.1
			for o: Foe in foes.duplicate():
				if o != f and not o.dead and o.doing != Do.FLY and o.at.distance_to(f.at) < f.size + o.size + 0.3:
					_damage(o, 20.0, (o.at - f.at).normalized() * 9.0, 6.0)
			if far < f.size + AN_R + 0.35:
				_hurt_an(f)
			if f.left <= 0.0:
				_daze(f, 2.4)
				_emit("dazed", {"foe": f, "wall": false})
			return
		Do.CUT:                          # linh pha xich dang cua: quay bua nhanh len la no buong
			f.left -= DT
			var b := _slow_chain(f)
			if b == null:
				f.doing = Do.WALK
			elif f.left <= 0.0:
				f.doing = Do.WALK
				f.grip = 6.0
				_cut(b, f)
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
	if not f.moves.is_empty():
		_scheme(f, far)
		if f.doing != Do.WALK:
			return
	var speed := f.speed * (1.5 if f.haste > 0.0 else 1.0)
	var keep := float(f.def.get("keep", 0.0))
	if keep > 0.0 and _queue.is_empty() and foes.all(func(o: Foe) -> bool: return o.def.has("keep") or o.dead):
		keep = 0.0                       # chi con may ten danh xa thi chung lieu xong vao, khong bat nguoi choi duoi theo
	if keep > 0.0:                       # linh danh xa: giu khoang cach, sat qua thi lui
		_support(f)
		var go := 1.0 if far > keep else -0.8 if far < keep - 1.6 else 0.0
		f.at = (f.at + (dir * speed * go + f.vel) * DT).clamp(Vector2(-HALF, TOP - 1.5), Vector2(HALF, BOTTOM))
		f.walked += speed * absf(go) * DT
		return
	if f.def.get("cutter", false) and f.grip <= 0.0 and _slow_chain(f):
		f.doing = Do.CUT
		f.left = 0.9
		_emit("sawing", {"foe": f})
		return
	f.at += (dir * speed * (1.0 if far > f.size + AN_R + 0.2 else 0.0) + f.vel) * DT
	f.walked += speed * DT
	if far < f.size + AN_R + 0.35 and safe <= 0.0:
		f.doing = Do.WIND
		f.full = 0.9 if f.boss else 0.62 / float(data.get("pace", 1.0))
		f.left = f.full
		_emit("wind", {"foe": f})


## Trum: di toi, bao truoc, huc thang mot dong. Huc hut thi choang, luc do moi an du don.
func _scheme(f: Foe, _far: float) -> void:
	var due := 1 if f.hp < f.max_hp * 0.66 else 0
	due += 1 if f.hp < f.max_hp * 0.33 else 0
	if f.boss and f.called < due:
		f.called = due
		_emit("called", {"foe": f})
		var call: Array = f.def.summon[due - 1]
		for i in int(call[1]):
			_queue.append({"t": _clock + i * 0.2, "type": call[0], "side": "any"})
		f.plates = int(f.def.get("plates", 0)) * int(due == 1)
		_drop_barrels(1)
		_leave(Vector2(0, -1.5), "heart")
	if balls.any(func(b: Ball) -> bool: return b.held == f):
		return
	f.wait -= DT
	if f.wait <= 0.0 and f.at.y > TOP + 0.6:
		f.move = f.moves[f.turn % f.moves.size()]
		f.turn += 1
		f.doing = Do.TELL
		f.left = TELLS[f.move]
		f.wait = float(f.def.get("rest", 2.2))
		f.face = (an - f.at).normalized()
		f.stance = 1 if f.move == "stomp" else 0
		_emit("tell", {"foe": f})


func _act(f: Foe) -> void:
	f.stance = 0
	match f.move:
		"charge":
			f.doing = Do.CHARGE
			f.left = 1.1
			f.vel = f.face * 13.0
			_emit("charge", {"foe": f})
		"leap":
			f.doing = Do.LEAP
			f.left = 0.62
			f.from = f.at
			_emit("leap", {"foe": f})
		"stomp":
			_pound(f, STOMP_R)
			_daze(f, 2.0)
		"whirl":
			f.doing = Do.WHIRL
			f.left = 2.7
			_emit("whirl", {"foe": f})
		"fire":
			f.doing = Do.WALK
			_emit("lob", {"foe": f})
			for i in int(f.def.get("coals", 6)):
				var p := an if i == 0 else an + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.6, 4.0)
				_lob(f.at, p, 1.15 + i * 0.14, 1.3)


## Trum giam dat: hat linh nha, An dung trong vong thi trung don.
func _pound(f: Foe, r: float) -> void:
	_emit("pound", {"foe": f, "r": r})
	for o: Foe in foes.duplicate():
		if o != f and not o.dead and not o.boss and o.doing != Do.FLY and o.at.distance_to(f.at) < r:
			_damage(o, 30.0, (o.at - f.at).normalized() * 8.0, 6.5)
	if an.distance_to(f.at) < r - 0.15:
		_hurt_an(f)


func _break_plate(f: Foe) -> void:
	f.plates -= 1
	_emit("plate", {"foe": f, "left": f.plates})
	if f.plates == 0 and f.doing != Do.LEAP:
		_daze(f, 3.2)


func _lob(from: Vector2, to: Vector2, time: float, r: float) -> void:
	var s := Shot.new()
	s.from = from
	s.at = to.clamp(Vector2(-HALF, TOP + 0.6), Vector2(HALF, BOTTOM))
	s.r = r
	s.left = time
	s.full = time
	_ids += 1
	s.id = _ids
	shots.append(s)


## Linh trong thuc dong doi, linh than nem lua.
func _support(f: Foe) -> void:
	if f.def.get("drum", false):
		for o in foes:
			if o != f and not o.boss and o.at.distance_to(f.at) < 3.6:
				o.haste = 0.3
	if f.def.has("throw") and f.at.y > TOP + 0.6:
		f.wait -= DT
		if f.wait <= 0.0:
			f.wait = f.def.throw
			_emit("lob", {"foe": f})
			_lob(f.at, an + an_vel.limit_length(4.0) * 0.3, 1.2, 1.2)


## Xich nao dang o gan ten nay ma bua lai quay cham?
func _slow_chain(f: Foe) -> Ball:
	for b in balls:
		if b.loose or b.held or b.vel.length() > 9.0:
			continue
		if Geometry2D.get_closest_point_to_segment(f.at, an, b.at).distance_to(f.at) < f.size + 0.45:
			return b
	return null


func _cut(b: Ball, f: Foe) -> void:
	b.loose = true
	if b.vel.length() < 4.0:              # xich dut thi bua bay thang theo da dang co (tiep tuyen), dang dung thi bat nhe ra
		b.vel += (b.at - an).normalized() * 4.0
	_emit("snapped", {"foe": f, "at": b.at})


## Linh om thung no tung: gan An hay bi danh vang deu no, trung ca dam cua no.
func _burst(f: Foe) -> void:
	if not f.bomb:
		return
	f.bomb = false
	if not f.dead:
		f.dead = true
		foes.erase(f)
		_emit("gone", {"foe": f})
	_explode(f.at, 2.3, 65.0)
	if an.distance_to(f.at) < 1.75:
		_hurt_an(f)


## Bay san, than roi, vung chay va do roi.
func _floor() -> void:
	for o in traps:
		o.t += DT
		if o.t >= o.period:
			o.t = 0.0
			_emit("trap", {"trap": o})
			_cause = "trap"
			for f: Foe in foes.duplicate():
				if not f.dead and f.high < 0.6 and f.at.distance_to(o.at) < Trap.R + f.size * 0.5:
					_damage(f, 70.0 if not f.boss else 40.0, (f.at - o.at).normalized() * 3.0, 0.0 if f.boss else 8.0)
			_cause = "hit"
			if an.distance_to(o.at) < Trap.R:
				_hurt_an(null)
	for s: Shot in shots.duplicate():
		s.left -= DT
		if s.left > 0.0:
			continue
		shots.erase(s)
		_emit("shot", {"at": s.at, "r": s.r})
		for f: Foe in foes.duplicate():
			if not f.dead and not f.boss and f.at.distance_to(s.at) < s.r:
				_damage(f, 30.0, (f.at - s.at).normalized() * 4.0, 5.0)
		if an.distance_to(s.at) < s.r + 0.1:
			_hurt_an(null)
		var p := Pool.new()
		p.at = s.at
		p.r = s.r * 0.8
		_ids += 1
		p.id = _ids
		pools.append(p)
	for p: Pool in pools.duplicate():
		p.left -= DT
		if p.left <= 0.0:
			pools.erase(p)
		elif an.distance_to(p.at) < p.r * 0.85 and p.left < 2.8:
			_hurt_an(null)
	for o: Pick in picks.duplicate():
		o.age += DT
		var d := an - o.at
		if o.age > 0.35 and d.length() < 2.6:
			o.at += d.normalized() * minf(d.length(), 15.0 * DT)
		if o.age > 0.35 and d.length() < 0.5:
			picks.erase(o)
			_have(o)


func _drop(f: Foe) -> void:
	var n := int(f.def.get("iron", 0))
	if kills % HEART_EVERY == 0:
		_leave(f.at, "heart")
	for i in n:
		_leave(f.at + Vector2.from_angle(i * TAU / n) * 0.7, "iron")


func _leave(at: Vector2, kind: String) -> void:
	var o := Pick.new()
	o.at = at.clamp(Vector2(-HALF, TOP + 0.6), Vector2(HALF, BOTTOM))
	o.kind = kind
	_ids += 1
	o.id = _ids
	picks.append(o)


func _have(o: Pick) -> void:
	if o.kind == "heart":
		hearts = mini(hearts_max, hearts + 1)
	else:
		iron += 5
	_emit("picked", {"kind": o.kind, "at": o.at})


## Het dot: do con tren san tu ve tay An.
func _gather() -> void:
	for o in picks:
		_have(o)
	picks.clear()


## Nhung vong tron nguy hiem dang hien: [cho, ban kinh, 0..1 sap toi].
func warnings() -> Array:
	var out := []
	for s in shots:
		out.append([s.at, s.r, 1.0 - s.left / s.full])
	for f in foes:
		if f.doing == Do.TELL and f.move == "stomp":
			out.append([f.at, STOMP_R, 1.0 - f.left / TELLS.stomp])
		elif f.doing == Do.TELL and f.move == "leap" or f.doing == Do.LEAP:
			out.append([f.goal, LEAP_R, 0.3 if f.doing == Do.TELL else 1.0])
		elif f.boss and f.doing == Do.WIND:
			out.append([f.at, f.size + AN_R + 0.65, 1.0 - f.left / 0.9])
		elif f.bomb and f.doing == Do.WIND:
			out.append([f.at, 1.75, 1.0 - f.left / f.full])
	return out


func _daze(f: Foe, time: float) -> void:
	f.doing = Do.DAZE
	f.left = time
	f.vel = Vector2.ZERO


func _fly(f: Foe) -> void:
	f.at += f.vel * DT
	f.high += f.rise * DT
	f.rise -= FALL * DT
	if absf(f.at.x) > WALL and f.high < 1.5 and f.was.is_finite() and absf(f.was.x) <= WALL and f.vel.x * f.at.x > 0.0:
		f.at.x = signf(f.at.x) * WALL        # dap vao tuong thi doi lai
		if absf(f.vel.x) > 5.0:
			_emit("bump", {"foe": f, "v": absf(f.vel.x), "at": f.at, "way": Vector2(-signf(f.at.x), 0)})
		f.vel.x *= -0.4
	var v := f.vel.length()
	if f.high < 1.5 and v > 4.0:         # van vao ai thi nguoi do cung bay
		for o: Foe in foes.duplicate():
			if o == f or o.dead or o.doing == Do.FLY or o.cool_hit > 0.0 or o.at.distance_to(f.at) > f.size + o.size:
				continue
			o.cool_hit = 0.2
			_emit("bowl", {"foe": o, "by": f, "v": v})
			if f.bomb and f.dead:
				f.high = 0.0
				break
			_cause = "bowl"
			if o.boss:
				_damage(o, v * 1.5, Vector2.ZERO, 0.0)
			var way := (o.at - f.at).normalized() if o.at != f.at else f.vel.normalized()
			var mass := o.weight * (6.0 if o.boss else 1.0)
			var push := 1.35 * maxf(f.vel.dot(way), v * 0.3) / (1.0 / f.weight + 1.0 / mass)
			f.vel -= way * push / f.weight
			if not o.boss:
				_damage(o, v * 2.2 * sqrt(f.weight), way * push / mass + f.vel * 0.25, 2.5 + push / mass * 0.22)
			_cause = "hit"
	if f.high > 0.0:
		return
	f.high = 0.0
	if f.rise < -3.6 and f.hops < 2 and not (f.bomb and f.dead):      # roi manh thi nay len, moi lan nay mat bot da
		f.hops += 1
		f.rise *= -0.36
		f.vel *= 0.62
		_emit("bump", {"foe": f, "v": absf(f.rise) * 2.0, "at": f.at, "way": Vector2.ZERO})
		return
	if f.dead:
		_bury(f)
		return
	f.vel *= 0.6
	f.doing = Do.DOWN
	f.left = 0.45
	_emit("land", {"foe": f})


func _bury(f: Foe) -> void:
	foes.erase(f)
	_emit("gone", {"foe": f})
	_burst(f)


func _hurt_an(f: Foe) -> void:
	if safe > 0.0 or phase != Phase.PLAY:
		return
	hearts -= 1
	hurts += 1
	safe = 1.9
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
	if endless() and wave >= data.waves.size() - 1:
		data.waves.append((data.endless as Callable).call(wave + 1))
	var w: Dictionary = data.waves[wave]
	if endless():
		tough = 1.0 + 0.09 * wave
		data.pace = minf(1.6, 1.0 + 0.02 * wave)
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
			if p.distance_to(an) < 2.4 or traps.any(func(q: Trap) -> bool: return q.at.distance_to(p) < 1.9) or barrels.any(func(o: Barrel) -> bool: return o.at.distance_to(p) < 2.4):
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
	f.def = d
	f.max_hp = d.hp * (minf(tough, 1.35) if d.hp <= 30 else tough)      # linh nho luon nga voi mot cu dap manh
	f.hp = f.max_hp
	f.speed = d.speed * float(data.get("pace", 1.0)) * _rng.randf_range(0.92, 1.08)
	f.weight = d.weight
	f.size = d.size
	f.shell = d.get("shell", 0.0)
	f.boss = d.get("boss", false)
	f.moves = d.get("moves", [])
	f.plates = int(d.get("plates", 0))
	f.bomb = d.get("bomb", false)
	f.wait = 1.6 if f.boss else _rng.randf_range(2.0, 3.6)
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
