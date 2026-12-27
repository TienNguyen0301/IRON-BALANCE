extends CanvasLayer
## Quang cao nhan thuong: nguoi choi tu chon xem, xem het moi duoc thuong. Khong bao gio tu bat len.
## Chua noi mang quang cao nao: dang chieu quang cao cua chinh game. Khi co tai khoan thi chi thay _show().
## Khong dat class_name de goi cap nhat chay duoc tren APK dang cai.

const Meta := preload("res://game/flail/meta.gd")
## Cho dat -> so lan moi ngay
const PLACES := {
	"rise": 5,        ## hoi sinh trong tran, moi tran mot lan
	"double": 6,      ## nhan doi thuong cuoi tran
	"gems": 5,        ## Pha Le mien phi o Cua hang
	"gift": 1,        ## nhan them mot lan qua ngay
	"shield": 3,      ## thua dau hang thi giu lai diem
}
const LONG := 5.0


static func _today() -> Dictionary:
	var w := Meta.w()
	if not w.get("ads") is Dictionary:
		w.ads = {}
	if int(w.ads.get("day", -1)) != Meta.today():
		w.ads = {"day": Meta.today(), "seen": {}}
	return w.ads.seen


static func left(place: String) -> int:
	return maxi(0, int(PLACES[place]) - int(_today().get(place, 0)))


## Co goi "Bo quang cao" thi nhan thuong ngay, khong phai xem.
static func free_pass() -> bool:
	return Meta.w().orders.any(func(o: Dictionary) -> bool: return o.sku == "noads" and o.state == "given")


## Chieu mot quang cao. Tra ve true neu duoc nhan thuong. Goi: if await Ads.watch("rise"): ...
static func watch(place: String) -> bool:
	if left(place) <= 0:
		return false
	var ok := true
	if not free_pass() and DisplayServer.get_name() != "headless":
		var tree := Engine.get_main_loop() as SceneTree
		var a: CanvasLayer = (load("res://game/core/ads.gd") as GDScript).new()
		tree.root.add_child(a)
		ok = await a._show()
		a.queue_free()
	if ok:
		_today()[place] = int(_today().get(place, 0)) + 1
		Progress.save()
	return ok


func _init() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS


## Tam: man toi dem nguoc. Agent kinh doanh lam dep phan nay.
func _show() -> bool:
	var back := ColorRect.new()
	back.color = Color(0.05, 0.04, 0.06)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	await get_tree().create_timer(LONG).timeout
	return true
