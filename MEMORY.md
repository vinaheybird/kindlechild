# Trí nhớ & Trạng thái Dự án `kindlechild`

Tệp này lưu lại ngữ cảnh kỹ thuật, quyết định thiết kế và tiến độ phát triển của bộ kit `kindlechild` cho Kindle Paperwhite 4.

---

## 1. Cấu hình thiết bị mục tiêu

- **Model:** Kindle Paperwhite 4 (10th Generation, 8GB, Wi-Fi)
- **Firmware mục tiêu:** `5.18.1.1.1`
- **Màn hình:** 6 inch Carta 300ppi, độ phân giải gốc **`1072×1448`**
- **Cấu trúc trên Kindle sau khi Deploy:**
  - `/koreader`: bản KOReader mới (`patches/2-kindlechild-ui.lua`, `patches/2-kindlechild-ssh-fix.lua`, `toddlerlock.koplugin` kiến trúc `kc/`, `defaults.custom.lua`, `screensaver/toddler_sleep.png`)
  - `/documents/Books_Be`: bộ 7 cuốn `.cbz` tiếng Anh tự động khóa
  - `/documents/Books_BoMe`: sách cá nhân của bố/mẹ (EPUB/PDF/CBZ, hỗ trợ thư mục con)
  - `/extensions/gambatte-k2/config.ini` *(tùy chọn)*: cấu hình ổn định cho PW4 (`fbink_mode=false`, `max_fps=20`, UTF-8 no BOM + LF); binary Gambatte-K2 cần tải riêng từ release chính chủ

---

## 2. Quyết định thiết kế đã chốt

- **Kiểu sử dụng:** Bố/mẹ đọc cùng bé 2 tuổi, đồng thời có chế độ tối giản để bé tự lật trang xem tranh không bấm nhầm menu; **dùng chung bố/mẹ và bé**.
- **Mức độ custom:** Jailbreak + cài **KOReader** tinh chỉnh mượt + user patch **`2-kindlechild-ui.lua`** (Tiếng Việt, lưới bìa 2×2, ẩn `..`, screensaver, bỏ Quickstart) + **KindleChild E-Ink Launcher** (`toddlerlock.koplugin` tách module `kc/`).
- **Âm thanh:** **Không dùng** (tối ưu pin, tốc độ và sự ổn định).
- **Phong cách sách:** Tranh minh họa đen trắng nét đậm tương phản cao trên nền trắng tinh, chữ cực to, đóng gói `.cbz` `ZIP_STORED` chuẩn `1072×1448`.
- **Bộ 7 sách tiếng Anh (`books/catalog.json`):**
  1. `books/output/01_Animals_and_Sounds.cbz` (bìa + 10 con vật & tiếng kêu)
  2. `books/output/02_Vehicles_Go.cbz` (bìa + 8 phương tiện)
  3. `books/output/03_Numbers_1_to_10.cbz` (bìa + số đếm 1–10 xếp hình chính xác từng trang)
  4. `books/output/04_My_First_ABC.cbz` (bìa + đủ 26 chữ cái A–Z)
  5. `books/output/05_Fruits_and_Food.cbz` (bìa + 10 trái cây & đồ ăn)
  6. `books/output/06_Shapes_and_Opposites.cbz` (bìa + 6 hình khối & 4 cặp đối lập)
  7. `books/output/07_My_Day_at_Home.cbz` (bìa + 10 đồ dùng & sinh hoạt ở nhà)
  8. `koreader/screensaver/toddler_sleep.png` (ảnh màn hình nghỉ chú gấu ngủ trên trăng khuyết)
- **Nguồn minh họa:** 16 tranh nét đậm đã xử lý sẵn, 38 icon **OpenMoji** `black/svg` (CC BY-SA 4.0) và 14 SVG nét dày tự thiết kế (`scripts/bookgen/svg_library.py`).

---

## 3. Các mốc kỹ thuật chính đã hoàn tất

- [x] **Pipeline tạo sách Python (`scripts/bookgen/*` + `books/catalog.json`):** Đóng gói `.cbz` `ZIP_STORED` chuẩn `1072×1448`, `clean_for_eink()`, đếm chính xác `1–10`, chữ `a`/`g` một nét (`comicbd.ttf`), xuất preview toàn bộ 7 cuốn và screensaver.
- [x] **KindleChild E-Ink Launcher (`toddlerlock.koplugin` kiến trúc `kc/`):**
  - Controller mỏng `main.lua` + 17 module `kc/{config,utils,ui/{components,layout},data/{library,cover_cache},views/{launcher,home_view,kids_view,parent_view},reader/{overlay,picture_book,unlock_sheet,control_sheet},wifi/{web_ui,server,dialog}}.lua`.
  - Home Hub 2 thẻ lớn (`SÁCH CỦA BÉ` / `SÁCH BỐ MẸ`) + nút `▶ ĐỌC TIẾP` & `MỞ TỦ SÁCH BỐ MẸ` tách biệt rõ ràng; sửa lỗi lồng `TapCard` (`args = self`).
  - Tủ Sách Bé 2×2 khóa kín (0 nút hệ thống), căn giữa `CenterContainer`, mở sách bằng chạm hoặc giữ lì, tự reset về Trang 1 nếu đã xem hết.
  - Tủ Sách Bố Mẹ hiển thị danh sách gọn 5 thẻ/trang dọc (3 ngang) không lặp Hero Card, làm nổi sách đang đọc bằng viền `3px` & nhãn `Đang đọc`, duyệt thư mục con bỏ qua `*.sdr`, sắp xếp `Gần đây` / `Tên A–Z`, dock 5 nút (`Wi-Fi`, `Đèn nền`, `Nền tối`, `KOReader`, `Về Kindle`), căn giữa `CenterContainer`.
  - `ToddlerOverlay`: `covers_fullscreen = false`, chỉ vẽ 2 badge mũi tên nhỏ `◀` / `▶` (`84×68 px`), tắt chạm vùng tranh & vuốt ngang, chặn `EndOfBook`, mở khóa bằng 3 chạm nhanh góc trên-trái (3 giây).
  - `ParentUnlockSheet` & `ParentControlSheet`: nút 3 trạng thái E-Ink chuẩn qua `makeActionButton()`, `disable_double_tap = true`, live preview `A−`/`A+`, `%` chính xác cho EPUB/PDF/CBZ, `Phải→Trái`, `Mục lục`, `Nhảy trang`, responsive Portrait/Landscape.
  - LRU `CoverCache` (tối đa 16 ảnh bìa scale nhỏ trong RAM) & đọc `DocSettings` 1 lần/sách.
- [x] **Nhận sách qua Wi-Fi (`kc/wifi/*`):** HTTP server non-blocking LuaSocket + `UIManager:scheduleIn`, stream 32KB, **upload chia mảnh 2 MB có tự nối lại** (`/api/upload/init|status|chunk|finish|abort`, `finish` idempotent, half-open socket takeover, đồng hồ đơn điệu `ui/time`, flush + GC mỗi 1 MB, kiểm tra dung lượng trống `507`, dọn `.kc_uploading`, giữ `AutoSuspend` thức mỗi 15s, xóa kèm `.sdr`, chống ghi đè mặc định).
- [x] **Vá lỗi `SSH.koplugin` (`2-kindlechild-ssh-fix.lua`):** Sửa lỗi `pkill && kill` gây treo `"SSH server is still shutting down"`, chèn `iptables -I` đúng thứ tự và kiểm tra `/proc/<pid>`.
- [x] **Script Windows PowerShell 5.1 (`scripts/kindle_helper.ps1`):** Hỗ trợ `Inspect`, `FillStorage`, `CleanFiller`, `Deploy`, `DeployWifi` (`-SkipBooks`), `DeployGambatte` (chỉ cấu hình `config.ini` chuẩn LF no BOM; không kèm binary bên thứ 3).
- [x] **Cấu hình Gambatte-K2 tối ưu PW4 (`extensions/gambatte-k2/config.ini`):** `fbink_mode=false`, `max_fps=20`, `audio=false`, `contrast=60`, tắt colorization/interframe blending, chuẩn UTF-8 no BOM + LF.
- [x] **Dọn sạch repo để public:** Xóa binary bên thứ 3, ẩn Serial Number/IP/đường dẫn cá nhân, thêm `LICENSE` (MIT cho mã nguồn + CC BY-SA 4.0 cho minh họa/sách OpenMoji), làm sạch lịch sử git.
