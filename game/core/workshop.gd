class_name Workshop
## Xuong cua Linh: bon nhom nang cap nho, co tran, mua bang Sat. Man nao cung thang duoc khi chua nang cap.

const UPGRADES := {
	"chain":   {"name": "Dây xích", "text": "Tải tối đa +0,5 mỗi cấp", "icon": "chain"},
	"brake":   {"name": "Má phanh", "text": "Xích căng chậm hơn 8% mỗi cấp", "icon": "brake"},
	"machine": {"name": "Trục máy", "text": "Sàn nghiêng nhanh hơn 6% mỗi cấp", "icon": "gear"},
	"gate":    {"name": "Cánh cổng", "text": "Máu cổng +10 mỗi cấp", "icon": "gate"},
}
const PRICES := [120, 200, 320, 480]
## Ban ve: bay mo dan theo man da qua.
const BLUEPRINTS := [["hammer", 0], ["spikes", 5], ["bridge", 10], ["ballista", 15]]


static func price(id: String, level: int) -> int:
	return PRICES[level] if UPGRADES.has(id) and level < PRICES.size() else -1


## Lan dau: 100 + 25 cho moi sao them (+5 moi man sau). Choi lai: chi phan sao moi, va 20 Sat cong.
static func reward(level: int, had: int, got: int) -> int:
	if got <= 0:
		return 0
	var base := 100 + 5 * (level - 1)
	if had == 0:
		return base + 25 * (got - 1)
	return 20 + 25 * maxi(0, got - had)
