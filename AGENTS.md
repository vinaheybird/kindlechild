# Quy tắc Dự án `kindlechild` (Workspace Rules)

Quy tắc này áp dụng cho mọi tác vụ chỉnh sửa, đóng gói sách, cấu hình KOReader và triển khai lên Kindle trong repo `kindlechild`.

> **Rule chuyên sâu (auto-discovered bởi Antigravity):**
> - Plugin KOReader, Lua, E-Ink UI/UX & hiệu năng PW4: [.agents/rules/koreader-lua.md](.agents/rules/koreader-lua.md)
> - Pipeline sách tranh Python & script Windows PowerShell 5.1: [.agents/rules/books-windows.md](.agents/rules/books-windows.md)

---

## 1. Bối cảnh & Trạng thái Thiết bị (Single Source of Truth)

- **Thiết bị:** **Kindle Paperwhite 4** (10th Gen, 8GB Wi-Fi, Firmware **`5.18.1.1.1`**, màn hình `1072×1448` 300ppi Carta, CPU 1GHz đơn nhân, RAM 512MB).
- **Tình trạng hiện tại:** Đã Jailbreak bằng **SpiderCat** (`jb.sh v2.7.0`, hdnext stack + KPM, OTA tự chặn) + cài **KOReader**.
- **Mục đích sử dụng:** Dùng chung giữa **bé 2 tuổi** (`/mnt/us/documents/Books_Be`, sách tranh tiếng Anh tự khóa) và **bố/mẹ** (`/mnt/us/documents/Books_BoMe`, đọc bình thường). Không dùng âm thanh Bluetooth để tối ưu pin và độ mượt.
- **Bắt buộc đầu phiên mới:** Đọc [MEMORY.md](MEMORY.md) để nắm trạng thái deploy thực tế, danh sách sách và các quyết định thiết kế gần nhất trước khi thay đổi dự án.

---

## 2. Quy tắc An toàn Jailbreak & Thiết bị (Bất biến)

1. **TUYỆT ĐỐI KHÔNG dùng WinterBreak hay AdBreak** — cả hai đều đã bị vá trên Firmware `5.18.1.1.1`.
2. Bắt buộc giữ **Airplane Mode ON** cho tới khi đã chạy `.\scripts\kindle_helper.ps1 -Action FillStorage` (lấp đầy bộ nhớ, chừa ~25 MB) để chặn Amazon tự tải bản cập nhật OTA.
3. Chuyển ngôn ngữ Kindle sang **English** trước khi chạy exploit (đặc biệt với Sanctuary).
4. Luôn đối chiếu đúng mã máy và phương pháp (**Sanctuary** hoặc **SpringBreak**) theo [KindleModding Jailbreak Wizard](https://kindlemodding.org/jailbreak-wizard.html).
5. Sau khi Jailbreak + cài Hotfix/KOReader ổn định: dọn `_jb_filler` bằng `-Action CleanFiller`, rồi bật lại **Airplane Mode** vĩnh viễn.
6. **Không tự ý ghi/xóa file trên ổ đĩa Kindle** (và không tự chạy `-Action Deploy` hay `-Action DeployWifi`) khi người dùng chưa yêu cầu thực hiện bước đó.

---

## 3. Kiến trúc Module chuẩn của Dự án

### 3.1 Plugin KOReader (`koreader/plugins/toddlerlock.koplugin/`)

```text
toddlerlock.koplugin/
├── _meta.lua                 # Khai báo plugin cho KOReader
├── main.lua                  # Controller mỏng (~250 dòng): vòng đời plugin, hook Reader, menu
└── kc/
    ├── config.lua            # Hằng số & đường dẫn dùng chung (Books_Be, Books_BoMe, EXTS, setting keys)
    ├── utils.lua             # Path/dir helpers, truncateUtf8(), formatBytes(), getFreeSpaceMB(), Pin/Đèn/Giờ
    ├── ui/
    │   ├── components.lua    # TapCard, makeActionButton() 3 trạng thái E-Ink, ProgressBar
    │   └── layout.lua        # Helper bố cục responsive Portrait (1072×1448) ↔ Landscape (1448×1072)
    ├── data/
    │   ├── library.lua       # Quét Books_Be / Books_BoMe (1 lần đọc DocSettings/sách), lịch sử đọc
    │   └── cover_cache.lua   # LRU cache bìa thu nhỏ trong RAM (tối đa 16 bìa)
    ├── views/
    │   ├── launcher.lua      # Container KindleChildLauncher (state, điều phối view, resize, resume)
    │   ├── home_view.lua     # Home Hub (2 thẻ Bé/Bố Mẹ, Đọc tiếp, StatusBar, Dock)
    │   ├── kids_view.lua     # Tủ Bé 2×2 khóa kín (0 nút hệ thống)
    │   └── parent_view.lua   # Tủ Bố Mẹ (Home + Sách Bé + Pin/Giờ, danh sách 5 thẻ/trang không lặp, viền đậm sách đang đọc, dock Wi-Fi)
    ├── reader/
    │   ├── overlay.lua       # ToddlerOverlay (covers_fullscreen=false, 2 mũi tên 84×68 px, 3-chạm mở khóa)
    │   ├── picture_book.lua  # Cấu hình sách tranh Books_Be (single-page, ẩn footer, reset Trang 1, chặn EndOfBook)
    │   ├── unlock_sheet.lua  # ParentUnlockSheet
    │   └── control_sheet.lua # ParentControlSheet (live preview A−/A+, % EPUB/PDF/CBZ)
    └── wifi/
        ├── web_ui.lua        # HTML/CSS/JS giao diện web kéo-thả tách riêng
        ├── server.lua        # HTTP server non-blocking LuaSocket + stream 32KB + iptables + xóa kèm .sdr
        └── dialog.lua        # WifiReceiveDialog E-Ink (QR, log, dung lượng trống, responsive ngang)
```

### 3.2 Pipeline Tạo sách & Script (`scripts/`)

```text
scripts/
├── kindle_helper.ps1         # PowerShell 5.1: Inspect, FillStorage, CleanFiller, Deploy, DeployWifi (-SkipBooks)
├── prepare_assets.py         # CLI chuẩn bị PNG assets & screensaver
├── build_books.py            # CLI đọc books/catalog.json và đóng gói .cbz + previews
└── bookgen/
    ├── __init__.py
    ├── config.py             # Hằng số PW4 (1072×1448), đường dẫn, font
    ├── eink.py               # clean_for_eink(), fit_image(), fit_text_size(), load_asset()
    ├── layouts.py            # Registry template trang (cover, word, counting, abc, screensaver)
    ├── packager.py           # save_cbz (ZIP_STORED) & save_preview_sheet()
    └── svg_library.py        # Kho SVG nét đậm tùy biến
```

**Nguyên tắc Single Responsibility:**
- Mỗi module giữ gọn **~100–350 dòng**; không để `main.lua` phình vượt `350 dòng`.
- Không gộp UI + Data + Network chung trong một file.

---

## 4. Quy trình Đồng bộ Context (Anti-Drift Protocol)

1. Sau mỗi đợt thêm/sửa/xóa module, tính năng hoặc sách, **bắt buộc cập nhật đồng bộ**:
   - `MEMORY.md` (trạng thái hiện tại, danh sách sách, mục chưa deploy).
   - `README.md` và `docs/HUONG_DAN_CAI_DAT_PW4.md` (cây thư mục, số lượng sách/asset, hướng dẫn sử dụng).
   - `AGENTS.md` hoặc `.agents/rules/*.md` nếu kiến trúc module hoặc quy ước kỹ thuật thay đổi.
2. **Kiểm tra cú pháp trước khi báo hoàn tất:** Lua (tất cả file `toddlerlock.koplugin/` & `patches/`), Python (nếu sửa `scripts/`), và Windows PowerShell 5.1 AST (nếu sửa `.ps1`).
3. **Không tự chạy `-Action Deploy` hoặc `-Action DeployWifi`** lên Kindle khi người dùng chưa yêu cầu.
