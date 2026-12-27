extends RefCounted
## Day xich co khoi luong: chuoi diem noi nhau, co quan tinh, trong luc va cham dat (Verlet).
## Hai dau ghim vao tay An va dau bua. Bua quet nhanh thi xich cang, cham lai thi vong xuong keo le tren san.

const N := 12                            ## so doan
const H := 1.0 / 120.0
const PULL := 24.0                       ## trong luc, cung so voi linh bi hat bay

var points: PackedVector3Array = []
var cut := -1                            ## doan bi dut, -1 = xich lien
var _last: PackedVector3Array = []
var _acc := 0.0


func reset(a: Vector3, b: Vector3) -> void:
	points.resize(N + 1)
	for i in N + 1:
		points[i] = a.lerp(b, float(i) / N)
	_last = points.duplicate()


func pull(a: Vector3, b: Vector3, length: float, ground: float, delta: float) -> void:
	if points.is_empty() or points[0].distance_to(a) > 2.5 or points[N].distance_to(b) > 2.5:
		reset(a, b)
	var seg := (length if cut >= 0 else maxf(length, a.distance_to(b))) / N
	_acc += minf(delta, 0.05)
	var steps := int(_acc / H)
	_acc -= steps * H
	var from_a := points[0]
	var from_b := points[N]
	for s in steps:
		var k := (s + 1.0) / steps
		for i in range(1, N):
			var p := points[i]
			var go := (p - _last[i]) * 0.988
			if p.y <= ground + 0.01:         # cham san thi ma sat ham lai
				go.x *= 0.86
				go.z *= 0.86
			_last[i] = p
			p += go
			p.y = maxf(ground, p.y - PULL * H * H)
			points[i] = p
		points[0] = from_a.lerp(a, k)
		points[N] = from_b.lerp(b, k)
		_hold(seg, ground, 4)
	points[0] = a
	points[N] = b
	_hold(seg, ground, 1)


## Mat xich khong gian ra: hai diem xa hon mot doan thi keo lai, gan hon thi de yen cho xich chung.
func _hold(seg: float, ground: float, rounds: int) -> void:
	for r in rounds:
		for i in N:
			if i == cut:
				continue
			var d := points[i + 1] - points[i]
			var far := d.length()
			if far <= seg or far < 0.0001:
				continue
			var fix := d * ((far - seg) / far)
			if i == 0:
				points[1] -= fix
			elif i == N - 1:
				points[i] += fix
			else:
				points[i] += fix * 0.5
				points[i + 1] -= fix * 0.5
		for i in range(1, N):
			if points[i].y < ground:
				points[i].y = ground


func at(k: float) -> Vector3:
	var x := clampf(k, 0.0, 1.0) * N
	var i := mini(int(x), N - 1)
	return points[i].lerp(points[i + 1], x - i)
