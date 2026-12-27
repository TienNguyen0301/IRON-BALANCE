extends RefCounted
## Thu thach ngay va San trum. Du lieu tran dung chung flail_sim, chi doi luat.
## Khong dat class_name de goi cap nhat chay duoc tren APK dang cai.

const Meta := preload("res://game/flail/meta.gd")
const Campaign := preload("res://game/flail/campaign.gd")
const Maps := preload("res://game/flail/maps.gd")

const DAILY_FROM := 3                    ## qua man nay thi mo
const HUNT_FROM := 10
const DAILY_PAY := {"iron": 120, "gems": 10, "core": 2}
const HUNT_PAY := {"iron": 60, "gems": 4, "core": 1}      ## moi trum ha lan dau trong tuan
## Man lay san: chi nhung man quet sach, khong trum.
const GROUNDS := [2, 7, 9, 11, 12, 16, 17, 21, 22]
## Luat la: [ten, mo ta, kit nhan / cong, thay doi tran]
const TWISTS := {
	"giant": ["Búa khổng lồ", "Đầu búa to gấp đôi, lính đông gấp rưỡi", {"head": 1.9, "spin": 0.92}, {"crowd": 1.5}],
	"glass": ["Mỏng manh", "Chỉ có 250 máu, bù lại búa mạnh gấp ba và lính chậm hơn", {"power": 3.0}, {"life": 250, "crowd": 0.7, "pace": 0.85}],
	"kegs":  ["Sân thuốc nổ", "Thùng nổ rải khắp sân, búa thì yếu một nửa", {"power": 0.5, "kegs": 6}, {}],
	"rush":  ["Chạy nước rút", "Lính yếu nhưng chạy nhanh gấp rưỡi và đông hơn", {}, {"crowd": 1.35, "pace": 1.5, "tough": 0.6}],
	"three": ["Ba quả búa", "Quay một lúc ba quả búa, lính trâu hơn", {"cards": ["combo", "combo"]}, {"tough": 1.5}],
	"rage":  ["Nộ không dứt", "Nộ đầy rất nhanh, NỆN liên tục, búa yếu đi", {"fury": 5.0, "power": 0.55}, {"crowd": 1.25}],
	"ice":   ["Ngày giá rét", "Sàn trơn như băng, đập mạnh là lính đông cứng", {"traits": ["cold"]}, {"slick": true, "crowd": 1.2}],
	"long":  ["Xích dài", "Xích dài gần gấp rưỡi, búa quay chậm hơn", {"len": 1.45, "spin": 0.9}, {"crowd": 1.4}],
}


static func w() -> Dictionary:
	return Meta.w()


# --- thu thach ngay
static func daily_open() -> bool:
	return Progress.war_stars(DAILY_FROM) > 0


## [ma luat, man lay san] cua hom nay. Luat giong nhau cho moi nguoi, san thi chon trong cac man da qua.
static func daily(day := -1) -> Array:
	var d := day if day >= 0 else Meta.today()
	var pool := GROUNDS.filter(func(n: int) -> bool: return Progress.war_stars(n) > 0)
	if pool.is_empty():
		pool = [2]
	return [TWISTS.keys()[d % TWISTS.size()], pool[d / TWISTS.size() % pool.size()]]


static func daily_done() -> bool:
	return "daily" in Meta.day().got


static func daily_data(day := -1) -> Dictionary:
	var t := daily(day)
	var d := Campaign.level(t[1])
	var rule: Dictionary = TWISTS[t[0]][3]
	Campaign.crowd(d, float(rule.get("crowd", 1.0)))
	d.pace = float(d.pace) * float(rule.get("pace", 1.0))
	d.tough = float(d.tough) * float(rule.get("tough", 1.0))
	d.life = int(rule.get("life", d.life))
	if rule.has("slick"):
		d.land = (d.get("land", {}) as Dictionary).duplicate()
		d.land.slick = 1.0
	d.id = 0
	d.region = 2 if rule.has("slick") else Campaign.region(t[1])      # san tron thi trai san bang
	d.erase("goal")
	return d


## Doi do mang theo cho hop luat hom nay. Luat "Mong manh" bo het mau cong them.
static func daily_kit(kit: Dictionary, day := -1) -> void:
	var id: String = daily(day)[0]
	var add: Dictionary = TWISTS[id][2]
	for k: String in add:
		if k in ["cards", "traits"]:
			kit[k] = kit.get(k, []) + add[k]
		elif k == "kegs":
			kit.kegs = int(kit.get("kegs", 0)) + int(add.kegs)
		else:
			kit[k] = float(kit.get(k, 1.0)) * float(add[k])
	if id == "glass":
		kit.life = 0


# --- san trum: sau trum lien tiep, moi trum tren san cua vung no
static func hunt_open() -> bool:
	return Progress.war_stars(HUNT_FROM) > 0


static func week() -> int:
	return (Meta.today() + 3) / 7        ## sang thu Hai thi sang tuan moi


## So tuan nay: ha duoc may trum, nhanh nhat bao nhieu giay (0 = chua xong ca sau).
static func hunt_log() -> Dictionary:
	var h: Dictionary = w().hunt
	if int(h.get("week", -1)) != week():
		h.week = week()
		h.down = 0
	return h


static func hunt_data() -> Dictionary:
	var d := Campaign.base()
	d.id = 0
	d.region = 0
	d.turn = 1
	d.waves = []
	for r in Campaign.BOSSES.size():
		var text := "%s 1 1 0 top,%s %d .3 7 any,foot %d .2 18 any" % [Campaign.BOSSES[r], ["foot", "runner", "runner", "armored", "foot", "armored"][r], [8, 9, 10, 4, 12, 5][r], 6 + r]
		d.waves.append({"groups": Campaign.groups(text), "barrels": 2, "camps": []})
	d.tough = 0.6
	d.bold = 0.15
	d.mend = 200
	d.pace = 1.08
	var ground := func(i: int) -> Dictionary:
		var l: Dictionary = Campaign.levels()[i * 5 + 4]
		return {"land": l.get("land", {}), "traps": l.get("traps", []), "region": i, "yard": Maps.ARENA[i]}
	d.lands = ground
	var first: Dictionary = ground.call(0)
	d.land = first.land
	d.traps = first.traps
	d.yard = first.yard
	return d


# --- sau tran
## Ghi ket qua va phat thuong. Tra ve {what: do nhan duoc, note: mot dong nhan xet}.
static func finish(mode: String, sim: RefCounted) -> Dictionary:
	if mode == "daily":
		if not sim.won():
			return {"what": {}, "note": "Thử lại bao nhiêu lần cũng được"}
		if daily_done():
			return {"what": {}, "note": "Hôm nay bạn đã nhận thưởng rồi"}
		Meta.day().got.append("daily")
		w().stats.daily = int(w().stats.get("daily", 0)) + 1
		Meta.give(DAILY_PAY)
		return {"what": DAILY_PAY, "note": "Mai có luật mới"}
	var h := hunt_log()
	var down: int = sim.wave + int(sim.won())
	var more := maxi(0, down - int(h.down))
	h.down = maxi(down, int(h.down))
	h.top = maxi(down, int(h.get("top", 0)))
	var what := {}
	for k: String in HUNT_PAY:
		if more > 0:
			what[k] = int(HUNT_PAY[k]) * more
	Meta.give(what)
	var note := "Hạ %d trên 6 trùm" % down
	if sim.won():
		var secs: int = sim.tick / 60
		var best := int(h.get("best", 0))
		note = "Xong cả sáu trong %s" % clock(secs)
		if best == 0 or secs < best:
			h.best = secs
			note += ": KỶ LỤC MỚI!"
	Progress.save()
	return {"what": what, "note": note}


static func clock(secs: int) -> String:
	return "%d:%02d" % [secs / 60, secs % 60]
