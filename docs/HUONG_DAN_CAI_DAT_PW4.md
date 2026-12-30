# Hướng dẫn Custom Kindle Paperwhite 4 (Firmware `5.18.1.1.1`) cho Bé 2 Tuổi & Bố Mẹ

> [!CAUTION]
> **BẬT CHẾ ĐỘ MÁY BAY (AIRPLANE MODE) NGAY LẬP TỨC** trên Kindle trước khi làm bất kỳ bước nào!
>
> Thiết bị mục tiêu: **Kindle Paperwhite 4 (10th Gen, 8GB)** — Firmware **`5.18.1.1.1`**.
>
> Firmware **`5.18.1.1.1`** đã vá cả **WinterBreak** lẫn **AdBreak**, vì vậy **KHÔNG dùng WinterBreak hay AdBreak**. Với `5.18.1.1.1`, bạn cần dùng **Sanctuary** hoặc **SpringBreak** theo chỉ dẫn của [KindleModding Jailbreak Wizard](https://kindlemodding.org/jailbreak-wizard.html).

---

## Tổng quan lộ trình

1. **Kiểm tra máy qua USB** bằng script `kindle_helper.ps1`.
2. **Đổ đầy bộ nhớ tạm (`FillStorage`)** để chặn Amazon tự tải bản cập nhật OTA khi bật Wi-Fi.
3. **Jailbreak** theo KindleModding Wizard (**Sanctuary** hoặc **SpringBreak** tùy mã Serial PW4).
4. **Cài Hotfix / chặn OTA**, dọn file tạm (`CleanFiller`), cài **KOReader**, rồi bật **Airplane Mode** vĩnh viễn để máy mượt và tiết kiệm pin tối đa.
5. **Deploy tự động** plugin `toddlerlock.koplugin` (kiến trúc module `kc/`), user patch giao diện tiếng Việt (`2-kindlechild-ui.lua`), config mượt PW4, ảnh màn hình nghỉ và bộ 7 sách tiếng Anh E-Ink vào máy.
6. **Rút cáp mở KOReader là dùng ngay** — mọi cài đặt (Tiếng Việt, lưới bìa 2×2, ẩn nút `..`, bỏ Quickstart, screensaver, màn hình chọn 2 nút lớn) đều tự động áp dụng ngay lần đầu.

---

## Bước 1: Kiểm tra Kindle qua USB

1. Bật **Airplane Mode** trên Kindle PW4.
2. Cắm Kindle vào máy tính Windows bằng cáp USB truyền dữ liệu.
3. Mở PowerShell tại thư mục gốc của repo (`<thư_mục_repo>`) và chạy:

```powershell
.\scripts\kindle_helper.ps1 -Action Inspect
```

---

## Bước 2: Kiểm tra Wizard & Chặn OTA trước khi bật Wi-Fi

1. Trên Kindle vào **Settings -> Device Options -> Device Info**, ghi lại **Serial Number** (6 ký tự đầu) và xác nhận lại Firmware `5.18.1.1.1`.
2. Mở trên trình duyệt máy tính: <https://kindlemodding.org/jailbreak-wizard.html>, nhập đúng model **Paperwhite 4 (10th Gen)** và firmware **`5.18.1.1.1`** để xem phương pháp chính xác được khuyến nghị (thường là **Sanctuary** hoặc **SpringBreak**).
3. Chuyển ngôn ngữ giao diện Kindle sang **English** (*Settings -> Language & Dictionaries -> Language -> English*) — rất quan trọng với Sanctuary.
4. Chạy lệnh sau trên máy tính để lấp đầy bộ nhớ Kindle (chừa ~25 MB), giúp Amazon không thể tự tải file update OTA khi bạn bật Wi-Fi:

```powershell
.\scripts\kindle_helper.ps1 -Action FillStorage
```

5. Rút an toàn (**Eject**) Kindle khỏi máy tính.

---

## Bước 3: Thực hiện Jailbreak (Sanctuary / SpringBreak)

Làm đúng theo hướng dẫn chi tiết trên trang Wizard của KindleModding cho phương pháp tương ứng:

- **Nếu Wizard chỉ định Sanctuary:**
  1. Tắt Airplane Mode, kết nối Wi-Fi ổn định.
  2. Trên Kindle nhấn menu `...` -> **Web Browser**.
  3. Truy cập **`http://sanctuary.skyvincent.com/scroll`** (lưu ý dùng `http://`, không dùng `https://`) để kiểm tra thanh cuộn theo hướng dẫn trên trang.
  4. Truy cập **`http://sanctuary.skyvincent.com/`** và để yên (quá trình quét/chạy exploit có thể mất tới ~20 phút, không tắt màn hình).
  5. Làm theo thông báo trên màn hình để hoàn tất và cài Hotfix.
- **Nếu Wizard chỉ định SpringBreak:**
  - Làm đúng từng bước tải gói payload trên máy tính, chép vào Kindle và thực thi theo trang hướng dẫn SpringBreak trên `kindlemodding.org`.

---

## Bước 4: Hậu Jailbreak — Dọn file tạm & Cài KOReader

1. Cài **Hotfix** và đảm bảo cơ chế chặn OTA (`renameotabin` / tính năng chặn OTA tích hợp của Sanctuary/SpringBreak) đã được kích hoạt theo hướng dẫn trên `kindlemodding.org`.
2. Cắm lại Kindle vào máy tính và xóa thư mục `_jb_filler`:

```powershell
.\scripts\kindle_helper.ps1 -Action CleanFiller
```

3. Cài **KOReader**:
   - Nếu Jailbreak có sẵn **KPM** (Kindle Package Manager): gõ `;kpm install koreader` trên thanh tìm kiếm Kindle (khi có Wi-Fi) theo hướng dẫn của KindleModding.
   - Hoặc tải bản KOReader cho Kindle (`koreader-kindlehf-...` hoặc `koreader-kindlepw2-...` theo đúng loại hotfix của bạn trên <https://github.com/koreader/koreader/releases>) và giải nén thư mục `koreader` vào gốc ổ đĩa Kindle.
4. Sau khi vào được KOReader ổn định: **BẬT LẠI AIRPLANE MODE VĨNH VIỄN** (hoặc tắt Wi-Fi trong KOReader). Không có Wi-Fi và không chạy dịch vụ nền Amazon, PW4 chạy KOReader cực kỳ mượt và pin dùng nhiều tuần.

---

## Bước 5: Cài Plugin Chế độ Bé, Config Mượt & Bộ Sách Tiếng Anh

Cắm Kindle vào máy tính và chạy đúng 1 lệnh:

```powershell
.\scripts\kindle_helper.ps1 -Action Deploy
```

Lệnh này tự động thực hiện:
- Cài sạch 2 user patch (`2-kindlechild-ui.lua` và `2-kindlechild-ssh-fix.lua` — vá lỗi treo `SSH.koplugin` & tường lửa cổng `2222`) vào `<Kindle>\koreader\patches\`.
- Cài sạch plugin `toddlerlock.koplugin` vào `<Kindle>\koreader\plugins\toddlerlock.koplugin\` (gồm controller mỏng `main.lua` và các module `kc/`: **KindleChild E-Ink Launcher** hỗ trợ xoay ngang + LRU cache bìa, 2 Bottom Sheet, máy chủ nhận sách qua Wi-Fi, và khóa đọc sách `ToddlerOverlay`).
- Cài cấu hình mượt cho màn hình Carta PW4 vào `<Kindle>\koreader\defaults.custom.lua`.
- Copy ảnh màn hình nghỉ `toddler_sleep.png` vào `<Kindle>\koreader\screensaver\`.
- Tạo 2 thư mục tách biệt:
  - `documents\Books_Be\` (chứa 7 cuốn sách tiếng Anh E-Ink: Động vật, Xe cộ, Số đếm 1–10, Bảng chữ cái A–Z, Trái cây & Đồ ăn, Hình khối & Đối lập, Sinh hoạt ở nhà).
  - `documents\Books_BoMe\` (nơi bố/mẹ chép sách EPUB/PDF/CBZ cá nhân, hỗ trợ duyệt cả thư mục con).

### Cập nhật nhanh qua Wi-Fi (không cần cắm cáp USB)

Dùng **SSH Server tích hợp sẵn trong KOReader** (Dropbear, cổng `2222`) để cập nhật cả plugin, patch, config lẫn 7 cuốn sách:

1. Trên Kindle, vào giao diện gốc **KOReader → Công cụ (🔧) → Máy chủ SSH**:
   - Bật **Đăng nhập không cần mật khẩu** *(chỉ bật tạm trong mạng Wi-Fi nhà, tắt ngay sau khi deploy)* hoặc đặt mật khẩu tạm.
   - Bật **Máy chủ SSH** và xem địa chỉ IP hiển thị (ví dụ `192.168.1.25`).
2. Trên Windows PowerShell tại `<thư_mục_repo>`, chạy:
   ```powershell
   # Cập nhật đầy đủ plugin + patch + config + screensaver + 7 sách .cbz
   .\scripts\kindle_helper.ps1 -Action DeployWifi -KindleIP 192.168.1.25

   # Hoặc chỉ cập nhật nhanh plugin/patch/config (bỏ qua sách, xong trong ~1 giây)
   .\scripts\kindle_helper.ps1 -Action DeployWifi -KindleIP 192.168.1.25 -SkipBooks
   ```
   *(Script tự đóng gói `tar --format ustar` và truyền qua 1 kết nối `ssh -T`, nên không gặp lỗi thiếu `sftp-server`/`scp` trên Dropbear. User patch `2-kindlechild-ssh-fix.lua` đã vá sẵn lỗi treo `"SSH server is still shutting down"` và mở `iptables -I` cho cổng `2222`.)*
3. Sau khi hoàn tất, trên Kindle: **tắt Máy chủ SSH** → **tắt Wi-Fi / bật Airplane Mode** → chọn **Khởi động lại KOReader**.

---

## Bước 6: Mở KOReader là dùng ngay **KindleChild E-Ink Launcher**

Sau khi chạy `-Action Deploy` và rút an toàn (**Eject**) Kindle:
1. Mở **KOReader** — giao diện tự động chuyển sang **Tiếng Việt** và vào thẳng **KindleChild Launcher toàn màn hình** (không còn `FileManager` rối mắt ở phía sau):
   - **SÁCH CỦA BÉ:** Thẻ lớn viền đậm → mở thẳng **Tủ sách tranh 2×2** (bìa khổng lồ, 0 nút hệ thống, chạm hay giữ lì đều mở sách, không còn lỗi chặn cảm ứng).
   - **SÁCH BỐ MẸ:** Thẻ lớn kèm nút **`▶ ĐỌC TIẾP`** và nút **`MỞ TỦ SÁCH BỐ MẸ`** (nếu có cuốn đang đọc dở) → 1 chạm vào thẳng trang đang đọc, hoặc mở **Tủ sách Bố Mẹ** (TopBar có nút **`⌂`** về Home + **`Sách Bé`** + **Pin/Giờ**, danh sách gọn 5 thẻ/trang dọc không lặp kèm `%` tiến độ và viền đậm cho sách đang đọc + thanh Dock **5 nút** ở đáy gồm nút **`Wi-Fi`**).
   - Thanh Dock đáy Home Hub: **Nhận Wi-Fi** | **Đèn nền** | **KOReader** | **Về Kindle**.

> [!TIP]
> Nếu cần dùng trình quản lý file gốc của KOReader, bấm **KOReader**. Muốn quay lại Launcher, vào **Menu → Công cụ khác → KindleChild Launcher & Chế độ Bé → Mở KindleChild Launcher**.

---

## Cách dùng hàng ngày (Cheat-sheet cho Bố/Mẹ)

| Ngữ cảnh | Thao tác | Kết quả |
| --- | --- | --- |
| Home Hub | Chạm thẻ **SÁCH CỦA BÉ** / **SÁCH BỐ MẸ** | Mở thẳng tủ sách tương ứng (hoặc bấm **▶ ĐỌC TIẾP** vào ngay sách đang dở) |
| Tủ sách Bé (2×2) | Chạm **hoặc** giữ lì vào bìa sách | Mở sách luôn (tự ẩn thanh trạng thái cho `.cbz`, tự khóa, tự quay về bìa nếu lần trước xem hết) |
| Đang đọc sách Bé | Chạm icon mũi tên nhỏ **`◀` / `▶`** ở góc dưới-trái / dưới-phải | Chỉ bấm mũi tên mới lật trang (chạm tranh/chữ & vuốt đều bị khóa); ẩn `◀` ở bìa, ẩn `▶` ở trang cuối, không hiện popup cuối sách |
| Mở khóa (từ Kệ hoặc Sách Bé) | Chạm nhanh **3 lần trong 3 giây** vào **GÓC TRÊN-TRÁI** | Mở **Parent Unlock Sheet** ở đáy (có **`ĐÈN NỀN`** cả khi đang đọc sách Bé; khi ở Kệ có thêm nút **`NHẬN WI-FI`**) |
| Tủ sách Bố Mẹ | Chạm **`⌂`**, thẻ **`[THƯ MỤC]`** hoặc nút **`Gần đây` / `Tên A–Z`** | Quay về Home Hub, duyệt thư mục con (quay lên bằng **`◀ Lên`**) và đổi nhanh kiểu sắp xếp; TopBar hiển thị sẵn **Pin · Giờ** |
| Đang đọc sách Bố Mẹ | Chạm mép trên màn hình | Mở **Bottom Control Sheet** neo ở ~38% đáy (hiện `%` cho cả EPUB/PDF/CBZ, live preview **A− / A+**; có Cắt lề / Ngắt dòng PDF / **Phải→Trái** cho CBZ-Manga, Đèn nền, Nền tối, **Mục lục**, **Nhảy trang**, Xoay màn, Tủ sách, Sách Bé, Đầy đủ) |
| Chép sách không cần dây | Bấm **Nhận Wi-Fi** trên Home Hub / Sách Bố Mẹ / Unlock Sheet | Mở máy chủ web nội bộ, mã QR & **dung lượng trống Kindle** (hỗ trợ cả màn ngang, giữ máy không tự ngủ) → mở `http://<IP>:8080` để kéo-thả sách, xong bấm **DỪNG & TẮT WI-FI** |
| Mọi màn hình đọc của Bố Mẹ | Vuốt dọc mép trái | Chỉnh nhanh độ sáng đèn nền |

---

## Chép sách nhanh qua Wi-Fi (không cần cắm cáp USB)

1. Từ **Home Hub** hoặc **Sách Bố Mẹ**, bấm nút **`Nhận Wi-Fi`** (nếu Wi-Fi đang tắt, KOReader sẽ hỏi bật Wi-Fi).
2. Màn hình Kindle hiện địa chỉ dạng **`http://192.168.x.x:8080`** kèm **mã QR** (nếu thiết bị hỗ trợ).
3. Trên **máy tính** hoặc **điện thoại** cùng mạng Wi-Fi, mở trình duyệt tới địa chỉ trên (hoặc quét mã QR).
4. Chọn tab **Sách của Bé (`Books_Be`)** hoặc **Sách Bố Mẹ (`Books_BoMe`)**, xem **Bộ nhớ trống Kindle**, rồi **kéo-thả** / chọn nhiều file sách (`.cbz`, `.epub`, `.pdf`, `.mobi`, `.azw3`, ...). File lớn (ví dụ 80 MB+) sẽ **tự động chia mảnh 2 MB**, hiển thị tốc độ truyền và **tự nối lại** khi Wi-Fi chập chờn (kèm nút **Thử lại** nếu rớt mạng lâu). Mặc định file trùng tên sẽ tự thêm `(2)` để tránh mất bản cũ (bật checkbox *Ghi đè nếu trùng tên* nếu muốn thay thế). Cũng có thể bấm **Xóa** trực tiếp các file cũ trên web (tự dọn kèm thư mục `.sdr`).
5. Xong việc, bấm **`DỪNG & TẮT WI-FI`** trên Kindle để đóng máy chủ, tự tắt Wi-Fi (tránh tốn pin / OTA) và tự làm mới tủ sách. *(Nếu bấm nút nguồn tắt màn hình khi đang mở hộp thoại này, máy cũng tự dừng server và tắt Wi-Fi.)*

*(Lưu ý: Trên Tủ sách của Bé không có nút Wi-Fi để bé không bấm nhầm. Cũng có thể mở lại tính năng này trong **Menu → Công cụ khác → KindleChild Launcher & Chế độ Bé → Nhận sách qua Wi-Fi (Trình duyệt)**.)*

---

## Tùy biến & Nguồn minh họa bộ sách

- Bộ sách mẫu sử dụng kết hợp tranh vẽ nét đậm AI, bộ biểu tượng đen trắng **OpenMoji** (giấy phép CC BY-SA 4.0) và tranh vector nét đậm tối ưu riêng cho màn hình E-Ink 1072×1448 của PW4.
- Nếu muốn thay ảnh minh họa hoặc thêm sách mới theo sở thích của bé, chỉ cần chép ảnh PNG/JPG nền trắng vào `books\assets\<ten_mon>.png`, chỉnh `books\catalog.json`, rồi chạy lại:

```powershell
uv run --with pillow python .\scripts\build_books.py
```

