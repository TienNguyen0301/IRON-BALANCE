extends SceneTree
## Do ben cua tep luu, dong ho may, am thanh, muc do hoa. Chay trong thu muc tam, khong dung toi tien trinh that.
## bash tools/godot.sh --headless --path . -s tests/test_ondinh.gd

var good := 0
var wrong := 0
var dir := ""


func ok(yes: bool, what: String) -> void:
	if yes:
		good += 1
	else:
		wrong += 1
		print("HONG: ", what)


func _initialize() -> void:
	run.call_deferred()


func put(tail: String, text: String) -> void:
	var f := FileAccess.open(dir.path_join("progress.json" + tail), FileAccess.WRITE)
	f.store_string(text)
	f.close()


func got(tail: String) -> String:
	var p := dir.path_join("progress.json" + tail)
	return FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""


func wipe() -> void:
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))


## Mo game lai: mot ban Progress moi doc tu thu muc tam.
func boot() -> Node:
	var p: Node = (load("res://game/core/progress.gd") as GDScript).new()
	p.home = dir
	p.restore()
	return p


func save_text(iron: int, rev := 0, more := {}) -> String:
	var d := {"schemaVersion": 2, "iron": iron, "stars": {}, "war": {"stars": {"1": 3}, "gems": 7}}
	if rev > 0:
		d.rev = rev
	d.merge(more, true)
	return JSON.stringify(d)


func run() -> void:
	root.get_node("Progress").keep = false
	dir = OS.get_cache_dir().path_join("chainfall_test_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	files()
	values()
	clock()
	wipe()
	DirAccess.remove_absolute(dir)
	await sound()
	gfx()
	print("%d dat, %d hong" % [good, wrong])
	quit(int(wrong > 0))


func files() -> void:
	var p := boot()
	ok(p.iron == 0 and p.war.gems == 0, "chua co tep thi bat dau tu dau")
	p.iron = 55
	p.save()
	p.iron = 66
	p.save()
	ok(boot().iron == 66 and got(".tmp") == "" and got(".bak").contains("55"), "ghi roi doc lai, giu mot ban truoc")
	wipe(); put("", '{"schemaVersion":2,"iron":9'); put(".bak", save_text(40))
	p = boot()
	ok(p.iron == 40 and got(".bad").contains('"iron":9'), "tep cut thi lay ban du phong va giu ban hong")
	p.save()
	ok(got(".bak").contains("40") and boot().iron == 40, "ban hong khong de len ban du phong")
	wipe(); put("", "\u0001rac~~"); put(".bak", "[]")
	ok(boot().iron == 0, "ca hai tep hong thi van vao duoc game")
	wipe(); put("", "")
	ok(boot().iron == 0, "tep rong")
	wipe(); put(".tmp", save_text(80, 9)); put(".bak", save_text(70, 8))
	ok(boot().iron == 80, "tat giua hai lan doi ten: tep tam moi nhat duoc dung")
	wipe(); put("", save_text(70, 8)); put(".tmp", save_text(80, 9))
	ok(boot().iron == 80, "tat ngay truoc khi doi ten: tep tam moi hon thang")
	wipe(); put("", save_text(70, 8)); put(".tmp", save_text(80, 9).left(30))
	ok(boot().iron == 70, "tep tam ghi do thi bo qua")
	wipe(); put("", save_text(70)); put(".tmp", save_text(20, 5))
	ok(boot().iron == 70, "tep cua ban cu khong co so lan ghi thi khong bi tep tam cu de len")
	wipe(); put("", save_text(70, 8)); DirAccess.make_dir_absolute(dir.path_join("progress.json.tmp"))
	p = boot(); p.iron = 1; p.save()
	ok(p._owed and boot().iron == 70, "khong ghi duoc thi ban cu van con va nho la con no")
	DirAccess.remove_absolute(dir.path_join("progress.json.tmp"))
	p.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	ok(not p._owed and boot().iron == 1, "ghi duoc tro lai thi tra no")
	wipe(); put("", save_text(500, 3, {"schemaVersion": 3, "guild": {"id": "a"}, "war": {"gems": 44, "stars": {"1": 2}, "pets": ["meo"]}}))
	var was := got("")
	p = boot()
	ok(p.iron == 500 and p.war.gems == 44, "ban luu cua ban game moi hon van doc duoc phan hieu duoc")
	p.save(); p.save(); p.save()
	ok(got(".v3") == was, "ban luu moi hon duoc cat nguyen ven")
	var now: Dictionary = JSON.parse_string(got(""))
	ok(now.guild.id == "a" and now.war.pets == ["meo"], "khoa la khong bi mat khi ghi lai")
	ok(boot().iron == 500 and got(".v3") == was, "mo lan sau van on")
	wipe(); put("", JSON.stringify({"schemaVersion": 1, "stars": {"1": 3}, "sound": false}))
	p = boot()
	ok(p.stars_of(1) == 3 and p.iron > 0 and not p.sound and p.music, "ban luu doi dau")


func values() -> void:
	wipe(); put("", save_text(0, 0, {"iron": -50, "stars": "x", "sound": "co", "seen": 4, "workshop": [1], "war": {
		"stars": {"1": 99, "2": -4, "3": "ba"}, "gems": -9, "xp": 1e300, "best": "5", "bag": {"core": -3, "potion": 2, "keg": []}, "up": [], "worn": "boots", "skins": ["fire", 5, "fire"],
		"day": {"id": 3}, "orders": [1, {"sku": "card"}, {"sku": "gem_1", "id": "a", "state": "given", "price": -5}], "card": {"from": 1}, "duel": {"cups": -400, "top": [], "log": ["w"]},
		"hunt": {"week": "x"}, "me": {"name": 5, "pic": "an"}, "ads": {"day": 5}, "cap": null, "hero": 7, "claimed": {}}}))
	var p := boot()
	ok(p.iron == 0 and p.war.gems == 0 and p.war.xp == p.MOST and p.war.best == 0, "so am, so qua lon, chu thay cho so")
	ok(p.stars == {} and p.sound and p.seen == [] and p.workshop == {}, "kieu sai o tang ngoai")
	ok(p.war.stars == {"1": 3, "2": 0} and p.war_total() == 3, "sao ngoai 0..3")
	ok(p.war.bag == {"core": 0, "potion": 2} and p.war.up == {} and p.war.worn == [] and p.war.skins == ["fire"], "tui do va danh sach")
	ok(p.war.day == {} and p.war.ads == {} and p.war.card == {} and p.war.hero == "an", "so ngay thieu khoa thi lam lai")
	ok(p.war.orders.size() == 1 and p.war.orders[0].price == 0 and p.war.orders[0].at == 0, "don hang hong bi bo, don lanh con")
	ok(p.war.duel == {"cups": 0, "top": 0, "log": ["w"]} and p.war.me == {"pic": "an"}, "ho so va dau truong")
	for junk: String in ['{"schemaVersion":2,"war":[]}', '{"schemaVersion":2,"war":{"stars":null,"duel":7}}', '{"schemaVersion":"hai"}', '{"schemaVersion":[]}', "null", "7", '"a"', '{"schemaVersion":2,"iron":1e999}']:
		wipe(); put("", junk)
		p = boot()
		ok(p.war.has("duel") and p.war.duel is Dictionary and p.war.stars is Dictionary and p.iron >= 0 and p.war.size() >= p.BLANK.size(), "noi dung la: " + junk)
	# cat tep that tai moi cho
	wipe()
	p = boot(); p.iron = 321; p.war.stars = {"1": 3, "2": 1}; p.save()
	var whole := got("")
	var bad := 0
	for n in range(0, whole.length(), 7):
		wipe(); put("", whole.left(n)); put(".bak", save_text(12))
		bad += int(boot().iron != 12)
	ok(bad == 0, "cat tep o %d cho khac nhau deu ve ban du phong" % (whole.length() / 7))


func clock() -> void:
	wipe()
	var p := boot()
	var day: int = p.today()
	p.war.day = {"id": day + 40, "q": ["a"], "n": {"kills": 5}, "got": ["d0", "a"]}
	p.war.ads = {"day": day + 40, "seen": {"gems": 5}}
	p.war.hunt = {"week": (day + 40 + 3) / 7, "down": 4}
	p.war.card = {"from": day + 41, "until": day + 60}
	p.settle_clock(day)
	ok(p.war.day.id == day and "d0" in p.war.day.got and p.war.ads.day == day and p.war.ads.seen.gems == 5, "chinh gio lui khong duoc nhan qua lan nua")
	ok(p.war.hunt.week == (day + 3) / 7 and p.war.hunt.down == 4, "san trum cung vay")
	ok(p.war.card == {"from": day + 1, "until": day + 20}, "the thang giu dung 20 ngay con lai")
	p.war.day = {"id": day + 5, "q": [], "n": {}, "got": ["d0"]}
	p.war.card = {"from": day + 6, "until": day + 20}
	p.settle_clock(day)
	ok(p.war.day.id == day + 5 and p.war.card.from == day + 6, "lui it ngay thi theo luat cua Meta: ngay khong lui")
	var Meta: GDScript = load("res://game/flail/meta.gd")
	ok(Meta.BACK == p.BACK and Meta.today() == day, "Progress va Meta cung mot cach tinh ngay")
	ok(Meta.FRESH.keys().all(func(k: String) -> bool: return p.BLANK.has(k)), "moi khoa cua Meta.FRESH deu co trong Progress.BLANK")


## Phan nay can co am thanh that nen chi chay khi mo co hinh: bo --headless.
func sound() -> void:
	var P := root.get_node("Progress")
	var x := root.get_node("Sfx")
	x.play("khong_co_tieng_nay")
	x.music("khong_co_ban_nay")
	ok(true, "thieu tep")
	if DisplayServer.get_name() == "headless":
		print("bo qua phan am thanh (dang headless)")
		return
	P.sound = true
	P.music = true
	x.music("menu")
	await create_timer(1.3).timeout
	var a: AudioStreamPlayer = x._decks[x._deck]
	ok(a.playing and absf(a.volume_db - x.LOUD) < 0.5, "nhac sanh len du to")
	x.music("menu")
	ok(x._decks[x._deck] == a, "goi lai cung ban thi khong choi lai tu dau")
	x.music("battle")
	await create_timer(0.45).timeout
	var b: AudioStreamPlayer = x._decks[x._deck]
	ok(a != b and a.playing and b.playing and a.volume_db < x.LOUD and b.volume_db < x.LOUD, "giua luc doi thi hai ban cung keu, deu nho hon")
	Engine.time_scale = 0.1                  # cu ha guc: nhac van phai doi xong dung hen
	await create_timer(1.0, true, false, true).timeout
	Engine.time_scale = 1.0
	ok(not a.playing and absf(b.volume_db - x.LOUD) < 0.5, "doi xong thi ban cu tat, ke ca khi game dang cham lai")
	x.duck(true)
	await create_timer(0.5).timeout
	ok(absf(b.volume_db - x.LOUD - x.LOW) < 0.5, "ha nho nhac")
	x.duck(false)
	await create_timer(0.5).timeout
	ok(absf(b.volume_db - x.LOUD) < 0.5, "tra lai nhac")
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var at := b.get_playback_position()
	await create_timer(0.3).timeout
	ok(b.stream_paused and b.get_playback_position() - at < 0.1, "an ung dung thi nhac dung")
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await create_timer(0.3).timeout
	ok(b.playing and not b.stream_paused, "tro lai thi nhac chay tiep")
	P.music = false
	x.refresh_music()
	await create_timer(1.2).timeout
	ok(not a.playing and not b.playing, "tat nhac")
	x.music("menu")
	ok(not x._decks[0].playing and not x._decks[1].playing, "dang tat ma doi canh thi van im")
	P.music = true
	x.refresh_music()
	await create_timer(0.2).timeout
	ok(x._decks[x._deck].playing and x._on == "menu", "bat lai thi dung ban cua canh dang o")
	var busy := func() -> int: return x._players.filter(func(p: AudioStreamPlayer) -> bool: return p.playing).size()
	await create_timer(1.0).timeout
	for i in 6:
		x.play("slam")
	ok(busy.call() == 1, "cung mot khung chi keu mot lan")
	x.play("win")
	for f: String in ["boom", "coin", "ice", "roar", "gate", "whirl", "wave", "ready", "plate", "quake", "flame", "fall", "bolt", "chain", "snap", "warn"]:
		x.play(f)
	ok(x._players.any(func(p: AudioStreamPlayer) -> bool: return p.playing and p.get_meta("id") == "win"), "het giong thi khong cat tieng thang tran")
	P.sound = false
	x.refresh_music()
	ok(busy.call() == 0, "tat am thanh thi im ngay")
	x.play("coin")
	ok(busy.call() == 0, "tat roi thi khong keu nua")


func gfx() -> void:
	var G: GDScript = load("res://game/flail/gfx.gd")
	var had := FileAccess.get_file_as_string(G.FILE) if FileAccess.file_exists(G.FILE) else ""
	var P := root.get_node("Progress")
	var top := 1 if OS.has_feature("mobile") else 0
	var write := func(text: String) -> void:
		var f := FileAccess.open(G.FILE, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		G.level = -1
		G._at = -G.REST
		G.current()
	write.call("2")
	ok(G.level == 2, "nho muc nguoi choi chon")
	write.call("3.%d" % P.today())
	ok(G.level == 3 and not G.lower(), "nho muc may tu ha, thap nhat thi thoi")
	write.call("3.%d" % (P.today() - 8))
	ok(G.level == 2, "mot tuan sau thu len mot nac")
	for junk: String in ["", "abc", "-5", "99", "2.x"]:
		write.call(junk)
		ok(G.level >= top and G.level < G.LEVELS.size(), "tep do hoa la: " + junk)
	write.call(str(top))
	ok(G.lower() and not G.lower(), "ha mot nac roi phai cho, khong tut mot mach xuong day")
	var w: Node = G.Watch.new()
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	w.sun = sun
	w.name = "Watch"
	sun.add_child(w)
	w.set_process(false)
	write.call(str(top))
	w.judge(0.030, 0.1)
	ok(G.level == top, "it khung cham thi giu nguyen")
	w.judge(0.030, 0.6)
	ok(G.level == top + 1, "nhieu khung cham thi ha")
	G._at = -G.REST
	w.judge(0.020, 0.4)
	ok(G.level == top + 2, "co nhanh hon ma van cham thi ha tiep")
	G._at = -G.REST
	w.judge(0.0199, 0.4)
	ok(G.level == top + 1, "ha ma khong nhanh hon thi tra lai mot nac va thoi")
	sun.free()
	if had == "":
		DirAccess.remove_absolute(G.FILE)
	else:
		write.call(had)
