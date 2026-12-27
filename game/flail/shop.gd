extends RefCounted
## Kho bau: cac goi mua bang tien that, so don hang, the thang, lo trinh vang, gioi han nap.
## Ban nay o che do CHOI THU: khong noi cong thanh toan nao va khong tru tien. Khi co tai khoan cua hang thi chi thay ham charge().
## Khong dat class_name de goi cap nhat chay duoc tren APK dang cai.

const Meta := preload("res://game/flail/meta.gd")

const TEST := true
const CARD_DAYS := 30
const CARD_GEMS := 15
const CAPS := [0, 200000, 500000, 1000000]      ## muc gioi han nap moi thang, 0 = khong dat
## Ma goi -> ten, gia (dong), nhan gi. `once`: mua mot lan; `twice`: lan dau nhan doi; `from`: qua man nay moi hien.
const PACKS := {
	"starter": {"name": "Gói khởi đầu", "pic": "shop/bundle", "price": 29000, "once": true, "from": 3,
		"what": {"gems": 80, "iron": 400, "core": 4, "outfit": "dawn"}},
	"card": {"name": "Thẻ tháng", "pic": "shop/card", "price": 59000, "what": {"gems": 80}},
	"gold": {"name": "Lộ trình vàng", "pic": "shop/ticket", "price": 99000, "once": true, "what": {"outfit": "royal"}},
	"linh": {"name": "Gói Linh", "pic": "hero/linh", "price": 79000, "once": true, "from": 5,
		"what": {"hero": "linh", "gems": 100, "core": 6}},
	"trip_1": {"name": "Hành trang Cầu Vực", "pic": "shop/bundle", "price": 39000, "once": true, "from": 5, "what": {"gems": 100, "iron": 500, "core": 5, "potion": 3}},
	"trip_2": {"name": "Hành trang Đèo Băng", "pic": "shop/bundle", "price": 49000, "once": true, "from": 10, "what": {"gems": 130, "iron": 700, "core": 6, "keg": 4}},
	"trip_4": {"name": "Hành trang Xưởng Máy", "pic": "shop/bundle", "price": 69000, "once": true, "from": 20, "what": {"gems": 190, "iron": 1000, "core": 9, "cards": 4}},
	"gem_1": {"name": "Nhúm Pha Lê", "pic": "shop/gem_1", "price": 22000, "twice": true, "what": {"gems": 60}},
	"gem_2": {"name": "Túi Pha Lê", "pic": "shop/gem_2", "price": 49000, "twice": true, "what": {"gems": 150}},
	"gem_3": {"name": "Thùng Pha Lê", "pic": "shop/gem_3", "price": 119000, "twice": true, "what": {"gems": 390}},
	"gem_4": {"name": "Rương Pha Lê", "pic": "shop/gem_4", "price": 249000, "twice": true, "what": {"gems": 860}},
	"gem_5": {"name": "Xe Pha Lê", "pic": "shop/gem_5", "price": 499000, "twice": true, "what": {"gems": 1800}},
	"gem_6": {"name": "Hầm Pha Lê", "pic": "shop/gem_6", "price": 999000, "twice": true, "what": {"gems": 3800}},
}


## Qua kem lan mua dau tien, goi nao cung duoc.
const FIRST := {"arm": "dragon", "core": 5}


static func first_open() -> bool:
	return not orders().any(func(o: Dictionary) -> bool: return o.state == "given")


static func money(dong: int) -> String:
	var s := str(dong)
	var i := s.length() - 3
	while i > 0:
		s = s.insert(i, ".")
		i -= 3
	return s + "đ"


# --- so don
static func orders() -> Array:
	return Meta.w().orders


static func bought(sku: String) -> int:
	return orders().filter(func(o: Dictionary) -> bool: return o.sku == sku and o.state == "given").size()


## Dang ban goi nay cho nguoi choi nay khong.
static func shown(sku: String) -> bool:
	var p: Dictionary = PACKS[sku]
	if p.get("once", false) and bought(sku) > 0:
		return false
	if sku == "linh" and Meta.Crew.has_hero("linh"):
		return false
	return not p.has("from") or Progress.war_stars(p.from) > 0


## Se nhan gi neu mua luc nay (lan dau mua goi Pha Le thi gap doi).
static func content(sku: String) -> Dictionary:
	var p: Dictionary = PACKS[sku]
	var out: Dictionary = p.what.duplicate()
	if p.get("twice", false) and bought(sku) == 0:
		out.gems = int(out.gems) * 2
	return out


## Mua le tung mon trong goi thi het khoang bao nhieu: gia Pha Le trong game, tinh theo goi Tui Pha Le.
static func worth(sku: String) -> int:
	var sum := 0.0
	var what: Dictionary = PACKS[sku].what
	for k: String in what:
		match k:
			"gems": sum += float(what[k])
			"iron": sum += float(what[k]) * 0.06
			"core": sum += float(what[k]) * Meta.CORE_PACK[1] / Meta.CORE_PACK[0]
			"hero": sum += Meta.Crew.HEROES[what[k]].gems
			"outfit": sum += 120.0
			"arm": sum += 380.0
			_: sum += float(what[k]) * Meta.GOODS[k][3] * 0.06
	return int(sum * PACKS.gem_2.price / PACKS.gem_2.what.gems / 1000.0) * 1000


static func month(at: int) -> String:
	return Time.get_date_string_from_unix_time(at).left(7)


static func month_spent() -> int:
	var now := month(int(Time.get_unix_time_from_system()))
	var sum := 0
	for o: Dictionary in orders():
		if o.state == "given" and month(int(o.at)) == now:
			sum += int(o.price)
	return sum


## Rong neu duoc mua, khong thi la ly do.
static func refuse(sku: String) -> String:
	if not PACKS.has(sku) or not shown(sku):
		return "Gói này không còn bán."
	var cap := int(Meta.w().cap)
	if cap > 0 and month_spent() + int(PACKS[sku].price) > cap:
		return "Vượt giới hạn %s mỗi tháng bạn đã đặt." % money(cap)
	return ""


## Mo don truoc khi hoi cong thanh toan, de dut giua chung van con dau vet.
static func open_order(sku: String) -> Dictionary:
	var o := {"id": "IB%d%04d" % [int(Time.get_unix_time_from_system()), orders().size()], "sku": sku, "price": PACKS[sku].price, "at": int(Time.get_unix_time_from_system()), "state": "open", "test": TEST}
	orders().append(o)
	Progress.save()
	return o


## Hoi cong thanh toan. Ban choi thu coi nhu da tra; ban that phai cho cua hang xac nhan bien lai.
static func charge(_order: Dictionary) -> bool:
	return TEST


## Giao hang cho mot don da tra. Moi don chi giao dung mot lan, goi lai cung khong nhan them.
static func settle(id: String) -> Dictionary:
	for o: Dictionary in orders():
		if o.id != id or o.state != "paid":
			continue
		var what := content(o.sku)
		if first_open():
			for k: String in FIRST:
				what[k] = int(what.get(k, 0)) + int(FIRST[k]) if FIRST[k] is int else FIRST[k]
		o.state = "given"
		if o.sku == "card":
			_extend_card()
		Meta.give(what)              # ham nay ghi tep, nen trang thai don va hang duoc luu cung luc
		return what
	return {}


## Mua tron mot goi. Tra ve do nhan duoc, rong neu khong mua duoc.
static func buy(sku: String) -> Dictionary:
	if refuse(sku) != "":
		return {}
	var o := open_order(sku)
	if not charge(o):
		o.state = "failed"
		Progress.save()
		return {}
	o.state = "paid"
	Progress.save()
	return settle(o.id)


## Mo game lai: giao not don da tra ma chua kip giao, bo don mo do dang.
static func resume() -> int:
	var n := 0
	for o: Dictionary in orders():
		if o.state == "paid":
			n += int(not settle(o.id).is_empty())
		elif o.state == "open":
			o.state = "failed"
	return n


static func set_cap(value: int) -> void:
	Meta.w().cap = value
	Progress.save()


# --- the thang: moi ngay 15 Pha Le, ngay nao quen vao thi hom sau van nhan bu
static func _extend_card() -> void:
	var c: Dictionary = Meta.w().card
	var today := Meta.today()
	if int(c.get("until", -1)) < today:
		if card_due() > 0:           # con ngay chua nhan cua the cu
			card_claim()
		c.from = today
		c.until = today + CARD_DAYS - 1
	else:
		c.until = int(c.until) + CARD_DAYS


static func card_left() -> int:
	return maxi(0, int(Meta.w().card.get("until", -1)) - Meta.today() + 1)


static func card_due() -> int:
	var c: Dictionary = Meta.w().card
	return 0 if c.is_empty() else maxi(0, mini(Meta.today(), int(c.until)) - int(c.from) + 1)


static func card_claim() -> Dictionary:
	var n := card_due()
	if n <= 0:
		return {}
	Meta.w().card.from = mini(Meta.today(), int(Meta.w().card.until)) + 1
	var what := {"gems": CARD_GEMS * n}
	Meta.give(what)
	return what


## Goi nen gioi thieu o sanh: goi hanh trang moi nhat, khong thi goi khoi dau.
static func star_offer() -> String:
	for sku: String in ["trip_4", "trip_2", "trip_1", "starter"]:
		if shown(sku):
			return sku
	return ""
