# Quy tắc Tạo sách E-Ink (Python) & Script Windows PowerShell 5.1

Áp dụng cho mọi chỉnh sửa trong `books/`, `scripts/` và `koreader/screensaver/`.

---

## 1. Quy chuẩn Sách Tranh E-Ink cho Paperwhite 4

1. **Kích thước & chế độ màu:** Đúng độ phân giải gốc PW4 **`1072×1448`**, grayscale mode **`"L"`**.
2. **Làm sạch nền E-Ink:** Mọi hình minh họa bắt buộc đi qua `clean_for_eink()` (đẩy pixel `>= 225` thành trắng tinh `255` và `<= 45` thành đen `0` để không hiện khung xám trên màn Carta).
3. **Đóng gói `.cbz`:** Bắt buộc dùng **`zipfile.ZIP_STORED`** (không nén) để PW4 lật trang tức thì, không tốn CPU giải nén.
4. **Typography cho bé 2 tuổi:** Dùng font **`comicbd.ttf`** cho chữ cái & từ vựng (chữ `a`, `g` một nét dễ nhận diện).
5. **Trang đếm số `1–10`:** Phải xếp lặp hình đơn bằng code (**`COUNT_ROW_LAYOUTS`**) để đảm bảo số lượng hình chính xác tuyệt đối 100%.
6. **Vùng an toàn góc dưới:** Chừa thoáng hai góc dưới (`y >= 1350`) trên mọi trang sách để không chồng lên 2 badge mũi tên **`◀` / `▶` (`84×68 px`)** của `ToddlerOverlay`.

---

## 2. Kiến trúc Module Python (`scripts/bookgen/`)

1. Giữ **`scripts/build_books.py`** và **`scripts/prepare_assets.py`** làm CLI entrypoint mỏng để không phá vỡ các lệnh sử dụng hiện có.
2. Tách logic dùng chung vào `scripts/bookgen/`:
   - `config.py`: Hằng số PW4 (`1072×1448`), đường dẫn repo, đường dẫn font.
   - `eink.py`: `clean_for_eink()`, `fit_image()`, `fit_text_size()`, `draw_centered_text()`, `load_asset()`.
   - `layouts.py`: Registry template trang (`cover`, `word`, `counting`, `abc`, `screensaver`) — thêm dạng sách mới bằng cách đăng ký builder mới tại đây.
   - `packager.py`: `save_cbz()` (`ZIP_STORED`) và `save_preview_sheet()`.
   - `svg_library.py`: Kho SVG nét đậm tùy biến tách riêng khỏi logic script.
3. Cấu hình nội dung sách nằm trong **`books/catalog.json`** (không hardcode danh sách sách trong Python).
4. **Chạy Python trên Windows:** Luôn chạy qua **`uv run --with pillow ...`** (thêm `--with resvg-py` khi cần render SVG).

---

## 3. Quy chuẩn Windows PowerShell 5.1 (`scripts/kindle_helper.ps1`)

1. Tương thích **100% Windows PowerShell 5.1**: tuyệt đối **không** dùng `&&`, `||`, toán tử `? :`, null-coalescing `??`, hoặc cú pháp chỉ có ở PowerShell 7+.
2. Khi thực thi `-Action Deploy` cho plugin KOReader: **xóa sạch thư mục đích `koreader\plugins\toddlerlock.koplugin`** (nếu đã tồn tại) trước khi copy bản mới từ repo để đảm bảo không sót file `.lua` cũ khi tái cấu trúc module.
3. **Không tự ý chạy `-Action Deploy`, `-Action DeployWifi` hoặc ghi/xóa file trên Kindle** khi người dùng chưa yêu cầu.
4. Luôn kiểm tra cú pháp sau khi chỉnh sửa `.ps1` bằng AST parser:
   ```powershell
   $errors = $null
   [System.Management.Automation.Language.Parser]::ParseFile(".\scripts\kindle_helper.ps1", [ref]$null, [ref]$errors) | Out-Null
   if ($errors.Count -gt 0) { $errors; exit 1 } else { "PS5.1 Syntax OK" }
   ```
