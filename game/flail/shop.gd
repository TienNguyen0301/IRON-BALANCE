extends RefCounted
## Kho bau: cac goi mua bang tien that, so don hang, the thang, lo trinh vang, gioi han nap.
## CHUA NOI CONG THANH TOAN: bam gia la giao hang luon, khong tru tien ai. TRUOC KHI LEN CUA HANG PHAI noi vao ham charge() roi doi WIRED thanh true.
## Khong dat class_name de goi cap nhat chay duoc tren APK dang cai.

const Meta := preload("res://game/flail/meta.gd")

const WIRED := false                     ## da noi cong thanh toan that chua; don luc chua noi deu ghi test = true (chua thu tien)
const CARD_DAYS := 30
const CARD_GEMS := 15
const CAPS := [0, 200000, 500000, 1000000]      ## muc gioi han nap moi thang, 0 = khong dat
## Ma goi -> ten, gia (dong), nhan gi. `once`: mua mot lan; `twice`: lan dau nhan doi; `from`: qua man nay moi hien.
const PACKS := {
	"starter": {"name": "Gói Khởi Đầu", "pic": "shop/bundle", "price": 29000, "once": true, "from": 3,
		"what": {"gems": 80, "iron": 400, "core": 4, "outfit": "dawn"}},
	"card": {"name": "Thẻ Tháng", "pic": "shop/card", "price": 59000, "what": {"gems": 80}},
	"gold": {"name": "Lộ Trình Vàng", "pic": "shop/ticket", "price": 99000, "once": true, "what": {"outfit": "royal"}},
	"linh": {"name": "Gói Nhân Vật", "pic": "hero/linh", "price": 79000, "once": true, "from": 5,
		"what": {"hero": "linh", "gems": 200, "core": 6}},
	"noads": {"name": "Bỏ Quảng Cáo", "pic": "shop/noads", "price": 79000, "once": true, "what": {"gems": 100}},
	"trip_1": {"name": "Gói Cầu Vực", "pic": "shop/trip_1", "price": 39000, "once": true, "from": 5, "what": {"gems": 150, "iron": 500, "core": 5, "potion": 3}},
	"trip_2": {"name": "Gói Đèo Băng", "pic": "shop/trip_2", "price": 49000, "once": true, "from": 10, "what": {"gems": 200, "iron": 700, "core": 6, "keg": 4}},
	"trip_4": {"name": "Gói Xưởng Máy", "pic": "shop/trip_4", "price": 69000, "once": true, "from": 20, "what": {"gems": 290, "iron": 1000, "core": 9, "cards": 4}},
	"gem_1": {"name": "Nhúm Pha Lê", "pic": "shop/gem_1", "price": 22000, "twice": true, "what": {"gems": 60}},
	"gem_2": {"name": "Túi Pha Lê", "pic": "shop/gem_2", "price": 49000, "twice": true, "what": {"gems": 150}},
	"gem_3": {"name": "Thùng Pha Lê", "pic": "shop/gem_3", "price": 119000, "twice": true, "what": {"gems": 390}},
	"gem_4": {"name": "Rương Pha Lê", "pic": "shop/gem_4", "price": 249000, "twice": true, "what": {"gems": 860}},
	"gem_5": {"name": "Xe Pha Lê", "pic": "shop/gem_5", "price": 499000, "twice": true, "what": {"gems": 1800}},
	"gem_6": {"name": "Hầm Pha Lê", "pic": "shop/gem_6", "price": 999000, "twice": true, "what": {"gems": 3800}},
}


## Qua kem lan mua dau tien, goi nao cung duoc.
const FIRST := {"arm": "dragon", "core": 5}
## Sap du sao de co Linh mien phi thi thoi ban goi Linh, khoi mua roi tiec.
const LINH_SOON := 36
## Pha Le cho tung lan xem quang cao trong ngay: ca ngay 15, bang the thang.
const AD_GEMS := [2, 3, 3, 3, 4]
const AD_MONTH := 450                    ## mot thang Pha Le xem quang cao, de tinh gia tri goi Bo quang cao

static var _buying := false              ## dang mua do mot don, bam nua thi bo qua


## Lan xem ke tiep duoc bao nhieu; `left`: con may lan hom nay.
static func ad_gems(left: int) -> int:
	return AD_GEMS[clampi(AD_GEMS.size() - left, 0, AD_GEMS.size() - 1)]


## Qua lan dau; da co bua Dau rong roi thi doi ra dung so Pha Le cua no.
static func first_what() -> Dictionary:
	if FIRST.arm in Meta.w().arms:
		return {"gems": int(Meta.Campaign.WEAPONS[FIRST.arm].gems), "core": FIRST.core}
	return FIRST


static func first_open() -> bool:
	return not orders().any(func(o: Dictionary) -> bool: return o.state == "given")


## Ten goi de hien: goi nhan vat va goi vung dat lay ten that o crew.gd, campaign.gd.
static func title(sku: String) -> String:
	if not PACKS.has(sku):
		return sku
	var p: Dictionary = PACKS[sku]
	if p.what.has("hero"):
		return "Gói %s" % Meta.Crew.HEROES[p.what.hero].name
	if sku.begins_with("trip_"):
		return "Gói %s" % Meta.Campaign.REGIONS[int(p.from) / 5].name
	return p.name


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
	if sku == "linh" and (Meta.Crew.has_hero("linh") or Progress.war_total() >= LINH_SOON):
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
	if sku == "noads":
		sum += AD_MONTH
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
		return "Gói này không còn bán"
	var cap := int(Meta.w().cap)
	if cap > 0 and month_spent() + int(PACKS[sku].price) > cap:
		return "Vượt giới hạn nạp %s mỗi tháng" % money(cap)
	return ""


## Mo don truoc khi hoi cong thanh toan, de dut giua chung van con dau vet.
static func open_order(sku: String) -> Dictionary:
	var o := {"id": "IB%d%04d" % [int(Time.get_unix_time_from_system()), orders().size()], "sku": sku, "price": PACKS[sku].price, "at": int(Time.get_unix_time_from_system()), "state": "open", "test": not WIRED}
	orders().append(o)
	Progress.save()
	return o


## CHO DUY NHAT noi cong thanh toan. Hien chua noi nen luon cho qua va KHONG TRU TIEN.
## Khi noi: mo bang thanh toan cua cua hang cho order.sku, `await` ket qua, kiem bien lai, roi moi tra ve true.
## Don dang "open" luc mo lai game thi phai hoi cua hang truoc khi bo (xem resume).
static func charge(_order: Dictionary) -> bool:
	return true


## Giao hang cho mot don da tra. Moi don chi giao dung mot lan, goi lai cung khong nhan them.
static func settle(id: String) -> Dictionary:
	for o: Dictionary in orders():
		if o.id != id or o.state != "paid" or not PACKS.has(o.sku):
			continue
		var what := content(o.sku)
		if first_open():
			var plus := first_what()
			for k: String in plus:
				what[k] = int(what.get(k, 0)) + int(plus[k]) if plus[k] is int else plus[k]
		if o.sku == "card":
			what.gems = int(what.gems) + _extend_card()
		o.state = "given"
		Meta.give(what)              # ham nay ghi tep, nen trang thai don va hang duoc luu cung luc
		return what
	return {}


## Mua tron mot goi. Tra ve do nhan duoc, rong neu khong mua duoc. Goi bang await vi cong thanh toan that se bat cho.
static func buy(sku: String) -> Dictionary:
	if _buying or refuse(sku) != "":
		return {}
	_buying = true
	var o := open_order(sku)
	@warning_ignore("redundant_await")
	var ok: bool = await charge(o)
	_buying = false
	if not ok:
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
## Noi them ngay. Tra ve Pha Le con no cua the cu da het han, de giao chung mot lan luu voi goi moi.
static func _extend_card() -> int:
	var c: Dictionary = Meta.w().card
	var today := Meta.today()
	if int(c.get("until", -1)) >= today:
		c.until = int(c.until) + CARD_DAYS
		return 0
	var owed := card_due() * CARD_GEMS
	c.from = today
	c.until = today + CARD_DAYS - 1
	return owed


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


## Goi nen gioi thieu: goi khoi dau loi nhat nen di truoc, roi toi goi hanh trang moi nhat.
static func star_offer() -> String:
	for sku: String in ["starter", "trip_4", "trip_2", "trip_1"]:
		if shown(sku):
			return sku
	return ""
