# IRON BALANCE — Art direction v0.1 (đã chốt mẫu gốc)

## 1. Chuẩn mỹ thuật
- Ảnh gốc đã duyệt: `models/traps/counterweight_hammer_turnaround.png`.
- 3D stylized cơ khí trung cổ kỳ ảo; hình khối dày, bevel rõ, vật liệu sơn tay có độ sâu, tương phản vừa phải; không photoreal hoặc low poly thô.
- Bẫy phe phòng thủ: đá xám than, sắt rèn, gỗ nâu, viền đồng vàng, lõi sáng xanh ngọc. Đề xuất màu tham chiếu: đá #514A46, sắt #393537, gỗ #A96635, đồng #C58C32, teal #32C4CF.
- Địch: đồng và sắt tối, vải đỏ gạch hoặc cam gỉ, mắt đỏ cam; tránh lõi xanh ngọc. Nhân vật thiện: khăn xanh và dụng cụ cơ khí.
- Boss đọc bằng silhouette, tỷ lệ lớn và đặc điểm riêng; không chỉ đổi màu lính thường.
- Camera game 3/4 top-down, góc nghiêng dự kiến 35–45°, màn hình dọc. Đọc silhouette ở kích thước nhỏ; bề mặt ít chi tiết vụn.

## 2. Quy chuẩn sheet
Một PNG mỗi asset, 6 view: FRONT, RIGHT SIDE, BACK, TOP, BOTTOM, 3/4. Nền trung tính, cùng tỷ lệ thị giác; giữ nguyên file ảnh gốc. Đây là concept do AI tạo để tham khảo dựng model, không phải orthographic CAD. Một số panel có thể lệch trục, chi tiết hoặc tỷ lệ (đặc biệt trục ròng rọc, chiều cao sàn trái/phải, phụ kiện bất đối xứng). Khi dựng, ưu tiên hình 3/4 và mặt trước để chốt silhouette; đối chiếu mặt bên/top, sửa sai khác, không dựng sáu model riêng biệt.

## 3. Hướng dẫn cho modeler và kỹ thuật
- Chuẩn đơn vị đề xuất: 1 m = 1 unit; trục Y lên trong engine, trục/pivot thống nhất khi export. Quy ước forward theo engine được chọn sau.
- Dùng base module làm pivot gốc ở chính giữa mặt đáy, pivot các bộ phận chuyển động ở trục quay hoặc tâm khối. Xích độc lập, không bake chung với búa hoặc nền.
- Búa: tách frame/base, pulley, hammer, counterweight, chain, brake/indicator; chốt READY giữ búa và xử lý chuyển động theo state.
- Sàn cân: tách 2 sàn, khung, pulley, xích từng đoạn, điểm trigger tải. Khi model triển khai, sàn phải kết nối được với làn đi bộ; ảnh concept chỉ mô tả hình thức, không phải bố trí collision cuối.
- Bẫy gai: đế và gai chuyển động riêng. Cầu rút: ván cầu, pivot bản lề, xích trái/phải. Lồng: cage và khung tách riêng. Máy phóng đá: arm, cup, đá, pivot, xích, đế tách riêng.
- Brake/winch: drum, chain, brake lever, housing, status crystal.
- Entity: tách đạo cụ, armor phụ kiện theo rig; humanoid dùng A-pose chuẩn khi dựng, nhiều mẫu dùng chung skeleton. Boss/động vật cần rig chuyên biệt.
- Môi trường: tile đường cùng chiều rộng kết nối, pivot giữa đáy; tường/đường hành lang ghép không kẽ hở; cổng hai cánh tách.
- Collider đơn giản; VFX/anim theo trạng thái mô phỏng xác định, không quyết định sát thương hoặc cân nặng.
- Đề xuất ngân sách ban đầu: props nhỏ 500–2.000 tris, trap 2.000–5.000, humanoid 3.000–7.000, boss 7.000–12.000; texture atlas 512–1024, giới hạn material; xác nhận theo thiết bị test. Đây là gợi ý sản xuất, không phải thông số đã benchmark.
- Dựng 3D, UV/texture, rig, anim, collision, prefab, VFX và UI là các công đoạn sau; sheet không thay cho GLB/FBX.
