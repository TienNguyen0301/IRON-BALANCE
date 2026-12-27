extends SceneTree
## Kiem tra cua hang, quang cao va cac lo hong tien. Chay: godot --headless --path . -s tests/test_kinhdoanh.gd

var good := 0
var bad := 0
var P: Node
var Meta: GDScript
var Shop: GDScript
var Ads: GDScript


func ok(cond: bool, what: String) -> void:
	if cond:
		good += 1
	else:
		bad += 1
		print("HONG: ", what)


func _initialize() -> void:
	_run.call_deferred()


func blank(stars := 0) -> void:
	P.war = {"stars": {}, "up": {}, "weapon": "hammer", "best": 0, "seen": []}
	P.iron = 0
	Meta.w()
	for i in stars:
		P.war.stars[str(i + 1)] = 2


func wait(n := 2) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	P = root.get_node("Progress")
	P.keep = false
	Meta = load("res://game/flail/meta.gd")
	Shop = load("res://game/flail/shop.gd")
	Ads = load("res://game/core/ads.gd")
	_money()
	_clock()
	_trade()
	_prices()
	_counts()
	await _ad()
	await _screens()
	print("%d dat, %d hong" % [good, bad])
	quit(int(bad > 0))


# --- don hang
func _money() -> void:
	blank(6)
	var what: Dictionary = Shop.buy("gem_1")
	ok(what == {"gems": 120, "arm": "dragon", "core": 5} and P.war.orders.size() == 1 and P.war.orders[0].test, "don luu dau la chua thu tien that")
	ok(Shop.settle(P.war.orders[0].id).is_empty() and Meta.gems() == 120, "don da giao thi khong giao lai")
	Shop._buying = true
	ok(Shop.buy("gem_1").is_empty() and P.war.orders.size() == 1, "dang do mot don thi khong mo don khac")
	Shop._buying = false
	# da co bua Dau rong thi qua dau doi ra dung so Pha Le cua no
	blank(6)
	P.war.gems = 380
	ok(Meta.arm_buy("dragon") and Shop.first_what() == {"gems": 380, "core": 5}, "co bua roi thi qua dau la Pha Le")
	ok(Shop.buy("gem_1") == {"gems": 500, "core": 5} and Meta.gems() == 500 and P.war.arms.size() == 1, "khong nhan hai lan mot bua")
	# goi mot lan
	blank(6)
	for sku: String in Shop.PACKS:
		if not Shop.PACKS[sku].get("once", false) or not Shop.shown(sku):
			continue
		ok(not Shop.buy(sku).is_empty() and Shop.buy(sku).is_empty() and not Shop.shown(sku), "goi mot lan %s mua xong thi an" % sku)
	ok(Shop.star_offer() == "", "mua het thi khong moi nua")
	# goi Linh thoi ban khi sap du sao, va khi da co Linh
	blank(17)
	ok(Shop.shown("linh"), "34 sao con ban goi Linh")
	P.war.stars["18"] = 2
	ok(not Shop.shown("linh") and Shop.buy("linh").is_empty(), "sap du 45 sao thi thoi ban goi Linh")
	# the thang: the cu het han giao chung mot lan luu
	blank(6)
	Shop.buy("gem_1")
	P.war.card = {"from": Meta.today() - 10, "until": Meta.today() - 6}
	var had: int = Meta.gems()
	ok(Shop.buy("card").gems == 155 and Meta.gems() == had + 155 and Shop.card_left() == 30, "the moi giao kem phan con no cua the cu")
	# mat dien giua chung: ban luu o trang thai "paid" thi mo lai giao dung mot lan
	blank(6)
	var o: Dictionary = Shop.open_order("noads")
	o.state = "paid"
	var copy: Dictionary = JSON.parse_string(JSON.stringify(P.to_dict()))
	blank()
	ok(P.load_from(copy) and Shop.resume() == 1 and Shop.resume() == 0 and Meta.gems() == 100 and Ads.free_pass(), "don dang do giao dung mot lan sau khi mo lai")
	P.war.orders.append({"id": "x", "sku": "goi_cu_da_bo", "price": 1000, "at": 0, "state": "paid"})
	ok(Shop.resume() == 0, "goi khong con ban nua thi khong lam vo game")
	# khong am tien
	blank(6)
	for f: Callable in [func() -> Variant: return Meta.good_buy("potion"), func() -> Variant: return Meta.core_buy(), func() -> Variant: return Meta.hero_buy("thiet"),
			func() -> Variant: return Meta.outfit_buy("frost"), func() -> Variant: return Meta.skin_buy("fire"), func() -> Variant: return Meta.arm_buy("dragon"), func() -> Variant: return not Meta.chest_open("chest_gold").is_empty()]:
		ok(not f.call() and Meta.gems() == 0 and P.iron == 0, "het tien thi khong mua duoc, khong am")
	P.war.gems = 400
	ok(not Meta.outfit_buy("aodai") and Meta.gems() == 400, "chua co Linh thi khong ban ao cua Linh")
	P.war.gems = 0
	# ruong
	P.war.skins = ["fire", "storm"]
	P.war.gems = 45 * 12
	var again := false
	for i in 12:
		again = again or Meta.chest_open("chest_gold").has("skin")
	ok(not again, "du vet bua roi thi ruong khong dua lai vet cu")
	P.iron = 800
	had = Meta.gems()
	for i in 10:
		Meta.chest_open("chest")
	ok(Meta.gems() == had and P.iron == 0, "ruong go khong doi Sat ra Pha Le")


# --- doi ngay gio may
func _clock() -> void:
	blank(6)
	var real: int = Meta.today()
	Meta.day()
	ok(Meta.deal_buy(0) and Meta.gift_more(), "nhan qua ngay")
	var gift: Dictionary = Meta.gift_again()
	ok(not gift.is_empty() and Meta.gift_again().is_empty() and not Meta.gift_more(), "qua ngay chi nhan them mot lan")
	P.war.day.id = real + 1                    # nhu the da chinh may toi mai, nhan qua, roi chinh lai
	P.war.ads = {"day": real + 1, "seen": {"gems": 5}}
	ok(Meta.today() == real + 1 and Meta.deals()[0][3] and not Meta.deal_buy(0) and Ads.left("gems") == 0, "van dong ho lui lai thi khong nhan qua lan nua")
	P.war.day.id = real + 400
	P.war.ads.day = real + 400
	ok(Meta.today() == real and Meta.day().id == real and Meta.deals()[0][3] and Ads.left("gems") == 0, "may tung sai gio nhieu thi ve dung ngay, khong tang them")
	P.war.day.id = real - 1
	P.war.ads.day = real - 1
	ok(not Meta.deals()[0][3] and Ads.left("gems") == 5, "sang ngay moi thi co lai")


# --- doi Sat
func _trade() -> void:
	blank(6)
	P.iron = 9000
	var paid := 0
	for o: Array in Meta.TRADES.core:
		ok(Meta.trade_buy("core") == {"core": o[0]}, "doi duoc Loi")
		paid += o[1]
	ok(P.iron == 9000 - paid and Meta.Crew.cores() == 3 and Meta.trade_buy("core").is_empty() and P.iron == 9000 - paid, "het luot thi khong doi, khong tru Sat")
	var had: int = Meta.gems()
	ok(Meta.trade_buy("gems") == {"gems": 3} and Meta.trade_buy("gems") == {"gems": 3} and Meta.trade_buy("gems") == {"gems": 3} and Meta.trade_buy("gems").is_empty() and Meta.gems() == had + 9, "Pha Le doi moi ngay nhieu nhat 9")
	P.war.day.id = Meta.today() + 1
	ok(Meta.trade("core").is_empty() and Meta.trade_left("gems") == 0, "van dong ho lui lai khong doi them")
	P.war.day.id = Meta.today() - 400
	ok(Meta.trade_left("core") == 3 and Meta.trade("core")[1] == Meta.TRADES.core[0][1], "ngay moi co lai luot, gia ve muc dau")
	P.iron = 149
	ok(Meta.trade_buy("core").is_empty() and P.iron == 149 and Meta.trade_left("core") == 3, "thieu Sat thi khong mat luot")
	# core_need phai khop voi gia ren that cua crew.gd
	blank(6)
	var need: int = Meta.core_need()
	P.iron = 9999999
	P.war.bag.core = need
	for id: String in Meta.Campaign.WEAPONS:
		while Meta.Crew.forge(id):
			pass
	ok(Meta.Crew.cores() == 0 and Meta.core_need() == 0 and Meta.trade_buy("core").is_empty(), "ren het %d Loi thi vua du, khong doi nua" % need)
	# ten goi lay tu ten nhan vat
	ok(Meta.Crew.HEROES.linh.name in Shop.title("linh") and Shop.title("khong_co") == "khong_co", "ten goi theo ten nhan vat")


# --- gia
func _prices() -> void:
	blank(6)
	var gem2: float = 2.0 * Shop.PACKS.gem_2.what.gems / Shop.PACKS.gem_2.price
	for sku: String in Shop.PACKS:
		var p: Dictionary = Shop.PACKS[sku]
		if p.get("once", false) and sku != "gold":
			var all: float = Shop.worth(sku) * float(Shop.PACKS.gem_2.what.gems) / Shop.PACKS.gem_2.price
			ok(all / p.price >= gem2 * 0.95, "goi %s khong thua lan nap gap doi" % sku)
	var day := 0
	for n: int in Shop.AD_GEMS:
		day += n
	ok(day == 15 and Shop.AD_GEMS.size() == Ads.PLACES.gems and Shop.ad_gems(5) == 2 and Shop.ad_gems(1) == 4, "Pha Le quang cao ca ngay bang the thang")
	for sku: String in Shop.PACKS:
		ok(ResourceLoader.exists("res://assets/ui/%s.png" % Shop.PACKS[sku].pic), "hinh goi " + sku)


# --- luot quang cao
func _counts() -> void:
	blank(6)
	for place: String in Ads.PLACES:
		var n := 0
		while n < 50 and Ads.watch(place):
			n += 1
		ok(n == Ads.PLACES[place] and Ads.left(place) == 0, "luot %s moi ngay" % place)


## Phan chieu: tu dung mot quang cao, tua dong ho cua no.
func _ad() -> void:
	blank(6)
	for i in Ads.REEL.size():
		ok(Ads.words(Ads.REEL[i]).size() == 5 and ResourceLoader.exists("res://assets/ui/%s.jpg" % Ads.REEL[i][2]), "mau quang cao %d" % i)
	P.war.heroes = ["linh", "thiet", "loi", "da"]
	Ads._next = 0
	ok(Ads._pick()[1] == "dragon" and Ads._pick()[0] == "hunt", "khong moi thu da co")
	for early: bool in [false, true]:
		var got := [null]
		var ad: CanvasLayer = Ads.new()
		root.add_child(ad)
		var run := func() -> void: got[0] = await ad._show()
		run.call()
		await wait()
		ok(paused and got[0] == null, "dang chieu thi game dung")
		ad._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		var left: float = ad._left
		await wait(5)
		ok(ad._left == left, "an app thi dung dem")
		ad._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		await wait(5)
		ok(ad._left < left, "mo lai thi dem tiep")
		ad._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		left = ad._left
		await wait(5)
		ok(ad._ask != null and ad._left == left and got[0] == null, "nut lui thi hoi, khong tat ngay")
		if early:
			(ad.find_child("Drop", true, false) as Button).pressed.emit()
			await wait()
			ok(got[0] == false and not paused, "bo ngang thi khong thuong, game chay lai")
		else:
			ad._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			ok(ad._ask == null, "lui lan nua thi xem tiep")
			ok(not ad._take.visible, "chua het gio thi chua co nut nhan")
			ad._tick(9.0)
			ok(ad._take.visible and got[0] == null, "het gio thi hien nut nhan, khong tu tat")
			ad._take.pressed.emit()
			ad._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			await wait()
			ok(got[0] == true and not paused and not root.disable_3d, "xem het thi duoc thuong")
		ad.queue_free()
		await wait()


# --- man hinh
func _screens() -> void:
	blank(6)
	P.open_screen = "treasury"
	change_scene_to_file("res://game/menu/menu.tscn")
	await wait(4)
	var m: Node = current_scene
	# bam hai lan lien: mot don
	var b := m._root.find_child("Pack_gem_2", true, false) as Button
	m.vault._busy = true
	b.pressed.emit()
	ok(P.war.orders.is_empty(), "dang xu ly thi bam nua khong mua")
	m.vault._busy = false
	b.pressed.emit()
	await wait()
	ok(P.war.orders.size() == 1 and Meta.gems() == 300 and m._pop != null, "bam gia la nhan hang luon")
	# xem quang cao lay Pha Le
	m._close_pop()
	var had: int = Meta.gems()
	for n: int in Shop.AD_GEMS:
		(m._root.find_child("Free_gems", true, false) as Button).pressed.emit()
		await wait()
		had += n
		ok(Meta.gems() == had, "lan xem nay duoc %d" % n)
	ok((m._root.find_child("Free_gems", true, false) as Button).disabled, "het luot thi nut mo di")
	# gioi han
	m._close_pop()
	Shop.set_cap(200000)
	m.vault.buy("gem_6")
	ok(m._pop != null and Meta.gems() == had, "vuot gioi han thi bao, khong giao")
	Shop.set_cap(0)
	# goi dai han da mua thi ghi "Da co"
	m.vault.buy("noads")
	await wait()
	m.show_screen("offers")
	await wait()
	ok((m._root.find_child("Pack_noads", true, false) as Button).disabled, "goi da co thi khong bam mua lai duoc")
	m.show_screen("home")
	m.vault.confirm("starter")
	ok(m._pop.find_child("Pack_starter", true, false) != null and Shop.bought("starter") == 0, "bien o sanh mo the hang")
	m.vault.look_hero = "linh"
	m.vault.page = "wear"
	m.show_screen("crew")
	await wait()
	ok((m._root.find_child("Wear_", true, false) as Button).disabled and (m._root.find_child("Wear_aodai", true, false) as Button).disabled, "chua co nguoi thi khong mac, khong mua bo do rieng")
	P.iron = 500
	m.show_screen("market")
	await wait(4)
	var tr := m._root.find_child("Trade_core", true, false) as Button
	var cores_had: int = Meta.Crew.cores()
	ok(tr != null and not tr.disabled, "cho co muc doi Sat")
	tr.pressed.emit()
	await wait(4)
	ok(Meta.Crew.cores() == cores_had + 1 and P.iron == 350, "bam gia la doi ngay")
	# khong con chu cho thu, khong noi da tru tien
	for id: String in ["offers", "treasury", "market", "crew"]:
		m.show_screen(id)
		await wait()
		_words(m, id)
	m.vault.history()
	_words(m, "lich su")
	m.vault.look("card")
	_words(m, "the hang")


func _words(m: Node, id: String) -> void:
	for n: Node in m.find_children("*", "", true, false):
		if n is Label or n is Button:
			var t := String(n.text).to_lower()
			for w: String in ["thử", "đã trừ", "thanh toán", "không trừ"]:
				ok(not (w in t and "thử thách" not in t and "thử lại" not in t), "man %s con chu '%s': %s" % [id, w, t])
