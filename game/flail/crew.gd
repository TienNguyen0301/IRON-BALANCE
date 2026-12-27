extends RefCounted
## Nhan vat, trang phuc va ren bua. Chi dung Progress, de campaign.gd va meta.gd deu goi duoc.
## Khong dat class_name de goi cap nhat chay duoc tren APK dang cai.

## Chi so that, dung chung cho moi noi: [ten, ung voi 1.0 trong tran, moi cap xuong cong, ma o xuong, day thanh].
## Suc dap la mau mat moi cu trung vua tay; toc quay la vong moi phut; tam xich la phan met.
const STATS := {
	"life":  ["Máu", 1.0, 100, "heart", 900.0],
	"power": ["Sức đập", 40.0, 4, "power", 90.0],
	"spin":  ["Tốc quay", 60.0, 4, "spin", 100.0],
	"run":   ["Tốc chạy", 50.0, 4, "run", 90.0],
	"len":   ["Tầm xích", 255.0, 12, "len", 350.0],
	"fury":  ["Tốc nộ", 30.0, 4, "fury", 60.0],
}
const LIFE := 400                        ## mau goc ghi trong du lieu man; kit.life la phan chenh so voi so nay
## Nhan vat: `stats`: chi so khoi dau. `gems` gia Pha Le; `by`: cach lay khong ton tien. `kit` nhan (so thuc) hoac cong (mau, de vo giap) vao do mang theo.
## bio: vai dong tieu su. trait: net rieng luc danh. fury: [ten, mo ta] cua don no.
const HEROES := {
	"an":    {"name": "Hộ Vệ", "role": "Người giữ cổng thành", "text": "Cân bằng, dễ dùng", "model": "characters/an", "scale": 1.12, "gems": 0, "by": [], "kit": {},
		"stats": {"life": 400, "power": 40, "spin": 58, "run": 50, "len": 250, "fury": 30},
		"bio": "Lớn lên bên lò rèn dưới chân cổng. Đêm cổng vỡ, anh cầm quả búa của cha và đi giành lại thành.",
		"trait": "Không có điểm yếu, hợp mọi loại búa",
		"fury": ["Nện Đất", "Nện một cú, hất văng cả đám quanh mình"], "tone": Color(0.98, 0.72, 0.28)},
	"linh":  {"name": "Băng Nữ", "role": "Bậc thầy xích dài", "text": "Đánh từ xa, búa nhanh", "model": "characters/linh", "scale": 1.12, "gems": 240, "by": ["stars", 45, "Đủ 45 sao"],
		"bio": "Cô rèn xích bằng nước suối băng: dài nhất thành, nhẹ như không, chạm vào là lạnh buốt.",
		"trait": "Xích dài nhất, nhưng ít máu",
		"fury": ["Bão Băng", "Đóng băng cả vùng, lính đóng băng mất máu gấp đôi"], "tone": Color(0.45, 0.82, 1.0),
		"kit": {}, "stats": {"life": 380, "power": 37, "spin": 64, "run": 52, "len": 290, "fury": 32}},
	"thiet": {"name": "Tay Đồng", "role": "Thợ rèn khổng lồ", "text": "Nhiều máu nhất, phá giáp tốt", "model": "characters/thiet", "scale": 1.0, "gems": 420, "by": ["best", 12, "Tới đợt 12 Vô tận"],
		"bio": "Lò nổ cướp mất một cánh tay. Bác tự rèn tay mới bằng đồng, đập còn mạnh hơn tay cũ.",
		"trait": "Trúng đòn là dội sóng, hất văng lính quanh mình",
		"fury": ["Búa Thần", "Búa to gần gấp đôi trong 6 giây, đập vỡ mọi lớp giáp"], "tone": Color(1.0, 0.50, 0.20),
		"kit": {"crack": 2.0, "burst": 1}, "stats": {"life": 560, "power": 46, "spin": 46, "run": 42, "len": 240, "fury": 26}},
	"loi":   {"name": "Trống Sấm", "role": "Tay trống gọi sét", "text": "Cứ hạ 12 lính là gọi một tia sét", "model": "characters/loi", "scale": 1.12, "gems": 560, "by": ["stars", 75, "Đủ 75 sao"],
		"bio": "Cậu gõ trống gọi mưa cho cả làng. Hôm nào cậu nổi giận, trời nổi sấm.",
		"trait": "Cứ hạ 12 lính là gọi một tia sét",
		"fury": ["Thiên Lôi", "Giáng 10 tia sét xuống những tên gần nhất"], "tone": Color(0.42, 0.62, 1.0),
		"kit": {"zap": 12}, "stats": {"life": 380, "power": 35, "spin": 66, "run": 50, "len": 245, "fury": 36}},
	"da":    {"name": "Cáo Đêm", "role": "Bóng đen trên mái thành", "text": "Cứ 9 giây tự né một đòn", "model": "characters/da", "scale": 1.12, "gems": 680, "by": ["cups", 1200, "Đạt hạng Bạch Kim"],
		"bio": "Đêm nào cũng có một bóng đen lướt trên mái thành. Chưa ai thấy mặt sau chiếc mặt nạ cáo.",
		"trait": "Tự né một đòn, 9 giây sau né tiếp",
		"fury": ["Song Nguyệt", "Hai bóng búa bay quanh mình 6 giây, lính mất dấu bạn"], "tone": Color(0.72, 0.48, 1.0),
		"kit": {"dodge": 1}, "stats": {"life": 360, "power": 38, "spin": 64, "run": 58, "len": 255, "fury": 32}},
}
## Trang phuc: [ten, vai, ao, do sam, gia Pha Le (0 = khong ban), cach lay, bo do rieng].
## Do chi doi mau thi An va Linh deu mac duoc; bo do rieng la ca mot model moi, chi cua mot nguoi.
const OUTFITS := {
	"":       ["Nguyên Bản", Color(0.25, 0.55, 0.53), Color(0.85, 0.76, 0.62), Color(0.30, 0.29, 0.31), 0, ""],
	"forest": ["Rừng Sâu", Color(0.36, 0.62, 0.20), Color(0.80, 0.78, 0.52), Color(0.25, 0.32, 0.22), 80, ""],
	"frost":  ["Băng Giá", Color(0.30, 0.62, 1.00), Color(0.86, 0.94, 1.00), Color(0.27, 0.36, 0.50), 120, ""],
	"night":  ["Bóng Đêm", Color(0.60, 0.28, 0.95), Color(0.52, 0.46, 0.66), Color(0.20, 0.16, 0.30), 160, ""],
	"dawn":   ["Bình Minh", Color(1.00, 0.45, 0.16), Color(1.00, 0.88, 0.62), Color(0.42, 0.24, 0.20), 0, "Gói khởi đầu"],
	"royal":  ["Hoàng Gia", Color(1.00, 0.78, 0.22), Color(0.98, 0.95, 0.90), Color(0.46, 0.13, 0.20), 0, "Lộ trình vàng"],
	"ember":  ["Than Hồng", Color(0.95, 0.16, 0.08), Color(0.42, 0.34, 0.33), Color(0.13, 0.11, 0.12), 0, "45 sao ở chế độ Khó"],
	"dongson": ["Đông Sơn", Color(0.16, 0.49, 0.47), Color(0.74, 0.53, 0.20), Color(0.36, 0.24, 0.19), 360, "", {"hero": "an", "model": "characters/an_dongson", "scale": 1.10}],
	"aodai":   ["Áo Dài Sen", Color(0.95, 0.57, 0.64), Color(0.94, 0.86, 0.82), Color(0.81, 0.38, 0.34), 360, "", {"hero": "linh", "model": "characters/linh_aodai", "scale": 1.12}],
}
## Ky nang: moi nguoi ba bac, moi bac chon mot trong hai, doi luc nao cung duoc. Chi len bang cach choi, khong ban.
## [ten, tac dung, hinh, them vao kit]. `traits`: co san tac dung cua mot di vat.
const SKILLS := {
	"an": [
		[["Máu Nóng", "Vào trận có sẵn nửa vạch Nộ", "skill/hot_heart", {"traits": ["spring"]}], ["Mình Đồng", "+100 máu", "skill/bronze_skin", {"plus": {"life": 100}}]],
		[["Vòng Gió", "Quay nhanh đủ 4 vòng là nổi gió, đẩy lùi lính", "skill/gale", {"gale": 1}], ["Hồi Sức", "Mỗi lần dùng Nộ hồi 80 máu", "skill/mend", {"mend_slam": 1}]],
		[["Song Búa", "Vào trận có sẵn hai quả búa, không dùng trong đấu hạng", "skill/twin", {"cards": ["combo"]}], ["Cơn Lốc", "Dùng Nộ xong, búa tự quay hết tốc lực 5 giây", "skill/whirl", {"whirl": 1}]],
	],
	"linh": [
		[["Chạm Băng", "Đập mạnh làm lính đóng băng 2 giây", "skill/ice_head", {"traits": ["cold"]}], ["Nam Châm", "Hút đồ từ xa, mỗi thỏi thêm 2 Sắt", "skill/pull", {"traits": ["magnet"]}]],
		[["Băng Vỡ", "Hạ lính đóng băng là băng nổ, lan ra quanh đó", "skill/shatter", {"shatter": 1}], ["Xích Gai", "Dây xích quét trúng cũng làm mất máu, không dùng trong đấu hạng", "skill/thorns", {"cards": ["ready"]}]],
		[["Bão Tuyết", "Bão Băng lan rộng thêm gần một nửa", "skill/blizzard", {"wide_slam": 1}], ["Màn Sương", "Cứ hạ liên tiếp 15 lính là 3 giây không trúng đòn", "skill/mist", {"mist": 1}]],
	],
	"thiet": [
		[["Giáp Lót", "Chặn đòn đầu tiên mỗi trận", "skill/guard", {"traits": ["stone"]}], ["Tay Nặng", "Đập trúng, búa mất ít đà hơn", "skill/heavy", {"keep": 0.5}]],
		[["Phản Đòn", "Trúng đòn: sóng rộng gấp rưỡi, thêm nửa vạch Nộ", "skill/burst", {"burst": 1}], ["Nghiền Giáp", "Đập vỡ giáp là mảnh nổ văng vào cả đám", "skill/crackle", {"crackle": 1}]],
		[["Quái Lực", "Đầu búa to thêm một phần tư", "skill/giant", {"head": 1.25}], ["Bất Khuất", "Gục thì đứng dậy một lần với 200 máu, không dùng trong đấu hạng", "skill/revive", {"revive": 1}]],
	],
	"loi": [
		[["Sét Lan", "Mỗi tia sét nhảy thêm sang 2 lính", "skill/arc", {"arc": 2}], ["Tay Nhanh", "+5 Tốc quay", "skill/swift", {"plus": {"spin": 5}}]],
		[["Vòng Gió", "Quay nhanh đủ 4 vòng là nổi gió, đẩy lùi lính", "skill/gale", {"gale": 1}], ["Nhịp Trống", "+10 Tốc nộ", "skill/beat", {"plus": {"fury": 10}}]],
		[["Mưa Sét", "Thiên Lôi giáng thêm 6 tia sét", "skill/storm", {"more_bolts": 6}], ["Hồi Sức", "Mỗi lần dùng Nộ hồi 80 máu", "skill/mend", {"mend_slam": 1}]],
	],
	"da": [
		[["Bước Cáo", "Tự né nhanh hơn, 6 giây một lần", "skill/fox", {"dodge": 1}], ["Nam Châm", "Hút đồ từ xa, mỗi thỏi thêm 2 Sắt", "skill/pull", {"traits": ["magnet"]}]],
		[["Màn Sương", "Cứ hạ liên tiếp 15 lính là 3 giây không trúng đòn", "skill/mist", {"mist": 1}], ["Xích Gai", "Dây xích quét trúng cũng làm mất máu, không dùng trong đấu hạng", "skill/thorns", {"cards": ["ready"]}]],
		[["Đêm Dài", "Song Nguyệt kéo dài thêm 4 giây", "skill/long_moon", {"long_moon": 1}], ["Song Búa", "Vào trận có sẵn hai quả búa, không dùng trong đấu hạng", "skill/twin", {"cards": ["combo"]}]],
	],
}
const SKILL_AT := [60, 220, 500]         ## kinh nghiem cua nhan vat de mo tung bac
const HARD_STARS := 45                   ## du chung nay sao Kho thi duoc ao Than hong
## Ren bua: moi cap them 1 suc dap; cap 5 va cap 10 dau bua to them 6%.
const FORGE_MAX := 10
const FORGE_POWER := 1


static func mine(kind: String) -> Array:
	return Progress.war.get(kind, [])


# --- nhan vat
static func earned(id: String) -> bool:
	var by: Array = HEROES[id].by
	if by.is_empty():
		return id == "an"
	return {"stars": Progress.war_total(), "best": int(Progress.war.best), "cups": int((Progress.war.get("duel", {}) as Dictionary).get("top", 0))}[by[0]] >= int(by[1])


static func has_hero(id: String) -> bool:
	return id in mine("heroes") or earned(id)


static func hero() -> String:
	var id: String = Progress.war.get("hero", "an")
	return id if HEROES.has(id) and has_hero(id) else "an"


# --- trang phuc
static func has_outfit(id: String) -> bool:
	return id == "" or id in mine("outfits") or id == "ember" and Progress.war_total(true) >= HARD_STARS


## Nguoi nay mac duoc bo do nay khong?
static func fits(who: String, id: String) -> bool:
	if id == "":
		return true
	return OUTFITS[id][6].hero == who if OUTFITS[id].size() > 6 else who in ["an", "linh"]


## Do dang mac cua nhan vat dang chon; do khong vua thi coi nhu mac do goc.
static func outfit() -> String:
	var id: String = Progress.war.get("outfit", "")
	return id if OUTFITS.has(id) and has_outfit(id) and fits(hero(), id) else ""


## Model va co nguoi khi mac bo do nay.
static func look(who: String, id: String) -> Dictionary:
	return OUTFITS[id][6] if id != "" and OUTFITS[id].size() > 6 and fits(who, id) else HEROES[who]


## Hinh chan dung cua mot nguoi trong mot bo do.
static func portrait(who: String, id: String) -> String:
	return "hero/" + (who if id == "" or not fits(who, id) else id if OUTFITS[id].size() > 6 else "%s_%s" % [who, id])


## Khoac mau trang phuc len model (bo do rieng da co san mau).
static func dress(model: Node3D, who: String, id: String) -> void:
	var recolor: bool = id != "" and fits(who, id) and OUTFITS[id].size() <= 6
	var o: Array = OUTFITS[id]
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var own := m.mesh.surface_get_material(0) as ShaderMaterial
		if not recolor or own == null:
			m.material_override = null
			continue
		var ink := ShaderMaterial.new()
		ink.shader = preload("res://game/flail/outfit.gdshader")
		ink.set_shader_parameter("paint", own.get_shader_parameter("paint"))
		ink.set_shader_parameter("scarf", o[1])
		ink.set_shader_parameter("shirt", o[2])
		ink.set_shader_parameter("dark", o[3])
		m.material_override = ink


# --- ren bua
static func forged(arm: String) -> int:
	return int((Progress.war.get("forge", {}) as Dictionary).get(arm, 0))


## [Sat, Loi ren] cho cap ke; rong khi da toi da.
static func forge_price(arm: String) -> Array:
	var n := forged(arm)
	return [] if n >= FORGE_MAX else [80 + 60 * n, 1 + n / 2]


static func cores() -> int:
	return int((Progress.war.get("bag", {}) as Dictionary).get("core", 0))


static func forge(arm: String) -> bool:
	var p := forge_price(arm)
	if p.is_empty() or Progress.iron < p[0] or cores() < p[1]:
		return false
	Progress.iron -= p[0]
	Progress.war.bag.core = cores() - p[1]
	if not Progress.war.has("forge"):
		Progress.war.forge = {}
	Progress.war.forge[arm] = forged(arm) + 1
	Progress.save()
	return true


## Phan cong them vao tung chi so cua mot nguoi: xuong, loai bua, cap ren, ky nang.
static func extra(who: String, arm: Dictionary, forge := 0, up: Dictionary = Progress.war.up, skilled := true) -> Dictionary:
	var out := {}
	for id: String in STATS:
		out[id] = int(STATS[id][2]) * int(up.get(STATS[id][3], 0)) + int((arm.get("plus", {}) as Dictionary).get(id, 0))
	out.power += FORGE_POWER * forge
	if skilled:
		for add: Dictionary in _chosen(who):
			for id: String in add.get("plus", {}):
				out[id] += int(add.plus[id])
	return out


static func _chosen(who: String) -> Array:
	var out := []
	for t in 3:
		var i := picked(who, t)
		if i >= 0:
			out.append(SKILLS[who][t][i][3])
	return out


## Doi chi so cua `who` cong `more` ra he so dung trong tran.
static func fill(k: Dictionary, who: String, more: Dictionary) -> void:
	k.erase("plus")
	k.hero = who
	for id: String in STATS:
		var n := float(HEROES[who].stats[id]) + float(more.get(id, 0))
		if id == "life":
			k.life = roundi(n) - LIFE
		else:
			k[id] = n / float(STATS[id][1])
	var add: Dictionary = HEROES[who].kit
	for id: String in add:
		_add(k, id, add[id])


## Cong nhan vat va cap ren vao do mang theo.
static func equip(k: Dictionary, arm: String) -> void:
	var n := forged(arm)
	var arm_free := k.duplicate()
	arm_free.erase("plus")
	fill(k, hero(), extra(hero(), k, n))
	k.more = extra(hero(), arm_free, n)      # phan minh tu nang, doi thu xep hang duoc bu theo
	k.head = float(k.get("head", 1.0)) * (1.0 + 0.06 * (n / 5))
	for add: Dictionary in _chosen(hero()):
		for id: String in add:
			if id != "plus":
				_add(k, id, add[id])


## Ty le thi nhan, danh sach thi noi, con lai (co hieu) thi cong.
static func _add(k: Dictionary, id: String, v: Variant) -> void:
	if v is Array:
		k[id] = k.get(id, []) + v
	elif id in ["head", "keep", "loss"]:
		k[id] = float(k.get(id, 1.0)) * float(v)
	else:
		k[id] = k.get(id, 0) + v


## "Sức đập +7, Tốc quay -6" cua mot loai bua; rong khi khong cong tru gi.
static func plus_text(arm: Dictionary) -> String:
	var out := []
	for id: String in arm.get("plus", {}):
		out.append("%s %+d" % [STATS[id][0], arm.plus[id]])
	return ", ".join(out)


# --- ky nang
static func skill_xp(id: String) -> int:
	return int((Progress.war.get("skill_xp", {}) as Dictionary).get(id, 0))


static func tiers(id: String) -> int:
	return SKILL_AT.filter(func(need: int) -> bool: return skill_xp(id) >= need).size()


## Nhanh dang chon o bac t: 0, 1, hoac -1 khi bac con khoa hay chua chon.
static func picked(id: String, t: int) -> int:
	var all: Dictionary = Progress.war.get("skills", {})
	return int(all.get("%s_%d" % [id, t], -1)) if t < tiers(id) else -1


static func choose(id: String, t: int, i: int) -> bool:
	if t >= tiers(id) or not has_hero(id):
		return false
	if not Progress.war.has("skills"):
		Progress.war.skills = {}
	Progress.war.skills["%s_%d" % [id, t]] = i
	Progress.save()
	return true


## Bac da mo ma chua chon nhanh nao, cua nhung nguoi dang co.
static func unspent(id: String) -> int:
	var n := 0
	for t in tiers(id):
		n += int(picked(id, t) < 0)
	return n if has_hero(id) else 0


## Cong kinh nghiem sau tran, tra ve so bac vua mo.
static func train(id: String, xp: int) -> int:
	var had := tiers(id)
	if not Progress.war.has("skill_xp"):
		Progress.war.skill_xp = {}
	Progress.war.skill_xp[id] = skill_xp(id) + xp
	return tiers(id) - had
