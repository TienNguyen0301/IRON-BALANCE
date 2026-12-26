# IRON BALANCE — Model concept v0.1

**24/24 model concept đã có ảnh PNG.**

Mỗi file là ảnh tham chiếu một asset, có 6 panel; không phải mesh 3D. Ảnh được giữ nguyên bản, không chỉnh/nén lại. Chi tiết sai khác giữa các góc cần được thống nhất ở bước model 3D. Xem [ART_DIRECTION.md](ART_DIRECTION.md).

| Model | Giai đoạn | Trạng thái | Ảnh |
|---|---|---|---|
| Búa đối trọng | P0 | Có concept | [1536×1024 PNG](models/traps/counterweight_hammer_turnaround.png) |
| Bẫy gai | P1 | Có concept | [1536×1024 PNG](models/traps/spike_trap_turnaround.png) |
| Cầu rút | P1 | Có concept | [1536×1024 PNG](models/traps/drawbridge_turnaround.png) |
| Nỏ cơ khí | MVP | Có concept | [1536×1024 PNG](models/traps/ballista_turnaround.png) |
| Lồng giữ | Mở rộng | Có concept | [1536×1024 PNG](models/traps/holding_cage_turnaround.png) |
| Máy phóng đá | Mở rộng | Có concept | [1536×1024 PNG](models/traps/stone_launcher_turnaround.png) |
| Cặp sàn đối trọng | P0 | Có concept | [1536×1024 PNG](models/mechanisms/paired_balance_platform_turnaround.png) |
| Phanh và cuộn xích | P0 | Có concept | [1536×1024 PNG](models/mechanisms/brake_winch_turnaround.png) |
| An – kỹ sư thành trì | P1 | Có concept | [1536×1024 PNG](models/characters/an_turnaround.png) |
| Linh – thợ máy | P1 | Có concept | [1536×1024 PNG](models/characters/linh_turnaround.png) |
| Lính thường | P0 | Có concept | [1536×1024 PNG](models/enemies/foot_soldier_turnaround.png) |
| Lính nhanh | P0 | Có concept | [1536×1024 PNG](models/enemies/runner_turnaround.png) |
| Lính giáp | P0 | Có concept | [1536×1024 PNG](models/enemies/armored_guard_turnaround.png) |
| Thú công thành | P1 | Có concept | [1536×1024 PNG](models/enemies/siege_beast_turnaround.png) |
| Thợ phá xích | MVP | Có concept | [1536×1024 PNG](models/enemies/chain_breaker_turnaround.png) |
| Lính hỗ trợ | MVP | Có concept | [1536×1024 PNG](models/enemies/support_soldier_turnaround.png) |
| Giáp Đồng | P1 | Có concept | [1536×1024 PNG](models/bosses/bronze_armor_turnaround.png) |
| Kẻ Phá Xích | MVP | Có concept | [1536×1024 PNG](models/bosses/chainbreaker_turnaround.png) |
| Cự Thú Thành | MVP | Có concept | [1536×1024 PNG](models/bosses/fortress_beast_turnaround.png) |
| Cổng thành | P0 | Có concept | [1536×1024 PNG](models/environment/fortress_gate_turnaround.png) |
| Tường ghép | P1 | Có concept | [1536×1024 PNG](models/environment/wall_segment_turnaround.png) |
| Nền Cổng đá | P0 | Có concept | [1536×1024 PNG](models/environment/stone_lane_turnaround.png) |
| Hành lang xích | MVP | Có concept | [1536×1024 PNG](models/environment/chain_corridor_turnaround.png) |
| Nền Lò máy dưới thành | MVP | Có concept | [1536×1024 PNG](models/environment/furnace_lane_turnaround.png) |

## Các lưu ý cần kiểm tra khi dựng 3D

- Búa và lồng: trục pulley ở mặt FRONT/RIGHT SIDE chưa hoàn toàn trùng; dùng 3/4 và TOP để thống nhất.
- Cặp sàn: mặt BACK cần đảo tương ứng vị trí cao trái/phải (chỉ một trạng thái cân), tách xích và bố trí mép sàn nối được với đường đi.
- Hành lang xích: vị trí đèn và đối xứng mặt sau cần chốt. Nền lò máy: FRONT/BACK nhìn từ trên thay vì trực diện; dùng RIGHT SIDE, TOP, BOTTOM và 3/4 để dựng khối, cần hiệu chỉnh orthographic front/back.
- Một số sheet nhân vật/động vật có phối cảnh nhẹ ở TOP/BOTTOM; cần dựng rig theo A-pose trung tính chuẩn.
- Mini-boss dùng lại rig/biến thể của boss/địch theo GDD; chưa có sheet riêng.
- Ba bộ môi trường chỉ gồm module kiến trúc/làn cơ bản, chưa có đầy đủ prop, cảnh nền, UI, skin, VFX, animation hay mesh game-ready.
- Nỏ cơ khí: chọn tạo hình nỏ fantasy phát xung năng lượng từ lõi xanh ngọc, không phải sơ đồ kỹ thuật nỏ thực tế; cần chốt hiệu ứng, vùng đánh và animation khi tích hợp game.
