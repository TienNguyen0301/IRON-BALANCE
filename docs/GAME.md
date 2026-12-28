# CHAINFALL (dự án IRON BALANCE): bản chơi được 30 màn

Game chính bây giờ là **Búa Xích**, xem [mục bên dưới](#búa-xích-game-chính). Các mục trước đó mô tả lối chơi phanh và cân ban đầu.

Godot 4.8, màn hình dọc, chơi không cần mạng. Mở project rồi bấm F5, hoặc:

```
bash tools/godot.sh --path .
```

## Lối chơi phanh và cân (cũ, không mở được trong game)

- 3 chương, 30 màn, mỗi màn 5 đợt, 3 sao mỗi màn. Trùm ở màn 5, 10, 15, 20, 25, 30.
- 4 bẫy: búa đối trọng, bẫy chông, cầu rút, nỏ công thành. Từ 1 đến 3 cụm sàn cân cùng lúc.
- 6 loại lính và 6 trùm, mỗi trùm một kỹ năng riêng.
- Thẻ nâng cấp sau đợt 1–4 (từ màn 6), xưởng nâng cấp bằng Sắt, bản đồ, cốt truyện, 3 bản nhạc, 40 tiếng động (mỗi đòn lớn của Búa Xích một tiếng riêng).

### Điều khiển

| Thao tác | Điện thoại | Bàn phím |
|---|---|---|
| Phanh | Giữ ô PHANH. Khi có nhiều cụm: chạm nhanh để khóa, chạm lần nữa để mở | Space |
| Đánh | Vuốt xuống, hoặc chạm ô bẫy | S, Enter, mũi tên xuống |
| Chọn cụm | Chạm thẻ A/B/C hoặc chạm vào sàn | 1, 2, 3 |
| Đánh cụm khác ngay | Vuốt xuống trên thẻ của cụm đó | |
| Đổi bên nạp (màn có bộ chia lực) | Nút ĐỔI BÊN | F |

### Mã nguồn

| Chỗ | Việc |
|---|---|
| `game/sim/battle_sim.gd` | Toàn bộ luật chơi, 30 bước/giây, không dính hình ảnh |
| `game/sim/cards.gd`, `game/core/workshop.gd` | Thẻ và nâng cấp xưởng |
| `game/battle/` | Hình 3D, bảng điều khiển, thao tác, cảnh truyện |
| `game/menu/menu.gd` | Sảnh, bản đồ, chương, xưởng, tùy chọn |
| `data/` | Địch, 30 màn, lời thoại: sửa số ở đây không cần sửa mã |
| `tools/make_levels.gd` | Sinh màn 6–30 và cho người chơi giả lập thử độ khó. **Ghi đè** file màn nên đừng chạy lại sau khi sửa tay |
| `game/core/ui_kit.gd`, `game/core/kit_box.gd` | Bộ khung, nút, thanh đo dùng chung. Bảng `KIT` ghi chỗ cắt của từng khung: đoạn giữ nguyên và đoạn kéo giãn xen kẽ |
| `tools/cut_kit.py`, `tools/cut_ui.py` | Cắt [UI kit v0.4](../concepts/v04/MANIFEST.md), ảnh nền, thẻ và chân dung từ `concepts/` vào `assets/ui/` |
| `tools/make_sfx.py` | Tổng hợp tiếng và nhạc. Tiếng trầm phải kèm phần 400–2500 Hz vì loa điện thoại không phát được dưới khoảng 350 Hz |

Tiến trình của cả hai lối chơi nằm chung một tệp, xem [Bản lưu](#bản-lưu).

## Kiểm tra

Mọi nhóm kiểm tra của game chính: `bash tests/all.sh`. Các lệnh dưới đây là của lối chơi cũ.

```
bash tools/godot.sh --headless --path . -s tests/test_sim.gd -- --skip=levels
bash tools/godot.sh --headless --path . -s tests/test_sim.gd -- --only=levels --levels=1-10 --verbose
bash tools/godot.sh --headless --path . -s tests/test_input.gd
bash tools/godot.sh --headless --path . -s tests/check_models.gd
```

Bài kiểm tra màn dùng bốn kiểu người chơi giả lập (`tests/sim_bot.gd`). Mỗi màn phải: đứng yên thì thua, người chơi thường thắng được khi chưa nâng cấp, chơi giỏi được 3 sao.

Xem máy tự chơi và chụp hình:

```
bash tools/godot.sh --path . res://game/battle/battle.tscn -- --level=20 --bot=good --shots=THU_MUC --at=30,60 --speed=4
```

## Quy ước giao diện và cảm giác chơi

- Màu xanh ngọc chỉ dùng cho "sẵn sàng" và nút bấm được. Khung trang trí được làm dịu trong `tools/cut_kit.py` (bảng `CALM`).
- Chữ từ cỡ 32 trở lên (khoảng 12sp), tương phản ít nhất 4,5. Riêng tên người nói trong cảnh truyện là 30.
- Búa Xích phải mượt: không cho cả game đứng khung khi đập lính thường (quét đám đông sẽ thành giật cục), chỉ chậm lại một thoáng, cách nhau ít nhất 0,45 giây (`_soften` trong `flail.gd`).
- Quãng ngón tay được chia đều cho từng nhịp của luật (`_feed`), hình vẽ nội suy giữa hai nhịp (`between` trong `flail_view.gd`). Vẽ vòng thì nhân vật đứng gần tâm (`CALM` trong `flail_sim.gd`).
- Va chạm của Búa Xích theo động lượng: `_collide` trong `flail_sim.gd` (búa nặng `IRON` = 8, lính thường = 1). Muốn đổi cảm giác thì chỉnh khối lượng, độ nảy; đừng gán thẳng vận tốc. Dây xích là chuỗi điểm có quán tính trong `rope.gd`, chỉ để vẽ, không ảnh hưởng luật.
- Bấm khi bẫy chưa đánh được thì phải có tiếng, rung và nút lắc (`_deny` trong `battle.gd`).
- Nút PHANH tự báo GIỮ hoặc NHẢ kèm lý do, lấy từ `BattleSim.advice()`. Bài kiểm tra bắt buộc: làm theo lời báo thì đủ 3 sao ở cả 30 màn, và ở màn 2–5 không phanh phải thiệt rõ. Màn 1 không có phanh (`no_brake`).
- Số tải trên sàn: xanh là đang kéo bẫy lên, đỏ là đang kéo bẫy tụt.
- Khi địch còn xa và không bẫy nào đang nạp, thời gian trôi nhanh hơn (`QUIET_PACE` và `BattleSim.quiet()`), không đổi kết quả mô phỏng.

## Phát hành cho điện thoại

Việc còn thiếu để lên Google Play: [PHAT_HANH.md](PHAT_HANH.md).

- Mở game, `game/boot/updater.gd` đọc `update.json` ở nhánh `release`, tải gói `.pck` chỉ chứa phần thay đổi, kiểm mã SHA-256 rồi dùng ngay. Không có mạng thì vào game ngay; mạng chậm thì thôi sau 7 giây, đang tải thì có nút chơi trước. Gói làm game không lên được 3 lần liền thì tự bỏ, quay về bản trong APK.
- `python tools/release.py patch "ghi chú"`: phát hành code, màn chơi, hình, tiếng mới. Không cần cài lại.
- `python tools/release.py apk "ghi chú"`: chỉ cần khi thêm lớp `class_name` mới, đổi `project.godot`, đổi `updater.gd` hoặc nâng bản Godot; công cụ tự báo. Tăng `BUILD` và `version/code` trước. Cài đè được, miễn là ký cùng một khóa.
- `build/` không đưa lên git: khóa ký, `android.json` và gói gốc `base_N.pck` (cần để làm gói cập nhật cho APK số N). Phải giữ bản sao của thư mục này.

## Búa Xích (game chính)

Nhân vật chạy theo ngón tay và kéo theo quả búa trên xích. Xoay ngón tay thì búa quay, quét càng nhanh đập càng đau và hất càng xa; lính bị hất văng vào nhau cũng ngã. Hạ đủ lính thì đầy nộ, bấm nút NỆN để tung đòn lớn.

- **Chiến dịch:** 6 vùng, mỗi vùng 5 màn và một trùm. Ba sao: thắng, còn từ 240 máu, và một mục tiêu riêng của màn.

  | Vùng | Màn | Sàn đấu |
  |---|---|---|
  | Sân Cổng | 1–5 | Sân đá có tường |
  | Cầu Vực | 6–10 | Không tay vịn, có hố và gió: hất lính rơi xuống vực |
  | Đèo Băng | 11–15 | Sàn trơn, cột băng vỡ làm đông cả đám |
  | Mỏ Pha Lê | 16–20 | Nấm nảy, pha lê nổ dây chuyền |
  | Xưởng Máy | 21–25 | Băng chuyền, máy dập, lưỡi cưa |
  | Lòng Lò | 26–30 | Hồ dung nham |

- **Bản đồ quanh co:** phần lớn màn là một con đường dài ghép từ các đoạn trong `maps.gd`, chia chặng bằng cổng. Lính giữ từng chặng chứ không ùa ra từ bốn phía; người chơi đi theo mũi tên tới đài lửa, bánh răng rồi qua cổng (`road_marks.gd` vẽ mũi tên và mốc).
- **Nhiệm vụ:** mở đường, lấy bánh răng, bảo vệ lò, phá trại, hất xuống vực, hộ tống xe, cầm cự, đấu trùm.
- **Máu:** 400 lúc đầu, mỗi loại lính trừ một số riêng (`hit` trong `flail.json`). Cả game không dùng tim nữa.
- **Độ khó:** `tough` (độ trâu), `pace` (tốc độ) từng màn, `bold` tăng dần tới màn 15 (đánh đau và ra đòn nhanh hơn), lính đông dần tới thêm 25%. Đo bằng bot: chơi giỏi thắng gần hết, chơi thường khoảng một nửa ở các màn cuối.
- **Nộ riêng từng nhân vật:** Hộ Vệ, Băng Nữ, Tay Đồng, Trống Sấm, Cáo Đêm mỗi người một đòn, xem `fury` trong `crew.gd`. Tên hiển thị đổi được, mã `an`, `linh`, `thiet`, `loi`, `da` thì giữ nguyên vì nằm trong bản lưu.
- **Đấu trường:** `duel*.gd` là trận một đấu một với đối thủ do máy điều khiển, `ranks.gd` giữ điểm, hạng và bảng xếp hạng. Phần Tùy chọn có ghi rõ đối thủ và tên trên bảng là do máy tạo.
- **Cầm xích:** `wielder.gd` cho hai tay nắm chung một cán khi có một búa, mỗi tay một cán khi có hai búa. Dùng chung cho sảnh, chiến dịch và đấu trường.
- **Vô tận:** mở sau màn 5, mỗi 5 đợt một trùm rồi sang vùng khác, lưu kỷ lục.
- **Chỉ số:** sáu số thật ở `STATS` trong `crew.gd`: máu, sức đập, tốc quay, tốc chạy, tầm xích, tốc nộ. Mỗi nhân vật có số khởi đầu riêng; xưởng, loại búa, rèn và kỹ năng cộng trừ thẳng vào đó, màn hình hiện đúng số dùng trong trận.
- **Độ mượt:** `gfx.gd` tự hạ mức hình khi máy chậm; lính đứng canh ở xa được dựng hình dần mỗi khung vài tên.
  Giữa trận chỉ được bớt bóng đổ và chi tiết xa; đổi độ phân giải hay khử răng cưa lúc đang đánh làm thanh trên và nút Nộ mất hình vài khung.
- **Chuyển động ngoài sảnh:** mở trang, đổi tab, bản đồ vào vùng đều đi qua `game/menu/flow.gd`; ảnh nền lớn nạp ở luồng phụ bằng `game/core/late_picture.gd`.
- **Vòng tròn trong trận:** nút Nộ và vòng hướng dẫn vẽ bằng `dial.gdshader`, viền đỏ lúc thấp máu bằng `rim.gdshader`; tránh `draw_arc` mỗi khung.
- **Hồ sơ người chơi:** `game/flail/me.gd` giữ tên, ảnh, khung; ô ở góc trái sảnh và bảng thông tin ở `game/menu/profile.gd`.
- **Tay cầm búa:** model không có xương ngón. Sau khi xuất model người chơi từ Blender phải chạy `python tools/close_fist.py` để nắn bàn tay thành nắm tay, rồi chép số nó in ra vào `FISTS` trong `game/flail/wielder.gd`.
- **Nền sảnh:** `python tools/make_lobby_bg.py`.
- **Người đứng ở sảnh:** `game/menu/stage.gd`. Giữ và kéo để xoay, chạm để vung búa.
- **Xưởng:** 7 nâng cấp mua bằng Sắt, 4 đầu búa mở theo trùm (chùy màn 5, bánh răng màn 15, lò than màn 25).
- **Di vật:** 12 món, 6 món từ trùm và 6 món từ đủ 15 sao mỗi vùng. Đeo 1 món, 2 món sau màn 10, 3 món sau màn 20.
- **Chợ, lộ trình thưởng, nhiệm vụ ngày, thành tích:** `game/flail/meta.gd`, trang ở `game/menu/pages.gd`.
- **Kho báu:** các gói mua bằng tiền thật, sổ đơn, thẻ tháng, giới hạn nạp ở `game/flail/shop.gd`, trang ở `game/menu/vault.gd`. Chưa nối cổng thanh toán (`WIRED = false`): bấm giá là giao hàng luôn, không trừ tiền, đơn ghi `test = true`. Trước khi lên cửa hàng phải nối vào hàm `charge()` rồi đổi `WIRED` thành `true`, xem [PHAT_HANH.md](PHAT_HANH.md). Kế hoạch: [KE_HOACH_KINH_DOANH.md](KE_HOACH_KINH_DOANH.md).
- **Nhân vật, kỹ năng, trang phục, rèn búa:** `game/flail/crew.gd`. Trang phục đổi màu bằng `outfit.gdshader`.
- **Thử thách ngày, Săn trùm:** `game/flail/modes.gd`, trang ở `game/menu/arena.gd`.
- **Chế độ Khó:** hằng `HARD` trong `campaign.gd`, sao đếm riêng ở `Progress.war.hard`.

Mã nguồn (không file nào có `class_name`, để gói cập nhật chạy được trên APK đang cài):

- `game/core/veil.gd`: mọi lần đổi cảnh đi qua `Veil.go(path)`. `game/core/ads.gd`: quảng cáo tự chọn xem, `if await Ads.watch("rise")`; chưa nối mạng quảng cáo, đang chiếu quảng cáo của chính game.
- `game/core/sfx.gd`: `Sfx.play(tên)`, `Sfx.music("menu" | "battle" | "boss")` tự mờ dần sang nhau, `Sfx.duck(true)` hạ nhỏ nhạc rồi `Sfx.duck(false)` trả lại. Vào cảnh mới (gọi `music`) thì tự hết hạ nhỏ. Tiếng được nạp ngầm từ lúc mở game.
- `game/flail/flail_sim.gd`: luật và vật lý, 60 nhịp/giây, không đụng tới hình. `_swing()` là xích và đà búa, `_blow()` là một cú đập, `_fly()` là lính bay xô nhau, `_scheme()`/`_act()` là chiêu của trùm và thú, `_cut()` là đứt xích, `_floor()` là bẫy sàn, than, lửa, đồ rơi, `warnings()` trả về mọi vòng đỏ báo đòn.
- `game/flail/land.gd`: địa hình (hố, băng, băng chuyền, cột, gió) và tìm đường tránh hố. `land_view.gd` dựng hình của từng vùng, bảng `LOOKS` giữ màu và cảnh.
- `game/flail/meta.gd`: di vật, đồ dùng một lần, vệt búa, nhiệm vụ ngày, thành tích, lộ trình, chợ. Giá và phần thưởng đều là bảng ở đầu file.
- `game/menu/menu.gd` (sảnh, bản đồ, vùng, bảng màn), `lobby.gd` (sảnh), `arena.gd` (chế độ, đấu trường, xếp hạng), `vault.gd` (cửa hàng, nhân vật), `pages.gd` (chợ, lộ trình, nhiệm vụ, di vật), `fly.gd` (đồ nhận được bay vào thanh), `stage.gd` (nhân vật đứng ở sảnh).
- `game/flail/campaign.gd`: đọc màn, xưởng, đầu búa, thưởng, sao, sinh đợt vô tận. Tiến trình nằm trong `Progress.war`.
- `game/flail/flail.gd` (ngón tay, truyện, kết màn), `flail_view.gd`, `flail_hud.gd`, `trail.gd` (hình).
- `data/flail.json`: chỉ số lính, trùm, thẻ. `data/flail_levels.json`: mỗi dòng một màn; một nhóm lính viết `loại số giãn_cách lúc_ra phía`; `land` là địa hình, `mission` là nhiệm vụ. `data/flail_story.json`: lời thoại.
- `tests/test_flail.gd`: thêm `-- --part=` với `rules`, `shop`, `skills`, `modes:a`, `modes:b`, `modes:hunt`, `hands` hoặc `levels:1-6` để chạy song song từng phần. Bot `idle` không được thắng màn nào, `casual` và `good` phải thắng được.
- Xem một màn: `godot --path . res://game/flail/flail.tscn -- --bot=casual --level=20 --arm=mace --shots=DIR --at=10,30`.

Hai lối chơi cũ (phanh và cân, Thủ Thành) còn trong mã nguồn nhưng sảnh không mở nữa.

### Bản lưu

`game/core/progress.gd` ghi `user://progress.json`. Ghi đủ ra `.tmp`, kiểm lại độ dài rồi mới đổi tên, bản trước giữ ở `.bak`.

- Tệp chính hỏng thì lấy `.tmp` hoặc `.bak`, tệp hỏng được chép sang `.bad` để xem lại. Hết bộ nhớ thì giữ bản cũ và ghi lại khi quay về game.
- Giá trị sai kiểu, âm hay quá lớn được sửa lúc đọc (`_mend`). Thêm khóa mới vào `Progress.war` thì thêm vào cả `BLANK` ở đây và `FRESH` trong `meta.gd`.
- Bản lưu của bản game mới hơn (`schemaVersion` lớn hơn) được cất nguyên ở `.v3` rồi đọc phần hiểu được; khóa lạ giữ nguyên khi ghi lại.
- Ngày của game chỉ đi tới (`Meta.today`): chỉnh giờ máy lùi không nhận lại được quà. Lệch quá 30 ngày thì coi là máy từng sai giờ, kéo mọi số ngày về hôm nay, thẻ tháng giữ đủ số ngày còn lại (`settle_clock`). Chỉnh giờ tới thì chưa chặn được vì không có máy chủ.

### Thử độ bền

- `tests/test_ondinh.gd`: bản lưu, đồng hồ, âm thanh, mức đồ họa. Bỏ `--headless` thì mới thử phần âm thanh.
- `tests/tools/monkey.gd`: tự bấm ngẫu nhiên mọi nút ở sảnh và trong trận, bắt lỗi mã, chỗ kẹt, tiền âm. `leak.gd` cạnh đó vào ra trận nhiều vòng để soi rò rỉ.

## Thủ Thành (cũ, không mở được trong game)

Lối chơi thay thế cho phanh và cân: kéo bẫy lên 10 bệ hai bên đường, kéo hai bẫy cùng loại cùng cấp chồng lên nhau để ghép (tối đa cấp 4), và khi sàn giữa đường đầy sức nặng thì kéo nút HẤT như kéo ná để ném lính trên sàn vào đám phía sau. Không còn nút ở sảnh, có 3 màn, không ghi vào sao hay Sắt của chiến dịch.

- `data/siege.json`: chỉ số bẫy, lính, thẻ và 3 màn. `game/siege/siege_sim.gd`: luật. `siege_view.gd`, `trap_view.gd`, `siege_hud.gd`: hình và bảng điều khiển, kế thừa BattleView và BattleHud. `siege.gd`: ngón tay và hướng dẫn.
- Các file này không có `class_name` để gói cập nhật chạy được trên APK đang cài.
- `tests/test_siege.gd`: luật và độ khó. Đứng yên phải thua; không ghép (màn 3) hoặc không hất (màn 2, 3) phải thiệt rõ; chơi bình thường vẫn thắng.
- `tests/test_siege_input.gd`: ngón tay thật trên cảnh chơi; hình trên bệ phải luôn khớp luật.
- Hình thẻ mua: `godot --path . --resolution 512x512 -s tools/make_trap_icons.gd`.

### Ném lính

- Luật nằm trong `siege_sim.gd`: `volley()` tính chỗ rơi của từng tên (nhẹ bay xa, nặng rơi gần; ngắm thẳng thì trúng cả hai làn, ngắm lệch thì dồn vào một làn), `fling(aim)` ném, `_land_thrown()` tính trúng, `_roll_back()` tính lăn ngược và xô ngã dây chuyền. Xe công thành và trùm quá nặng nên chỉ chịu đòn, không lăn.
- Đường ngắm (`aim_view.gd`) dùng chính `volley()` và có tính trước quãng lính đi trong lúc đạn bay, nên số "TRÚNG" gần đúng với kết quả.
- Trùm có `guard` trong `data/siege.json` ra trận với khiên: bẫy chỉ ăn 1/4 sát thương tới khi ném đủ sức nặng vào nó. Còn khiên thì nó gọi thêm lính mỗi 7 giây, nên không bao giờ hết đạn.
- Sao thứ ba tính theo số lính bị ném ngã (`fling_goal`). Bot `tap` (chỉ chạm, không ngắm) phải mất sao ở màn 2 và 3.

### Hiệu ứng đòn đánh

- `game/siege/fx.gd` giữ kho 72 hình và các cụm hạt dựng sẵn; gọi `fx.play(tên, chỗ, cỡ, giây, {...})` và `fx.burst("dust"|"smoke"|"chips"|"wood", chỗ, cỡ)`. Không tạo vật mới giữa trận.
- Hình lấy từ `concepts/v05/vfx`, cắt bằng `python tools/cut_vfx.py` vào `assets/textures/vfx/`.
- Cấp 1–2 màu ngọc, từ cấp 3 thành lửa (nỏ, búa, vệt đá bay). Lính trúng đòn loé sáng qua tham số `hit` của `ib_painted.gdshader`, có nghỉ giữa hai lần để không nhấp nháy.

## Sảnh và Xếp hạng (bản 3.0)

Sảnh: nền là cảnh của vùng người chơi đang ở (`Campaign.REGIONS[r].bg`), đèn viền, vòng ký hiệu trên bục và bụi bay theo màu vùng. Kéo để xoay nhân vật, chạm để múa búa, thắng trận về thì ăn mừng một lần. Một nút chơi hai dòng; dải dưới: Cửa hàng, Nhân vật, Bản đồ, Xưởng, Chế độ. Không tên game, không khung quanh hình.

Xếp hạng (`game/menu/arena.gd`): Đấu hạng gọn trong một màn, nút ở đáy; Bảng xếp hạng có bục ba người (`assets/ui/arena/stand.png`, `ring_1..3.png`, cắt bằng `tools/cut_board.py`), chân dung tròn bằng `game/menu/round.gdshader`, hàng của mình ghim ở đáy.
