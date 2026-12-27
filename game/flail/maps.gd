extends RefCounted
## Ban do dai cho Bua Xich: ghep tu nhieu khuc ve bang chu, moi khuc rong 9 o, o 1,5 don vi. Dong dau la phia truoc.
## Khong dat class_name de goi cap nhat chay duoc tren APK dang cai.
##   # vat can (vung treo cao va dung nham thi thanh vuc)   ~ vuc   . san   S cho dung dau   G cong dich
##   1..4 chot linh   D cua linh ra   b thung no   p cot cua vung   t bay   o moc (lua hieu, chia, trai)   X trum   K vat phai giu
##   < > v ^ bang chuyen

const CELL := 1.5
const WIDE := 9
const BOTTOM := 4.6
const START := ["###...###", "##.....##", "#.......#", "#...S...#", "##.....##", "#########"]
const FINISH := ["#########", "#...G...#", "#.......#", "##.....##", "###...###"]
const LAIR := ["#########", "#...G...#", "#.......#", "D..p.p..D", "#...X...#", "#.......#", "#.p...p.#", "#...b...#", "##.....##", "###...###"]
const PARTS := {
	# khuc cua: re han sang mot ben roi vong lai
	"zig": ["###...###", "###..o..#", "#####...#", "#..1....#", "#...#####", "#..b..###", "###.2..##", "###...###"],
	# vong quanh tang da, hai loi di hai ben
	"ring": ["###...###", "#...o...#", "#..###..#", "#.1###2.#", "#..###..#", "#...b...#", "##.....##", "###...###"],
	# hai cay cau hep
	"twin": ["###...###", "##..o..##", "#...1...#", "~..~~~..~", "~..~~~..~", "~.2~~~..~", "##.....##", "###...###"],
	# dao noi
	"isle": ["###...###", "~~.....~~", "~..1.~~~~", "~...~~.o~", "~~.....2~", "~~~~....~", "~~.....~~", "###...###"],
	# quang truong co cot, cua hai ben
	"plaza": ["###...###", "#...o...#", "#.p.1.p.#", "D.......D", "#.p.b.p.#", "#...2...#", "##.....##", "###...###"],
	# nga ba: loi trai rong co linh, loi phai hep co bay
	"fork": ["###...###", "#..o...##", "#.1.##..#", "#...##t.#", "#..b##..#", "##..##2.#", "##......#", "###...###"],
	# tram gac chan ngang duong
	"guard": ["###...###", "##..o..##", "D..1.2..D", "#...b...#", "###...###", "##.....##", "#...t...#", "###...###"],
	# nga tu
	"cross": ["###...###", "###.o.###", "D...1...D", "#..b....#", "D...2...D", "###...###", "##.....##", "###...###"],
	# bac thang cheo
	"stair": ["###...###", "##.o..###", "#.....###", "#.1..####", "##..b..##", "####.2..#", "###.....#", "###...###"],
	# ho lon giua duong
	"lake": ["###...###", "##..o..##", "#...1...#", "#..~~~..#", "#.~~~~~.#", "#..~~~.2#", "##.....##", "###...###"],
	# loi hep nhieu bay
	"trap": ["###...###", "##..o..##", "##.t.1.##", "##.....##", "###..t.##", "##.t...##", "##..2.###", "###...###"],
	# vuon cot
	"grove": ["###...###", "#p..o..p#", "#...1...#", "#.p...p.#", "#...p...#", "#.p.2.p.#", "##.....##", "###...###"],
	# bang chuyen day nguoc
	"belt": ["###...###", "##..o..##", "#.vv1vv.#", "#.vv.vv.#", "#.vvbvv.#", "D.vv.vv.D", "##..2..##", "###...###"],
	# hang cot da, linh ra tu hai cua ben
	"pincer": ["###...###", "#...o...#", "#.##.##.#", "D.1...2.D", "#.##.##.#", "#...b...#", "##.....##", "###...###"],
	# khuc chu S rong
	"hook": ["###...###", "###.o...#", "#####.1.#", "#.......#", "#.2.#####", "#..b...##", "####....#", "###...###"],
	# hai can phong thong nhau bang mot khe hep
	"rooms": ["###...###", "#...o...#", "#.1...2.#", "####.####", "#.......#", "#.3.b.4.#", "D.......D", "###...###"],
	# hai lan song song, sang ngang duoc o giua
	"ridge": ["###...###", "#...o...#", "#.1.#.2.#", "#...#...#", "#.......#", "#.b.#.3.#", "#...#...#", "###...###"],
}
## San dau dung cho giu lo, cam cu, vo tan: vao tu vai cua, khong phai tu bon phia. T la cua tren.
const YARDS := {
	"keep":  ["##.TT.###", "##.....##", "D.......D", "##.p.p.##", "#...K...#", "#..p.p..#", "#...S...#", "##..b..##", "#########"],
	"horn":  ["###TT.###", "#.......#", "#.##.##.#", "D.#...#.D", "#...K...#", "#.......#", "#.##S##.#", "#...b...#", "#########"],
	"cliff": ["~~.TT.~~~", "~......~~", "~~...p.~~", "D.....~~~", "~~.......", "~~~..S..D", "~......~~", "~~..b..~~", "~~~~~~~~~"],
	"nest":  ["###TT.###", "#..p.p..#", "#.......#", "##.~~~.##", "D..~~~..D", "##.~~~.##", "#...S...#", "#..b.b..#", "#########"],
	"oval":  ["###.TT###", "##.....##", "#..p.p..#", "#.......#", "D...S...D", "#.......#", "#..p.p..#", "##..b..##", "#########"],
}
const ARENA := ["oval", "cliff", "nest", "horn", "oval", "nest"]      ## vo tan va san truc: moi vung mot san
const LEASH := 5.8                       ## toi gan chung nay thi chot linh moi hay


## Dung ban do tu d.road (di duong) hoac d.yard (san co cua). Ghi ket qua vao d.plan.
static func build(d: Dictionary) -> Dictionary:
	var rows: Array[String] = []
	var marks: Array[int] = []           ## hang nay thuoc khuc thu may (0 la duoi cung), -1: dau va cuoi
	var where := int(d.get("region", (int(d.get("id", 1)) - 1) / 5 if int(d.get("id", 1)) > 0 else 0))
	var yard: String = d.get("yard", "")
	if yard != "":
		for r: String in YARDS[yard]:
			rows.append(r)
			marks.append(0)
	else:
		var road: Dictionary = d.road
		var last: Array = LAIR if road.task == "boss" else FINISH
		for r: String in last:
			rows.append(r)
			marks.append(-1 if road.task != "boss" else road.parts.size())
		for i in range(road.parts.size() - 1, -1, -1):
			var name: String = road.parts[i]
			var flip := name.ends_with("'")
			for r: String in PARTS[name.trim_suffix("'")]:
				rows.append(r.reverse().replace("<", "%").replace(">", "<").replace("%", ">") if flip else r)
				marks.append(i)
		for r: String in START:
			rows.append(r)
			marks.append(-1)
	return _read(rows, marks, d, where)


static func _read(rows: Array[String], marks: Array[int], d: Dictionary, where: int) -> Dictionary:
	var land: Dictionary = d.get("land", {})
	var void_all: bool = land.get("open", "") != "" or land.get("lava", false)
	var kinds := ["", "", "ice", "", "", ""]
	var post: String = kinds[where]
	var traps: Array = d.get("traps", [])
	var high := rows.size()
	var top := BOTTOM - high * CELL
	var grid := PackedByteArray()
	grid.resize(WIDE * high)
	var p := {"rows": rows, "cell": CELL, "wide": WIDE, "high": high, "top": top, "bottom": BOTTOM, "half": WIDE * CELL * 0.5, "grid": grid,
		"void": void_all, "start": Vector2(0, BOTTOM - 3.0), "gate": Vector2.INF, "doors": [], "squads": [], "goals": [], "barrels": [], "keep": Vector2.INF,
		"posts": [], "traps": [], "belts": [], "tops": [], "task": d.get("road", {}).get("task", ""), "parts": d.get("road", {}).get("parts", []).size()}
	var n_post := 0
	var n_trap := 0
	for j: int in high:
		for i in WIDE:
			var c := rows[j][i]
			var at := Vector2((i + 0.5 - WIDE * 0.5) * CELL, top + (j + 0.5) * CELL)
			var code := 0
			match c:
				"#": code = 2 if void_all else 1
				"~": code = 2 if void_all or where != 0 else 1 if d.get("dry", false) else 2
				"p":
					if post != "" or where == 3:
						p.posts.append([at.x, at.y, post if where != 3 else ["shroom", "crystal"][n_post % 2]])
						n_post += 1
					elif where != 1:
						code = 1
				"t":
					if not traps.is_empty():
						var a: Array = traps[n_trap % traps.size()]
						if a[0] == "saw":
							p.traps.append(["saw", at.x - 1.2, at.y, a[3], a[4], at.x + 1.2, at.y])
						else:
							p.traps.append([a[0], at.x, at.y, a[3], fmod(float(a[4]) + n_trap * 1.3, float(a[3]))])
						n_trap += 1
				"S": p.start = at
				"G": p.gate = at + Vector2(0, -0.2)
				"K": p.keep = at
				"D": p.doors.append([at, marks[j], signf(at.x)])
				"T": p.tops.append(at)
				"b": p.barrels.append([at, marks[j]])
				"o": p.goals.append([at, marks[j]])
				"X": p.lair = at
				"1", "2", "3", "4": p.squads.append([at, marks[j]])
				"v", "^", "<", ">":
					var way: Vector2 = {"v": Vector2(0, 1.5), "^": Vector2(0, -1.5), "<": Vector2(-1.5, 0), ">": Vector2(1.5, 0)}[c]
					if where == 4:
						p.belts.append([at, way])
			grid[j * WIDE + i] = code
	p.grid = grid
	p.goals.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y > b[0].y)
	p.squads.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y > b[0].y)
	return p


## Duong di tu cho dung toi cong: tam cac o, da bo bot diem thua. Xe tai va thanh tien do deu dung.
static func trail(p: Dictionary) -> PackedVector2Array:
	var g: PackedByteArray = p.grid
	var w: int = p.wide
	var from := cell(p, p.start)
	var to := cell(p, p.gate)
	var back := {from: from}
	var line: Array[Vector2i] = [from]
	while not line.is_empty() and not back.has(to):
		var c: Vector2i = line.pop_front()
		for s: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]:
			var q := c + s
			if q.x < 0 or q.y < 0 or q.x >= w or q.y >= p.high or back.has(q) or g[q.y * w + q.x] != 0:
				continue
			back[q] = c
			line.append(q)
	var out: PackedVector2Array = []
	if not back.has(to):
		return out
	var c := to
	while c != from:
		out.append(centre(p, c))
		c = back[c]
	out.append(centre(p, from))
	out.reverse()
	var thin: PackedVector2Array = [out[0]]
	for i in range(1, out.size() - 1):
		if (out[i] - out[i - 1]).normalized().dot((out[i + 1] - out[i]).normalized()) < 0.99:
			thin.append(out[i])
	thin.append(out[out.size() - 1])
	return thin


static func cell(p: Dictionary, at: Vector2) -> Vector2i:
	return Vector2i(floori(at.x / CELL + p.wide * 0.5), floori((at.y - p.top) / CELL))


static func centre(p: Dictionary, c: Vector2i) -> Vector2:
	return Vector2((c.x + 0.5 - p.wide * 0.5) * CELL, p.top + (c.y + 0.5) * CELL)


## Gop cac o cung loai thanh nhung hinh chu nhat to, de ve it khoi.
static func blocks(p: Dictionary, code: int) -> Array[Rect2]:
	var g: PackedByteArray = p.grid
	var w: int = p.wide
	var used := {}
	var out: Array[Rect2] = []
	for j: int in int(p.high):
		for i in w:
			if g[j * w + i] != code or used.has(Vector2i(i, j)):
				continue
			var a := i
			while a + 1 < w and g[j * w + a + 1] == code and not used.has(Vector2i(a + 1, j)):
				a += 1
			var b := j
			while b + 1 < p.high:
				var full := true
				for k in range(i, a + 1):
					if g[(b + 1) * w + k] != code or used.has(Vector2i(k, b + 1)):
						full = false
				if not full:
					break
				b += 1
			for y in range(j, b + 1):
				for x in range(i, a + 1):
					used[Vector2i(x, y)] = true
			out.append(Rect2((i - w * 0.5) * CELL, p.top + j * CELL, (a - i + 1) * CELL, (b - j + 1) * CELL))
	return out
