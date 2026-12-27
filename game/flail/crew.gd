extends RefCounted
## Nhan vat, trang phuc va ren bua. Chi dung Progress, de campaign.gd va meta.gd deu goi duoc.
## Khong dat class_name de goi cap nhat chay duoc tren APK dang cai.

## Nhan vat: `gems` gia Pha Le; `by`: cach lay khong ton tien. `kit` nhan (so thuc) hoac cong (tim, de vo giap) vao do mang theo.
const HEROES := {
	"an":    {"name": "An", "text": "Cân bằng, dễ dùng", "model": "characters/an", "scale": 1.12, "gems": 0, "by": [], "kit": {}},
	"linh":  {"name": "Linh", "text": "Xích dài 12%, búa quay nhanh 8%, ít hơn 1 tim. Cú NỆN đóng băng đám lính còn sống.", "model": "characters/linh", "scale": 1.12, "gems": 240, "by": ["stars", 45, "Đủ 45 sao"],
		"kit": {"hearts": -1, "len": 1.12, "fast": 1.08, "power": 0.94, "slam_frost": 1}},
	"thiet": {"name": "Thiết", "text": "Thêm 2 tim, dễ vỡ giáp địch, búa chậm 6%. Trúng đòn thì hất văng cả đám quanh mình.", "model": "enemies/armored_guard", "scale": 0.94, "gems": 420, "by": ["best", 12, "Tới đợt 12 ở Vô tận"],
		"kit": {"hearts": 2, "crack": 2.0, "fast": 0.94, "burst": 1}},
}
## Trang phuc: chi doi mau. [ten, vai, ao, do sam, gia Pha Le (0 = khong ban), cach lay]
const OUTFITS := {
	"":       ["Áo thợ", Color(0.25, 0.55, 0.53), Color(0.85, 0.76, 0.62), Color(0.30, 0.29, 0.31), 0, ""],
	"forest": ["Kiểm lâm", Color(0.36, 0.62, 0.20), Color(0.80, 0.78, 0.52), Color(0.25, 0.32, 0.22), 80, ""],
	"frost":  ["Băng giá", Color(0.30, 0.62, 1.00), Color(0.86, 0.94, 1.00), Color(0.27, 0.36, 0.50), 120, ""],
	"night":  ["Dạ hành", Color(0.60, 0.28, 0.95), Color(0.52, 0.46, 0.66), Color(0.20, 0.16, 0.30), 160, ""],
	"dawn":   ["Bình minh", Color(1.00, 0.45, 0.16), Color(1.00, 0.88, 0.62), Color(0.42, 0.24, 0.20), 0, "Gói khởi đầu"],
	"royal":  ["Hoàng gia", Color(1.00, 0.78, 0.22), Color(0.98, 0.95, 0.90), Color(0.46, 0.13, 0.20), 0, "Lộ trình vàng"],
	"ember":  ["Than hồng", Color(0.95, 0.16, 0.08), Color(0.42, 0.34, 0.33), Color(0.13, 0.11, 0.12), 0, "45 sao ở chế độ Khó"],
}
## Ky nang: moi nguoi ba bac, moi bac chon mot trong hai, doi luc nao cung duoc. Chi len bang cach choi, khong ban.
## [ten, tac dung, hinh, them vao kit]. `relics`: co san tac dung cua mot di vat.
const SKILLS := {
	"an": [
		[["Máu nóng", "Vào trận có sẵn nửa vạch nộ", "icon_brake", {"relics": ["spring"]}], ["Da dày", "Thêm 1 tim", "icon_gate", {"hearts": 1}]],
		[["Vòng gió", "Quay nhanh đủ 4 vòng là tạo gió đẩy lùi lính quanh mình", "icon_gear", {"gale": 1}], ["Lấy lại sức", "Mỗi cú NỆN hồi 1 tim", "relic/potion", {"mend_slam": 1}]],
		[["Song búa", "Vào trận có sẵn hai quả búa", "kit/arm_hammer", {"cards": ["combo"]}], ["Cơn lốc", "NỆN xong, búa tự quay hết cỡ trong 5 giây", "relic/oil", {"whirl": 1}]],
	],
	"linh": [
		[["Kim băng", "Cú đập mạnh làm lính đông cứng", "relic/cold", {"relics": ["cold"]}], ["Mắt tinh", "Hút đồ rơi từ xa, mỗi thỏi thêm 2 Sắt", "relic/magnet", {"relics": ["magnet"]}]],
		[["Băng vỡ", "Hạ tên đang đông cứng thì băng nổ, lan sang tên bên cạnh", "relic/dust", {"shatter": 1}], ["Xích gai", "Dây xích quét cũng đau", "icon_chain", {"cards": ["ready"]}]],
		[["Bão tuyết", "NỆN rộng thêm 40%", "relic/trail_frost", {"wide_slam": 1}], ["Màn sương", "Cứ hạ liên tiếp 15 tên thì 3 giây không ai chạm được", "relic/feather", {"mist": 1}]],
	],
	"thiet": [
		[["Giáp lót", "Đỡ giùm đòn đầu tiên trong trận", "relic/stone", {"relics": ["stone"]}], ["Tay nặng", "Búa đập không mất đà", "relic/spring", {"keep": 0.5}]],
		[["Phản đòn", "Trúng đòn thì sóng hất rộng gấp rưỡi và đầy nửa vạch nộ", "relic/lava", {"burst": 1}], ["Nghiền giáp", "Vỡ giáp một tên thì nổ mảnh vào cả đám", "relic/flint", {"crackle": 1}]],
		[["Quái lực", "Đầu búa to hơn 25%", "relic/fang", {"head": 1.25}], ["Không gục", "Hết tim thì đứng dậy một lần với 2 tim", "icon_gate", {"revive": 1}]],
	],
}
const SKILL_AT := [60, 220, 500]         ## kinh nghiem cua nhan vat de mo tung bac
const HARD_STARS := 45                   ## du chung nay sao Kho thi duoc ao Than hong
## Ren bua: moi cap manh them 3%; cap 5 va cap 10 dau bua to them 6%.
const FORGE_MAX := 10
const FORGE_POWER := 0.03


static func mine(kind: String) -> Array:
	return Progress.war.get(kind, [])


# --- nhan vat
static func earned(id: String) -> bool:
	var by: Array = HEROES[id].by
	if by.is_empty():
		return id == "an"
	return (Progress.war_total() if by[0] == "stars" else int(Progress.war.best)) >= int(by[1])


static func has_hero(id: String) -> bool:
	return id in mine("heroes") or earned(id)


static func hero() -> String:
	var id: String = Progress.war.get("hero", "an")
	return id if HEROES.has(id) and has_hero(id) else "an"


# --- trang phuc
static func has_outfit(id: String) -> bool:
	return id == "" or id in mine("outfits") or id == "ember" and Progress.war_total(true) >= HARD_STARS


static func outfit() -> String:
	var id: String = Progress.war.get("outfit", "")
	return id if OUTFITS.has(id) and has_outfit(id) else ""


## Khoac mau trang phuc len model.
static func dress(model: Node3D, id: String) -> void:
	var o: Array = OUTFITS[id]
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var own := m.mesh.surface_get_material(0) as ShaderMaterial
		if id == "" or own == null:
			m.material_override = null
			continue
		var look := ShaderMaterial.new()
		look.shader = preload("res://game/flail/outfit.gdshader")
		look.set_shader_parameter("paint", own.get_shader_parameter("paint"))
		look.set_shader_parameter("scarf", o[1])
		look.set_shader_parameter("shirt", o[2])
		look.set_shader_parameter("dark", o[3])
		m.material_override = look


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


## Cong nhan vat va cap ren vao do mang theo.
static func equip(k: Dictionary, arm: String) -> void:
	var n := forged(arm)
	k.power = float(k.get("power", 1.0)) * (1.0 + FORGE_POWER * n)
	k.head = float(k.get("head", 1.0)) * (1.0 + 0.06 * (n / 5))
	var add: Dictionary = HEROES[hero()].kit
	for id: String in add:
		_add(k, id, add[id])
	for t in 3:
		var i := picked(hero(), t)
		if i >= 0:
			var more: Dictionary = SKILLS[hero()][t][i][3]
			for id: String in more:
				_add(k, id, more[id])


## Ty le thi nhan, danh sach thi noi, con lai (tim, co hieu) thi cong.
static func _add(k: Dictionary, id: String, v: Variant) -> void:
	if v is Array:
		k[id] = k.get(id, []) + v
	elif id in ["len", "fast", "power", "head", "keep", "fury", "loss"]:
		k[id] = float(k.get(id, 1.0)) * float(v)
	else:
		k[id] = k.get(id, 0) + v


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
