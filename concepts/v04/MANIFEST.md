# IRON BALANCE — UI kit v0.4

**8 tấm** linh kiện giao diện dùng thẳng trong game. Ảnh do AI tạo (ChatGPT) theo khung mẫu [v0.2](../v02/ui/interface_kit.png), giữ nguyên bản tải về. Prompt ở [PROMPTS.md](PROMPTS.md).

| Hình | Ảnh |
|---|---|
| 6 trạng thái nút phanh và nút đánh | [1536×1024 PNG](ui/battle_buttons.png) |
| 8 biểu tượng trận đấu: 4 bẫy, khóa, sửa xích, đổi bên | [1536×1024 PNG](ui/battle_icons.png) |
| Thẻ A/B/C, khung thoại, khung gợi ý, công tắc, đèn cấp | [1536×1024 PNG](ui/tabs_and_panels.png) |
| Thanh máu cổng, máu trùm, cân, xích và kim | [1536×1024 PNG](ui/bars_and_gauges.png) |
| 15 ký hiệu trắng cho menu | [1536×1024 PNG](ui/menu_symbols.png) |
| 5 kiểu nút màn và 2 biển chương | [1536×1024 PNG](ui/map_parts.png) |
| Khung hộp thoại, bảng thắng, bảng thua | [1024×1536 PNG](ui/popup_window.png) |
| Mặt bàn điều khiển, hàng danh sách, thanh trên, ô biểu tượng | [1536×1024 PNG](ui/console_and_rows.png) |

## Lưu ý khi dùng

- Nền xám đặc: `tools/cut_kit.py` cắt từng món, tách nền và lưu vào `assets/ui/kit/`.
- `menu_symbols` là mặt nạ trắng trên nền đen: lấy độ sáng làm độ trong, tô màu trong game.
- Khung có bánh răng hoặc đèn ở giữa cạnh: khi kéo giãn phải giữ nguyên các đoạn đó, không dùng chín ô thường.
