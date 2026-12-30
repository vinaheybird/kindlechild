# Quy tắc KOReader, Lua & E-Ink UI/UX (`toddlerlock.koplugin`)

Áp dụng cho mọi chỉnh sửa trong `koreader/` (`defaults.custom.lua`, `patches/2-kindlechild-ui.lua`, `plugins/toddlerlock.koplugin/`).

---

## 1. Quy ước Module & Namespace KOReader

1. Mọi module nội bộ đặt dưới `koreader/plugins/toddlerlock.koplugin/kc/` và nạp theo namespace duy nhất **`kc.<layer>.<name>`** (ví dụ `kc.ui.components`, `kc.data.library`, `kc.wifi.server`) để tránh xung đột `package.loaded` với plugin khác của KOReader.
2. **Bắt buộc nạp toàn bộ `require("kc....")` ở top-level** khi load plugin/module. KOReader `PluginLoader` chỉ chèn `plugin_root/?.lua` vào `package.path` trong lúc nạp `main.lua`; tuyệt đối không lazy-`require("kc....")` bên trong callback sự kiện.
3. **Bản đồ mở rộng tính năng:**
   - Màn hình / view mới → `kc/views/` (đăng ký trong `kc/views/launcher.lua`).
   - Thành phần UI dùng chung (nút, thẻ, thanh tiến độ) → `kc/ui/`.
   - Đọc thư viện, `.sdr`, cache bìa → `kc/data/`.
   - Khóa đọc sách, cấu hình sách tranh, Bottom Sheet trong Reader → `kc/reader/`.
   - Giao diện web / HTTP server / dialog Wi-Fi → `kc/wifi/`.
   - `main.lua` chỉ đóng vai trò controller mỏng (~250 dòng, không vượt 350 dòng).

---

## 2. Quy tắc Bất biến UI/UX E-Ink & Chế độ Bé

1. **CẤM dùng `Button` gốc của KOReader với `preselect = true` hoặc `background = Blitbuffer.COLOR_BLACK`.**
   - `Button` gốc không hỗ trợ `preselect` và luôn vẽ chữ `COLOR_BLACK`, khiến nút bị đen kịt không đọc được và làm mất trạng thái bật/tắt.
   - Mọi nút CTA đảo màu (`DỪNG & TẮT WI-FI`, `✕ TIẾP TỤC BÉ`), nút toggle (`Nền tối`, `Cắt lề`, `Trang gốc`, `Ngắt dòng`, `Phải→Trái`) và nút `disabled` **bắt buộc** dùng `kc.ui.components.makeActionButton()`.
2. **Độ trễ chạm 0ms (tắt chờ `double_tap` 300ms):**
   - Mọi màn hình/overlay/sheet/dialog thuộc Launcher, Chế độ Bé và Wi-Fi (`KindleChildLauncher`, `ToddlerOverlay`, `ParentUnlockSheet`, `ParentControlSheet`, `WifiReceiveDialog`) **bắt buộc** đặt `disable_double_tap = true`.
   - Không bật ép `disable_double_tap` lên `ReaderUI` khi Bố Mẹ đọc sách bình thường.
   - Giữ xử lý dự phòng `DoubleTap` ở vùng mở khóa 3 chạm và trong `TapCard` để thao tác nhanh không bao giờ rơi sự kiện.
3. **Khóa đọc sách `ToddlerOverlay` (`kc/reader/overlay.lua`):**
   - Bắt buộc giữ **`covers_fullscreen = false`** (không chặn repaint của `ReaderUI`).
   - `paintTo()` chỉ vẽ 2 icon mũi tên nhỏ góc dưới (`◀` / `▶`, **`84×68 px`**, không vẽ nền toàn màn hình).
   - Dùng `UIManager:setDirty(self)` **không truyền `refreshtype`** để không gây nháy E-Ink thừa.
   - Tắt chạm vùng tranh & tắt vuốt ngang; ẩn `◀` ở trang đầu và `▶` ở trang cuối; chặn popup `EndOfBook` cho `Books_Be`.
   - Cơ chế mở khóa bí mật cho bố/mẹ: chạm nhanh **3 lần trong vòng 3 giây** ở góc trên-trái màn hình (`x <= 18%`, `y <= 14%`).
4. **CẤM phủ overlay chặn chạm lên `FileManager`** (bài học `ShelfTopGuard` từng làm liệt cảm ứng `Books_Be`).
5. **Tách riêng 2 thư mục:** `/mnt/us/documents/Books_Be` (tự động khóa khi mở sách) và `/mnt/us/documents/Books_BoMe` (đọc bình thường, hỗ trợ thư mục con bỏ qua `*.sdr`).
6. **Responsive xoay màn hình:** Mọi view/dialog/sheet phải đọc lại `Screen:getWidth()` và `Screen:getHeight()` khi render và cài `onScreenResize()` để hoạt động gọn gàng trên cả Portrait (`1072×1448`) và Landscape (`1448×1072`).
7. **UTF-8 Tiếng Việt:** Không dùng `string:upper()` hoặc cắt byte `string:sub()` trực tiếp lên chuỗi tiếng Việt có dấu (gây ký tự lỗi ``); luôn dùng `kc.utils.truncateUtf8()`.

---

## 3. Hiệu năng PW4, Sách Tranh & Wi-Fi Receiver

1. **LRU Cache bìa sách (`kc/data/cover_cache.lua`):**
   - Scale ảnh bìa xuống đúng khung thumbnail bằng `RenderImage:scaleBlitBuffer()` (hoặc fallback giữ tỷ lệ) rồi giải phóng ngay `Blitbuffer` gốc `1072×1448`.
   - Giới hạn tối đa **16 ảnh bìa** trong RAM; đặt `image_disposable = false` cho `ImageWidget` dùng ảnh từ cache.
   - Giải phóng sạch cache trong `onCloseWidget()` và gọi `clearCoverCache()` khi Wi-Fi nhận/xóa file.
2. **Tiết kiệm I/O (`kc/data/library.lua`):** Mỗi file sách chỉ gọi `DocSettings:open(path)` **tối đa 1 lần** khi quét thư mục (gộp metadata + tiến độ đọc).
3. **Sách tranh `Books_Be` (`kc/reader/picture_book.lua`):**
   - Ép chế độ từng trang nguyên bản trước và sau khi mở: `kopt_page_scroll = 0`, `kopt_trim_page = 3`, `kopt_text_wrap = 0`, `zoom_mode = "page"`, xóa `page_positions` cũ và ẩn footer.
   - Tự đưa sách đã đọc hết về Trang 1 (bìa) **trước** lượt `UIManager:setDirty` cuối cùng để tránh 2 lần refresh liên tiếp.
4. **Tính `%` tiến độ (`kc/reader/control_sheet.lua`):** Hỗ trợ đầy đủ cả EPUB (`document:getCurrentPage()` / `rolling.current_page`) lẫn PDF/CBZ (`paging.current_page` / `view.state.page`).
5. **Cấu hình mượt PW4 (`koreader/defaults.custom.lua`):** Giữ `DRCOUNTMAX = 12`, `DGLOBAL_TOUCH_SWIPE_MIN_DISTANCE = 15`, `DSHOW_OVERLAP_ENABLE = false`.
6. **Wi-Fi Receiver (`kc/wifi/server.lua`, `web_ui.lua` & `dialog.lua`):**
   - HTTP server non-blocking dùng LuaSocket + `UIManager:scheduleIn`, stream trực tiếp 32KB, **upload chia mảnh 2 MB có tự nối lại** (`/api/upload/init|status|chunk|finish|abort`, `finish` idempotent, half-open socket takeover, giữ nguyên `/api/upload` legacy), không dùng CDN ngoài trong `kc/wifi/web_ui.lua`.
   - Dùng đồng hồ đơn điệu (`ui/time`), flush + `collectgarbage("step")` mỗi 1 MB, kiểm tra dung lượng trống trước khi ghi (`507`), dọn file `.kc_uploading` mồ côi khi start, bật TCP `keepalive`/`tcp-nodelay`.
   - Mở/đóng `iptables` sạch khi start/stop; tự xóa kèm thư mục sidecar `.sdr` khi xóa sách.
   - Dùng `preventStandby` / `allowStandby`, phát `InputEvent` mỗi 15s khi đang nhận dữ liệu để chống `AutoSuspend` (không redraw E-Ink từng chunk), tự dừng server & tắt Wi-Fi khi `onSuspend`.
   - Mặc định chống ghi đè file trùng tên (`(2)`, `(3)`), chỉ ghi đè khi người dùng bật tùy chọn.
