extends RefCounted
## Chien dich Bua Xich: 30 man, xuong, bon loai bua, vo tan. Tien trinh nam trong Progress.war.
## Khong dat class_name de goi cap nhat chay duoc tren APK dang cai.

const Crew := preload("res://game/flail/crew.gd")
const Maps := preload("res://game/flail/maps.gd")
const COUNT := 30
const HARD := {"tough": 1.6, "pace": 1.18, "crowd": 1.4}      ## che do Kho: linh trau, nhanh va dong hon chung nay lan (trum thi khong them)
const ENDLESS_FROM := 5                  ## qua man nay thi mo vo tan
const BOSSES := ["captain", "bronze", "warden", "shatter", "overseer", "fortress"]
## Sau vung dat, moi vung nam man. `like`: man lay lam san cho vo tan.
const REGIONS := [
	{"name": "Sân Cổng", "text": "Sân đá có tường, học quay búa", "bg": "bg_chapter_1", "like": 2, "tone": Color(0.55, 0.78, 0.42)},
	{"name": "Cầu Vực", "text": "Không tay vịn: hất địch xuống vực", "bg": "bg_chapter_2", "like": 7, "tone": Color(0.45, 0.66, 0.92)},
	{"name": "Đèo Băng", "text": "Sàn trơn, cột băng làm đông cả đám", "bg": "bg_region_ice", "like": 11, "tone": Color(0.60, 0.92, 1.0)},
	{"name": "Mỏ Pha Lê", "text": "Nấm nảy như bi, pha lê nổ dây chuyền", "bg": "bg_region_crystal", "like": 18, "tone": Color(0.78, 0.52, 1.0)},
	{"name": "Xưởng Máy", "text": "Băng chuyền, máy dập, lưỡi cưa", "bg": "bg_chapter_3", "like": 22, "tone": Color(1.0, 0.72, 0.28)},
	{"name": "Lòng Lò", "text": "Hồ dung nham và trùm cuối", "bg": "bg_region_lava", "like": 26, "tone": Color(1.0, 0.42, 0.22)},
]
## Kieu nhiem vu: [ten, viec phai lam]
const MISSIONS := {
	"wipe": ["Quét sạch", "Hạ hết từng đợt lính"],
	"march": ["Mở đường", "Thắp đài lửa để mở cổng, đi tới cổng lớn"],
	"keys": ["Tìm chìa", "Lấy đủ mảnh chìa rồi thoát qua cổng lớn"],
	"core": ["Bảo vệ", "Đừng để lính đập hỏng"],
	"camps": ["Phá trại", "Đập nát mọi lều trại"],
	"fall": ["Hất xuống vực", "Hất đủ số lính rơi khỏi sàn"],
	"cart": ["Hộ tống", "Đưa xe tới tận cổng"],
	"survive": ["Cầm cự", "Sống tới khi hết giờ"],
	"line": ["Chặn đường", "Không để lính chạy lọt vạch đỏ"],
	"boss": ["Đấu trùm", "Hạ trùm của vùng"],
}
const UPGRADES := {
	"power": {"name": "Búa nặng", "text": "+8 sức đập mỗi cấp", "icon": "gear", "prices": [120, 200, 320, 480, 700]},
	"len":   {"name": "Xích dài", "text": "+5 tầm xích mỗi cấp", "icon": "chain", "prices": [120, 220, 360, 540]},
	"heart": {"name": "Áo giáp da", "text": "+100 máu mỗi cấp", "icon": "gate", "prices": [200, 450, 800]},
	"fury":  {"name": "Tay nóng", "text": "+12 tốc độ nộ mỗi cấp", "icon": "brake", "prices": [120, 220, 360, 540]},
	"start": {"name": "Túi đồ nghề", "text": "Vào trận có sẵn thẻ nâng cấp", "icon": "blueprint", "prices": [400, 900]},
}
## head: co dau bua; power: suc; loss: hao da; fast: toc do toi da; keep: mat da moi cu dap; crack: de vo giap; burn: no lan
const LIFE := 400                        ## mau goc cua moi nguoi, chua tinh nhan vat va xuong
const WEAPONS := {
	"hammer":  {"name": "Búa đối trọng", "text": "Cân bằng, dễ dùng", "from": 0},
	"mace":    {"name": "Chùy đội trưởng", "text": "Nhỏ mà nhanh, phá giáp dễ", "from": 5, "head": 0.86, "fast": 1.16, "power": 0.98, "crack": 5.0},
	"gear":    {"name": "Bánh răng tời", "text": "To bản, đập không mất đà", "from": 15, "head": 1.26, "fast": 0.94, "power": 0.92, "keep": 0.35},
	"furnace": {"name": "Lò than", "text": "Đập mạnh là nổ lửa", "from": 25, "head": 1.05, "fast": 0.97, "power": 0.95, "burn": 20.0},
	"star":    {"name": "Chùy sao băng", "text": "Cứ 5 cú đập mạnh, một sao rơi nổ tung", "from": 20, "head": 1.05, "fast": 1.05, "power": 0.96, "star": 5},
	"drum":    {"name": "Trống đồng", "text": "Mỗi cú đập mạnh dội sóng đẩy lùi cả đám", "from": 0, "stars": 40, "head": 1.16, "fast": 0.95, "power": 1.0, "drum": 1},
	"dragon":  {"name": "Đầu rồng", "text": "Đập mạnh là rồng phun lửa tới trước", "from": 0, "gems": 380, "head": 1.10, "power": 1.04, "flame": 1},
	"anchor":  {"name": "Neo bão", "text": "Nặng và to, đập xuống là hút lính lại gần", "from": 0, "cups": 700, "head": 1.28, "fast": 0.90, "power": 1.18, "hook": 1},
}


static func base() -> Dictionary:
	return GameData._read("res://data/flail.json")


static func levels() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/flail_levels.json"))


static func story() -> Dictionary:
	return GameData._read("res://data/flail_story.json")


## "foot 6 .3 0 top,runner 8 .2 5 any" -> cac nhom linh
static func groups(text: String) -> Array:
	var out := []
	for g in text.split(","):
		var a := g.split(" ")
		out.append({"type": a[0], "n": int(a[1]), "gap": float(a[2]), "t": float(a[3]), "side": a[4]})
	return out


## Che do Kho cua mot vung mo khi da ha trum vung do.
static func hard_open(r: int) -> bool:
	return Progress.war_stars(r * 5 + 5) > 0


## Du lieu day du mot man cho flail_sim.
static func level(n: int, hard := false) -> Dictionary:
	var d := base()
	var l: Dictionary = levels()[n - 1]
	d.merge(l, true)
	var w := []
	for i in l.waves.size():
		w.append({"groups": groups(l.waves[i]), "barrels": l.barrels[i], "camps": l.camps[i] if l.has("camps") else []})
	d.waves = w
	d.id = n
	d.bold = clampf((n - 1) / 14.0, 0.0, 1.0) * (0.5 if l.mission.type == "boss" else 1.0) if not hard else 1.0      # man trum da co trum lo roi
	if l.mission.type not in ["boss", "core"] and n > 3:      # cang ve sau linh cang dong
		crowd(d, 1.0 + minf(0.25, 0.02 * (n - 3)))
	if hard:
		d.tough = float(d.tough) * HARD.tough
		d.pace = float(d.pace) * HARD.pace
		crowd(d, HARD.crowd)
	return d


## Them linh cho moi nhom, tru trum.
static func crowd(d: Dictionary, times: float) -> void:
	for wave: Dictionary in d.waves:
		for g: Dictionary in wave.groups:
			if g.type not in BOSSES:
				g.n = ceili(int(g.n) * times)


static func region(n: int) -> int:
	return clampi((n - 1) / 5, 0, REGIONS.size() - 1)


## Kieu nhiem vu de hien cho nguoi choi (man trum tinh la dau trum).
static func mission(n: int) -> String:
	return "boss" if n % 5 == 0 else String(levels()[n - 1].get("mission", {"type": "wipe"}).type)


## Cac loai linh va trum co trong man, theo thu tu gap.
static func cast(n: int) -> Array[String]:
	var out: Array[String] = []
	for w: String in levels()[n - 1].waves:
		for g: Dictionary in groups(w):
			if g.type not in out:
				out.append(g.type)
	for id: String in levels()[n - 1].get("mission", {}).get("call", []):
		if id not in out:
			out.append(id)
	return out


static func endless() -> Dictionary:
	var d := base()
	d.id = 0
	d.endless = _endless_wave
	d.waves = [_endless_wave(0)]
	var day := int(Time.get_unix_time_from_system() / 86400.0)
	d.lands = func(i: int) -> Dictionary:      # moi ngay bat dau o mot vung khac, qua moi trum lai sang vung ke
		var r := (day + i) % REGIONS.size()
		var l: Dictionary = levels()[REGIONS[r].like - 1]
		return {"land": l.get("land", {}), "traps": l.get("traps", []), "region": r, "yard": Maps.ARENA[r]}
	var first: Dictionary = d.lands.call(0)
	d.land = first.land
	d.traps = first.traps
	d.region = first.region
	d.yard = first.yard
	return d


## Dot thu i (tu 0) cua vo tan: dong dan, cu nam dot mot trum.
static func _endless_wave(i: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(i * 97 + int(Time.get_unix_time_from_system() / 86400.0))      # moi ngay mot thu tu khac
	var out := []
	var room := 14.0 + minf(i, 24.0) * 2.6
	if i % 5 == 4:
		out.append({"type": BOSSES[(i / 5) % BOSSES.size()], "n": 1, "gap": 1.0, "t": 0.0, "side": "top"})
		room *= 0.5
	var kinds := [["foot", 1.0, 0], ["runner", 0.9, 1], ["armored", 2.6, 2], ["siege", 9.0, 3], ["support", 5.0, 4], ["breaker", 2.0, 6], ["slinger", 2.4, 3], ["lancer", 5.0, 5], ["bomber", 2.2, 8], ["stoker", 4.0, 10]]
	kinds = kinds.filter(func(k: Array) -> bool: return i >= k[2])
	var t := 0.0
	while room > 1.0:
		var k: Array = kinds[rng.randi() % kinds.size()] if out.size() % 2 else kinds[rng.randi() % mini(2, kinds.size())]
		var n := clampi(int(rng.randf_range(7.0, 14.0) / k[1]), 1, 16)
		out.append({"type": k[0], "n": n, "gap": 0.13 if k[1] < 1.5 else 0.35 if k[1] < 4.0 else 1.4, "t": t, "side": ["any", "any", "top", "left", "right"][rng.randi() % 5]})
		room -= n * float(k[1])
		t += rng.randf_range(2.0, 4.0)
	return {"groups": out, "barrels": 2}


# --- xuong
static func price(id: String, have: int) -> int:
	var p: Array = UPGRADES[id].prices
	return p[have] if have < p.size() else -1


static func owned(id: String) -> bool:
	var w: Dictionary = WEAPONS[id]
	if w.has("stars"):
		return Progress.war_total() >= int(w.stars)
	if w.has("gems"):
		return id in Progress.war.get("arms", [])
	if w.has("cups"):
		return int((Progress.war.get("duel", {}) as Dictionary).get("top", 0)) >= int(w.cups)
	return w.from == 0 or Progress.war_stars(w.from) > 0


## Cach mo khoa mot loai bua, viet ngan.
static func how(id: String) -> String:
	var w: Dictionary = WEAPONS[id]
	return "%d sao" % w.stars if w.has("stars") else "%d Pha Lê" % w.gems if w.has("gems") else "%d điểm" % w.cups if w.has("cups") else "Qua màn %d" % w.from


## Do An mang vao tran.
static func kit() -> Dictionary:
	var up: Dictionary = Progress.war.up
	var w: Dictionary = WEAPONS[weapon()]
	var k := w.duplicate()
	k.power = float(w.get("power", 1.0)) * (1.0 + 0.08 * int(up.get("power", 0)))
	k.len = 1.0 + 0.05 * int(up.get("len", 0))
	k.life = 100 * int(up.get("heart", 0))
	k.fury = 1.0 + 0.12 * int(up.get("fury", 0))
	var bag := ["area", "ready", "cool", "chain", "damage"]
	bag.shuffle()
	k.cards = bag.slice(0, int(up.get("start", 0)))
	Crew.equip(k, weapon())
	return k


static func weapon() -> String:
	var id: String = Progress.war.get("weapon", "hammer")
	return id if WEAPONS.has(id) and owned(id) else "hammer"


## Lan dau: 100 + 25 moi sao them (+6 moi man). Choi lai: 25 + 25 moi sao moi.
static func reward(n: int, had: int, got: int, hard := false) -> int:
	if got <= 0:
		return 0
	if hard:                             # Kho tra gap ruoi
		return reward(n, had, got) * 3 / 2
	return 100 + 6 * (n - 1) + 25 * (got - 1) if had == 0 else 25 + 25 * maxi(0, got - had)


## Sao phu cua man: [da dat chua, chu hien]
static func goal(sim: RefCounted) -> Array:
	var g: Dictionary = sim.data.goal
	var v := int(g.value)
	match String(g.type):
		"combo": return [sim.best_combo >= v, "%s (cao nhất %d)" % [g.text, sim.best_combo]]
		"time": return [sim.tick / 60 <= v, "%s (%d giây)" % [g.text, sim.tick / 60]]
		"core":
			if sim.ward() == null:
				return [false, g.text]
			return [sim.ward().hp * 100.0 >= sim.ward().max_hp * v, "%s (còn %d / %d)" % [g.text, maxi(0, ceili(sim.ward().hp)), roundi(sim.ward().max_hp)]]
		"leak": return [sim.leaked <= v, "%s (lọt %d)" % [g.text, sim.leaked]]
		"hurt": return [sim.hurts <= v, "%s (trúng %d)" % [g.text, sim.hurts]]
	var n := int(sim.tally.get(g.type, 0))
	return [n >= v, "%s (được %d)" % [g.text, n]]


## Con tu chung nay mau tro len thi duoc sao thu hai.
static func strong(full: int) -> int:
	return full * 3 / 5 / 10 * 10


static func stars(sim: RefCounted) -> int:
	return 0 if not sim.won() else 1 + int(sim.life >= strong(sim.life_max)) + int(goal(sim)[0])
