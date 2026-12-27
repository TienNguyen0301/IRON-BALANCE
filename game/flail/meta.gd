extends RefCounted
## Moi thu ngoai tran: di vat, nhiem vu ngay, thanh tich, cho, lo trinh thuong. Cac goi mua bang tien that nam o shop.gd.
## Tien trinh nam trong Progress.war. Khong dat class_name de goi cap nhat chay duoc tren APK dang cai.

const Campaign := preload("res://game/flail/campaign.gd")
const Crew := preload("res://game/flail/crew.gd")

const FRESH := {"gems": 0, "xp": 0, "worn": [], "skins": [], "skin": "", "bag": {}, "stats": {}, "claimed": [], "day": {},
	"hard": {}, "hero": "an", "heroes": [], "outfit": "", "outfits": [], "forge": {}, "orders": [], "card": {}, "cap": 0, "dry": 0, "skills": {}, "skill_xp": {}, "hunt": {}, "duel": {}, "arms": [], "me": {}, "ads": {}}

## Di vat: [ten, tac dung, vung, cach lay]. boss = ha trum cua vung, stars = du 15 sao cua vung.
const RELICS := {
	"boots":   ["Giày Đinh", "Đứng vững trên băng, gió và băng chuyền", 0, "boss"],
	"stone":   ["Bùa Đá", "Chặn đòn đầu tiên mỗi trận", 0, "stars"],
	"flint":   ["Đá Lửa", "Mọi vụ nổ lan rộng hơn", 1, "boss"],
	"feather": ["Lông Quạ", "Lính văng xa hơn", 1, "stars"],
	"magnet":  ["Nam Châm", "Hút đồ từ xa, mỗi thỏi thêm 2 Sắt", 2, "boss"],
	"cold":    ["Mảnh Băng", "Đập mạnh làm lính đóng băng", 2, "stars"],
	"spring":  ["Dây Cót", "Vào trận có sẵn nửa vạch Nộ", 3, "boss"],
	"dust":    ["Bụi Pha Lê", "Hạ liên tiếp 10 lính thì búa phát nổ", 3, "stars"],
	"lava":    ["Cầu Lửa", "Trúng đòn thì nổ tung quanh mình", 4, "boss"],
	"oil":     ["Bình Dầu", "+6 Tốc quay", 4, "stars"],
	"fang":    ["Nanh Thú", "+10 Sức đập khi đánh trùm", 5, "boss"],
	"badge":   ["Huy Hiệu", "Lò và xe chịu đòn tốt hơn", 5, "stars"],
}
## Do dung mot lan, chon truoc khi vao tran.
const GOODS := {
	"potion": ["Thuốc Hồi Sinh", "Gục thì đứng dậy với 200 máu", "relic/potion", 80],
	"keg":    ["Thùng Nổ", "Mỗi đợt thêm 2 thùng nổ trên sân", "relic/keg", 60],
	"cards":  ["Túi Thẻ", "Vào trận có sẵn 1 thẻ nâng cấp", "up/cards", 50],
}
## Vet bua: [ten, mau luc cham, mau luc nong, gia pha le (0 = lay o lo trinh)]
const SKINS := {
	"":      ["Vệt Than Đỏ", Color(0.45, 0.70, 0.85), Color(1.0, 0.42, 0.08), 0, ""],
	"fire":  ["Vệt Rồng Lửa", Color(1.0, 0.62, 0.15), Color(1.0, 0.16, 0.04), 80, "relic/trail_fire"],
	"frost": ["Vệt Băng Giá", Color(0.30, 0.62, 1.0), Color(0.55, 0.96, 1.0), 0, "relic/trail_frost"],
	"storm": ["Vệt Sấm Tím", Color(0.40, 0.25, 1.0), Color(0.86, 0.36, 1.0), 150, "relic/trail_storm"],
	"gold":  ["Vệt Hoàng Kim", Color(0.85, 0.60, 0.20), Color(1.0, 0.86, 0.35), 0, "relic/trail_gold"],
}
## Nhiem vu ngay: ma -> [chu, so do, can bao nhieu, mo tu man]
const QUESTS := {
	"kills": ["Hạ 120 lính", "kills", 120, 1],
	"play": ["Đánh 4 trận", "play", 4, 1],
	"won": ["Thắng 3 màn", "won", 3, 1],
	"combo": ["Hạ liên tiếp 20 lính", "combo", 20, 1],
	"slam": ["Hạ 20 lính bằng Nộ", "slam", 20, 1],
	"bowl": ["Hạ 30 lính do va vào nhau", "bowl", 30, 2],
	"blast": ["Hạ 25 lính bằng vụ nổ", "blast", 25, 3],
	"boss": ["Hạ 1 trùm", "boss", 1, 5],
	"fall": ["Hất 30 lính xuống vực", "fall", 30, 7],
	"freeze": ["Đóng băng 15 lính", "freeze", 15, 12],
	"waves": ["Vượt 9 đợt lính", "waves", 9, 2],
	"duel": ["Thắng 2 trận Đấu hạng", "duel", 2, 4],
}
const QUEST_PAY := {"iron": 40, "gems": 4, "xp": 40}
const QUEST_ALL := {"gems": 8, "keg": 1, "core": 1}
## Thanh tich ca doi: ma -> [ten, chu, cac moc]
const FEATS := {
	"kills": ["Quét Sân", "Hạ %d lính", [200, 1000, 4000, 12000]],
	"blast": ["Bậc Thầy Nổ", "Hạ %d lính bằng vụ nổ", [50, 300, 1500]],
	"fall": ["Đáy Vực", "Hất %d lính xuống vực", [40, 250, 1000]],
	"bowl": ["Dây Chuyền", "Hạ %d lính do va vào nhau", [60, 400, 2000]],
	"slam": ["Cuồng Nộ", "Hạ %d lính bằng Nộ", [40, 250, 1000]],
	"combo": ["Chuỗi Hạ", "Hạ liên tiếp %d lính", [20, 45, 90]],
	"boss": ["Thợ Săn Trùm", "Hạ %d trùm", [3, 12, 40]],
	"stars": ["Ngôi Sao", "Đạt %d sao", [15, 45, 90]],
	"best": ["Bền Bỉ", "Tới đợt %d ở Vô tận", [5, 12, 25]],
	"daily": ["Chinh Phục", "Thắng %d thử thách ngày", [3, 15, 50]],
	"hunt": ["Diệt Trùm", "Hạ %d trùm trong một lượt Săn trùm", [3, 6]],
	"duel": ["Đấu Sĩ", "Thắng %d trận Đấu hạng", [3, 25, 100]],
	"relics": ["Nhà Sưu Tầm", "Có %d di vật", [2, 6, 12]],
}
const FEAT_GEMS := [10, 20, 35, 60]
## Lo trinh thuong: 30 bac, het thi moi bac sau tra deu.
const ROAD := [
	{"iron": 60}, {"potion": 1}, {"gems": 8}, {"iron": 90}, {"keg": 2, "gems": 5},
	{"iron": 100}, {"cards": 2}, {"gems": 10}, {"iron": 120}, {"skin": "frost"},
	{"iron": 130}, {"potion": 2}, {"gems": 12}, {"keg": 3}, {"iron": 200, "gems": 10},
	{"iron": 150}, {"cards": 3}, {"gems": 14}, {"iron": 180}, {"potion": 3, "gems": 15},
	{"iron": 200}, {"keg": 4}, {"gems": 16}, {"iron": 220}, {"iron": 300, "gems": 20},
	{"cards": 4}, {"gems": 18}, {"iron": 260}, {"potion": 4}, {"skin": "gold"},
]
const ROAD_MORE := {"iron": 80, "gems": 6}
## Hang vang cua lo trinh, mo khi mua Lo trinh vang: cong lai 900 Pha Le, 24 Loi ren va do nang cap.
const GOLD := [
	{"gems": 40}, {"core": 2}, {"gems": 25}, {"potion": 2}, {"gems": 40}, {"iron": 150}, {"gems": 25}, {"core": 3}, {"gems": 25}, {"gems": 60},
	{"iron": 200}, {"gems": 25}, {"core": 3}, {"keg": 3}, {"gems": 60}, {"iron": 250}, {"gems": 30}, {"core": 4}, {"gems": 30}, {"gems": 80},
	{"cards": 3}, {"gems": 40}, {"core": 5}, {"iron": 400}, {"gems": 100}, {"gems": 50}, {"potion": 4}, {"core": 7}, {"gems": 70}, {"gems": 200, "iron": 600},
]
const RISE_COST := 15                    ## Pha Le de danh tiep sau khi thua, moi tran mot lan
const CORE_PACK := [3, 24]               ## mua Loi ren: may cai, bao nhieu Pha Le
const DRY := 6                           ## ruong vang thu may thi chac chan co vet bua
const CHESTS := {
	"chest": ["Rương Gỗ", "2 món đồ ngẫu nhiên", "iron", 80],
	"chest_gold": ["Rương Vàng", "250 Sắt, 4 món đồ, 1 Lõi, có thể ra vệt búa", "gems", 45],
}
## Hang trong ngay: [cho gi, tra bang gi, gia]
const OFFERS := [
	[{"potion": 1}, "iron", 50], [{"keg": 1}, "iron", 35], [{"cards": 1}, "iron", 30], [{"potion": 2, "keg": 1}, "gems", 9],
	[{"iron": 200}, "gems", 12], [{"gems": 8}, "iron", 140], [{"cards": 3}, "gems", 8], [{"keg": 3}, "iron", 110],
	[{"core": 1}, "iron", 160], [{"core": 2}, "gems", 13],
]
## Doi Sat moi ngay, lan sau dat hon lan truoc: [duoc bao nhieu, gia Sat]. Cho tieu Sat lau dai khi xuong da day.
const TRADES := {"core": [[1, 150], [1, 300], [1, 450]], "gems": [[3, 400], [3, 800], [3, 1600]]}
const GIFTS := [{"iron": 40}, {"gems": 4}, {"potion": 1}, {"iron": 40}, {"keg": 1}, {"gems": 4}, {"cards": 1}]
const NAMES := {"iron": "Sắt", "gems": "Pha Lê", "xp": "kinh nghiệm", "core": "Lõi"}


static var carry := {}                   ## vua kiem duoc trong tran, menu mo ra thi cho bay vao thanh


static func w() -> Dictionary:
	for k: String in FRESH:
		if not Progress.war.has(k):
			var v: Variant = FRESH[k]
			Progress.war[k] = v.duplicate(true) if v is Array or v is Dictionary else v
	return Progress.war


static func gems() -> int:
	return int(w().gems)


# --- phat thuong
## Cho do va tra ve chu mo ta. Vet bua da co thi doi ra 40 Pha Le.
static func give(what: Dictionary) -> String:
	var d := w()
	for k: String in what:
		match k:
			"iron": Progress.iron += int(what[k])
			"gems": d.gems = gems() + int(what[k])
			"xp": d.xp = int(d.xp) + int(what[k])
			"skin":
				if what[k] in d.skins:
					d.gems = gems() + 40
				else:
					d.skins.append(what[k])
					d.skin = what[k]
			"outfit":
				if what[k] not in d.outfits:
					d.outfits.append(what[k])
				d.outfit = what[k]
			"hero":
				if what[k] not in d.heroes:
					d.heroes.append(what[k])
				d.hero = what[k]
			"arm":
				if what[k] in d.arms:
					d.gems = gems() + int(Campaign.WEAPONS[what[k]].gems)
				else:
					d.arms.append(what[k])
					d.weapon = what[k]
			_: d.bag[k] = int(d.bag.get(k, 0)) + int(what[k])
	Progress.save()
	return describe(what)


static func describe(what: Dictionary) -> String:
	var out: PackedStringArray = []
	for k: String in what:
		if k in ["skin", "outfit", "hero", "arm"]:
			out.append(label(k, what[k]))
		elif NAMES.has(k):
			out.append("%d %s" % [what[k], NAMES[k]])
		else:
			out.append(("%d " % what[k] if int(what[k]) > 1 else "") + String(GOODS[k][0]))
	return ", ".join(out)


## Ten mot mon qua, vi du "+80 Pha Lê" hay "Áo Bình minh".
static func label(k: String, v: Variant) -> String:
	match k:
		"skin": return SKINS[v][0]
		"outfit": return "Trang phục %s" % Crew.OUTFITS[v][0]
		"hero": return "Nhân vật %s" % Crew.HEROES[v].name
		"arm": return String(Campaign.WEAPONS[v].name)
	return "+%d %s" % [v, NAMES[k] if NAMES.has(k) else GOODS[k][0]]


static func picture(k: String, what: Variant = null) -> String:
	if k == "hero":
		return "hero/" + String(what)
	if k == "outfit" and what != null and what != "":
		return "hero/" + (String(what) if what in ["dongson", "aodai"] else "an_" + String(what))
	if k == "arm":
		return "kit/arm_" + String(what)
	if k == "skin":
		return SKINS[what][4]
	return {"iron": "icon_iron", "gems": "relic/gem", "xp": "arena/xp", "core": "shop/core", "outfit": "shop/bundle"}.get(k, GOODS[k][2] if GOODS.has(k) else "relic/chest")


static func pay(kind: String, price: int) -> bool:
	if kind == "gems":
		if gems() < price:
			return false
		w().gems = gems() - price
	else:
		if Progress.iron < price:
			return false
		Progress.iron -= price
	return true


static func got(id: String) -> bool:
	return id in w().claimed


static func _mark(id: String) -> void:
	w().claimed.append(id)


# --- di vat
static func region_stars(r: int, hard := false) -> int:
	var n := 0
	for i in 5:
		n += Progress.war_stars(r * 5 + i + 1, hard)
	return n


static func has_relic(id: String) -> bool:
	var d: Array = RELICS[id]
	return Progress.war_stars(d[2] * 5 + 5) > 0 if d[3] == "boss" else region_stars(d[2]) >= 15


static func relics() -> Array[String]:
	var out: Array[String] = []
	for id: String in RELICS:
		if has_relic(id):
			out.append(id)
	return out


static func slots() -> int:
	return 1 + int(Progress.war_stars(10) > 0) + int(Progress.war_stars(20) > 0)


static func worn() -> Array:
	var on: Array = w().worn.filter(func(id: Variant) -> bool: return RELICS.has(id) and has_relic(id))
	return on.slice(0, slots())


## Deo hoac thao; het cho thi thay mon deo lau nhat.
static func wear(id: String) -> void:
	if not has_relic(id):
		return
	var on := worn()
	if id in on:
		on.erase(id)
	else:
		if on.size() >= slots():
			on.pop_front()
		on.append(id)
	w().worn = on
	Progress.save()


static func how(id: String) -> String:
	var d: Array = RELICS[id]
	return "Hạ trùm màn %d" % (d[2] * 5 + 5) if d[3] == "boss" else "Đủ 15 sao ở %s (%d/15)" % [Campaign.REGIONS[d[2]].name, region_stars(d[2])]


# --- vet bua
static func tones() -> Array:
	var s: Array = SKINS.get(w().skin, SKINS[""])
	return [s[1], s[2]]


# --- do dung mot lan
static func stock(id: String) -> int:
	return int(w().bag.get(id, 0))


## Dung cac mon da chon, them vao do An mang theo.
static func spend(ids: Array, kit: Dictionary) -> void:
	for id: String in ids:
		if stock(id) <= 0:
			continue
		w().bag[id] = stock(id) - 1
		match id:
			"potion": kit.revive = int(kit.get("revive", 0)) + 1
			"keg": kit.kegs = 2
			"cards":
				var all := ["area", "ready", "cool", "chain", "damage"].filter(func(c: String) -> bool: return c not in kit.cards)
				kit.cards = kit.cards + [all.pick_random()]
	Progress.save()


# --- nhiem vu ngay
## Chi di toi: van dong ho may lui lai thi van la ngay da ghi, khong nhan lai duoc qua. Lech qua BACK ngay thi coi nhu may sai gio, theo lai may.
const BACK := 30


static func today() -> int:
	var now := int(Time.get_unix_time_from_datetime_dict(Time.get_date_dict_from_system()) / 86400)
	var last := int((w().day as Dictionary).get("id", -1))
	return last if last > now and last - now <= BACK else now


## So ngay hom nay; sang ngay moi thi rut ba nhiem vu khac, uu tien viec da mo khoa.
static func day() -> Dictionary:
	var d := w()
	if int(d.day.get("id", -1)) > today():     # may tung chay sai gio: ve dung ngay nhung giu so da nhan
		d.day.id = today()
	elif int(d.day.get("id", -1)) != today():
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(today() * 31 + 5)
		var pool := []
		for id: String in QUESTS:
			if QUESTS[id][3] == 1 or Progress.war_stars(QUESTS[id][3] - 1) > 0:
				pool.append(id)
		var pick := []
		while pick.size() < 3:
			pick.append(pool.pop_at(rng.randi() % pool.size()))
		d.day = {"id": today(), "q": pick, "n": {}, "got": []}
		Progress.save()
	var q: Array = d.day.q
	for i in q.size():                         # goi cap nhat bo hay doi ma nhiem vu: thay bang viec con co that
		if not QUESTS.has(q[i]):
			q[i] = QUESTS.keys().filter(func(id: String) -> bool: return QUESTS[id][3] == 1 and not id in q)[0]
	return d.day


static func quest_have(id: String) -> int:
	return mini(int(day().n.get(QUESTS[id][1], 0)), QUESTS[id][2])


static func quest_done(id: String) -> bool:
	return quest_have(id) >= QUESTS[id][2]


static func quest_claim(id: String) -> bool:
	var t := day()
	if id == "all":
		if "all" in t.got or not t.q.all(func(q: String) -> bool: return q in t.got):
			return false
		t.got.append("all")
		give(QUEST_ALL)
		return true
	if id in t.got or not quest_done(id):
		return false
	t.got.append(id)
	give(QUEST_PAY)
	return true


# --- thanh tich
static func feat_have(id: String) -> int:
	match id:
		"stars": return Progress.war_total()
		"best": return int(Progress.war.best)
		"relics": return relics().size()
		"hunt": return int(w().hunt.get("top", 0))
	return int(w().stats.get(id, 0))


## Moc dang theo: so moc da nhan.
static func feat_step(id: String) -> int:
	var n := 0
	while got("f_%s_%d" % [id, n]):
		n += 1
	return n


static func feat_ready(id: String) -> bool:
	var n := feat_step(id)
	return n < FEATS[id][2].size() and feat_have(id) >= FEATS[id][2][n]


static func feat_claim(id: String) -> bool:
	if not feat_ready(id):
		return false
	var n := feat_step(id)
	_mark("f_%s_%d" % [id, n])
	give({"gems": FEAT_GEMS[n]})
	return true


# --- lo trinh thuong
static func road_cost(step: int) -> int:
	return 50 + 6 * mini(step, 30)


## [so bac da len, kinh nghiem trong bac nay, can bao nhieu]
static func road() -> Array:
	var left := int(w().xp)
	var n := 0
	while left >= road_cost(n):
		left -= road_cost(n)
		n += 1
	return [n, left, road_cost(n)]


static func road_prize(step: int) -> Dictionary:
	return ROAD[step - 1] if step <= ROAD.size() else ROAD_MORE


static func road_claim(step: int) -> bool:
	if got("r%d" % step) or step > road()[0]:
		return false
	_mark("r%d" % step)
	give(road_prize(step))
	return true


static func road_ready() -> int:
	var n := 0
	for i in range(1, road()[0] + 1):
		n += int(not got("r%d" % i)) + int(gold_open(i))
	return n


## Hang vang: chi co 30 bac, mo khi da mua.
static func has_gold() -> bool:
	return "royal" in w().outfits


static func gold_open(step: int) -> bool:
	return has_gold() and step <= GOLD.size() and step <= road()[0] and not got("g%d" % step)


static func gold_claim(step: int) -> bool:
	if not gold_open(step):
		return false
	_mark("g%d" % step)
	give(GOLD[step - 1])
	return true


# --- cho
## Ba gian hang trong ngay: qua tang, roi hai mon ha gia. [cho gi, tra bang gi, gia, da lay chua]
static func deals() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(today() * 17 + 3)
	var out := [[GIFTS[today() % GIFTS.size()], "iron", 0]]
	var pool := OFFERS.duplicate()
	for i in 2:
		var o: Array = pool.pop_at(rng.randi() % pool.size())
		pool = pool.filter(func(p: Array) -> bool: return p[0].keys()[0] != o[0].keys()[0])      # hai mon ha gia phai khac nhau
		out.append(o.duplicate())
	for i in 3:
		out[i].append("d%d" % i in day().got)
	return out


static func deal_buy(i: int) -> bool:
	var o: Array = deals()[i]
	if o[3] or not pay(o[1], o[2]):
		return false
	day().got.append("d%d" % i)
	give(o[0])
	return true


## Qua ngay nhan them mot lan nua sau khi xem quang cao. Goi: if await Ads.watch("gift"): var what := Meta.gift_again()
static func gift_more() -> bool:
	return "d0" in day().got and "d0x" not in day().got


static func gift_again() -> Dictionary:
	if not gift_more():
		return {}
	day().got.append("d0x")
	var what: Dictionary = deals()[0][0].duplicate()
	give(what)
	return what


## Lan doi ke tiep cua mon nay: [duoc bao nhieu, gia]; rong khi het luot hom nay.
static func trade(kind: String) -> Array:
	var n: int = day().got.count("t_" + kind)
	return TRADES[kind][n] if n < TRADES[kind].size() else []


static func trade_left(kind: String) -> int:
	return maxi(0, TRADES[kind].size() - day().got.count("t_" + kind))


## Con thieu bao nhieu Loi de ren het moi dau bua; du roi thi khong doi nua cho khoi phi Sat.
static func core_need() -> int:
	var n := -Crew.cores()
	for id: String in Campaign.WEAPONS:
		for k in range(Crew.forged(id), Crew.FORGE_MAX):
			n += 1 + k / 2                       # nhu Crew.forge_price
	return maxi(0, n)


static func trade_buy(kind: String) -> Dictionary:
	var o := trade(kind)
	if o.is_empty() or kind == "core" and core_need() == 0 or not pay("iron", o[1]):
		return {}
	day().got.append("t_" + kind)
	var what := {kind: int(o[0])}
	give(what)
	return what


static func good_buy(id: String) -> bool:
	if not pay("iron", GOODS[id][3]):
		return false
	give({id: 1})
	return true


static func core_buy() -> bool:
	if not pay("gems", CORE_PACK[1]):
		return false
	give({"core": CORE_PACK[0]})
	return true


static func arm_buy(id: String) -> bool:
	if Campaign.owned(id) or not pay("gems", int(Campaign.WEAPONS[id].gems)):
		return false
	w().arms.append(id)
	w().weapon = id
	Progress.save()
	return true


static func hero_buy(id: String) -> bool:
	if Crew.has_hero(id) or not pay("gems", Crew.HEROES[id].gems):
		return false
	give({"hero": id})
	return true


static func outfit_buy(id: String) -> bool:
	var price: int = Crew.OUTFITS[id][4]
	if price == 0 or Crew.has_outfit(id) or Crew.OUTFITS[id].size() > 6 and not Crew.has_hero(Crew.OUTFITS[id][6].hero) or not pay("gems", price):
		return false
	give({"outfit": id})
	return true


static func skin_buy(id: String) -> bool:
	var d: Array = SKINS[id]
	if id in w().skins or d[3] == 0 or not pay("gems", d[3]):
		return false
	give({"skin": id})
	return true


## Mo ruong: tra ve do nhan duoc, rong neu khong du tien.
static func chest_open(id: String) -> Dictionary:
	var c: Array = CHESTS[id]
	if not pay(c[2], c[3]):
		return {}
	var out := {} if id == "chest" else {"iron": 250, "core": 1}      # ruong go khong cho Pha Le, neu khong Sat thua doi ra Pha Le vo han
	for i in 2 if id == "chest" else 4:
		var k: String = GOODS.keys().pick_random()
		out[k] = int(out.get(k, 0)) + 1
	if id == "chest_gold":
		w().dry = int(w().dry) + 1
	if id == "chest_gold" and (randf() < 0.2 or int(w().dry) >= DRY):
		w().dry = 0
		var left := ["fire", "storm"].filter(func(s: String) -> bool: return s not in w().skins)
		if left.is_empty():
			out["gems"] = 40             # du ca hai vet roi
		else:
			out["skin"] = left.pick_random()
	give(out)
	return out


# --- sau tran
## Cong so do, kinh nghiem, Pha Le. n = 0: vo tan, n = -1: thu thach ngay hoac san trum (`bosses`: ha may trum). Goi truoc khi ghi sao. Tra ve {xp, gems}.
static func after(sim: RefCounted, n: int, won: bool, stars: int, hard := false, bosses := 0) -> Dictionary:
	var t := {"kills": sim.kills, "play": 1, "won": int(won and n != 0), "combo": sim.best_combo, "waves": sim.wave + int(won), "boss": int(won and n % 5 == 0) if n > 0 else sim.wave / 5 if n == 0 else bosses}
	for k: String in ["blast", "fall", "bowl", "slam", "freeze"]:
		t[k] = int(sim.tally.get(k, 0))
	for bag: Dictionary in [w().stats, day().n]:
		for k: String in t:
			bag[k] = maxi(int(bag.get(k, 0)), t[k]) if k == "combo" else int(bag.get(k, 0)) + t[k]
	var out := {"xp": 8 * sim.wave if n == 0 else 50 if n < 0 and won else 8 * sim.wave + 6 if n < 0 else 30 + 10 * stars if won else 6 + 5 * sim.wave, "gems": 0, "core": 0}
	var had := Progress.war_stars(n, hard) if n > 0 else 0
	if n > 0 and stars == 3 and had < 3:      # lan dau du ba sao
		out.gems = 5 if hard else 3
	if n > 0 and stars > 0 and had == 0:      # lan dau thang: man Kho va trum cho Loi ren
		out.core = 2 if hard else 3 if n % 5 == 0 else 0
	if hard and won:
		out.xp += 15
	if n == 0:
		out.gems = sim.wave / 5
	give(out)
	out.tier = Crew.train(Crew.hero(), int(out.xp))
	return out


## Di vat vua co them so voi `had`; con cho trong thi deo luon.
static func fresh(had: Array) -> Array:
	var out := relics().filter(func(id: String) -> bool: return id not in had)
	for id: String in out:
		if worn().size() < slots():
			wear(id)
	return out


## So viec dang cho nhan o tung noi, de cham do o sanh.
static func dots() -> Dictionary:
	var t := day()
	var q: int = t.q.filter(func(id: String) -> bool: return id not in t.got and quest_done(id)).size()
	if "all" not in t.got and t.q.all(func(id: String) -> bool: return id in t.got):
		q += 1
	for id: String in FEATS:
		q += int(feat_ready(id))
	return {"quests": q, "road": road_ready(), "market": int(not deals()[0][3]), "crew": Crew.HEROES.keys().reduce(func(sum: int, id: String) -> int: return sum + Crew.unspent(id), 0), "relics": int(relics().size() > worn().size() and worn().size() < slots())}
