# kindlechild — Custom Kindle Paperwhite 4 cho Bé 2 Tuổi Học Tiếng Anh

Bộ kit tùy biến toàn diện cho **Kindle Paperwhite 4 (10th Gen, Firmware `5.18.1.1.1`)** sử dụng **Jailbreak + KOReader** để máy chạy mượt tối đa, tách riêng chế độ **Bé 2 tuổi** và **Bố/Mẹ**, kèm bộ **7 sách tranh tiếng Anh E-Ink** độ tương phản cao (`1072×1448`).

- Hướng dẫn từng bước: [docs/HUONG_DAN_CAI_DAT_PW4.md](docs/HUONG_DAN_CAI_DAT_PW4.md)
- Quy tắc dự án: [AGENTS.md](AGENTS.md) · [.agents/rules/koreader-lua.md](.agents/rules/koreader-lua.md) · [.agents/rules/books-windows.md](.agents/rules/books-windows.md)
- Trạng thái & memory hiện tại: [MEMORY.md](MEMORY.md)

## Ảnh giao diện trên Kindle Paperwhite 4

| Màn hình chính (Home Hub) | Tủ Sách Bé 2×2 (Khóa kín) | Đọc sách Bé (2 mũi tên `◀`/`▶`) |
| :---: | :---: | :---: |
| <img src="docs/screenshots/01_home.png" alt="Home Hub" width="270" /> | <img src="docs/screenshots/02_kids_shelf.png" alt="Tủ Sách Bé 2x2" width="270" /> | <img src="docs/screenshots/03_kids_reader.png" alt="Đọc sách Bé" width="270" /> |

| Tủ Sách Bố Mẹ | Nhận sách qua Wi-Fi (IP minh họa) |
| :---: | :---: |
| <img src="docs/screenshots/04_parent_shelf.png" alt="Tủ Sách Bố Mẹ" width="270" /> | <img src="docs/screenshots/05_wifi_receiver.png" alt="Nhận sách qua Wi-Fi" width="270" /> |

## Cấu trúc thư mục

```text
kindlechild/
├── .agents/rules/
│   ├── koreader-lua.md       # Quy ước module Lua, E-Ink UI/UX & hiệu năng PW4
│   └── books-windows.md      # Quy ước sách tranh Python & PowerShell 5.1
├── books/
│   ├── catalog.json          # Cấu hình nội dung 7 cuốn sách tranh tiếng Anh
│   ├── assets/               # 68 ảnh minh họa đen trắng PNG (16 AI + 38 OpenMoji + 14 SVG)
│   ├── output/               # 7 cuốn sách .cbz ZIP_STORED chuẩn 1072×1448 cho PW4
│   └── previews/             # 8 bảng xem trước toàn bộ trang sách
├── docs/
│   ├── screenshots/          # 5 ảnh giao diện Kindle PW4 hiển thị trong README
│   └── HUONG_DAN_CAI_DAT_PW4.md
├── extensions/
│   └── gambatte-k2/
│       └── config.ini        # Cấu hình Gambatte-K2 tối ưu E-Ink cho PW4
├── koreader/
│   ├── defaults.custom.lua
│   ├── patches/
│   │   ├── 2-kindlechild-ui.lua
│   │   └── 2-kindlechild-ssh-fix.lua # Vá lỗi treo SSH.koplugin & iptables -I cổng 2222
│   ├── plugins/toddlerlock.koplugin/
│   │   ├── _meta.lua
│   │   ├── main.lua          # Controller mỏng điều phối các module kc.*
│   │   └── kc/
│   │       ├── config.lua
│   │       ├── utils.lua
│   │       ├── ui/           # components.lua, layout.lua
│   │       ├── data/         # library.lua, cover_cache.lua
│   │       ├── views/        # launcher.lua, home_view.lua, kids_view.lua, parent_view.lua
│   │       ├── reader/       # overlay.lua, picture_book.lua, unlock_sheet.lua, control_sheet.lua
│   │       └── wifi/         # web_ui.lua, server.lua, dialog.lua
│   └── screensaver/
│       ├── toddler_sleep.png
│       └── toddler_sleep_raw.png
├── scripts/
│   ├── kindle_helper.ps1
│   ├── prepare_assets.py
│   ├── build_books.py
│   └── bookgen/              # config.py, eink.py, layouts.py, packager.py, svg_library.py
├── AGENTS.md
├── LICENSE
├── MEMORY.md
└── README.md
```

## Lệnh sử dụng nhanh (Windows PowerShell)

```powershell
# 1. Kiểm tra ổ đĩa Kindle qua USB
.\scripts\kindle_helper.ps1 -Action Inspect

# 2. Lấp đầy bộ nhớ tạm (~25 MB trống) chặn Amazon tự cập nhật OTA trước khi Jailbreak
.\scripts\kindle_helper.ps1 -Action FillStorage

# 3. Xóa file tạm sau khi Jailbreak + cài Hotfix/chặn OTA xong
.\scripts\kindle_helper.ps1 -Action CleanFiller

# 4. Cài sạch plugin Toddler Lock (kc/*), Wi-Fi Receiver, config mượt PW4, screensaver & 7 sách qua USB
.\scripts\kindle_helper.ps1 -Action Deploy

# 4b. Cập nhật nhanh qua Wi-Fi (bật SSH Server cổng 2222 trong KOReader trước)
.\scripts\kindle_helper.ps1 -Action DeployWifi -KindleIP 192.168.1.x
.\scripts\kindle_helper.ps1 -Action DeployWifi -KindleIP 192.168.1.x -SkipBooks   # chỉ cập nhật plugin/config

# 5. Đẩy cấu hình Gambatte-K2 tối ưu PW4 (tự cài binary từ release chính chủ trước: https://github.com/CrazyElectron/gambatte-k2)
.\scripts\kindle_helper.ps1 -Action DeployGambatte
.\scripts\kindle_helper.ps1 -Action DeployGambatte -KindleIP 192.168.1.x

# 6. Đóng gói lại bộ sách sau khi chỉnh books\catalog.json hoặc ảnh trong books\assets\
uv run --with pillow python .\scripts\build_books.py
```

## Bộ 7 sách tiếng Anh đi kèm

1. `01_Animals_and_Sounds.cbz` — Động vật & tiếng kêu (10 trang + bìa)
2. `02_Vehicles_Go.cbz` — Xe cộ & phương tiện (8 trang + bìa)
3. `03_Numbers_1_to_10.cbz` — Số đếm 1–10 (10 trang + bìa, số lượng hình chính xác 100%)
4. `04_My_First_ABC.cbz` — Bảng chữ cái A–Z (26 trang + bìa, font `comicbd.ttf` chữ `a`/`g` một nét)
5. `05_Fruits_and_Food.cbz` — Trái cây & đồ ăn (10 trang + bìa)
6. `06_Shapes_and_Opposites.cbz` — Hình khối & đối lập (10 trang + bìa)
7. `07_My_Day_at_Home.cbz` — Sinh hoạt & đồ dùng ở nhà (10 trang + bìa)

## Giấy phép (License)

Xem chi tiết tại [LICENSE](LICENSE):

- **Mã nguồn** (`koreader/`, `scripts/`, `extensions/`, `docs/`): **MIT License**.
- **Minh họa, sách tranh `.cbz`, bảng xem trước & màn hình nghỉ** (`books/assets/`, `books/output/`, `books/previews/`, `koreader/screensaver/`): **CC BY-SA 4.0**.
  - 38 biểu tượng đen trắng dựa trên [OpenMoji](https://openmoji.org/) (CC BY-SA 4.0), đã được chỉnh `stroke-width="2.5"`, xuất PNG nền trắng và xử lý tương phản đen trắng cho màn hình E-Ink Carta.
  - Phần còn lại là SVG nét đậm tự thiết kế (`scripts/bookgen/svg_library.py`) và tranh đen trắng tối ưu riêng cho E-Ink.
