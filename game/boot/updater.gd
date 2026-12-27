extends Node
## Tu cap nhat: tai goi .pck chi chua phan thay doi, roi phu len du lieu trong APK. Autoload dau tien "Updater".
## Goi da tai duoc gan ngay trong _init, truoc khi Godot nap cac autoload khac, nen lan mo sau luon chay code moi.
## Tep nay KHONG tu cap nhat duoc (da chay truoc khi goi duoc gan): sua no thi phai xuat APK moi.
## Khong nhac toi lop nao cua game o day, neu khong lop do bi nap ban cu.

const BUILD := 2                        ## so cua APK; goi cap nhat chi dung cho dung so nay
const FEED := "https://raw.githubusercontent.com/TienNguyen0301/IRON-BALANCE/release/update.json"
const DIR := "user://update/"
const STATE := DIR + "state.json"
const TRIES := 3                        ## mo hong chung nay lan lien tiep thi bo goi, ve ban trong APK
const STALL := 15.0

var on := false
var version := 0                        ## 0 = dung ban trong APK
var apk_url := ""                       ## co APK moi hon, phai cai tay
var progress := -1.0                    ## 0..1 khi dang tai
var error := ""
var told := false                       ## da bao co APK moi trong lan mo nay
var _state := {}
var _feed := FEED


func _init() -> void:
	on = OS.has_feature("template")
	for a in OS.get_cmdline_user_args():      # thu tren may tinh
		if a.begins_with("--feed=") and not on:
			_feed = a.trim_prefix("--feed=")
			on = true
	if on:
		_mount_saved()


func _mount_saved() -> void:
	if not FileAccess.file_exists(STATE):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(STATE))
	if not data is Dictionary or int(data.get("base", 0)) != BUILD:
		_forget({})                          # vua cai APK moi: goi cu khong con hop
		return
	_state = data
	var v := int(_state.get("version", 0))
	if v == 0:
		return
	var path := DIR + "patch_%d.pck" % v
	if int(_state.get("tries", 0)) >= TRIES:
		_forget({"base": BUILD, "bad": v})
		return
	if FileAccess.get_sha256(path) != String(_state.get("sha256", "-")):
		_forget({"base": BUILD})
		return
	_state["tries"] = int(_state.get("tries", 0)) + 1
	_save()
	if ProjectSettings.load_resource_pack(path, true):
		version = v


## Goi khi menu da len: goi nay chay duoc.
func confirm() -> void:
	await get_tree().create_timer(1.5).timeout
	if version > 0 and int(_state.get("tries", 0)) > 0:
		_state["tries"] = 0
		_save()


func label() -> String:
	return "%d.%d" % [BUILD, version]


## Hoi may chu mot lan. Tra ve true khi vua tai va gan xong ban moi.
func check() -> bool:
	apk_url = ""
	error = ""
	var body := PackedByteArray()
	for turn in 3:                           # vua mo may hay song yeu: lan hoi dau hay bi cham
		body = await _fetch(_feed, "", 5.0)
		if not body.is_empty():
			break
		await get_tree().create_timer(0.6).timeout
	if body.is_empty():
		error = "Không kết nối được"
		return false
	var d: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not d is Dictionary:
		error = "Không đọc được bản cập nhật"
		return false
	if int(d.get("base", 0)) > BUILD:
		apk_url = String(d.get("apk", ""))
		return false
	var v := int(d.get("version", 0))
	if int(d.get("base", 0)) != BUILD or v <= version or v == int(_state.get("bad", 0)):
		return false
	DirAccess.make_dir_recursive_absolute(DIR)
	var path := DIR + "patch_%d.pck" % v
	for turn in 2:
		progress = 0.0
		await _fetch(String(d.url), path, 0.0, float(d.get("size", 0)))
		if FileAccess.get_sha256(path) == String(d.sha256):
			break
	progress = -1.0
	if FileAccess.get_sha256(path) != String(d.sha256):
		DirAccess.remove_absolute(path)
		error = "Tải bản mới chưa xong, sẽ thử lại lần sau"
		return false
	var old := version
	_state = {"base": BUILD, "version": v, "sha256": d.sha256, "tries": 0}
	_save()
	if not ProjectSettings.load_resource_pack(path, true):
		_forget({"base": BUILD, "bad": v})
		return false
	version = v
	if old > 0:
		DirAccess.remove_absolute(DIR + "patch_%d.pck" % old)
	_reload()
	return true


func _fetch(url: String, file := "", limit := 0.0, size := 0.0) -> PackedByteArray:
	var h := HTTPRequest.new()
	h.timeout = limit
	h.download_file = file
	h.use_threads = true
	add_child(h)
	var box := {"done": false, "body": PackedByteArray()}
	h.request_completed.connect(func(result: int, code: int, _head: PackedStringArray, body: PackedByteArray) -> void:
		box.done = true
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			box.body = body)
	if h.request(url) == OK:
		var got := 0
		var quiet := 0.0
		while not box.done:
			await get_tree().process_frame
			var now := h.get_downloaded_bytes()
			quiet = 0.0 if now != got else quiet + get_process_delta_time()
			got = now
			if size > 0.0:
				progress = clampf(got / size, 0.0, 1.0)
			if quiet > STALL:
				h.cancel_request()
				break
	h.queue_free()
	return box.body


## Hai autoload cua game da nap ban cu: thay ma nguon ngay trong cac lop da nap, khong can mo lai ung dung.
## Can xuat voi script_export_mode=0 (giu ma nguon dang chu).
func _reload() -> void:
	var nodes := {}
	for id: String in ["Progress", "Sfx"]:
		var n := get_node("/root/" + id)
		for c in n.get_children():
			c.free()
		nodes[n] = n.get_script()
		n.set_script(null)
	var loaded: Array[GDScript] = []
	for path in _scripts("res://game"):
		if not path.begins_with("res://game/boot/") and ResourceLoader.has_cached(path):
			var s: GDScript = load(path)
			s.source_code = FileAccess.get_file_as_string(path)
			loaded.append(s)
	for turn in 2:                           # lan hai de cac lop nhin thay hang so moi cua nhau
		for s in loaded:
			s.reload()
	for n: Node in nodes:
		n.set_script(nodes[n])
		n._ready()


func _scripts(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in ResourceLoader.list_directory(dir):
		if f.ends_with("/"):
			out.append_array(_scripts(dir.path_join(f.trim_suffix("/"))))
		elif f.ends_with(".gd"):
			out.append(dir.path_join(f))
	return out


func _save() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(STATE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_state))


func _forget(state: Dictionary) -> void:
	var d := DirAccess.open(DIR)
	if d:
		for f in d.get_files():
			if f.ends_with(".pck"):
				d.remove(f)
	_state = state
	_save()
