class_name KitBox
extends StyleBox
## Khung ve tay keo gian theo nhieu doan: doan giu nguyen va doan gian xen ke nhau (giu, gian, giu, ...).
## Nho vay banh rang, den va dinh tan o giua canh khong bi bep. Toa do cat tinh theo diem anh cua tranh.

var texture: Texture2D
var xs: Array = []
var ys: Array = []
var scale := 1.0
var tint := Color.WHITE
var inner := Rect2()                     ## long trong cua khung, toa do tranh


## Vi tri tren man hinh cua cac moc cat.
static func _spread(cuts: Array, from: float, length: float, k: float) -> PackedFloat32Array:
	var fixed := 0.0
	var loose := 0.0
	for i in cuts.size() - 1:
		if i % 2 == 0:
			fixed += (cuts[i + 1] - cuts[i]) * k
		else:
			loose += cuts[i + 1] - cuts[i]
	if loose <= 0.0 or fixed > length:
		k *= length / maxf(fixed, 1.0)
		fixed = length
	var stretch := (length - fixed) / maxf(loose, 1.0)
	var out := PackedFloat32Array([from])
	for i in cuts.size() - 1:
		out.append(out[i] + (cuts[i + 1] - cuts[i]) * (k if i % 2 == 0 else stretch))
	return out


static func _map(cuts: Array, to: PackedFloat32Array, v: float) -> float:
	for i in cuts.size() - 1:
		if v <= cuts[i + 1] or i == cuts.size() - 2:
			return remap(v, cuts[i], cuts[i + 1], to[i], to[i + 1])
	return v


func _draw(canvas: RID, rect: Rect2) -> void:
	var x := _spread(xs, rect.position.x, rect.size.x, scale)
	var y := _spread(ys, rect.position.y, rect.size.y, scale)
	for j in ys.size() - 1:
		for i in xs.size() - 1:
			var to := Rect2(x[i], y[j], x[i + 1] - x[i], y[j + 1] - y[j])
			if to.size.x > 0.1 and to.size.y > 0.1:
				texture.draw_rect_region(canvas, to, Rect2(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j]), tint)


## Long trong khi khung duoc ve vao `rect`.
func inside(rect: Rect2) -> Rect2:
	var x := _spread(xs, rect.position.x, rect.size.x, scale)
	var y := _spread(ys, rect.position.y, rect.size.y, scale)
	var a := Vector2(_map(xs, x, inner.position.x), _map(ys, y, inner.position.y))
	return Rect2(a, Vector2(_map(xs, x, inner.end.x), _map(ys, y, inner.end.y)) - a)
