extends RefCounted
## Luat che do BUA XICH. An chay theo ngon tay, keo theo qua bua tren day xich.
## Moi don danh deu tu vat ly: bua quet cang nhanh thi dap cang dau va hat cang xa,
## nguoi bi hat van vao nguoi khac thi ca hai cung nga. Khong dung toi hinh hay tieng.
## San la mat phang x (ngang), y (xuong duoi man hinh).

const Land := preload("res://game/flail/land.gd")
const Maps := preload("res://game/flail/maps.gd")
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
const PACE := 0.62                       ## nhip quay cua bua khi chi so toc quay la 60; luc dap khong doi theo so nay
const GATE_R := 1.6                      ## ban kinh vong cong dich, dung bang vong ve tren san
const SUNK := 0.35                       ## ngon tay ep vao tuong thi cho nham lun toi da chung nay
const RUN := 10.0                        ## An chay nhanh nhat khi chi so toc chay la 50
const CROWD := 30                        ## nhieu nhat chung nay ten cung luc tren san
const FALL := 24.0
const IRON := 8.0                        ## khoi luong dau bua, linh thuong la 1
const RUB := 0.4                         ## ma sat luc cham: keo nguoi bi quet theo chieu bua
const CALM := 0.6                        ## luc ve vong, An bot chay theo ngon tay chung nay phan

enum Phase {PLAY, CARDS, WON, LOST}
enum Do {WALK, WIND, FLY, DOWN, TELL, CHARGE, DAZE, LEAP, WHIRL, CUT, FALL, POST}

const TELLS := {"charge": 0.85, "leap": 0.85, "stomp": 1.0, "fire": 0.7, "whirl": 0.75}      ## bao truoc bao lau
const LEAP_R := 2.0
const STOMP_R := 3.4
const SLAM_R := 4.4
const PLATE := 19.0                      ## toc do bua du de lam rot mot lop giap cua trum
const HEAL := 100                        ## nhat binh mau hoi chung nay
const HEART_EVERY := 90                  ## ha chung nay ten thi roi mot trai tim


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
	var frost := 0.0                     ## dang dong bang: dung yen va an don gap doi
	var way := Vector2.INF               ## goc ho dang vong qua
	var squad := -1                      ## chot linh so may; ca chot tinh day cung luc
	var spot := Vector2.INF              ## cho dung lan cuoi con nhuc nhich
	var idle := 0.0                      ## dam chan tai cho bao lau roi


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
	var stone := false                   ## da: roi xong khong de lai lua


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
	var r := R
	var a := Vector2.ZERO                ## luoi cua chay qua lai giua a va b
	var b := Vector2.ZERO
	const R := 1.15
	const WARN := 0.9
	const HOT := 0.45

	func hot() -> bool: return kind == "saw" or t < HOT
	func warning() -> float: return 0.0 if kind == "saw" else clampf((t - period + WARN) / WARN, 0.0, 1.0)


## Vat cua nhiem vu: lo ren phai giu, xe phai ho tong, trai dich phai pha.
class Thing:
	var kind := "core"
	var at := Vector2.ZERO
	var was := Vector2.INF
	var hp := 100.0
	var max_hp := 100.0
	var r := 0.9
	var cool := 0.0
	var clock := 0.0
	var path: PackedVector2Array = []
	var gone := 0.0                      ## xe da di duoc bao xa
	var full := 0.0
	var moving := false
	var id := 0


## Dich cua mot chang tren ban do dai: lua hieu phai thap, manh chia phai lay.
class Goal:
	var kind := "beacon"
	var at := Vector2.ZERO
	var part := 0
	var heat := 0.0                      ## lua hieu: 0..1 da chay toi dau
	var lit := false                     ## da dung toi lan dau (goi vien binh)
	var blocked := false                 ## co linh dung sat, lua khong len
	var done := false


class Pick:
	var at := Vector2.ZERO
	var kind := "iron"
	var age := 0.0
	var id := 0


var data: Dictionary
var land: Land
var mission := {"type": "wipe"}
var things: Array[Thing] = []
var goals: Array[Goal] = []              ## moi chang mot dich, xep theo duong di
var bars: Array = []                     ## cong chan giua cac chang: [chang, tam, da mo chua]
var stage := false                       ## ban do dai nhieu chang?
var _stationed := 0                      ## da dat linh toi chang may
var _backup := {}                        ## chang -> nhom linh doi goi
var relics: Array = []
var leaked := 0                          ## so ten da lot qua vach
var left := 0.0                          ## dot cam cu: con bao nhieu giay
var fell := 0                            ## dot nay da hat xuong vuc may ten
var shield := false                      ## di vat Tim da: do mot don moi man
var kit := {}                            ## do cua An mang vao tran: power, len, life, fury, head, fast, keep, crack, burn
var shots: Array[Shot] = []
var pools: Array[Pool] = []
var traps: Array[Trap] = []
var picks: Array[Pick] = []
var fury := 0.0                          ## day 1.0 thi duoc NEN
var giant := 0.0                         ## Thiet: bua khong lo con bao lau
var bolts := 0                           ## Loi: con may tia set
var moon := 0.0                          ## Da: hai bong bua con bay bao lau
var moon_turn := 0.0
var ghost := Vector2.ZERO                ## cho linh tuong An dang dung khi mat dau
var _bolt_in := 0.0
var _zaps := 0
var _owed := 0                          ## set no lai, danh o nhip sau
var _dodge_in := 0.0                     ## bao lau nua ne duoc tiep
var _echo := 0.0                         ## dau bua dac biet: khong keu lien tuc
var _stars := 0
var iron := 0                            ## Sat nhat duoc trong tran
var hurts := 0                           ## so lan trung don
var tally := {}                          ## cach ha -> so ten (hit, bowl, blast, slam, trap, whip)
var tough := 1.0
var bold := 0.0                          ## 0..1: linh ap sat nhanh va ra don gon toi dau
var _cause := "hit"
var _spun := 0.0                         ## Vong gio: da quay nhanh duoc bao nhieu radian
var storm := 0.0                         ## Con loc: bua tu quay het co them bao nhieu giay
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
var life := 400
var life_max := 400
var leaving := 0.0                       ## > 0: da cham vong cong, An tu buoc vao giua roi moi thang
var _knock := 0.0                        ## lau lau moi nhac mot lan la cong con khoa
var safe := 0.0                          ## vua trung don thi duoc yen mot luc
var mercy := 0.0                         ## vua dung day: vat phai giu cung duoc yen mot luc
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
	bold = float(d.get("bold", 0.6))
	life_max = maxi(1, int(d.life) + int(kit.get("life", 0)))
	life = life_max
	_rng.seed = 77 + seed_by
	balls.append(Ball.new())
	balls[0].at = an + Vector2(0.4, LEN * 0.8)
	for id: String in kit.get("cards", []):
		_take(id)
	for b in balls:
		b.len = reach()
	relics = kit.get("relics", []) + kit.get("traits", [])
	shield = has("stone")
	if has("spring"):
		fury = 0.5
	mission = d.get("mission", mission)
	stage = d.has("road")
	_lay(d.get("land", {}), d.get("traps", []), Maps.build(d) if stage or d.has("yard") else {})
	_next_wave()


func has(relic: String) -> bool:
	return relic in relics


## Trai san moi: dia hinh va bay. Vo tan goi lai moi khi sang vung khac.
func _lay(ground: Dictionary, list: Array, plan := {}) -> void:
	land = Land.new(ground, plan)
	traps.clear()
	if not plan.is_empty():
		list = plan.traps
		an = plan.start
		balls[0].at = an + Vector2(0.4, LEN * 0.8)
		_mark_goals()
	for a: Array in list:
		var o := Trap.new()
		o.kind = a[0]
		o.at = Vector2(a[1], a[2])
		o.period = a[3]
		if o.kind == "saw":
			o.r = 0.85
			o.a = o.at
			o.b = Vector2(a[5], a[6])
			o.t = float(a[4])
		else:
			o.r = 1.45 if o.kind == "press" else Trap.R
			o.t = Trap.HOT + fmod(float(a[4]), o.period - Trap.HOT - Trap.WARN)
		traps.append(o)
	an = land.keep(an)
	want = an


func _thing(kind: String, at: Vector2, hp: float, r: float) -> Thing:
	var o := Thing.new()
	o.kind = kind
	o.at = at
	o.hp = hp
	o.max_hp = hp
	o.r = r
	_ids += 1
	o.id = _ids
	things.append(o)
	_emit("thing", {"thing": o})
	return o


# --- ban do dai: chang, dich, cong chan
func _mark_goals() -> void:
	goals.clear()
	bars.clear()
	if not stage:
		return
	var plan := land.plan
	var tasks := {}
	for g: Array in plan.goals:          # moi chang lay moc dau tien lam dich
		if tasks.has(g[1]):
			continue
		tasks[g[1]] = true
		var o := Goal.new()
		o.at = g[0]
		o.part = g[1]
		o.kind = {"keys": "key", "camps": "camp", "cart": "stop"}.get(plan.task, "beacon")
		goals.append(o)
	goals.sort_custom(func(a: Goal, b: Goal) -> bool: return a.part < b.part)
	if plan.task == "cart":
		return
	for i in plan.parts:                 # hang tren cung cua moi khuc la mieng cong ba o
		var y: float = Maps.BOTTOM - Maps.CELL * (Maps.START.size() + Maps.PARTS.zig.size() * (i + 1) - 0.5)
		bars.append([i, Vector2(0, y), false])
		for k in [-1, 0, 1]:
			land.seal(Vector2(k * Maps.CELL, y), true)


## Dich phai toi ngay luc nay (mui ten tren man hinh va nguoi choi may deu theo cho nay).
func aim() -> Vector2:
	if big_target():
		return big_target().at
	if ward() and String(mission.type) == "cart":
		return ward().at
	if stage:
		if String(mission.type) == "camps":
			for o in things:
				if o.kind == "camp":
					return o.at
		if wave < goals.size() and not goals[wave].done and goals[wave].kind != "stop":
			return goals[wave].at
		if land.plan.has("lair") and not won():
			return land.plan.lair
		return land.plan.gate
	for o in things:
		return o.at
	return an


func big_target() -> Foe:
	var b := boss()
	return b if b and b.doing != Do.POST else null


## 0..1: da di duoc bao nhieu phan duong.
func progress() -> float:
	if not stage:
		return 0.0
	var full := float(land.steps(land.plan.start, land.plan.gate)) if bars.is_empty() else 0.0
	if full > 0.0 and full < 9999.0:
		return 1.0 - clampf(land.steps(an, land.plan.gate) / full, 0.0, 1.0)
	return clampf((land.plan.start.y - an.y) / maxf(1.0, land.plan.start.y - land.plan.gate.y), 0.0, 1.0)


## Dat linh dung canh o cac chot cua chang i, giu lai mot phan lam vien binh.
func _station(i: int) -> void:
	if i >= data.waves.size() or i < _stationed:
		return
	_stationed = i + 1
	var spots: Array = land.plan.squads.filter(func(s: Array) -> bool: return s[1] == i)
	var doors: Array = land.plan.doors.filter(func(s: Array) -> bool: return s[1] == i)
	var late := []
	var k := 0
	var groups: Array = data.waves[i].groups
	for n in groups.size():
		var g: Dictionary = groups[n]
		if g.type in ["captain", "bronze", "warden", "shatter", "overseer", "fortress"]:
			var big := add(g.type, "top")
			big.at = land.plan.get("lair", land.plan.gate)
			big.doing = Do.POST
			big.squad = i * 10 + 9
			continue
		if spots.is_empty() or not doors.is_empty() and n % 2 == 1:
			late.append(g)
			continue
		var here := int(g.n)
		if doors.is_empty() and here >= 5:   # khuc khong co cua: mot phan ba danh lam vien binh, de luc thap lua hay go khoa khong dung khong
			var behind := g.duplicate()
			behind.n = here / 3
			here -= behind.n
			late.append(behind)
		for m in here:
			var s: Array = spots[k % spots.size()]
			var f := add(g.type, "top")
			f.at = land.keep(s[0] + Vector2.from_angle(m * 2.4) * (0.35 + 0.42 * sqrt(m)), 0.4)
			f.face = Vector2.from_angle(_rng.randf_range(0.6, 2.5))
			f.doing = Do.POST
			f.squad = i * 10 + k % spots.size()
			if m % 5 == 4:               # nam ten mot chot roi sang chot ben
				k += 1
		k += 1
	_backup[i] = late
	for b: Array in land.plan.barrels:
		if b[1] == i:
			_keg(b[0])


## Goi vien binh cua chang i ra tu cua.
func _call_backup(i: int) -> void:
	var late: Array = _backup.get(i, [])
	_backup.erase(i)
	if late.is_empty():
		return
	var first: float = late[0].t
	for g: Dictionary in late:
		first = minf(first, g.t)
	_call_up({"groups": late}, _clock + 0.8 - first)
	_emit("backup")


func _wake(squad: int) -> void:
	var woke := false
	for f in foes:
		if f.squad == squad and f.doing == Do.POST:
			f.doing = Do.WALK
			f.wait = maxf(f.wait, 0.8 + _rng.randf() * 0.8)
			woke = true
	if woke:
		_emit("woke", {"squad": squad})
		if squad % 10 == 9:              # trum thuc day thi vien binh keo ra
			_call_backup(wave)


## Moi nhip: xem An da toi dich cua chang chua.
func _reach_goal() -> void:
	if wave >= goals.size() or goals[wave].done:
		return
	var g := goals[wave]
	if not g.lit and (g.kind == "camp" and an.distance_to(g.at) < 6.0 or g.kind == "stop" and ward() and ward().gone > ward().full * (wave + 0.35) / wave_count()):
		g.lit = true                     # toi gan trai, hay xe lan duoc mot doan: vien binh keo ra
		_call_backup(wave)
	match g.kind:
		"beacon":
			g.blocked = foes.any(func(f: Foe) -> bool: return not f.dead and f.doing != Do.FLY and f.at.distance_to(g.at) < 2.1)
			if an.distance_to(g.at) < 1.9:
				if not g.lit:
					g.lit = true
					_call_backup(wave)
				if not g.blocked:            # con linh sat ben thi lua dung lai: phai don cho sach, khong chay thang qua duoc
					g.heat += DT / 3.6
			else:
				g.heat = maxf(0.0, g.heat - DT * 0.12)
			if g.heat < 1.0:
				return
		"key":
			g.blocked = foes.any(func(f: Foe) -> bool: return not f.dead and f.doing != Do.FLY and f.at.distance_to(g.at) < 3.2)
			if an.distance_to(g.at) > 1.6:
				g.heat = maxf(0.0, g.heat - DT * 0.3)
				return
			if not g.lit:                # dung toi khoa la bao dong, phai giu cho toi khi go xong
				g.lit = true
				_call_backup(wave)
			if not g.blocked:
				g.heat += DT / 2.2
			if g.heat < 1.0:
				return
		"camp":
			if not things.is_empty():
				return
		_:
			return
	g.done = true
	_emit("goal", {"goal": g})
	for b: Array in bars:
		if b[0] == wave:
			b[2] = true
			for k in [-1, 0, 1]:
				land.seal((b[1] as Vector2) + Vector2(k * Maps.CELL, 0), false)
			_emit("opened", {"at": b[1]})


## Cong cuoi duong: du dieu kien thi An buoc han vao giua vong roi moi thang; chua du thi nhac con thieu gi.
func _reach_gate() -> void:
	if String(mission.type) == "boss" or wave >= goals.size():
		return
	_knock = maxf(0.0, _knock - DT)
	var far := an.distance_to(land.plan.gate)
	if leaving > 0.0:
		leaving += DT
		safe = maxf(safe, 0.3)
	elif far > GATE_R:
		return
	elif String(mission.type) != "cart" and wave + 1 >= wave_count() and goals[wave].done:
		leaving = DT
		_emit("leave", {"at": land.plan.gate})
	elif _knock <= 0.0:
		_knock = 2.5
		_emit("shut", {"at": land.plan.gate})


## Cua dang co linh sap ra: [cho, ben].
func doors_hot() -> Array:
	var out := []
	for q in _queue:
		if q.has("door") and q.t - _clock < 1.3 and q.door not in out:
			out.append(q.door)
	return out


## Vat phai bao ve (lo ren hoac xe), null neu man khong co.
func ward() -> Thing:
	for o in things:
		if o.kind != "camp":
			return o
	return null


func wave_count() -> int:
	return data.waves.size()


func endless() -> bool:
	return data.has("endless")


func reach() -> float:
	return LEN * (float(kit.get("len", 1.0)) + 60.0 / 255.0 * taken.get("chain", 0))


func power() -> float:
	return float(kit.get("power", 1.0)) * (1.4 if giant > 0.0 else 1.0)


func head() -> float:
	return HEAD * float(kit.get("head", 1.0)) * (1.0 + 0.3 * taken.get("area", 0)) * (1.9 if giant > 0.0 else 1.0)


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
	want = Vector2(clampf(want.x, -land.half, land.half), clampf(want.y, land.top + 0.6, land.bottom))
	if want.distance_to(an) > 2.2:       # ngon tay di truoc qua xa thi khong nho no nua
		want = an + (want - an).limit_length(2.2)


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
		life = mini(life_max, life + 200)
	elif id == "combo":
		var b := Ball.new()
		b.at = an - (balls[0].at - an)
		balls.append(b)
	for b in balls:
		b.len = reach()


## Don no. Day mot vach la dung duoc; de day hai vach thi don manh gap ruoi.
func slam() -> bool:
	if phase != Phase.PLAY or fury < 1.0:
		return false
	var big := 1.5 if fury >= 2.0 else 1.0
	fury = 0.0 if big > 1.0 else fury - 1.0
	safe = maxf(safe, 0.7)
	if kit.has("mend_slam"):
		life = mini(life_max, life + 80)
	if kit.has("whirl"):
		storm = 5.0
	for b in balls:
		b.held = null
		b.loose = false
		b.at = an + (b.at - an).limit_length(b.len)
	var who := String(kit.get("hero", "an"))
	_emit("fury", {"kind": who, "at": an, "big": big > 1.0})
	match who:
		"linh":
			_burst_ring(6.0 * (1.15 if big > 1.0 else 1.0), 40.0 * big, 0.45, 3.5 * big)
		"thiet":
			giant = 6.0 * big
			safe = maxf(safe, 1.2)
			_burst_ring(3.0, 60.0 * big, 1.0, 0.0)
		"loi":
			bolts = int((10 + int(kit.get("more_bolts", 0))) * big)
			_bolt_in = 0.0
		"da":
			moon = (6.0 + 4.0 * int(kit.get("long_moon", 0))) * big
			ghost = an
			safe = maxf(safe, 1.2)
		_:
			_burst_ring(SLAM_R * (1.2 if big > 1.0 else 1.0), 95.0 * big, 1.0, 3.0 if kit.has("slam_frost") else 0.0)
	return true


## Song don no lan ra quanh An: dau, hat vang, co the dong bang.
func _burst_ring(r: float, amount: float, fling: float, cold: float) -> void:
	var wide := r * (1.4 if kit.has("wide_slam") else 1.0)
	_emit("slam", {"at": an, "r": wide, "cold": cold > 0.0})
	_cause = "slam"
	for f: Foe in foes.duplicate():
		var d := f.at - an
		if f.dead or d.length() > wide + f.size:
			continue
		f.shell = 0.0
		if f.boss:
			if f.plates > 0:
				_break_plate(f)
			_damage(f, amount * 1.8 * power(), Vector2.ZERO, 0.0)
			if not f.dead and f.doing != Do.LEAP:
				_daze(f, 1.6)
		else:
			_damage(f, amount * power(), d.normalized() * fling * minf(17.0, 15.0 * (1.25 - 0.5 * d.length() / wide) / f.weight), 8.5 * fling / sqrt(maxf(1.0, f.weight)))
			if cold > 0.0 and not f.dead:
				f.frost = cold
				tally.freeze = tally.get("freeze", 0) + 1
				_emit("frozen", {"foe": f})
	_cause = "hit"
	for o: Thing in things.duplicate():
		if o.kind == "camp" and o.at.distance_to(an) < wide + o.r:
			_bash(o, amount * power())
	for p in land.posts:
		if p.gone <= 0.0 and p.kind != "shroom" and p.at.distance_to(an) < wide:
			p.fuse = 0.05
	pools = pools.filter(func(o: Pool) -> bool: return o.at.distance_to(an) > wide)


## Moi nhip: bua than, mua set, trang anh va don ne dang chay.
func _powers() -> void:
	giant = maxf(0.0, giant - DT)
	_dodge_in = maxf(0.0, _dodge_in - DT)
	_echo = maxf(0.0, _echo - DT)
	while _owed > 0:
		_owed -= 1
		_bolt("hit")
	if bolts > 0:
		_bolt_in -= DT
		if _bolt_in <= 0.0:
			_bolt_in = 0.16
			bolts -= 1
			_bolt("slam")
	if moon > 0.0:
		moon -= DT
		moon_turn += 7.5 * DT
		for k in 2:                      # hai bong bua bay vong, quet ai trung nay
			var at := moon_at(k)
			for f: Foe in foes.duplicate():
				if f.dead or f.cool_hit > 0.0 or f.high > 1.6 or f.at.distance_to(at) > 0.8 + f.size:
					continue
				f.cool_hit = 0.35
				_cause = "slam"
				f.shell = 0.0
				_emit("smash", {"foe": f, "v": SMASH, "at": at, "way": (f.at - an).normalized()})
				_damage(f, 55.0 * power(), (f.at - an).normalized() * 9.0 / sqrt(maxf(1.0, f.weight)), 0.0 if f.boss else 4.0)
				_cause = "hit"


func moon_at(k: int) -> Vector2:
	return an + Vector2.from_angle(moon_turn + PI * k) * 2.5


## Mot tia set danh vao ten gan nhat, co the nhay sang vai ten canh do.
func _bolt(cause: String) -> void:
	var from := an
	var hit := {}
	for n in 1 + int(kit.get("arc", 0)):
		var best: Foe = null
		for f in foes:
			if not f.dead and not hit.has(f.id) and f.doing != Do.FALL and f.at.distance_to(from) < (9.0 if n == 0 else 3.5) and (best == null or f.at.distance_to(from) < best.at.distance_to(from)):
				best = f
		if best == null:
			return
		hit[best.id] = true
		_emit("bolt", {"at": best.at, "from": from, "arc": n > 0})
		from = best.at
		var was := _cause
		_cause = cause
		best.shell = 0.0
		_damage(best, (70.0 if n == 0 else 40.0) * power(), Vector2.from_angle(_rng.randf() * TAU) * 3.0, 0.0 if best.boss else 5.0)
		_cause = was


## Tac dung rieng cua bon dau bua moi, chay sau moi cu dap manh.
func _special(spot: Vector2, way: Vector2) -> void:
	if kit.has("star"):
		_stars += 1
		if _stars >= int(kit.star):
			_stars = 0
			_emit("star", {"at": spot})
			_explode(spot, 2.7, 70.0, false)
	if _echo > 0.0:
		return
	if kit.has("flame"):
		_echo = 0.45
		_emit("flame", {"at": spot, "way": way})
		var was := _cause
		_cause = "blast"
		for f: Foe in foes.duplicate():
			var d := f.at - spot
			if not f.dead and d.length() < 3.6 and (d.length() < 0.8 or d.normalized().dot(way) > 0.6):
				_damage(f, 30.0 * power(), way * 4.0 / maxf(1.0, f.weight), 0.0 if f.boss else 3.0)
		_cause = was
	if kit.has("drum"):
		_echo = 0.55
		_emit("drum", {"at": spot, "r": 3.2})
		for f: Foe in foes.duplicate():
			var d := f.at - spot
			if not f.dead and not f.boss and f.doing != Do.FLY and d.length() < 3.2:
				_damage(f, 8.0 * power(), d.normalized() * 8.5 / sqrt(maxf(1.0, f.weight)), 3.0)
	if kit.has("hook"):
		_echo = 0.7
		_emit("hook", {"at": spot, "r": 3.8})
		for f: Foe in foes:
			var d := spot - f.at
			if not f.dead and not f.boss and f.doing != Do.FLY and d.length() < 3.8 and d.length() > 0.6:
				_launch(f, d * 2.4 / sqrt(maxf(1.0, f.weight)), 3.2)


func _deal() -> void:
	var pool: Array[String] = []
	for id: String in data.cards:
		if taken.get(id, 0) < int(data.cards[id].max) and (id != "gate" or life < life_max):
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
	for o in things:
		o.was = o.at
	safe = maxf(0.0, safe - DT)
	mercy = maxf(0.0, mercy - DT)
	if land.blow(DT):
		_emit("gust", {"way": Vector2(land.gust_next, 0)})
	_move_an()
	for b in balls:
		_swing(b)
	_gale()
	_powers()
	_strike()
	_posts()
	_chain_hurts()
	_roll_barrels()
	_floor()
	for f: Foe in foes.duplicate():
		_live(f)
	_spread()
	_ground()
	_duty()
	if stage:
		_reach_goal()
		_reach_gate()
	an = land.keep(an)
	_spawn()
	if combo > 0:
		combo_left -= DT
		if combo_left <= 0.0:
			_emit("combo_end", {"n": combo})
			combo = 0
	if phase == Phase.PLAY and _cleared():
		if wave + 1 >= wave_count():
			phase = Phase.WON
			_gather()
			if stage and String(mission.type) != "boss":      # qua cong hay dua xe toi noi: dam linh gan do bo chay
				_scatter(12.0)
			_emit("won")
		else:
			life = maxi(life, mini(life_max, life + int(data.get("mend", 40))))      # qua chang thi lai suc mot chut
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
	var top := RUN * float(kit.get("run", 1.0)) * (1.2 if taken.has("cool") else 1.0)
	# dang ve vong: An dung gan tam vong va dua nguoi theo, khong chay long vong; nho vay bua quet thanh vong tron deu
	_calm = lerpf(_calm, smoothstep(4.0, 7.5, absf(curl)), 1.0 - exp(-6.0 * DT))
	if leaving > 0.0:
		want = land.plan.gate
		top = minf(top, 5.0)
	var aim := want
	if absf(curl) > 1.0:
		aim += (Vector2(-finger.y, finger.x) / curl).limit_length(2.2) * _calm * CALM
		aim = aim.clamp(Vector2(-land.half, land.top + 0.6), Vector2(land.half, land.bottom))
	var steady := has("boots")
	if land.slick > 0.0 and not steady:      # san bang: chan truot them mot doan roi moi theo ngon tay
		an_vel = an_vel.lerp(((aim - an) * 9.0).limit_length(top), 1.0 - exp(-lerpf(40.0, 10.0, land.slick) * DT))
	else:
		an_vel = ((aim - an) * minf(1.0, 26.0 * DT)).limit_length(top * DT) / DT
	an += an_vel * DT
	if not steady:                       # san cuon va gio day ca An lan cho An dang nham toi
		var push := (land.flow(an) + land.gust * 1.5) * DT
		an += push
		want += push
	var free := an
	an = land.keep(an.clamp(Vector2(-land.half, land.top + 0.6), Vector2(land.half, land.bottom)))
	var back := an - free
	if back.length() > 0.0001:           # dung tuong, mep vuc hay cot: cho dang nham chi lun vao SUNK, keo nguoc lai la di duoc ngay
		back = back.normalized()
		want += back * maxf(0.0, (an - want).dot(back) - SUNK)
		if land.slick > 0.0:             # tren bang thi bo luon da dang lao vao tuong
			an_vel += back * maxf(0.0, -an_vel.dot(back))


## Bua keo le theo xich: tu do bay, het xich thi bi giat lai. Chay vong tron la bua xoay nhanh dan.
func _swing(b: Ball) -> void:
	if b.held:
		_tug_of_war(b)
		return
	if b.loose:
		b.vel *= exp(-3.0 * DT)
		b.at += b.vel * DT
		if absf(b.at.x) > land.half:              # dung tuong thi doi lai
			b.at.x = signf(b.at.x) * land.half
			b.vel.x *= -0.45
		if b.at.y < land.top + 0.6 or b.at.y > land.bottom:
			b.at.y = clampf(b.at.y, land.top + 0.6, land.bottom)
			b.vel.y *= -0.45
		if land.plan:                        # dut luc dang quet tren dau tuong hay vuc: truot ve phia An toi khi cham cho di duoc
			if land.code(land.cell(b.at)) != 0 or land.steps(b.at, an) >= 9999:
				b.vel *= exp(-9.0 * DT)
				b.at = b.at.move_toward(an, 8.0 * DT)
		elif land.hole(b.at):                # bua lan toi mep vuc thi mac lai o mep, van nhat duoc
			b.at = land.keep(b.at, 0.35)
			b.vel *= 0.3
		if an.distance_to(b.at) < head() + AN_R + 0.15:
			b.loose = false
			_emit("mended", {"at": b.at})
		return
	var fast := FAST
	var spin := float(kit.get("spin", 1.0)) + (0.1 if has("oil") else 0.0)
	for k in 2:
		var h := DT * 0.5 * PACE * spin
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
		if storm > 0.0 and gap > 0.05:        # Con loc: giu chieu dang quay, keo len het toc do
			var turn_way := Vector2(pull_by.y, -pull_by.x) / gap
			turn_way *= -1.0 if b.vel.dot(turn_way) < 0.0 else 1.0
			b.vel += turn_way * clampf(fast - b.vel.dot(turn_way), 0.0, fast) * 7.0 * h
		if balls.size() == 2 and gap > 0.4:   # hai bua moi tay mot ben: sat nhau qua thi tu tach ra
			var mate := balls[1] if b == balls[0] else balls[0]
			if not mate.loose and mate.held == null and mate.at.distance_to(an) > 0.4:
				var apart := (mate.at - an).angle_to(b.at - an)
				if absf(apart) < 2.4:
					b.vel += Vector2(pull_by.y, -pull_by.x) / gap * (1.0 if apart > 0.0 or (apart == 0.0 and b == balls[0]) else -1.0) * (2.4 - absf(apart)) * 16.0 * h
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


## Vong gio: bua chinh quay du nhanh thi dem goc, du 4 vong thi thoi bat linh ra.
func _gale() -> void:
	storm = maxf(0.0, storm - DT)
	var b := balls[0]
	if not kit.has("gale") or b.held or b.loose:
		return
	if b.vel.length() < SMASH:
		_spun = maxf(0.0, _spun - 4.0 * DT)
		return
	var arm := b.at - an
	if arm.length() > 0.3:
		_spun += absf(arm.cross(b.vel)) / arm.length_squared() * DT
	if _spun < TAU * 4.0:
		return
	_spun = 0.0
	_emit("gale", {"at": an, "r": 3.8})
	for f: Foe in foes.duplicate():
		var d := f.at - an
		if not f.dead and not f.boss and f.doing != Do.FLY and d.length() < 3.8 + f.size:
			_damage(f, 10.0 * power(), d.normalized() * 9.0 / sqrt(maxf(1.0, f.weight)), 3.0)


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
		for o: Thing in things.duplicate():
			if o.kind == "camp" and o.cool <= 0.0 and v > SOFT and o.at.distance_to(b.at) < r + o.r:
				o.cool = 0.3
				var n := _normal(b, o.at, r + o.r)
				_emit("bash", {"thing": o, "v": v, "at": o.at - n * o.r, "way": n})
				_bash(o, v * 3.2 * power())
				_collide(b, n, 60.0, 0.55)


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
		if giant > 0.0 and f.plates > 0 and v >= SMASH:
			weak = true
		if "cut" in traits and giant <= 0.0 and not weak and v < 14.0 and f.grip <= 0.0 and f.doing == Do.WALK:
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
		if "grab" in traits and giant <= 0.0 and not weak and v < 15.0 and f.grip <= 0.0 and f.doing == Do.WALK:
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
	if f.shell > 0.0 and giant <= 0.0 and v < f.shell - float(kit.get("crack", 0.0)):
		f.vel = _collide(b, n, f.weight * 6.0, 0.7).limit_length(4.0)
		_emit("clang", {"foe": f, "v": v, "at": spot, "way": n})
		return
	if f.shell > 0.0:
		f.shell = 0.0
		_emit("cracked", {"foe": f})
		if kit.has("crackle"):
			_explode(spot, 2.2, 36.0, false)
	var gained := _collide(b, n, f.weight, 0.3)
	_emit("smash", {"foe": f, "v": v, "at": spot, "way": gained.normalized()})
	_damage(f, v * 2.3 * power(), gained, 2.8 + gained.length() * 0.25)
	if v >= SMASH:
		_special(spot, n)
	if has("cold") and v >= SMASH and not f.dead and f.frost <= 0.0:
		f.frost = 2.0
	if taken.has("damage") and v >= SMASH:
		_explode(spot, 1.5 + 0.4 * taken.damage, 22.0 * taken.damage, false)
	elif kit.get("burn", 0.0) > 0.0 and v >= SMASH:
		_explode(spot, 1.5, kit.burn, false)


func _damage(f: Foe, amount: float, vel: Vector2, rise: float) -> void:
	if f.dead or f.boss and (over() or stage and f.doing == Do.POST and f.squad / 10 > wave):      # trum con sau cong chan, hoac tran da xong
		return
	if f.frost > 0.0:
		amount *= 2.0
	if f.boss and has("fang"):
		amount *= 1.0 + 0.25 / power()      # +10 suc dap
	if has("feather") and not f.boss:
		vel *= 1.25
	if f.doing == Do.POST:
		_wake(f.squad)
	f.hp -= amount
	if f.hp <= 0.0:
		f.dead = true
		kills += 1
		tally[_cause] = tally.get(_cause, 0) + 1
		if _cause != "slam":
			var gain := float(kit.get("fury", 1.0)) * (1.6 if taken.has("repair") else 1.0) / 34.0
			fury = minf(2.0, fury + gain * (1.0 if fury < 1.0 else 0.6))      # vach thu hai day cham hon
			if kit.has("zap"):
				_zaps += 1
				if _zaps >= int(kit.zap):
					_zaps = 0
					_owed += 1
		_drop(f)
		combo += 1
		combo_left = 1.6
		best_combo = maxi(best_combo, combo)
		_emit("kill", {"foe": f})
		if f.frost > 0.0 and kit.has("shatter"):      # Bang vo: lan sang nhung ten dung canh
			f.frost = 0.0
			_explode(f.at, 1.9, 24.0, false)
			for o: Foe in foes:
				if not o.dead and not o.boss and o.at.distance_to(f.at) < 1.9 + o.size:
					o.frost = maxf(o.frost, 1.8)
		if kit.has("mist") and combo % 15 == 0:
			safe = maxf(safe, 3.0)
			_emit("mist")
		if combo % 5 == 0:
			_emit("combo", {"n": combo})
			if combo % 10 == 0 and has("dust"):      # di vat Bui pha le: chuoi 10 thi no quanh bua
				_explode(balls[0].at, 2.2, 40.0, false)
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
		if _last_one():
			_emit("last", {"at": f.at})
	if f.dead and _cause != "fall":       # da ha thi luon phai nga, du don do khong hat len
		rise = maxf(rise, 2.5)
	if not f.boss and rise > 0.0:
		_launch(f, vel, rise)


## Ten vua ha la ten cuoi cung cua ca tran?
func _last_one() -> bool:
	return phase == Phase.PLAY and not stage and not endless() and String(mission.type) in ["wipe", "core", "line"] and wave + 1 >= wave_count() and _queue.is_empty() and foes.all(func(f: Foe) -> bool: return f.dead)


func _launch(f: Foe, vel: Vector2, rise: float) -> void:
	f.vel = vel
	f.rise = rise
	f.high = maxf(f.high, 0.0)
	f.doing = Do.FLY
	f.hops = 0


func _explode(at: Vector2, r: float, amount: float, big := true) -> void:
	if has("flint"):
		r *= 1.3
	_emit("blast", {"at": at, "r": r, "big": big})
	for o: Thing in things.duplicate():
		if o.kind == "camp" and o.at.distance_to(at) < r + o.r:
			_bash(o, amount * 0.8)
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
			if not spiked and (f.weight >= 3.5 or f.boss or f.at.distance_to(an) > b.len - head() - f.size):
				continue
			var near := Geometry2D.get_closest_point_to_segment(f.at, an, b.at)
			if near.distance_to(f.at) < f.size + 0.1 and near.distance_to(an) > 0.5:
				f.cool_hit = 0.3
				if not spiked:
					_emit("whip", {"foe": f})
					_cause = "whip"
					_damage(f, 5.0 * power(), ((f.at - an).normalized() * 6.5 + b.vel.normalized() * 2.0) / sqrt(maxf(1.0, f.weight)), 2.5)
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
	if f.doing == Do.POST:               # dung canh o chot: chi thuc khi An (hoac xe) toi gan
		var seen := an.distance_to(f.at) < (7.2 if f.boss else Maps.LEASH) and (an.distance_to(f.at) < 3.0 or land.steps(f.at, an) < 9)
		if seen or f.frost > 0.0 or ward() and ward().at.distance_to(f.at) < 4.0:
			_wake(f.squad)
		return
	f.cool_hit = maxf(0.0, f.cool_hit - DT)
	f.grip = maxf(0.0, f.grip - DT)
	f.haste = maxf(0.0, f.haste - DT)
	f.frost = maxf(0.0, f.frost - DT)
	if f.doing == Do.FALL:
		f.left -= DT
		f.at += f.vel * 0.35 * DT
		f.high += f.rise * DT
		f.rise -= FALL * DT
		if f.left <= 0.0:
			foes.erase(f)
			_emit("fallen", {"foe": f})
		return
	if f.dead and f.boss:
		f.left -= DT
		if f.left <= 0.0:
			_bury(f)
		return
	var prey := _prey(f)
	var aim := prey.at if prey else ghost if moon > 0.0 and not f.boss else an
	var body := prey.r if prey else AN_R
	var to := aim - f.at
	var far := to.length()
	if f.frost > 0.0 and f.doing in [Do.WALK, Do.WIND, Do.CUT, Do.TELL] and not f.boss:
		f.doing = Do.WALK
		return
	match f.doing:
		Do.FLY:
			_fly(f)
			return
		Do.DOWN, Do.DAZE:
			f.left -= DT
			if f.doing == Do.DOWN:           # truot not tren san roi moi dung
				f.vel *= exp(-lerpf(7.0, 1.1, land.slick) * DT)
				_bounce(f, 0.5)
				if absf(f.at.x) <= (land.half + 0.3) and absf(f.at.x + f.vel.x * DT) > (land.half + 0.3) and not land.side_open(f.at.x):
					f.vel.x *= -0.5
				f.at += f.vel * DT
				if land.slick > 0.0 and f.vel.length() > 4.5:      # tren bang: truot dai va quet nga nguoi khac
					_ram(f)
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
				elif far < f.size + body + 0.65:
					if prey:
						_harm(prey, 3.0 + 2.5 * f.weight)
					else:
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
			for o: Thing in things.duplicate():
				if o.at.distance_to(f.at) < f.size + o.r and o.cool <= 0.0:
					o.cool = 0.8
					f.left = minf(f.left, 0.05)
					if o.kind == "camp":
						_bash(o, 60.0)
					else:
						_harm(o, 14.0)
			var edge := land.hole(f.at)
			if edge and not f.boss:          # lao qua da, khong dung kip o mep vuc
				_fall(f)
				return
			var wall := edge or land.wall(f.at + f.vel.normalized() * f.size * 0.7) or f.at.y < land.top + 0.4 or f.at.y > land.bottom or absf(f.at.x) > land.half and (f.boss or not land.side_open(f.at.x))
			if wall or f.left <= 0.0:
				if edge or wall:
					f.at = land.keep(f.at, 0.3)
				f.at = Vector2(clampf(f.at.x, -land.half, land.half), clampf(f.at.y, land.top + 0.4, land.bottom))
				_daze(f, 3.0 if wall else 2.2)
				_emit("dazed", {"foe": f, "wall": wall})
			return
	# di toi dich, vong qua ho neu co
	if (land.plan or not land.pits.is_empty()) and (tick + f.id) % 8 == 0 or not f.way.is_finite():
		f.way = land.toward(f.at, aim)
		if f.way.distance_squared_to(aim) < 0.2:
			f.way = Vector2.INF
	if far < 3.0 or not f.spot.is_finite() or f.at.distance_squared_to(f.spot) > 0.36:
		f.spot = f.at
		f.idle = 0.0
	elif _strayed(f, aim):
		return
	var ahead := (f.way if f.way.is_finite() else aim) - f.at
	var dir := ahead / maxf(ahead.length(), 0.01)
	if mission.type == "line" and prey == null and not _hunts_an(f):      # chay thang xuong vach
		dir = (land.toward(f.at, Vector2(clampf(f.at.x, -3.8, 3.8), land.bottom + 0.4)) - f.at).normalized() if f.at.y < land.bottom - 0.4 else Vector2.DOWN
		far = 99.0
		if f.at.y > land.bottom + 0.7:
			_leak(f)
			return
	f.face = f.face.lerp(dir, 1.0 - exp(-9.0 * DT)).normalized()
	f.vel *= exp(-6.0 * DT)
	if not f.moves.is_empty():
		_scheme(f, far)
		if f.doing != Do.WALK:
			return
	var speed := f.speed * (1.5 if f.haste > 0.0 else 1.0)
	if prey == null and far < 4.6 and _open_side(f):      # bua dang o phia khac: chop thoi co ap sat
		speed *= 1.35 + 0.75 * bold
	var keep := float(f.def.get("keep", 0.0))
	if keep > 0.0 and _queue.is_empty() and foes.all(func(o: Foe) -> bool: return o.def.has("keep") or o.dead):
		keep = 0.0                       # chi con may ten danh xa thi chung lieu xong vao, khong bat nguoi choi duoi theo
	if keep > 0.0:                       # linh danh xa: giu khoang cach, sat qua thi lui
		_support(f)
		var go := 1.0 if far > keep else -0.8 if far < keep - 1.6 else 0.0
		f.at = (f.at + (dir * speed * go + f.vel) * DT).clamp(Vector2(-land.half, land.top - 1.5), Vector2(land.half, land.bottom))
		f.walked += speed * absf(go) * DT
		return
	if f.def.get("cutter", false) and f.grip <= 0.0 and _slow_chain(f):
		f.doing = Do.CUT
		f.left = 0.9
		_emit("sawing", {"foe": f})
		return
	f.at += (dir * speed * (1.0 if far > f.size + body + 0.2 else 0.0) + f.vel) * DT
	f.walked += speed * DT
	if far < f.size + body + 0.35 and (safe <= 0.0 or prey):
		f.doing = Do.WIND
		f.full = 0.9 if f.boss else (0.60 - 0.18 * bold) / sqrt(float(data.get("pace", 1.0)))
		f.left = f.full
		_emit("wind", {"foe": f})


## Luoi an toan: dam chan mot cho lau qua. Ten chang sau thi ve dung canh, ten khong co duong thi dua ve cho di duoc,
## con duong ma ket thi cho nhay mot buoc.
func _strayed(f: Foe, aim: Vector2) -> bool:
	f.idle += DT
	if f.idle < 1.0 or (tick + f.id) % 30 != 0:
		return false
	var lost := not land.plan.is_empty() and land.steps(f.at, aim) >= 9999
	if lost and stage and land.steps(f.at, land.plan.gate) < land.steps(an, land.plan.gate):
		f.doing = Do.POST
		if f.squad < 0:
			f.squad = -f.id - 1
		return true
	if lost and f.idle > 3.0:
		f.at = land.reach_from(aim, f.at)
		f.way = Vector2.INF
	elif not lost and f.idle > 5.0 and not f.boss and not f.def.has("keep") and f.frost <= 0.0:
		_launch(f, (land.toward(f.at, aim) - f.at).normalized() * 4.0, 5.0)
	else:
		return false
	f.idle = 0.0
	return true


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
		_leave(land.plan.get("lair", an) if land.plan else Vector2(0, -1.5), "heart")
	if balls.any(func(b: Ball) -> bool: return b.held == f):
		return
	f.wait -= DT
	if f.wait <= 0.0 and f.at.y > land.top + 0.6:
		f.move = f.moves[f.turn % f.moves.size()]
		f.turn += 1
		f.doing = Do.TELL
		f.left = TELLS[f.move]
		f.wait = float(f.def.get("rest", 2.2))
		var prey := _prey(f)
		f.face = ((prey.at if prey else an) - f.at).normalized()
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
			f.goal = land.keep(f.goal, 0.6)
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


func _lob(from: Vector2, to: Vector2, time: float, r: float, stone := false) -> void:
	var s := Shot.new()
	s.from = from
	s.at = to.clamp(Vector2(-land.half, land.top + 0.6), Vector2(land.half, land.bottom))
	s.r = r
	s.left = time
	s.full = time
	s.stone = stone
	_ids += 1
	s.id = _ids
	shots.append(s)


## Linh trong thuc dong doi, linh than nem lua.
func _support(f: Foe) -> void:
	if f.def.get("drum", false):
		for o in foes:
			if o != f and not o.boss and o.at.distance_to(f.at) < 3.6:
				o.haste = 0.3
	if f.def.has("throw") and f.at.y > land.top + 0.6:
		f.wait -= DT
		if f.wait <= 0.0:
			f.wait = f.def.throw
			_emit("lob", {"foe": f})
			_lob(f.at, an + an_vel.limit_length(4.0) * 0.3, 1.2, 1.2, f.def.has("stone"))


## Khong qua bua nao dang o phia ten nay (trong khoang 100 do hai ben) thi no dam lao vao.
func _open_side(f: Foe) -> bool:
	var to := (f.at - an).normalized()
	return balls.all(func(b: Ball) -> bool: return b.loose or (b.at - an).normalized().dot(to) < 0.15)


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
	for o in things:
		if o.kind != "camp" and o.at.distance_to(f.at) < o.r + 1.6:
			_harm(o, 10.0)
	if an.distance_to(f.at) < 1.75:
		_hurt_an(f)


## Bay san, than roi, vung chay va do roi.
func _floor() -> void:
	for o in traps:
		o.t += DT
		if o.kind == "saw":
			_saw(o)
			continue
		if o.t >= o.period:
			o.t = 0.0
			_emit("trap", {"trap": o})
			_cause = "trap"
			for f: Foe in foes.duplicate():
				if not f.dead and f.high < 0.6 and f.at.distance_to(o.at) < o.r + f.size * 0.5:
					if o.kind == "press":
						f.shell = 0.0
					_damage(f, (160.0 if o.kind == "press" else 70.0) if not f.boss else 60.0 if o.kind == "press" else 40.0, (f.at - o.at).normalized() * 3.0, 0.0 if f.boss else 8.0)
			_cause = "hit"
			if an.distance_to(o.at) < o.r:
				_hurt_an(null, 120)
	for s: Shot in shots.duplicate():
		s.left -= DT
		if s.left > 0.0:
			continue
		shots.erase(s)
		_emit("shot", {"at": s.at, "r": s.r, "stone": s.stone})
		for f: Foe in foes.duplicate():
			if not f.dead and not f.boss and f.at.distance_to(s.at) < s.r:
				_damage(f, 30.0, (f.at - s.at).normalized() * 4.0, 5.0)
		if an.distance_to(s.at) < s.r + 0.1:
			_hurt_an(null, 60 if s.stone else 90)
		if s.stone or land.hole(s.at):
			continue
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
			_hurt_an(null, 50)
	for o: Pick in picks.duplicate():
		o.age += DT
		var d := an - o.at
		o.at += land.flow(o.at) * DT * 0.6
		if o.age > 0.35 and d.length() < (7.0 if has("magnet") else 2.6):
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
	o.at = land.keep(at.clamp(Vector2(-land.half, land.top + 0.6), Vector2(land.half, land.bottom)), 0.4)
	o.kind = kind
	_ids += 1
	o.id = _ids
	picks.append(o)


func _have(o: Pick) -> void:
	if o.kind == "heart":
		life = mini(life_max, life + HEAL)
	else:
		iron += 7 if has("magnet") else 5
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
	f.vel += land.gust * 9.0 * DT
	_bounce(f, 0.4)
	if not land.plan and not land.side_open(f.at.x) and absf(f.at.x) > (land.half + 0.3) and f.high < 1.5 and f.was.is_finite() and absf(f.was.x) <= (land.half + 0.3) and f.vel.x * f.at.x > 0.0:
		f.at.x = signf(f.at.x) * (land.half + 0.3)        # dap vao tuong thi doi lai
		if absf(f.vel.x) > 5.0:
			_emit("bump", {"foe": f, "v": absf(f.vel.x), "at": f.at, "way": Vector2(-signf(f.at.x), 0)})
		f.vel.x *= -0.4
	_hit_posts(f)
	if f.high < 1.5 and f.vel.length() > 4.0:      # van vao ai thi nguoi do cung bay
		_ram(f)
	if f.high > 0.0:
		return
	f.high = 0.0
	if land.hole(f.at):
		if f.boss:
			f.at = land.keep(f.at)
		else:
			_fall(f)
			return
	if f.rise < -3.6 and f.hops < 2 and not (f.bomb and f.dead):      # roi manh thi nay len, moi lan nay mat bot da
		f.hops += 1
		f.rise *= -0.36
		f.vel *= lerpf(0.62, 0.88, land.slick)
		_emit("bump", {"foe": f, "v": absf(f.rise) * 2.0, "at": f.at, "way": Vector2.ZERO})
		return
	if f.dead:
		_bury(f)
		return
	f.vel *= lerpf(0.6, 0.95, land.slick)
	f.doing = Do.DOWN
	f.left = 0.45 + 0.5 * land.slick
	_emit("land", {"foe": f})


## Dap vao tuong cua ban do dai thi doi lai.
func _bounce(f: Foe, spring: float) -> void:
	if not land.plan or not f.was.is_finite():
		return
	var n := land.struck(f.was, f.at)
	if n == Vector2.ZERO:
		return
	var into := -f.vel.dot(n)
	f.at = f.was
	if into <= 0.0:
		return
	f.vel += n * into * (1.0 + spring)
	if into > 5.0:
		_emit("bump", {"foe": f, "v": into, "at": f.at, "way": n})
		if not f.boss and into > 9.0:    # nem vao tuong cung dau
			_cause = "bowl"
			_damage(f, into * 1.6, f.vel, maxf(f.rise, 1.5))
			_cause = "hit"


## Nguoi dang bay hay dang truot tong vao nguoi khac.
func _ram(f: Foe) -> void:
	var v := f.vel.length()
	if v > 0.0:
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
				_damage(o, v * 1.5 * sqrt(f.weight), way * push / mass + f.vel * 0.25, 2.5 + push / mass * 0.22)
			_cause = "hit"


func _bury(f: Foe) -> void:
	foes.erase(f)
	_emit("gone", {"foe": f})
	_burst(f)


## `hit`: mat bao nhieu mau; 0 thi lay theo loai linh.
func _hurt_an(f: Foe, hit := 0) -> void:
	if safe > 0.0 or phase != Phase.PLAY:
		return
	if kit.has("dodge") and _dodge_in <= 0.0:      # Da: tu ne mot don roi cho hoi
		_dodge_in = 9.0 if int(kit.dodge) < 2 else 6.0
		safe = 0.9
		_emit("dodge")
		return
	safe = 1.9 if f and f.moves.size() > 0 else 1.0      # linh thuong khong cho nghi lau, trum thi du de chay ra
	if shield:                           # di vat Tim da do don dau tien
		shield = false
		_emit("shield", {"foe": f})
	else:
		if hit <= 0:
			hit = int(f.def.get("hit", 100)) if f else 100
		hit = roundi(hit * (1.0 + 0.6 * bold))
		life = maxi(0, life - hit)
		hurts += 1
		_emit("hurt", {"foe": f, "n": hit})
	if has("lava") or kit.has("burst"):
		_explode(an, 4.5 if kit.get("burst", 0) > 1 else 3.0, 60.0, false)
		if kit.get("burst", 0) > 1:
			fury = minf(2.0, fury + 0.5)
	for o: Foe in foes:                  # bat ca dam ra de con duong chay
		var d := o.at - an
		if not o.dead and not o.boss and d.length() < 2.0 and o.doing != Do.FLY:
			_launch(o, d.normalized() * 6.0, 4.0)
	if life <= 0 and int(kit.get("revive", 0)) > 0:      # thuoc hoi suc: dung day mot lan
		kit.revive -= 1
		life = mini(200, life_max)
		safe = 3.0
		_emit("revived")
		_explode(an, 4.0, 80.0)
	if life <= 0:
		phase = Phase.LOST
		_emit("lost")


## Tra Pha Le de danh tiep sau khi thua: ba tim, lo hoac xe va lai mot nua, bot so linh da lot.
func rise() -> void:
	if phase != Phase.LOST:
		return
	phase = Phase.PLAY
	life = maxi(life, mini(300, life_max))
	safe = 3.0
	mercy = 5.0
	shots.clear()
	pools.clear()
	for b in balls:                      # bua dang bi giu hay dut xich thi ve lai tay
		b.held = null
		b.loose = false
		b.vel = Vector2.ZERO
		b.at = an + (b.at - an).limit_length(b.len)
	want = an
	finger = Vector2.ZERO
	curl = 0.0
	if mission.type == "line":
		leaked = mini(leaked, maxi(0, int(mission.allow) - 3))
	_emit("revived")
	_explode(an, 5.0, 90.0)
	var o := ward()
	if o:
		o.hp = maxf(o.hp, o.max_hp * 0.5)
		if o.at.distance_to(an) > 3.0:
			_explode(o.at, 4.0, 90.0)
	var big := big_target()
	if big and not big.dead:             # trum cung khung lai mot nhip cho An lay the
		big.at = land.keep(big.at, 0.3)
		big.high = 0.0
		_daze(big, 2.0)


## Tran da xong ma hinh con hien: ai dang bay thi roi cho het, bua lan not roi nam yen. Khong ai danh nua.
func settle() -> void:
	events.clear()
	tick += 1
	an_was = an
	an_vel = Vector2.ZERO
	finger = Vector2.ZERO
	curl = 0.0
	storm = 0.0
	for b in balls:
		b.was = b.at
		b.held = null
		b.vel *= exp(-2.0 * DT)
		_swing(b)
	for f: Foe in foes.duplicate():
		f.was = f.at
		f.was_high = f.high
		if f.doing in [Do.FLY, Do.DOWN, Do.FALL] or f.dead:
			_live(f)
		elif f.doing == Do.LEAP:         # dang nhay thi cho dap xuong
			f.high = maxf(0.0, f.high - 9.0 * DT)


## Khong dung chong len nhau.
func _spread() -> void:
	# xep theo chieu doc roi chi so voi may ten ke ben, dam dong khong phai so tung cap
	var n := foes.size()
	var wide := 0.0
	for i in n:
		var f := foes[i]
		wide = maxf(wide, f.size)
		var k := i - 1
		while k >= 0 and foes[k].at.y > f.at.y:
			foes[k + 1] = foes[k]
			k -= 1
		foes[k + 1] = f
	var rest := tick % 4 != 0            # linh dang dung canh voi nhau thi thua nhip hon
	for i in n:
		var a := foes[i]
		if a.dead or a.doing == Do.FLY or a.doing == Do.FALL:
			continue
		var still := a.doing == Do.POST and rest
		var end := a.at.y + (a.size + wide) * 0.95 + 0.1
		for k in range(i + 1, n):
			var b := foes[k]
			if b.at.y > end:
				break
			var gap := (a.size + b.size) * 0.95
			if absf(b.at.x - a.at.x) >= gap or b.dead or b.doing == Do.FLY or b.doing == Do.FALL or still and b.doing == Do.POST:
				continue
			var d := b.at - a.at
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
	var turn := int(data.get("turn", 5))
	if wave > 0 and wave % turn == 0 and data.has("lands"):      # qua moi trum la sang mot vung khac
		var ground: Dictionary = (data.lands as Callable).call(wave / turn)
		for o in barrels:
			_emit("barrel_gone", {"barrel": o})
		barrels.clear()
		_lay(ground.land, ground.traps, Maps.build(ground) if ground.has("yard") else {})
		for i in balls.size():           # sang san khac: ca hai bua theo ve tay, khong keo le tu cho cu toi
			balls[i].loose = false
			balls[i].held = null
			balls[i].vel = Vector2.ZERO
			balls[i].at = an + Vector2(0.4 * (1 - 2 * i), LEN * 0.8)
		_emit("moved", {"region": ground.region})
	if endless():
		tough = 1.0 + 0.09 * wave
		data.pace = minf(1.6, 1.0 + 0.02 * wave)
	if stage:
		_station(wave)
		_station(wave + 1)               # chang ke dat san, nhin qua cong la thay
	else:
		_call_up(w, 0.0)
	fell = 0
	left = float(mission.get("time", 0.0))
	_set_things(w)
	_drop_barrels(int(w.get("barrels", 0)) + int(kit.get("kegs", 0)))
	_emit("wave", {"wave": wave})


func _keg(at: Vector2) -> void:
	var o := Barrel.new()
	o.at = at
	_ids += 1
	o.id = _ids
	barrels.append(o)
	_emit("barrel", {"barrel": o})


func _drop_barrels(n: int) -> void:
	if land.plan:                        # ban do dai: thung nam san o cho da ve; goi them thi dat quanh An
		if not stage and wave >= 0:
			for b: Array in land.plan.barrels:
				if barrels.size() < n and barrels.all(func(o: Barrel) -> bool: return o.at.distance_to(b[0]) > 1.0):
					_keg(b[0])
		for i in (int(kit.get("kegs", 0)) if stage else n - barrels.size()):
			for tries in 10:
				var at := an + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(2.6, 5.0)
				if land.roomy(at, 0.7) and barrels.all(func(o: Barrel) -> bool: return o.at.distance_to(at) > 1.8) and things.all(func(o: Thing) -> bool: return o.at.distance_to(at) > o.r + 1.2):
					_keg(at)
					break
		return
	for i in mini(n, mini(9, 4 + int(kit.get("kegs", 0))) - barrels.size()):
		for tries in 12:
			var p := Vector2(_rng.randf_range(-3.4, 3.4), _rng.randf_range(-6.0, 2.5))
			if not land.roomy(p, 0.75) or things.any(func(q: Thing) -> bool: return q.at.distance_to(p) < q.r + 1.2) or p.distance_to(an) < 2.4 or traps.any(func(q: Trap) -> bool: return q.at.distance_to(p) < 1.9) or barrels.any(func(o: Barrel) -> bool: return o.at.distance_to(p) < 2.4):
				continue
			_keg(p)
			break


func _spawn() -> void:
	_clock += DT
	# het ban tren san ma dot sau chua toi thi goi luon, khong bat nguoi choi dung doi
	if foes.all(func(f: Foe) -> bool: return f.doing == Do.POST) and not _queue.is_empty() and _queue[0].t > _clock + 0.6 and _clock > 0.0:
		_clock = _queue[0].t - 0.6
	while not _queue.is_empty() and _queue[0].t <= _clock and foes.size() < CROWD:
		add(_queue[0].type, _queue[0].side, _queue[0].get("door", []))
		_queue.pop_front()


func add(type: String, side := "top", door := []) -> Foe:
	var d: Dictionary = data.foes[type]
	var f := Foe.new()
	_ids += 1
	f.id = _ids
	f.type = type
	f.def = d
	f.max_hp = d.hp * (minf(tough, 1.5) if d.hp <= 30 else tough)      # linh nho luon nga voi mot cu dap manh
	if d.get("boss", false):
		f.max_hp *= float(data.get("boss_hp", 1.0))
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
	if land.plan:
		_enter(f, door if door else _door(side))
		foes.append(f)
		_emit("spawn", {"foe": f})
		return f
	if side == "any":
		side = ["top", "top", "left", "right"][_rng.randi() % 4]
	if side == "top":
		f.at = Vector2(_rng.randf_range(-1.6, 1.6) if not f.boss else 0.0, land.top - 1.2)
	else:                                # nhay qua tuong vao
		var s := -1.0 if side == "left" else 1.0
		for tries in 8:                      # dung nhay thang xuong ho hay len cot
			f.at = Vector2(s * (land.half + 1.5), _rng.randf_range(land.top + 2.0, 1.5))
			if land.roomy(Vector2(s * 3.0, f.at.y), 0.4) and land.roomy(Vector2(s * 4.2, f.at.y), 0.3):
				break
		f.high = 1.6
		_launch(f, Vector2(-s * 4.2, 0), 6.0)
	foes.append(f)
	_emit("spawn", {"foe": f})
	return f


## Chon mot cua cho ca nhom: ra tung dong tu mot cho, khong ua vao tu bon phia.
func _door(side: String) -> Array:
	var pool: Array = land.plan.doors.filter(func(d: Array) -> bool: return not stage or d[1] == wave)
	var tops: Array = land.plan.tops.map(func(p: Vector2) -> Array: return [p, 0, 0.0])
	var list: Array = tops if side == "top" else pool.filter(func(d: Array) -> bool: return d[2] < 0.0) if side == "left" else pool.filter(func(d: Array) -> bool: return d[2] > 0.0) if side == "right" else pool + tops.slice(0, 1)
	if list.is_empty():
		list = pool + tops
	if list.is_empty() and stage and wave < int(land.plan.parts):      # khuc khong co cua: keo toi tu loi vao phia sau lung, ngoai tam nhin
		return [Vector2(0, Maps.BOTTOM - Maps.CELL * (Maps.START.size() + Maps.PARTS.zig.size() * wave + 0.5)), 0, 0.0]
	if list.is_empty():                  # khuc khong co cua: ra tu chot xa An nhat
		var far := Vector2(0, land.top + 2.0)
		for s: Array in land.plan.squads:
			if s[1] == wave and s[0].distance_to(an) > 5.0:
				far = s[0]
		return [far, 0, 0.0]
	return list[_rng.randi() % list.size()]


func _enter(f: Foe, door: Array) -> void:
	var s: float = door[2]
	f.at = door[0] + Vector2(s * 0.5, _rng.randf_range(-0.5, 0.5)) if s != 0.0 else door[0] + Vector2(_rng.randf_range(-0.7, 0.7), -0.3)
	if s != 0.0 and not f.boss:          # nhay tu cua vao san
		f.high = 1.4
		_launch(f, Vector2(-s * 4.4, 0), 5.0)


# --- dia hinh
## Roi xuong vuc. Ten da ha tu truoc ma roi xuong thi van tinh la hat xuong vuc.
func _fall(f: Foe) -> void:
	f.bomb = false
	if f.dead:
		tally.fall = tally.get("fall", 0) + 1
	else:
		var was := _cause
		_cause = "fall"
		f.hp = 0.0
		_damage(f, 1.0, Vector2.ZERO, 0.0)
		_cause = was
	fell += 1
	f.doing = Do.FALL
	f.left = 0.8
	f.rise = minf(f.rise, -1.0)
	_emit("fall", {"foe": f})


## Ai dang dung tren dat: san cuon, gio thoi, truot chan qua mep thi roi.
func _ground() -> void:
	for f: Foe in foes.duplicate():
		if f.doing in [Do.FLY, Do.LEAP, Do.FALL, Do.CHARGE] or f.at.y < land.top:
			continue
		if f.doing == Do.POST and (tick + f.id) % 6 != 0 and land.belts.is_empty():      # dung canh thi khong troi di dau
			continue
		if not f.boss:
			f.at += land.flow(f.at) * DT
			f.vel += land.gust * 15.0 / f.weight * DT
		if land.hole(f.at):
			if not f.boss and (f.vel.length() > 1.4 or land.flow(f.at) != Vector2.ZERO):
				_fall(f)
				continue
			if absf(f.at.x) > Land.EDGE:
				f.at.x = signf(f.at.x) * (Land.EDGE - 0.2)
		if not f.dead:
			f.at = land.keep(f.at, 0.12)
	for o in barrels:
		if o.fuse < 0.0:
			o.at += land.flow(o.at) * DT


## Nguoi bay dap vao cot.
func _hit_posts(f: Foe) -> void:
	for o in land.posts:
		if o.gone > 0.0 or f.high > 1.3 or f.at.distance_to(o.at) > o.r + f.size:
			continue
		var n := (f.at - o.at).normalized() if f.at != o.at else Vector2.DOWN
		var into := -f.vel.dot(n)
		if into < 1.0:
			continue
		f.at = o.at + n * (o.r + f.size)
		if o.kind == "shroom":               # nam: bat ra manh hon luc vao
			f.vel = (f.vel + n * into * 2.0).normalized() * clampf(f.vel.length() * 1.25, 9.0, 19.0)
			f.rise = maxf(f.rise, 4.0)
			f.hops = 0
			_emit("boing", {"post": o, "way": n})
		else:
			f.vel += n * into * 1.45
			_emit("bump", {"foe": f, "v": into, "at": o.at + n * o.r, "way": n})
			if into > 7.0:
				_shatter(o)
		if not f.boss:
			_cause = "bowl"
			_damage(f, into * (1.4 if o.kind == "shroom" else 2.4), f.vel, maxf(f.rise, 2.0))
			_cause = "hit"


## Bua dap vao cot, cot moc lai, pha le no lay.
func _posts() -> void:
	for o in land.posts:
		o.cool = maxf(0.0, o.cool - DT)
		if o.gone > 0.0:
			o.gone -= DT
			if o.gone <= 0.0:
				_emit("grown", {"post": o})
			continue
		if o.fuse >= 0.0:
			o.fuse -= DT
			if o.fuse < 0.0:
				_shatter(o)
			continue
		for b in balls:
			var v := b.vel.length()
			if b.held or o.cool > 0.0 or v < SOFT or b.at.distance_to(o.at) > head() + o.r:
				continue
			o.cool = 0.25
			var n := _normal(b, o.at, head() + o.r)      # tu bua toi cot
			if o.kind == "shroom":               # nay lai, nhanh hon luc cham
				b.vel -= n * maxf(0.0, b.vel.dot(n)) * 2.0
				b.vel = b.vel.normalized() * clampf(v * 1.12, 12.0, FAST)
				_emit("boing", {"post": o, "way": -n})
			elif v >= (SMASH if o.kind == "ice" else 9.0):
				b.vel *= 0.72
				_shatter(o)
			else:
				_collide(b, n, 60.0, 0.5)
				_emit("knock", {"at": o.at - n * o.r, "way": n, "v": v})


func _shatter(o: Land.Post) -> void:
	if o.gone > 0.0 or o.kind == "shroom":
		return
	o.gone = Land.REGROW[o.kind]
	o.fuse = -1.0
	_emit("shatter", {"post": o})
	if o.kind == "crystal":
		_explode(o.at, 2.7, 62.0, false)
		for p in land.posts:
			if p != o and p.kind == "crystal" and p.gone <= 0.0 and p.fuse < 0.0 and p.at.distance_to(o.at) < 4.3:
				p.fuse = 0.16
		return
	for f: Foe in foes.duplicate():      # cot bang vo: hoi lanh lam dong cung ca dam
		var d := f.at - o.at
		if f.dead or d.length() > 2.7 + f.size:
			continue
		if not f.boss:
			f.frost = 2.8
			tally.freeze = tally.get("freeze", 0) + 1
			_emit("frozen", {"foe": f})
		_damage(f, 10.0, d.normalized() * 3.0, 0.0)


## Luoi cua lon chay qua lai tren ray.
func _saw(o: Trap) -> void:
	o.at = o.a.lerp(o.b, 0.5 - 0.5 * cos(o.t / o.period * TAU))
	for f: Foe in foes.duplicate():
		var d := f.at - o.at
		if f.dead or f.cool_hit > 0.0 or f.high > 0.8 or d.length() > o.r + f.size * 0.7:
			continue
		f.cool_hit = 0.5
		_emit("sawn", {"foe": f, "at": o.at + d.normalized() * o.r, "way": d.normalized()})
		_cause = "trap"
		_damage(f, 60.0 if not f.boss else 18.0, d.normalized() * 9.0 / sqrt(f.weight), 0.0 if f.boss else 6.5)
		_cause = "hit"
	if an.distance_to(o.at) < o.r + AN_R * 0.5:
		_hurt_an(null, 120)


# --- nhiem vu
## Bao nhieu ten van nham vao An khi man co vat phai giu hoac vach phai chan.
func _hunts_an(f: Foe) -> bool:
	return f.boss or f.id % 3 == 0 or f.def.has("keep") or f.bomb or f.def.get("cutter", false)


func _prey(f: Foe) -> Thing:
	var o := ward()
	if o == null or _hunts_an(f) or an.distance_to(f.at) < 1.5:
		return null
	return o


## Vat phai giu bi danh.
func _harm(o: Thing, amount: float) -> void:
	if phase != Phase.PLAY or mercy > 0.0:
		return
	o.hp -= amount
	_emit("harmed", {"thing": o})
	if o.hp <= 0.0:
		o.hp = 0.0
		phase = Phase.LOST
		_emit("broken", {"thing": o})
		_emit("lost")


## Trai dich bi dap.
func _bash(o: Thing, amount: float) -> void:
	o.hp -= amount
	if o.hp > 0.0 or o not in things:
		return
	things.erase(o)
	_emit("broken", {"thing": o})
	_explode(o.at, 3.2, 70.0)
	_leave(o.at, "heart")
	for i in 3:
		_leave(o.at + Vector2.from_angle(i * TAU / 3.0) * 0.8, "iron")


func _leak(f: Foe) -> void:
	foes.erase(f)
	leaked += 1
	_emit("leak", {"foe": f})
	if leaked > int(mission.allow) + (2 if has("badge") else 0) and phase == Phase.PLAY:
		phase = Phase.LOST
		_emit("lost")


func _set_things(w: Dictionary) -> void:
	var more := 1.4 if has("badge") else 1.0
	match String(mission.type):
		"core":
			if things.is_empty():
				_thing("core", land.plan.keep if land.plan else Vector2(mission.at[0], mission.at[1]), float(mission.hp) * more, 0.95)
		"cart":
			if things.is_empty():
				var p: PackedVector2Array = []
				if stage:
					p = Maps.trail(land.plan)
				for q: Array in mission.get("path", []):
					p.append(Vector2(q[0], q[1]))
				var o := _thing("cart", p[0], float(mission.hp) * more, 0.8)
				o.path = p
				for i in p.size() - 1:
					o.full += p[i].distance_to(p[i + 1])
		"camps":
			if stage:
				_thing("camp", goals[wave].at, float(mission.hp) * tough, 1.0)
				return
			for c: Array in w.get("camps", []):
				_thing("camp", Vector2(c[0], c[1]), float(mission.hp) * tough, 1.0)


## Moi nhip: xe lan banh, trai goi them linh, dong ho cam cu.
func _duty() -> void:
	for o: Thing in things:
		o.cool = maxf(0.0, o.cool - DT)
		if o.kind == "camp":
			o.clock += DT
			if o.clock > float(mission.every) and foes.size() < 16 and (not stage or an.distance_to(o.at) < 9.0):
				o.clock = 0.0
				var f := add(mission.call[_rng.randi() % mission.call.size()], "top")
				f.at = o.at + Vector2.from_angle(_rng.randf() * PI) * (o.r + 0.4)
		elif o.kind == "cart":
			_roll_cart(o)
	match String(mission.type):
		"survive":
			if left > 0.0:
				left -= DT
				if _queue.is_empty():
					_call_up(data.waves[wave], _clock + 1.0)
				if left <= 0.0:
					_rout()
		"fall":
			if fell >= quota():
				if not _queue.is_empty() or foes.any(func(f: Foe) -> bool: return not f.dead):
					_rout()
			elif _queue.is_empty():
				_call_up(data.waves[wave], _clock + 1.0)


func _roll_cart(o: Thing) -> void:
	var stop := o.full * (wave + 1.0) / wave_count()
	var quiet := _queue.is_empty() and foes.is_empty()
	var pace := 1.7 if quiet else 0.42
	if stage:                            # duong dai: xe theo sat An, chi dung khi co linh ap sat
		quiet = false
		pace = 1.75
	o.moving = false
	if o.gone >= stop:
		return
	if not quiet and (an.distance_to(o.at) > 4.2 or foes.any(func(f: Foe) -> bool: return not f.dead and f.doing != Do.FLY and f.at.distance_to(o.at) < 1.7)):
		return
	o.moving = true
	o.gone = minf(stop, o.gone + pace * DT)
	var left_by := o.gone
	for i in o.path.size() - 1:
		var d := o.path[i].distance_to(o.path[i + 1])
		if left_by <= d or i == o.path.size() - 2:
			o.at = o.path[i].lerp(o.path[i + 1], minf(1.0, left_by / d))
			break
		left_by -= d


## Het gio hoac du so: ca dam con lai bo chay.
func _rout() -> void:
	_queue.clear()
	_emit("rout")
	_scatter(99.0)
	if wave + 1 >= wave_count() and not endless():
		_emit("last", {"at": an})


## Linh thuong trong vong `r` quanh An vang ra het, khong tinh la da ha.
func _scatter(r: float) -> void:
	for f in foes:
		if not f.dead and not f.boss and f.at.distance_to(an) < r:
			f.dead = true
			f.bomb = false
			_launch(f, (f.at - an).normalized() * 11.0, 7.0)


## So ten phai hat xuong vuc trong dot nay.
func quota() -> int:
	return int(mission.count[mini(wave, mission.count.size() - 1)])


func _call_up(w: Dictionary, from: float) -> void:
	for g: Dictionary in w.groups:
		var door := _door(g.side) if land.plan else []
		for i in int(g.n):
			var one := {"t": from + g.t + i * g.gap, "type": g.type, "side": g.side}
			if land.plan:
				one.door = door
			_queue.append(one)
	_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t < b.t)


func _cleared() -> bool:
	if stage and String(mission.type) != "boss":
		if String(mission.type) == "cart":
			return things[0].gone >= things[0].full * (wave + 1.0) / wave_count() - 0.01
		if not goals[wave].done:
			return false
		return wave + 1 < wave_count() or leaving > 0.9 or leaving > 0.35 and an.distance_to(land.plan.gate) < 0.2
	if stage and wave < goals.size():
		return goals[wave].done
	if not _queue.is_empty() or not foes.is_empty():
		return false
	match String(mission.type):
		"cart":
			return things[0].gone >= things[0].full * (wave + 1.0) / wave_count() - 0.01
		"camps":
			return things.is_empty()
		"survive":
			return left <= 0.0
		"fall":
			return fell >= quota()
	return true

