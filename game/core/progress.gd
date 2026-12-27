extends Node
## Luu sao tung man va tuy chon. Autoload "Progress". Ghi ra tep tam roi doi ten, giu mot ban du phong.

const PATH := "user://progress.json"
const SCHEMA := 2

var stars := {}                 ## "so man" -> so sao cao nhat
var sound := true
var music := true
var shake := true
var iron := 0                   ## Sat, de nang cap xuong
var workshop := {}              ## ten nang cap -> cap
var seen := []                  ## canh truyen da xem
var war := {"stars": {}, "up": {}, "weapon": "hammer", "best": 0, "seen": [],
	"gems": 0, "xp": 0, "worn": [], "skins": [], "skin": "", "bag": {}, "stats": {}, "claimed": [], "day": {},
	"hard": {}, "hero": "an", "heroes": [], "outfit": "", "outfits": [], "forge": {}, "orders": [], "card": {}, "cap": 0, "dry": 0, "skills": {}, "skill_xp": {}, "hunt": {}, "duel": {}, "arms": [], "me": {}, "ads": {}}      ## chien dich Bua Xich; dong nay do game/flail/meta.gd lo
var current_level := 1
var open_screen := "home"       ## menu mo o man hinh nay (khong luu)
var keep := true                ## bai kiem tra dat false de khong ghi de tien trinh that


func _ready() -> void:
	for path: String in [PATH, PATH + ".bak"]:
		if FileAccess.file_exists(path):
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if data is Dictionary and load_from(data):
				return


## Ban luu v1 (ban thu 5 man) duoc giu sao va tinh bu Sat.
func load_from(data: Dictionary) -> bool:
	var v := int(data.get("schemaVersion", 0))
	if v < 1 or v > SCHEMA:
		return false
	stars = data.get("stars", {})
	sound = data.get("sound", true)
	music = data.get("music", true)
	shake = data.get("shake", true)
	iron = int(data.get("iron", 0))
	workshop = data.get("workshop", {})
	seen = data.get("seen", [])
	var w: Dictionary = data.get("war", {})
	for k: String in war:
		if typeof(w.get(k)) == typeof(war[k]) or war[k] is int and w.get(k) is float:
			war[k] = w[k]
	war.best = int(war.best)
	if v == 1:
		for k: String in stars:
			iron += Workshop.reward(int(k), 0, int(stars[k]))
	return true


func to_dict() -> Dictionary:
	return {"schemaVersion": SCHEMA, "stars": stars, "sound": sound, "music": music, "shake": shake, "iron": iron, "workshop": workshop, "seen": seen, "war": war}


func stars_of(level: int) -> int:
	return int(stars.get(str(level), 0))


func unlocked(level: int) -> bool:
	return level == 1 or stars_of(level - 1) > 0


func total_stars() -> int:
	var n := 0
	for k: String in stars:
		n += int(stars[k])
	return n


## Ghi ket qua va tra ve so Sat vua nhan.
func record(level: int, count: int) -> int:
	var got := Workshop.reward(level, stars_of(level), count)
	iron += got
	stars[str(level)] = maxi(count, stars_of(level))
	save()
	return got


# --- Bua Xich
## `hard`: sao o che do Kho, dem rieng.
func war_stars(level: int, hard := false) -> int:
	return int((war.get("hard", {}) if hard else war.stars).get(str(level), 0))


func war_open(level: int) -> bool:
	return level == 1 or war_stars(level - 1) > 0


func war_total(hard := false) -> int:
	var from: Dictionary = war.get("hard", {}) if hard else war.stars
	var n := 0
	for k: String in from:
		n += int(from[k])
	return n


## Ghi ket qua mot man (n > 0) hoac mot luot vo tan (n = 0, count = dot toi duoc).
func war_record(n: int, count: int, got: int, hard := false) -> void:
	iron += got
	if n > 0:
		if count > 0:
			var best := maxi(count, war_stars(n, hard))
			if hard and not war.has("hard"):
				war.hard = {}
			(war.hard if hard else war.stars)[str(n)] = best
	else:
		war.best = maxi(count, int(war.best))
	save()


func war_buy(id: String, price: int) -> bool:
	if price < 0 or iron < price:
		return false
	iron -= price
	war.up[id] = int(war.up.get(id, 0)) + 1
	save()
	return true


func war_seen(id: String) -> bool:
	if id in war.seen:
		return true
	war.seen.append(id)
	save()
	return false


func buy(id: String) -> bool:
	var price := Workshop.price(id, int(workshop.get(id, 0)))
	if price < 0 or iron < price:
		return false
	iron -= price
	workshop[id] = int(workshop.get(id, 0)) + 1
	save()
	return true


func mark_seen(id: String) -> void:
	if id not in seen:
		seen.append(id)
		save()


func save() -> void:
	if not keep:
		return
	var f := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if f == null:
		push_warning("Khong ghi duoc tien trinh: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(to_dict()))
	f.close()
	var dir := DirAccess.open("user://")
	if FileAccess.file_exists(PATH):
		dir.rename(PATH, PATH + ".bak")
	dir.rename(PATH + ".tmp", PATH)
