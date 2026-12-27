extends Node
## Luu sao tung man va tuy chon. Autoload "Progress". Ghi ra tep tam roi doi ten, giu mot ban du phong.
## Tep trong `home`: progress.json, .tmp (dang ghi), .bak (ban truoc), .bad (ban hong, giu de xem lai), .v3 (cua ban game moi hon).

const SCHEMA := 2
const MOST := 999999999                  ## so lon nhat duoc nhan, qua nua la tep hong
const BACK := 30                         ## nhu Meta.BACK

const BLANK := {"stars": {}, "up": {}, "weapon": "hammer", "best": 0, "seen": [],
	"gems": 0, "xp": 0, "worn": [], "skins": [], "skin": "", "bag": {}, "stats": {}, "claimed": [], "day": {},
	"hard": {}, "hero": "an", "heroes": [], "outfit": "", "outfits": [], "forge": {}, "orders": [], "card": {}, "cap": 0, "dry": 0, "skills": {}, "skill_xp": {}, "hunt": {}, "duel": {}, "arms": [], "me": {}, "ads": {}}

var stars := {}                 ## "so man" -> so sao cao nhat
var sound := true
var music := true
var shake := true
var iron := 0                   ## Sat, de nang cap xuong
var workshop := {}              ## ten nang cap -> cap
var seen := []                  ## canh truyen da xem
var war: Dictionary = BLANK.duplicate(true)      ## chien dich Bua Xich; dong nay do game/flail/meta.gd lo
var current_level := 1
var open_screen := "home"       ## menu mo o man hinh nay (khong luu)
var keep := true                ## bai kiem tra dat false de khong ghi de tien trinh that
var home := "user://"           ## bai kiem tra doi sang thu muc tam
var _rest := {}                 ## khoa la do ban game moi hon ghi, giu nguyen khi ghi lai
var _rev := 0                   ## lan ghi thu may
var _sick := false              ## tep chinh dang hong, dung lay no de len ban du phong
var _owed := false              ## lan ghi truoc hong (day bo nho), con no


func _ready() -> void:
	restore()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		save()                               # may co the tat han ung dung sau luc nay
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		settle_clock(today())
		if _owed:
			save()


## Doc ban tot nhat con lai. Bi tat giua luc ghi thi tep tam co the moi hon tep chinh, hoac tep chinh chua kip co.
func restore() -> void:
	var path := _file()
	var best := _read(path)
	var fresh := _read(path + ".tmp")
	_sick = best.is_empty() and FileAccess.file_exists(path)
	if _sick:
		DirAccess.copy_absolute(path, path + ".bad")
	if best.is_empty():
		best = fresh if not fresh.is_empty() else _read(path + ".bak")
	elif _num(best.get("rev")) > 0 and _num(fresh.get("rev")) > _num(best.get("rev")):
		best = fresh
	if best.is_empty():
		return
	var v := _num(best.get("schemaVersion"))
	if v > SCHEMA:                       # ban game moi hon da ghi: cat nguyen ban do sang mot ben roi doc duoc gi thi doc
		DirAccess.copy_absolute(path, "%s.v%d" % [path, v])
	load_from(best, true)
	settle_clock(today())


func _file() -> String:
	return home.path_join("progress.json")


## Rong neu khong co, cut hay hong.
func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK or not j.data is Dictionary or _num(j.data.get("schemaVersion")) < 1:
		return {}
	return j.data


## Ban luu v1 (ban thu 5 man) duoc giu sao va tinh bu Sat. `newer`: nhan ca ban cua game moi hon.
func load_from(data: Dictionary, newer := false) -> bool:
	var v := _num(data.get("schemaVersion"))
	if v < 1 or v > SCHEMA and not newer:
		return false
	_rest = data.duplicate()
	_rev = _num(data.get("rev"))
	stars = _counts(data.get("stars"), 3)
	sound = _flag(data.get("sound"))
	music = _flag(data.get("music"))
	shake = _flag(data.get("shake"))
	iron = _num(data.get("iron"))
	workshop = _counts(data.get("workshop"), 99)
	seen = _names(data.get("seen"))
	var w: Dictionary = data.get("war") if data.get("war") is Dictionary else {}
	for k: String in w:
		if not BLANK.has(k) or typeof(w[k]) == typeof(BLANK[k]) or BLANK[k] is int and w[k] is float:
			war[k] = w[k]
	_mend()
	if v == 1:
		for k: String in stars:
			iron += Workshop.reward(int(k), 0, int(stars[k]))
	return true


func to_dict() -> Dictionary:
	var out := _rest.duplicate()
	out.merge({"schemaVersion": SCHEMA, "rev": _rev, "stars": stars, "sound": sound, "music": music, "shake": shake, "iron": iron, "workshop": workshop, "seen": seen, "war": war}, true)
	return out


# --- sua gia tri hong, de tep ban khong lam sap game
static func _num(v: Variant, most := MOST) -> int:
	return int(clampf(v, 0.0, most)) if (v is int or v is float) and not is_nan(v) else 0


static func _flag(v: Variant) -> bool:
	return v if v is bool else true


static func _counts(v: Variant, most := MOST) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for k: Variant in v:
			if v[k] is int or v[k] is float:
				out[str(k)] = _num(v[k], most)
	return out


static func _names(v: Variant) -> Array:
	var out := []
	if v is Array:
		for s: Variant in v:
			if s is String and s not in out:
				out.append(s)
	return out


## Chi sua nhung khoa duoc ke ten, khoa khac trong `d` de yen.
static func _fix(d: Dictionary, numbers: Array, names: Array = []) -> void:
	for k: String in numbers:
		if d.has(k):
			d[k] = _num(d[k])
	for k: String in names:
		if d.has(k) and not d[k] is String:
			d.erase(k)


func _mend() -> void:
	for k: String in BLANK:
		if typeof(war.get(k)) != typeof(BLANK[k]) and not (BLANK[k] is int and war.get(k) is float):
			war[k] = BLANK[k].duplicate(true) if BLANK[k] is Array or BLANK[k] is Dictionary else BLANK[k]
	for k: String in ["best", "gems", "xp", "cap", "dry"]:
		war[k] = _num(war.get(k))
	for k: String in ["stars", "hard"]:
		war[k] = _counts(war.get(k), 3)
	for k: String in ["up", "forge"]:
		war[k] = _counts(war.get(k), 99)
	for k: String in ["bag", "stats", "skill_xp"]:
		war[k] = _counts(war.get(k))
	war.skills = _counts(war.get("skills"), 1)
	for k: String in ["seen", "worn", "skins", "claimed", "heroes", "outfits", "arms"]:
		war[k] = _names(war.get(k))
	_fix(war.duel, ["cups", "top", "won", "lost", "run", "bad", "paid"])
	_fix(war.hunt, ["week", "down", "top", "best"])
	_fix(war.me, [], ["name", "pic", "frame"])
	war.orders = war.orders.filter(func(o: Variant) -> bool: return o is Dictionary and o.get("sku") is String and o.get("id") is String and o.get("state") is String)
	for o: Dictionary in war.orders:
		o.price = _num(o.get("price"))
		o.at = _num(o.get("at"), 99999999999)
	if war.card.has("from") and war.card.has("until"):
		_fix(war.card, ["from", "until"])
	else:
		war.card = {}
	var d: Dictionary = war.day
	if d.has("id") and d.get("q") is Array and d.get("n") is Dictionary and d.get("got") is Array:
		_fix(d, ["id"])
		d.q = _names(d.q)
		d.n = _counts(d.n)
		d.got = _names(d.got)
	else:
		war.day = {}
	if war.ads.has("day") and war.ads.get("seen") is Dictionary:
		_fix(war.ads, ["day"])
		war.ads.seen = _counts(war.ads.seen)
	else:
		war.ads = {}


# --- dong ho may
static func today() -> int:
	return int(Time.get_unix_time_from_datetime_dict(Time.get_date_dict_from_system()) / 86400)


## Ngay cua game chi di toi (Meta.today). Rieng khi ngay da ghi vuot qua xa hom nay thi do la may tung chay sai gio:
## keo moi so ngay ve hom nay ma khong lam moi, nen khong nhan qua hai lan va cung khong bi khoa qua hang nam. The thang giu du so ngay con lai.
func settle_clock(now: int) -> void:
	if int((war.get("day", {}) as Dictionary).get("id", -1)) - now <= BACK:
		return
	for o: Array in [["day", "id", now], ["ads", "day", now], ["hunt", "week", (now + 3) / 7]]:      # tuan: nhu Modes.week()
		var d: Dictionary = war.get(o[0], {})
		if int(d.get(o[1], -1)) > o[2]:
			d[o[1]] = o[2]
	var c: Dictionary = war.get("card", {})
	var ahead := int(c.get("from", 0)) - (now + 1)
	if ahead > 0 and int(c.from) <= int(c.until):
		c.from = int(c.from) - ahead
		c.until = int(c.until) - ahead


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


## Ghi du ra tep tam, kiem lai, roi moi doi ten: day bo nho hay bi tat giua chung thi ban cu van con.
func save() -> void:
	if not keep:
		return
	_rev += 1
	var path := _file()
	var text := JSON.stringify(to_dict()).to_utf8_buffer()
	_owed = true
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		push_warning("Khong ghi duoc tien trinh: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_buffer(text)
	f.flush()
	var bad := f.get_error() != OK
	f.close()
	f = FileAccess.open(path + ".tmp", FileAccess.READ)
	if bad or f == null or f.get_length() != text.size():
		f = null
		DirAccess.remove_absolute(path + ".tmp")
		push_warning("Khong ghi du tien trinh, giu ban truoc")
		return
	f.close()
	if FileAccess.file_exists(path) and not _sick:
		DirAccess.rename_absolute(path, path + ".bak")
	if DirAccess.rename_absolute(path + ".tmp", path) == OK:
		_owed = false
		_sick = false
