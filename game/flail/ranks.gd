extends RefCounted
## Dau truong va bang xep hang. Doi thu va nguoi tren bang deu do may tao ra, khong co mang.
## Khong dat class_name de goi cap nhat chay duoc tren APK dang cai.

const Meta := preload("res://game/flail/meta.gd")
const Campaign := preload("res://game/flail/campaign.gd")
const Crew := preload("res://game/flail/crew.gd")

const FROM := 3                          ## qua man nay thi mo
## Hang: [ten, tu bao nhieu cup, mau, Pha Le thuong khi len hang]
const Me := preload("res://game/flail/me.gd")
const RANKS := [
	["Đồng", 0, Color(0.80, 0.50, 0.32), 0],
	["Bạc", 300, Color(0.72, 0.74, 0.86), 20],
	["Vàng", 700, Color(1.0, 0.76, 0.24), 30],
	["Bạch Kim", 1200, Color(0.36, 0.86, 0.80), 45],
	["Kim Cương", 1800, Color(0.42, 0.62, 1.0), 60],
	["Huyền Thoại", 2600, Color(1.0, 0.40, 0.46), 100],
]
const YARDS := ["oval", "keep", "horn", "nest", "cliff"]
## Biet danh cua may: ngan (toi da 14 ky tu nhu ten nguoi choi), kieu nguoi choi game hay dat. Ten la-tin thi viet lien duoi, ten Viet thi cach ra.
const VIET := ["Hắc Long", "Bạch Hổ", "Sói Xám", "Bão Đêm", "Tia Chớp", "Lãng Khách", "Ưng Đen", "Hỏa Phụng", "Thiên Lang", "Vô Ảnh", "Phong Vân", "Lửa Xanh", "Gió Đông", "Nhật Thực", "Ngân Hà", "Thép Lạnh", "Kiếm Khách", "Sao Khuya", "Mưa Đêm", "Đá Tảng", "Bóng Trăng", "Cuồng Phong", "Hàn Băng", "Lôi Vũ", "Sa Mạc", "Rồng Lửa", "Tuyết Sơn", "Độc Hành"]
const LATIN := ["Kuro", "Shiro", "Nova", "Zeno", "Kaito", "Axel", "Onyx", "Rex", "Drake", "Ryu", "Orion", "Vega", "Zephyr", "Hunter", "Shadow", "Raven", "Titan", "Storm", "Falcon", "Neo"]
const MARKS := ["VN", "99", "07", "2k", "TV", "11", "98", "24", "Z", "X"]


## So dau truong cua nguoi choi.
static func book() -> Dictionary:
	var d: Dictionary = Meta.w().duel
	for k: String in ["cups", "top", "won", "lost", "run", "bad", "paid"]:
		if not d.has(k):
			d[k] = 0
	return d


static func open() -> bool:
	return Progress.war_stars(FROM) > 0


static func cups() -> int:
	return int(book().cups)


static func of(n: int) -> int:
	var r := 0
	for i in RANKS.size():
		if n >= RANKS[i][1]:
			r = i
	return r


## 0..1: da di duoc bao nhieu toi hang ke; hang cuoi thi day.
static func toward(n: int) -> float:
	var r := of(n)
	return 1.0 if r == RANKS.size() - 1 else float(n - RANKS[r][1]) / (RANKS[r + 1][1] - RANKS[r][1])


static func nick(rng: RandomNumberGenerator) -> String:
	var viet := rng.randf() < 0.6
	var name_of: String = VIET[rng.randi() % VIET.size()] if viet else LATIN[rng.randi() % LATIN.size()]
	var mark: String = MARKS[rng.randi() % MARKS.size()]
	if rng.randf() < (0.62 if viet else 0.35):
		return name_of
	return name_of + (" " if viet else "") + mark


## Doi thu vua suc: cup gan bang minh, thua lien thi de hon mot chut.
static func foe(seed_by := -1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	if seed_by >= 0:
		rng.seed = seed_by
	else:
		rng.randomize()
	var d := book()
	var n := maxi(0, int(d.cups) + rng.randi_range(-45, 55))
	var strong := clampf(int(d.cups) / 2400.0, 0.0, 1.0)
	var skill := clampf(0.16 + 0.80 * strong + rng.randf_range(-0.05, 0.07) - 0.10 * mini(3, int(d.bad)), 0.05, 1.0)
	var folk := ["an", "linh", "thiet", "loi", "da"]
	var arms := ["hammer", "mace", "gear", "furnace", "star", "drum", "dragon", "anchor"]
	var who: String = folk[rng.randi() % (3 if strong < 0.12 else 5)]
	var arm: String = arms[rng.randi() % (3 if strong < 0.12 else 8)]
	var wear := ""
	var closet := Crew.OUTFITS.keys().filter(func(id: String) -> bool: return Crew.fits(who, id))
	if not closet.is_empty() and rng.randf() < 0.5:
		wear = closet[rng.randi() % closet.size()]
	if who == Crew.hero() and wear == Crew.outfit():      # hai nguoi giong het nhau thi kho nhin: doi do, khong co do thi doi nguoi
		var spare := closet.filter(func(id: String) -> bool: return id != "" and id != wear)
		if spare.is_empty():
			who = folk[(folk.find(who) + 1) % 3]
			wear = ""
		else:
			wear = spare[rng.randi() % spare.size()]
	return {"name": nick(rng), "cups": n, "hero": who, "outfit": wear, "arm": arm, "skill": skill, "strong": strong, "yard": YARDS[rng.randi() % YARDS.size()], "region": rng.randi() % 6}


## Do cua doi thu: suc bua bam theo suc cua nguoi choi, de ren manh thi van co loi nhung khong de nhu an.
static func kit_of(f: Dictionary, mine: Dictionary) -> Dictionary:
	var k: Dictionary = Campaign.WEAPONS[f.arm].duplicate()
	var more := Crew.extra(f.hero, k, 0, {}, false)
	var own: Dictionary = mine.get("more", {})
	for id: String in ["life", "power", "spin", "run"]:
		more[id] += roundi(0.75 * float(own.get(id, 0)))
	Crew.fill(k, f.hero, more)
	k.power *= lerpf(0.62, 1.0, f.skill)
	k.cards = []
	return k


## Ghi ket qua, tra ve {cups, iron, gems, core, up}: up la hang moi (hoac -1).
static func finish(won: bool, f: Dictionary) -> Dictionary:
	var d := book()
	var gap := clampi((int(f.cups) - int(d.cups)) / 12, -5, 6)
	var out := {"cups": 30 + gap if won else -mini(int(d.cups), (16 - gap) if int(d.cups) >= 120 else 5), "iron": 45 + 12 * of(d.cups) if won else 15, "gems": 0, "core": 0, "up": -1}
	d.cups = int(d.cups) + out.cups
	d.top = maxi(int(d.top), int(d.cups))
	d.won = int(d.won) + int(won)
	d.lost = int(d.lost) + int(not won)
	d.run = int(d.run) + 1 if won else 0
	d.bad = 0 if won else int(d.bad) + 1
	var t := Meta.day()
	t.n.duel = int(t.n.get("duel", 0)) + int(won)
	Meta.w().stats.duel = int(Meta.w().stats.get("duel", 0)) + int(won)
	if won and int(t.n.duel) <= 3:       # ba tran thang dau trong ngay co them Pha Le
		out.gems += 4
	if won and int(d.run) % 5 == 0:
		out.core += 1
	var r := of(d.cups)
	if r > int(d.paid):
		d.paid = r
		out.up = r
		out.gems += int(RANKS[r][3])
	Meta.give({"iron": out.iron, "gems": out.gems, "core": out.core})
	return out


## Giu diem sau tran thua: tra lai dung so vua mat.
static func give_back(n: int) -> void:
	book().cups = cups() + maxi(0, n)
	Progress.save()


## Bang xep hang: 99 nguoi may tao, moi ngay nhich len mot chut, cong them ban. kind: cups / endless / stars.
static func board(kind: String) -> Array:
	var mine: int = {"cups": cups(), "endless": int(Progress.war.best), "stars": Progress.war_total() + Progress.war_total(true)}[kind]
	var top: float = {"cups": 3480.0, "endless": 61.0, "stars": 180.0}[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("chainfall")
	var out := []
	var used := {}
	var faces := ["loi", "aodai", "an", "da", "linh_frost", "thiet", "an_forest", "linh", "dongson", "an_night", "linh_night", "an_frost"]
	for i in 99:
		var name_of := nick(rng)
		while used.has(name_of):
			name_of = nick(rng)
		used[name_of] = true
		var pic: String = faces[i % faces.size()] if i < 24 else faces[rng.randi() % faces.size()]
		var k := fposmod(rng.randf() + 0.13 * {"cups": 0, "endless": 1, "stars": 2}[kind] * (i % 7), 1.0)
		var drift := sin((Meta.today() + i * 3) * 0.7) * 0.015
		var v := roundi(top * clampf(pow(1.0 - (i + k) / 100.0, 1.7) + drift, 0.005, 1.0))
		out.append({"name": name_of, "pic": "hero/" + pic, "hero": "an", "value": v, "me": false})
	out.append({"name": Me.title(), "pic": Me.pic(), "hero": Crew.hero(), "value": mine, "me": true})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.value > b.value or a.value == b.value and a.me and not b.me)
	for i in out.size():
		out[i].place = i + 1
	return out


static func place(kind: String) -> int:
	return board(kind).filter(func(p: Dictionary) -> bool: return p.me)[0].place
