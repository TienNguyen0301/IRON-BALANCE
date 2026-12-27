extends RefCounted
## Dau truong va bang xep hang. Doi thu va nguoi tren bang deu do may tao ra, khong co mang.
## Khong dat class_name de goi cap nhat chay duoc tren APK dang cai.

const Meta := preload("res://game/flail/meta.gd")
const Campaign := preload("res://game/flail/campaign.gd")
const Crew := preload("res://game/flail/crew.gd")

const FROM := 3                          ## qua man nay thi mo
## Hang: [ten, tu bao nhieu cup, mau, Pha Le thuong khi len hang]
const RANKS := [
	["Đồng", 0, Color(0.80, 0.50, 0.32), 0],
	["Bạc", 300, Color(0.72, 0.74, 0.86), 20],
	["Vàng", 700, Color(1.0, 0.76, 0.24), 30],
	["Bạch Kim", 1200, Color(0.36, 0.86, 0.80), 45],
	["Kim Cương", 1800, Color(0.42, 0.62, 1.0), 60],
	["Huyền Thoại", 2600, Color(1.0, 0.40, 0.46), 100],
]
const YARDS := ["oval", "keep", "horn", "nest", "cliff"]
const HEAD := ["Mèo", "Cọp", "Trâu", "Rồng", "Gấu", "Cú", "Ếch", "Vịt", "Sói", "Nghé", "Cua", "Bọ", "Rùa", "Chuột", "Khỉ", "Ong", "Tôm", "Gà", "Cáo", "Ốc"]
const TAIL := ["Lì Đòn", "Xoay Tròn", "Ngủ Gật", "Đại Ca", "Tí Hon", "Mê Búa", "Phá Làng", "Hay Quên", "Bất Bại", "Không Phanh", "Ăn Vụng", "Thần Tốc", "Thép Gai", "Lửa Rơm", "Gió Bấc"]
const SPLITS := ["", "", "", " 88", " 2k", " Pro", "_x", " 07", " VN"]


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
	return HEAD[rng.randi() % HEAD.size()] + " " + TAIL[rng.randi() % TAIL.size()] + SPLITS[rng.randi() % SPLITS.size()]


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
	return {"name": nick(rng), "cups": n, "hero": who, "outfit": wear, "arm": arm, "skill": skill, "strong": strong, "yard": YARDS[rng.randi() % YARDS.size()], "region": rng.randi() % 6}


## Do cua doi thu: suc bua bam theo suc cua nguoi choi, de ren manh thi van co loi nhung khong de nhu an.
static func kit_of(f: Dictionary, mine: Dictionary) -> Dictionary:
	var arm: Dictionary = Campaign.WEAPONS[f.arm]
	var k := arm.duplicate()
	var base: float = float(mine.get("power", 1.0)) / float(Campaign.WEAPONS[Campaign.weapon()].get("power", 1.0))
	k.power = float(arm.get("power", 1.0)) * lerpf(1.0, base, 0.75) * lerpf(0.62, 1.0, f.skill)
	k.life = roundi(float(mine.get("life", 0)) * 0.8)
	k.cards = []
	k.hero = f.hero
	for id: String in Crew.HEROES[f.hero].kit:
		Crew._add(k, id, Crew.HEROES[f.hero].kit[id])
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


## Bang xep hang: 99 nguoi may tao, moi ngay nhich len mot chut, cong them ban. kind: cups / endless / stars.
static func board(kind: String) -> Array:
	var mine: int = {"cups": cups(), "endless": int(Progress.war.best), "stars": Progress.war_total() + Progress.war_total(true)}[kind]
	var top: float = {"cups": 3480.0, "endless": 61.0, "stars": 180.0}[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("chainfall")
	var out := []
	for i in 99:
		var name_of := nick(rng)
		var who: String = Crew.HEROES.keys()[rng.randi() % 5]
		var k := fposmod(rng.randf() + 0.13 * {"cups": 0, "endless": 1, "stars": 2}[kind] * (i % 7), 1.0)
		var drift := sin((Meta.today() + i * 3) * 0.7) * 0.015
		var v := roundi(top * clampf(pow(1.0 - (i + k) / 100.0, 1.7) + drift, 0.005, 1.0))
		out.append({"name": name_of, "hero": who, "value": v, "me": false})
	out.append({"name": "Bạn", "hero": Crew.hero(), "value": mine, "me": true})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.value > b.value or a.value == b.value and a.me and not b.me)
	for i in out.size():
		out[i].place = i + 1
	return out


static func place(kind: String) -> int:
	return board(kind).filter(func(p: Dictionary) -> bool: return p.me)[0].place
