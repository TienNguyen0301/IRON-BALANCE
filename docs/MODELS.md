# Model 3D (dựng lại theo sheet concept)

**Từ bản 1.15**, nhân vật, quái, trùm và đầu búa dựng bằng khối đặc trong Blender rồi nung màu sạch từ bảng màu, **không** chiếu tranh concept lên model nữa (cách cũ gây nhòe và vỡ).

- `tools/modelgen/cast.py`: 7 nhân vật, số đo lấy từ sheet. `anatomy.py`: tay, bàn tay, tóc, mặt, giày. `palette.py`: bảng màu. `faces.py`: mặt vẽ.
- `tools/modelgen/forge.py`: gộp các phần có nhãn `fuse` (cánh tay, bàn tay, ngón) thành một khối liền, giảm lưới, nung màu và bóng đổ, xuất GLB.
- Các bước cho một model: `stage1.py` → `paint.py --fit --soft` → `faces.py` → `forge.py` (`--test` để xuất vào thư mục tạm, `--tri N` để đặt số tam giác: nhân vật 26000, trùm 14000, lính 9000).
- Sau khi đổi nhân vật: chạy `tools/make_hero_icons.gd`, đổi đầu búa: `tools/make_arm_icons.gd`, đổi lính ném đá hoặc lính húc: `tools/make_foe_icons.gd`.

Phần dưới là ghi chú của bản v0.2, vẫn đúng cho bẫy, máy và cảnh vật.

![Tất cả model trong Godot](models_v01.png)

- **Dùng trong game:** `assets/models/<nhóm>/<id>.glb` – 1 đơn vị = 1 m, mặt trước = +Z, pivot ở giữa đáy.
- **Ảnh sơn:** `assets/textures/models/<id>.png` (1024×1024; RGB = màu lấy từ chính sheet concept, A = độ phát sáng). Muốn chỉnh màu thì sửa thẳng file này.
- **Vật liệu:** `assets/materials/ib_painted.gdshader`, tự gán lúc import bằng `game/import/model_post_import.gd`. Riêng `chain_link` không có sheet nên dùng `ib_master.tres`.
- **Sửa tay trong Blender:** `assets/source/<nhóm>/<id>.blend`.
- **Bộ phận chuyển động** là node riêng, pivot đặt ở trục quay hoặc tâm (ví dụ `Hammer`, `Pulley`, `Door_Left`, `Drum`, `Arm_Left`).
- **Nhân vật dạng người** dùng chung tên xương theo chuẩn humanoid của Godot (`Hips`, `LeftUpperArm`…); lợn và rùa có xương riêng.
- **Kích thước:** ba lát đường giữ đúng 2,4 × 3,6 m, mặt đi ở y = 0,5. Sàn cân rộng 5,9 m với hai sàn cách nhau khoảng 1,7 m như tranh; nếu cần phủ trọn hai lát 2,4 m thì phóng to khoảng 1,4 lần.

## Sheet concept tự mâu thuẫn

Vài sheet vẽ các góc nhìn không khớp nhau, nên không model nào khớp được cả sáu ô. Cách mình chọn nằm ở đầu `tools/modelgen/paint.py`:

- `FLIP`: ô bị vẽ ngược chiều (Linh, lính giáp, rùa, cầu rút, sàn cân).
- `MUTE`: ô FRONT của búa và lồng vẽ ròng rọc quay sai hướng so với các ô còn lại; ô TOP và 3/4 không in xuống đế bẫy.
- `SUB`: ô FRONT/BACK của lát lò lửa thực ra là ảnh nhìn từ trên nên mượn ảnh mặt bên.
- `DROP`: ô FRONT/BACK của hành lang xích có phối cảnh quá mạnh.
- `NOSIDE`, `ERASE`: ô bên của sàn cân, lồng, đèn hành lang và mắt rùa lệch với ô khác.

## Lệnh

Xem model: chạy `godot --path . res://game/gallery/model_gallery.tscn`, hoặc mở cảnh đó trong Godot rồi bấm F6 (phím trái/phải hoặc vuốt để đổi model, phím cách để dừng xoay).

    godot --headless --path . --import
    godot --headless --path . -s tests/check_models.gd

Sinh lại từ mã (Git Bash; cần Blender và Python có numpy, scipy, Pillow):

    bash tools/modelgen/fit.sh <thư_mục_tạm> <id> ...       # dựng khối, nắn theo concept, sơn; xem <id>_cmp.jpg
    blender -b --factory-startup -P tools/modelgen/finish.py -- <thư_mục_tạm> <id> ...   # xuất GLB, .blend, ảnh sơn
    blender -b --factory-startup -P tools/modelgen/run.py -- chain_link      # riêng mắt xích, không có sheet

Lưu ý: `finish.py` sẽ **ghi đè** file `.blend`, `.glb` và ảnh sơn cùng tên. Nếu đã sửa tay file nào thì lưu sang tên khác.

## Bổ sung từ concept v0.2 và v0.3

- Ba trùm nhỏ `gate_captain`, `chain_warden`, `furnace_overseer` (`tools/modelgen/minibosses.py`) dựng và sơn theo sheet như các model trên. Vũ khí tách riêng, gắn vào xương `RightHand` lúc chơi.
- 15 đồ vật trong `assets/models/props/` (`tools/modelgen/props.py`) chỉ có tranh một góc nên dùng vật liệu chung, không sơn theo tranh: `blender -b --factory-startup -P tools/modelgen/run.py -- <id> ...`
