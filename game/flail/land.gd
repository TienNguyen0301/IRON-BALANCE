extends RefCounted
## Dia hinh cua mot san dau: vuc, mep khong tuong, san bang, bang chuyen, gio va cac cot dap duoc.
## Chi la luat, khong co hinh. Doc tu "land" trong data/flail_lands.json:
##   open: "LR" (ben nao khong co tuong)   pits: [[x, y, rong, dai]] tinh tu tam   lava: vuc la dung nham
##   slick: 0..1 do tron   belts: [[x, y, rong, dai, vx, vy]]   posts: [[x, y, loai]]   wind: [chu ky, luc]

const Maps := preload("res://game/flail/maps.gd")
const HALF := 4.5
const EDGE := 4.8                        ## qua day la het san (khi khong co tuong)
const TOP := -9.0
const BOTTOM := 4.6
const GUST := 1.8                        ## moi con gio dai bao lau
const WARN := 1.2
const SIZES := {"ice": 0.62, "crystal": 0.6, "shroom": 0.72}
const REGROW := {"ice": 11.0, "crystal": 9.0, "shroom": 0.0}


class Post:
	var at := Vector2.ZERO
	var kind := "ice"
	var r := 0.6
	var gone := 0.0                      ## > 0: da vo, con chung nay giay thi moc lai
	var fuse := -1.0                     ## pha le lay no
	var cool := 0.0
	var id := 0


var half := HALF
var top := TOP
var bottom := BOTTOM
var plan := {}                           ## ban do o vuong cua maps.gd; rong la san vuong kieu cu
var _grid: PackedByteArray = []          ## 0 di duoc, 1 tuong, 2 vuc
var _wide := 0
var _high := 0
var _fields := {}                        ## o dich -> so buoc toi do tu moi o
var open := ""
var pits: Array[Rect2] = []
var lava := false
var slick := 0.0
var belts: Array = []                    ## [Rect2, van toc]
var posts: Array[Post] = []
var gust := Vector2.ZERO                 ## gio dang thoi (0 la lang)
var gust_next := 1.0                     ## con gio toi thoi ve ben nao
var _wind: Array = []
var _wind_t := 0.0
var _nodes: PackedVector2Array = []      ## goc cac ho, de linh di vong
var _far: Array = []                     ## duong ngan nhat giua cac goc
var _costs := []                         ## [dich, chi phi tu tung goc]


func _init(d: Dictionary, map := {}) -> void:
	if not map.is_empty():
		_read_map(d, map)
		return
	open = d.get("open", "")
	lava = d.get("lava", false)
	slick = float(d.get("slick", 0.0))
	for p: Array in d.get("pits", []):
		pits.append(Rect2(p[0] - p[2] * 0.5, p[1] - p[3] * 0.5, p[2], p[3]))
	for b: Array in d.get("belts", []):
		belts.append([Rect2(b[0] - b[2] * 0.5, b[1] - b[3] * 0.5, b[2], b[3]), Vector2(b[4], b[5])])
	for p: Array in d.get("posts", []):
		var o := Post.new()
		o.at = Vector2(p[0], p[1])
		o.kind = p[2]
		o.r = SIZES[o.kind]
		o.id = posts.size()
		posts.append(o)
	_wind = d.get("wind", [])
	_build_ways()


func _read_map(d: Dictionary, map: Dictionary) -> void:
	plan = map
	_grid = map.grid.duplicate()
	_wide = map.wide
	_high = map.high
	half = map.half
	top = map.top
	bottom = map.bottom
	open = "LR" if map.void and not d.get("lava", false) else ""
	lava = d.get("lava", false)
	slick = float(d.get("slick", 0.0))
	_wind = d.get("wind", [])
	for b: Array in map.belts:
		belts.append([Rect2(b[0] - Vector2.ONE * Maps.CELL * 0.5, Vector2.ONE * Maps.CELL), b[1]])
	for p: Array in map.posts:
		_plant(Vector2(p[0], p[1]), p[2])


func _plant(at: Vector2, kind: String) -> void:
	var o := Post.new()
	o.at = at
	o.kind = kind
	o.r = SIZES[kind]
	o.id = posts.size()
	posts.append(o)


# --- luoi o cua ban do dai
func code(c: Vector2i) -> int:
	if c.x < 0 or c.y < 0 or c.x >= _wide or c.y >= _high:
		return 2 if plan.void else 1
	return _grid[c.y * _wide + c.x]


func cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / Maps.CELL + _wide * 0.5), floori((p.y - top) / Maps.CELL))


func centre(c: Vector2i) -> Vector2:
	return Vector2((c.x + 0.5 - _wide * 0.5) * Maps.CELL, top + (c.y + 0.5) * Maps.CELL)


## O nay la tuong?
func wall(p: Vector2) -> bool:
	return _wide > 0 and code(cell(p)) == 1


## Dong hay mo mot o (cong chan giua hai chang).
func seal(at: Vector2, shut: bool) -> void:
	var c := cell(at)
	_grid[c.y * _wide + c.x] = 1 if shut else 0
	_fields.clear()


## Vat bay dap tuong: tra ve phap tuyen cua mat tuong vua cham, (0,0) neu khong cham.
func struck(was: Vector2, now: Vector2) -> Vector2:
	if not wall(now) or wall(was):
		return Vector2.ZERO
	var a := cell(was)
	var b := cell(now)
	if a.x != b.x and code(Vector2i(b.x, a.y)) == 1:
		return Vector2(signi(a.x - b.x), 0)
	if a.y != b.y and code(Vector2i(a.x, b.y)) == 1:
		return Vector2(0, signi(a.y - b.y))
	return Vector2(a - b).normalized()


func _keep_cells(p: Vector2, r: float) -> Vector2:
	if code(cell(p)) != 0:
		p = _nearest(p)
	for i in 3:                          # o gan nhat truoc: mat phang truoc goc, de truot doc tuong khong vap o mep ghep hai o
		var a := cell(p - Vector2(r, r))
		var b := cell(p + Vector2(r, r))
		var near := r * r
		var to := p
		for y in range(a.y, b.y + 1):
			for x in range(a.x, b.x + 1):
				if code(Vector2i(x, y)) == 0:
					continue
				var mid := centre(Vector2i(x, y))
				var q := p.clamp(mid - Vector2.ONE * Maps.CELL * 0.5, mid + Vector2.ONE * Maps.CELL * 0.5)
				var d := p - q
				if d.length_squared() < near - 0.00001 and d != Vector2.ZERO:
					near = d.length_squared()
					to = q + d.normalized() * r
		if to == p:
			break
		p = to
	return p


func _nearest(p: Vector2) -> Vector2:
	var c := cell(p)
	var best := INF
	var out := p
	for ring in [1, 2, 4, 9]:
		for y in range(c.y - ring, c.y + ring + 1):
			for x in range(c.x - ring, c.x + ring + 1):
				if code(Vector2i(x, y)) != 0:
					continue
				var mid := centre(Vector2i(x, y))
				var q := p.clamp(mid - Vector2.ONE * (Maps.CELL * 0.5 - 0.01), mid + Vector2.ONE * (Maps.CELL * 0.5 - 0.01))
				if q.distance_squared_to(p) < best:
					best = q.distance_squared_to(p)
					out = q
		if best < INF:
			break
	return out


## So buoc tu moi o toi o `to` (loang tren luoi, nho lai vai dich gan day).
func _field(to: Vector2i) -> PackedInt32Array:
	if _fields.has(to):
		return _fields[to]
	var out: PackedInt32Array = []
	out.resize(_wide * _high)
	out.fill(9999)
	var line: Array[Vector2i] = [to]
	out[to.y * _wide + to.x] = 0
	var k := 0
	while k < line.size():
		var c := line[k]
		k += 1
		var n := out[c.y * _wide + c.x] + 1
		for s: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var q := c + s
			if code(q) == 0 and out[q.y * _wide + q.x] > n:
				out[q.y * _wide + q.x] = n
				line.append(q)
	if _fields.size() > 5:
		_fields.erase(_fields.keys()[0])
	_fields[to] = out
	return out


## Con bao nhieu buoc (o) tu `a` toi `b`; 9999 la khong toi duoc.
func steps(a: Vector2, b: Vector2) -> int:
	var c := cell(_keep_cells(a, 0.05))
	return _field(cell(_keep_cells(b, 0.05)))[c.y * _wide + c.x]


## Cho gan `near` nhat ma di toi duoc `to`.
func reach_from(to: Vector2, near: Vector2) -> Vector2:
	if _wide == 0:
		return keep(near)
	var field := _field(cell(_keep_cells(to, 0.05)))
	var best := INF
	var out := to
	for i in field.size():
		if field[i] < 9999:
			var p := centre(Vector2i(i % _wide, i / _wide))
			if p.distance_squared_to(near) < best:
				best = p.distance_squared_to(near)
				out = p
	return out


func _see(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.4)
	var side := (b - a).orthogonal().normalized() * 0.34
	for i in n + 1:
		var p := a.lerp(b, i / float(maxi(1, n)))
		if code(cell(p + side)) != 0 or code(cell(p - side)) != 0:
			return false
	return true


func _toward_cells(from: Vector2, to: Vector2) -> Vector2:
	from = _keep_cells(from, 0.36)
	to = _keep_cells(to, 0.36)
	if _see(from, to):
		return to
	var field := _field(cell(to))
	var c := cell(from)
	if field[c.y * _wide + c.x] >= 9999:
		return from
	var way := centre(c)
	for i in 7:                          # di theo o co so buoc nho dan, nham toi o xa nhat con nhin thay
		for s: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var q := c + s
			if code(q) == 0 and field[q.y * _wide + q.x] < field[c.y * _wide + c.x]:
				c = q
				break
		if i > 0 and not _see(from, centre(c)):
			break
		way = centre(c)
	return way


## Con gio: tra ve true dung luc bat dau bao truoc.
func blow(dt: float) -> bool:
	if _wind.is_empty():
		return false
	var was := _wind_t
	_wind_t += dt
	var full := float(_wind[0])
	if _wind_t >= full:
		_wind_t = 0.0
		gust_next = -gust_next
	gust = Vector2(gust_next * float(_wind[1]), 0) if _wind_t > full - GUST else Vector2.ZERO
	return was <= full - GUST - WARN and _wind_t > full - GUST - WARN


func side_open(x: float) -> bool:
	if _wide > 0:
		return false
	return ("L" if x < 0.0 else "R") in open


## Duoi chan la khoang khong?
func hole(p: Vector2) -> bool:
	if _wide > 0:
		return code(cell(p)) == 2
	if absf(p.x) > EDGE and side_open(p.x) and p.y > TOP - 0.5:
		return true
	for r in pits:
		if r.has_point(p):
			return true
	return false


## San cuon di dau (bang chuyen).
func flow(p: Vector2) -> Vector2:
	for b: Array in belts:
		if (b[0] as Rect2).has_point(p):
			return b[1]
	return Vector2.ZERO


## Day mot diem ra khoi ho va cot, `r` la be rong nguoi.
func keep(p: Vector2, r := 0.3) -> Vector2:
	if _wide > 0:
		p = _keep_cells(p, r)
	for pit in pits:
		var g := pit.grow(r)
		if not g.has_point(p):
			continue
		var best := INF
		var to := p
		for q: Vector2 in [Vector2(g.position.x, p.y), Vector2(g.end.x, p.y), Vector2(p.x, g.position.y), Vector2(p.x, g.end.y)]:
			if absf(q.x) <= HALF + 0.05 and q.y >= TOP and q.y <= BOTTOM + 0.05 and q.distance_squared_to(p) < best:
				best = q.distance_squared_to(p)
				to = q
		p = to
	for o in posts:
		if o.gone <= 0.0 and p.distance_to(o.at) < o.r + r:
			p = o.at + ((p - o.at).normalized() if p != o.at else Vector2.DOWN) * (o.r + r)
	return p


## Cho trong de dat do.
func roomy(p: Vector2, r: float) -> bool:
	if _wide > 0 and _keep_cells(p, r).distance_squared_to(p) > 0.0001:
		return false
	return pits.all(func(q: Rect2) -> bool: return not q.grow(r).has_point(p)) and posts.all(func(o: Post) -> bool: return o.at.distance_to(p) > o.r + r) and belts.all(func(b: Array) -> bool: return not (b[0] as Rect2).has_point(p))


# --- tim duong vong qua ho
func _cuts(a: Vector2, b: Vector2, r: Rect2) -> bool:
	var d := b - a
	var from := 0.0
	var to := 1.0
	for k in 2:
		if absf(d[k]) < 0.0001:
			if a[k] <= r.position[k] or a[k] >= r.end[k]:
				return false
			continue
		var t := (r.position[k] - a[k]) / d[k]
		var u := (r.end[k] - a[k]) / d[k]
		from = maxf(from, minf(t, u))
		to = minf(to, maxf(t, u))
	return from < to


func clear(a: Vector2, b: Vector2) -> bool:
	if _wide > 0:
		return _see(a, b)
	for r in pits:
		if _cuts(a, b, r.grow(0.3)):
			return false
	return true


func _build_ways() -> void:
	for r in pits:
		var g := r.grow(0.55)
		for p: Vector2 in [g.position, Vector2(g.end.x, g.position.y), g.end, Vector2(g.position.x, g.end.y)]:
			if absf(p.x) < HALF + 0.1 and p.y > TOP - 0.5 and p.y < BOTTOM + 0.2 and pits.all(func(q: Rect2) -> bool: return not q.grow(0.35).has_point(p)):
				_nodes.append(p)
	var n := _nodes.size()
	for i in n:
		var row: PackedFloat32Array = []
		for k in n:
			row.append(0.0 if i == k else _nodes[i].distance_to(_nodes[k]) if clear(_nodes[i], _nodes[k]) else 1e6)
		_far.append(row)
	for m in n:
		for i in n:
			for k in n:
				_far[i][k] = minf(_far[i][k], _far[i][m] + _far[m][k])


func _cost(to: Vector2) -> PackedFloat32Array:
	for c: Array in _costs:
		if (c[0] as Vector2).distance_squared_to(to) < 0.09:
			return c[1]
	var end: PackedFloat32Array = []
	for p in _nodes:
		end.append(p.distance_to(to) if clear(p, to) else 1e6)
	var out: PackedFloat32Array = []
	for i in _nodes.size():
		var best := 1e6
		for k in _nodes.size():
			best = minf(best, _far[i][k] + end[k])
		out.append(best)
	_costs.append([to, out])
	if _costs.size() > 3:
		_costs.pop_front()
	return out


## Diem can huong toi de di tu `from` den `to` ma khong roi xuong ho.
func toward(from: Vector2, to: Vector2) -> Vector2:
	if _wide > 0:
		return _toward_cells(from, to)
	if _nodes.is_empty() or from.y < TOP:
		return to
	from = keep(from, 0.31)              # dang dung sat mep thi tinh tu cho vua buoc ra khoi mep
	to = keep(to, 0.31)
	if clear(from, to):
		return to
	var cost := _cost(to)
	var best := 1e6
	var way := to
	for i in _nodes.size():
		var c := cost[i] + from.distance_to(_nodes[i])
		if c < best and from.distance_squared_to(_nodes[i]) > 0.02 and clear(from, _nodes[i]):
			best = c
			way = _nodes[i]
	return way
