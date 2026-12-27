extends RefCounted
## Ho so nguoi choi: ten, anh dai dien, khung anh. Khong dat class_name de goi cap nhat chay duoc tren APK dang cai.

const Crew := preload("res://game/flail/crew.gd")
const LONGEST := 14                      ## ten dai nhat
## Khung: [ten, mau, so hat dinh o vien, dieu kien, can bao nhieu, cach lay]
const FRAMES := {
	"iron":    ["Sắt", Color(0.52, 0.54, 0.60), 0, "", 0, ""],
	"copper":  ["Đồng", Color(0.80, 0.50, 0.32), 4, "stars", 12, "Đủ 12 sao"],
	"leaf":    ["Lá rừng", Color(0.42, 0.78, 0.30), 4, "stars", 40, "Đủ 40 sao"],
	"star":    ["Ngôi sao", Color(1.0, 0.84, 0.36), 8, "stars", 80, "Đủ 80 sao"],
	"silver":  ["Bạc", Color(0.78, 0.80, 0.92), 4, "cups", 300, "Hạng Bạc"],
	"gold":    ["Vàng", Color(1.0, 0.72, 0.18), 6, "cups", 700, "Hạng Vàng"],
	"jade":    ["Bạch Kim", Color(0.30, 0.92, 0.82), 6, "cups", 1200, "Hạng Bạch Kim"],
	"gem":     ["Kim Cương", Color(0.42, 0.62, 1.0), 8, "cups", 1800, "Hạng Kim Cương"],
	"legend":  ["Huyền Thoại", Color(1.0, 0.32, 0.40), 12, "cups", 2600, "Hạng Huyền Thoại"],
	"endless": ["Bền bỉ", Color(0.72, 0.48, 1.0), 8, "best", 15, "Tới đợt 15 ở Vô tận"],
}
## Anh ngoai nhan vat va trang phuc: [hinh, qua man may thi mo]
const FACES := {
	"elder": ["face_elder", 0], "woman": ["face_woman", 0], "keeper": ["face_keeper", 0], "commander": ["face_commander", 3],
	"foot": ["kit/foe_foot_soldier", 1], "runner": ["kit/foe_runner", 2], "bomber": ["kit/foe_bomber", 8], "lancer": ["kit/foe_lancer", 12],
	"captain": ["kit/foe_gate_captain", 5], "bronze": ["kit/foe_bronze_armor", 10], "warden": ["kit/foe_chain_warden", 15],
	"shatter": ["kit/foe_chain_breaker", 20], "overseer": ["kit/foe_furnace_overseer", 25], "fortress": ["kit/foe_fortress_beast", 30],
}


static func book() -> Dictionary:
	if not Progress.war.get("me") is Dictionary:
		Progress.war.me = {}
	return Progress.war.me


static func title() -> String:
	var t := String(book().get("name", ""))
	return t if t != "" else "Bạn"


## Bo ky tu la, gop khoang trang, cat bot cho vua.
static func clean(text: String) -> String:
	var out := ""
	for c in text:
		if c.unicode_at(0) >= 32 and c.unicode_at(0) != 127:
			out += c
	return " ".join(out.split(" ", false)).left(LONGEST).strip_edges()


static func rename(text: String) -> bool:
	var t := clean(text)
	if t == "":
		return false
	book().name = t
	Progress.save()
	return true


## Tat ca anh: [ma, hinh, da mo chua, cach mo]
static func pics() -> Array:
	var out := []
	for id: String in Crew.HEROES:
		out.append([id, "hero/" + id, Crew.has_hero(id), "Có nhân vật %s" % Crew.HEROES[id].name])
	for id: String in Crew.OUTFITS:
		if id == "":
			continue
		var own: bool = Crew.OUTFITS[id].size() > 6
		for who: String in ([""] if own else ["an", "linh"]):
			out.append([who + "_" + id if not own else id, "hero/" + (id if own else "%s_%s" % [who, id]), Crew.has_outfit(id) and (own or Crew.has_hero(who)), "Có trang phục %s" % Crew.OUTFITS[id][0]])
	for id: String in FACES:
		out.append([id, FACES[id][0], FACES[id][1] == 0 or Progress.war_stars(FACES[id][1]) > 0, "Qua màn %d" % FACES[id][1]])
	return out


## Hinh dang dung; chua chon thi la mat cua nhan vat dang dung.
static func pic() -> String:
	var id := String(book().get("pic", ""))
	for p: Array in pics():
		if p[0] == id and p[2]:
			return p[1]
	return Crew.portrait(Crew.hero(), Crew.outfit())


static func wear_pic(id: String) -> bool:
	for p: Array in pics():
		if p[0] == id and p[2]:
			book().pic = id
			Progress.save()
			return true
	return false


static func has_frame(id: String) -> bool:
	var f: Array = FRAMES[id]
	var have: int = {"": 0, "stars": Progress.war_total(), "best": int(Progress.war.best), "cups": int((Progress.war.get("duel", {}) as Dictionary).get("top", 0))}[f[3]]
	return have >= int(f[4])


static func frame() -> String:
	var id := String(book().get("frame", "iron"))
	return id if FRAMES.has(id) and has_frame(id) else "iron"


static func wear_frame(id: String) -> bool:
	if not has_frame(id):
		return false
	book().frame = id
	Progress.save()
	return true
