# Bản chơi thử P0

Đúng phạm vi mốc P0 trong kế hoạch: 5 màn, 2 làn, 1 cặp sàn cân, phanh, búa, 3 loại địch (thêm một đội trưởng giáp ở màn 5), máu cổng, thắng / thua, sao và hướng dẫn.

## Chạy

Mở thư mục này bằng Godot 4.8 rồi nhấn F5. Xem lại model: `godot --path . res://game/gallery/model_gallery.tscn`

| Thao tác | Cảm ứng / chuột | Bàn phím |
|---|---|---|
| Khóa sàn | Giữ ô PHANH | Giữ Space |
| Thả búa | Vuốt xuống trong bảng điều khiển, hoặc chạm nút búa | Mũi tên xuống, Enter, S |
| Sửa xích khi đứt | Chạm nút búa (lúc đó thành SỬA XÍCH) | như thả búa |
| Tạm dừng | Nút II | Esc |

## Chỗ chỉnh

- `data/enemies.json`: máu, nặng, tốc độ, sát thương lên cổng.
- `data/levels/level_01..05.json`: từng đợt quân, máu cổng, mục tiêu phụ, lời hướng dẫn.
- Hằng số đầu tệp `game/sim/battle_sim.gd`: tốc độ cân, ngưỡng chốt 70%, tải tối đa, thời gian hồi.

`game/sim` là toàn bộ luật (30 nhịp/giây, không phụ thuộc hình). `game/battle` chỉ hiển thị và nhận thao tác.

## Quyết định thêm so với tài liệu thiết kế

- **Kéo búa hết cỡ thì đánh mạnh hơn**: chốt ở 70% đánh 90, kéo lên 100% đánh 120 (hạ lính giáp 110 máu trong một cú). Không có điều này thì lính giáp luôn cần hai cú và gần như không kịp hồi búa.
- **Quá tải chỉ căng xích khi sàn còn treo**: sàn chạm đáy thì đế đỡ tải. Nhờ vậy giữ phanh lâu khi quá nặng mới là mạo hiểm.
- **Sửa xích**: mỗi màn một lần sửa nhanh 2,5 giây; hết lượt thì thợ tự nối sau 10 giây, nên không bị kẹt.
- **Màn 1 cổng có 200 máu** (các màn khác 100) để người mới được sai.

## Kiểm tra tự động

```
bash tools/godot.sh --headless --path . -s tests/test_sim.gd -- --verbose
bash tools/godot.sh --headless --path . -s tests/test_input.gd
bash tools/godot.sh --path . res://game/battle/battle.tscn -- --level=5 --bot=good --speed=3
```

Lệnh đầu kiểm tra luật và cho ba kiểu người chơi giả lập chơi cả 5 màn: đứng yên phải thua, chơi tốt phải được 3 sao. Lệnh cuối cho máy tự chơi trên màn hình.

## Chưa có

Thẻ nâng cấp, bẫy khác, màn 6 trở đi, cốt truyện, nhạc nền, bản cài cho điện thoại. Độ khó mới chỉ đo bằng máy; P0-08 (10-15 người chơi thử) vẫn cần làm trước khi sang P1.
