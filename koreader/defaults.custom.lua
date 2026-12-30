-- KOReader custom defaults tuned for Kindle Paperwhite 4 (10th Gen) smoothness
-- Placed at /mnt/us/koreader/defaults.custom.lua
--
-- Giao diện Tiếng Việt, bỏ qua Quickstart, lưới bìa 2x2 (Mosaic), ẩn nút "..",
-- và thư mục ảnh màn hình nghỉ đã được tự động thiết lập 1 lần qua:
--   /mnt/us/koreader/patches/2-kindlechild-ui.lua

return {
    -- Full E-Ink waveform refresh every 12 page turns (fast flips with minimal ghosting on Carta)
    DRCOUNTMAX = 12,
    -- Responsive swipe detection for toddler & parent page turns
    DGLOBAL_TOUCH_SWIPE_MIN_DISTANCE = 15,
    -- Clean picture-book viewing without overlapping page-turn dim bars
    DSHOW_OVERLAP_ENABLE = false,
}
