# Bàn giao: đọc trang này trước

CHAINFALL: Hammer Heroes, game điện thoại dọc, làm bằng Godot 4.8 (GDScript). Bản đang phát hành: APK 3.0, gói cập nhật 3.1 (28/12/2026).

## Mở lên trong 5 phút

1. `git clone -b game-prototype https://github.com/TienNguyen0301/IRON-BALANCE.git`. Nhánh làm việc là `game-prototype`; nhánh `release` chỉ chứa tệp phát hành, đừng sửa tay.
2. Cài Godot **4.8** bản thường (không phải .NET). Trên Windows: `winget install GodotEngine.GodotEngine`, rồi xem đúng số 4.8.
3. Mở `project.godot`, chờ nạp tài nguyên lần đầu (khoảng nửa phút), bấm F5.
4. Chạy bằng lệnh thì dùng Git Bash: `bash tools/godot.sh --path .`. Godot cài chỗ khác, hay dùng Mac/Linux, thì đặt biến `GODOT` là đường dẫn tới tệp chạy.

Chỉ sửa game thì không cần gì thêm. Làm lại hình, tiếng: Python với `numpy scipy Pillow`. Làm lại model: thêm Blender, xem [MODELS.md](MODELS.md).

## Tìm ở đâu

| Muốn sửa | Mở |
|---|---|
| Cách chơi, vật lý búa | `game/flail/flail_sim.gd` |
| Màn chơi, lính, lời thoại | `data/flail_levels.json`, `data/flail.json`, `data/flail_story.json` |
| Nhân vật, chỉ số, kỹ năng, trang phục | `game/flail/crew.gd` |
| Sảnh và các trang | `game/menu/` |
| Khung, nút, chữ dùng chung | `game/core/ui_kit.gd` |
| Giá, gói nạp, chợ, phần thưởng | `game/flail/shop.gd`, `game/flail/meta.gd` |
| Đấu hạng | `game/flail/duel*.gd`, `game/flail/ranks.gd` |

Giải thích đầy đủ: [GAME.md](GAME.md). Kế hoạch kinh doanh: [KE_HOACH_KINH_DOANH.md](KE_HOACH_KINH_DOANH.md).

`game/battle` và `game/siege` là hai lối chơi cũ, không mở được trong game nữa, nhưng game chính còn dùng vài tệp trong đó. Danh sách nằm ở [PHAT_HANH.md](PHAT_HANH.md); đừng xóa cả thư mục.

## Kiểm tra trước khi đẩy code

```
bash tests/all.sh                         # mọi nhóm, 3 nhóm cùng lúc
ONLY="shop|levels" bash tests/all.sh      # vài nhóm
```

Hai chỗ báo hỏng đã biết, không phải lỗi mới:

- `C_menu_du`: 1 lỗi, tên 14 chữ toàn W và M bị rút gọn bằng dấu "…".
- `C_battle_giua`: 15 lỗi "tran ngang", bài kiểm tra đo nhầm số đòn liên tiếp "124" vì số này được phóng to lúc vẽ.

Công cụ trong `tests/tools/`, cách gọi ghi ở đầu mỗi tệp: `monkey.gd` bấm loạn tìm lỗi, `leak.gd` soi rò rỉ, `shot.gd` chụp mọi màn hình, `page_time.gd` đo tốc độ mở trang.

## Quy ước đã chốt với chủ dự án

- Chỉ số hiện số thật, không dùng %. Gọi là "điểm" (không phải cúp), "máu" (không dùng tim).
- Nút có chữ thì không thêm biểu tượng. Riêng nút xem quảng cáo dùng hình cuộn phim thay chữ.
- Sảnh gọn: một nút chơi, không tên game, không lặp thông tin đã có tab riêng.
- Tay nhân vật phải nắm thật vào cán, không xuyên qua.
- Tệp mới trong `game/` **không đặt `class_name`**, nếu không gói cập nhật nhỏ sẽ không chạy được trên máy đã cài.
- Mã nhân vật `an`, `linh`, `thiet`, `loi`, `da` nằm trong bản lưu, chỉ đổi tên hiển thị.
- Không đổi độ phân giải 3D hay khử răng cưa lúc đang đánh.

## Phát hành

Lệnh nằm ở mục "Phát hành cho điện thoại" trong [GAME.md](GAME.md). Phát hành cần thư mục `build/` của chủ dự án, thư mục này **không có trên git**:

- `ironbalance.keystore` và `android.json`: khóa ký và mật khẩu. Mất khóa thì người chơi cũ không cài đè được bản mới.
- `base_3.pck`, `base_3.json`: gói gốc của APK 3.0, cần để làm gói 3.2 trở đi.

Kho này công khai, nên chỉ nhận các tệp đó trực tiếp từ chủ dự án, không bao giờ đưa lên git. Không có chúng vẫn làm và chạy thử game bình thường, chỉ không phát hành được.

## Còn phải làm

1. Thử trên điện thoại thật. Tới nay mới đo trên máy tính và Android ảo.
2. Nối thanh toán thật: hiện bấm giá là nhận đồ luôn, không trừ tiền (`WIRED = false` trong `shop.gd`).
3. Nối mạng quảng cáo thật: `game/core/ads.gd` đang chiếu quảng cáo của chính game.
4. Các mục bắt buộc của Google Play, trong đó có việc bỏ tự cập nhật ngoài cửa hàng: [PHAT_HANH.md](PHAT_HANH.md).
5. Đối thủ đấu hạng và bảng xếp hạng do máy tạo, chưa có máy chủ.
