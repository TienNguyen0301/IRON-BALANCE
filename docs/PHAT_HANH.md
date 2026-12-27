# CHAINFALL: việc còn thiếu để lên Google Play

Viết ngày 28/12/2026, theo `export_presets.cfg` và tệp `build/Chainfall.apk` (bản 2.0) đang có. Danh sách này chỉ ghi việc, chưa làm việc nào.

## Đã đạt

| Mục | Đang có | Yêu cầu |
|---|---|---|
| Mức API nhắm tới | 36 (Android 16) | 36 cho ứng dụng mới từ 31/8/2026 |
| Máy thấp nhất | Android 7 (API 24) | tự chọn |
| Kiến trúc | arm64-v8a | bắt buộc có 64-bit |
| Thư viện căn trang 16 KB | có, cả hai tệp `.so` | bắt buộc |
| Quyền | mạng, trạng thái mạng, rung | không quyền nhạy cảm |

## Phải làm, thiếu là bị từ chối

1. **Bỏ tự cập nhật ngoài cửa hàng.** Google cấm ứng dụng trên Play tự thay hay tự cập nhật bằng đường khác. `updater.gd` có hai việc: mời tải APK từ GitHub (chắc chắn vi phạm) và tải gói `.pck` có mã GDScript (vùng xám: mã chạy trong trình thông dịch được miễn một phần, nhưng rủi ro cao). Bản cho Play nên tắt cả hai, ví dụ thêm nhãn `play` ở `custom_features` rồi để `Updater.on = false` khi có nhãn đó. Bản tải ngoài vẫn giữ như cũ.
2. **Nối thanh toán Google Play Billing.** Bấm giá là giao hàng luôn, chưa thu tiền (`WIRED = false` trong `shop.gd`). Cần plugin Billing, khai từng gói trong Play Console, kiểm biên lai, khôi phục gói mua một lần khi cài lại. Giá phải lấy từ Play, không viết cứng trong mã.
3. **Xuất AAB.** Đang xuất APK, `gradle_build/use_gradle_build=false`. AAB và plugin (Billing, quảng cáo) đều cần bật Gradle và cài mẫu dựng Android. APK hiện 91 MB, còn dưới mức 200 MB của gói chính.
4. **Khóa ký.** Đăng ký Play App Signing, giữ khóa hiện tại làm khóa tải lên và sao lưu ra ngoài máy này. Người đang cài APK ngoài sẽ không cập nhật đè được từ Play nếu Play ký bằng khóa khác: chọn dùng lại khóa cũ lúc đăng ký.
5. **Tên gói** `com.ironbalance.game` không đổi được sau khi lên. Muốn đổi theo tên Chainfall thì phải đổi trước, và người chơi cũ mất tiến trình.
6. **Chính sách riêng tư.** Một trang web công khai, có liên kết ở Play Console và trong mục Cài đặt của game. Hiện chưa có cả hai.
7. **Khai báo dữ liệu (Data safety).** Bây giờ game chỉ hỏi GitHub xem có bản mới, tiến trình nằm trên máy. Nối quảng cáo hay Billing thì phải khai lại: mã quảng cáo, lịch sử mua. Cũng phải trả lời mục "Có quảng cáo" và mục mã quảng cáo.
8. **Xếp hạng tuổi (IARC) và nhóm tuổi.** Khai: đánh nhau kiểu hoạt hình, không máu; có mua trong ứng dụng; có rương ngẫu nhiên. Nên chọn từ 13 tuổi để không rơi vào luật cho trẻ em.
9. **Tỉ lệ rương.** Rương vàng mua bằng Pha Lê, mà Pha Lê mua bằng tiền, nên phải ghi rõ tỉ lệ ngay chỗ mua. Đã ghi cho vệt búa (khoảng 1 trên 5 rương), chưa ghi cho các món đồ ngẫu nhiên.
10. **Tài khoản nhà phát triển.** Phí một lần, xác minh danh tính. Tài khoản cá nhân mới phải thử kín với ít nhất 12 người, liên tục 14 ngày, rồi mới được xin phát hành.
11. **Giấy phép tại Việt Nam.** Trò chơi có thu tiền phát hành ở Việt Nam có thể cần giấy phép hoặc thông báo. Phải hỏi người rành luật trước khi mở bán, tài liệu này không kết luận thay.

## Nên làm trước khi mở rộng

- **Quảng cáo thật.** `ads.gd` đang chiếu quảng cáo của chính game. Cần tài khoản mạng quảng cáo, SDK, và bảng xin đồng ý cho người dùng châu Âu.
- **Lưu tiến trình lên mây.** Đổi máy hay gỡ game là mất hết, kể cả thứ đã mua. `allowBackup` đang tắt.
- **Giờ máy chủ.** Chỉnh giờ máy tới thì nhận được quà ngày sớm.
- **Tiếng Anh.** Mọi chữ đang viết thẳng tiếng Việt trong mã và `data/*.json`. Tách ra bảng dịch rồi mới lên các nước khác.
- **Báo lỗi và số liệu.** Chưa có cách nào biết máy người chơi bị văng. Tối thiểu theo dõi Android vitals trong Play Console.
- **Thử trên máy thật:** một máy yếu 3 GB, một máy tai thỏ, một máy màn 20:9, Android 7 và Android 16.
- **Gỡ mã cũ khỏi gói:** `game/battle`, `game/siege` và dữ liệu của chúng không mở được nữa. Không gỡ cả thư mục: Búa Xích còn dùng `battle_hud.gd`, `battle_view.gd`, `battle_demo.gd`, `enemy_view.gd`, `story_view.gd`, `strike_ring.gd`, `siege/fx.gd` và `sim/battle_sim.gd`.

## Tư liệu trang cửa hàng

- Biểu tượng 512×512 (có `app_icon.jpg`, cần bản PNG).
- Ảnh bìa 1024×500: chưa có.
- Ít nhất 2 ảnh chụp màn hình, nên 6 đến 8 ảnh dọc 1080×1920.
- Tên tối đa 30 ký tự, mô tả ngắn 80, mô tả dài 4.000: chưa viết.
- Địa chỉ email hỗ trợ: chưa có.

## Nguồn

- [Mức API](https://developer.android.com/google/play/requirements/target-sdk)
- [Lạm dụng thiết bị và mạng, phần tự cập nhật](https://support.google.com/googleplay/android-developer/answer/9888379?hl=en)
- [Thử kín cho tài khoản cá nhân](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)
