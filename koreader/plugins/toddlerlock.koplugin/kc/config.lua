-- Shared constants & paths for KindleChild (toddlerlock.koplugin)
-- Namespace: kc.config

local BOOKS_BE_DIR = "/mnt/us/documents/Books_Be"
local BOOKS_BOME_DIR = "/mnt/us/documents/Books_BoMe"

return {
    BOOKS_BE_DIR = BOOKS_BE_DIR,
    BOOKS_BOME_DIR = BOOKS_BOME_DIR,

    SETTING_AUTO_ENABLE = "toddlerlock_auto_enable",
    SETTING_QUICK_MENU = "toddlerlock_quick_menu",

    SUPPORTED_EXTS = {
        cbz = true,
        cbr = true,
        cb7 = true,
        cbt = true,
        epub = true,
        pdf = true,
        mobi = true,
        azw3 = true,
        azw = true,
        fb2 = true,
        txt = true,
        djvu = true,
    },

    FIXED_LAYOUT_EXTS = {
        cbz = true,
        cbr = true,
        cb7 = true,
        cbt = true,
        pdf = true,
    },

    WIFI_TARGET_DIRS = {
        be = BOOKS_BE_DIR,
        bome = BOOKS_BOME_DIR,
    },

    WIFI_TARGET_LABELS = {
        be = "Bé",
        bome = "Bố Mẹ",
    },

    WIFI_PORTS = { 8080, 8081, 8082, 8083, 8084, 8085 },
    WIFI_MAX_UPLOAD_BYTES = 1024 * 1024 * 1024, -- 1 GB
    WIFI_CHUNK_SIZE = 32768,
    WIFI_MAX_CHUNKS_PER_TICK = 8,
    WIFI_MAX_HEADER_BYTES = 32768,
    WIFI_CLIENT_IDLE_TIMEOUT = 60,
    WIFI_IDLE_POLL_INTERVAL = 0.15,
    WIFI_ACTIVE_POLL_INTERVAL = 0.01,
    WIFI_FLUSH_INTERVAL_BYTES = 1024 * 1024,
    WIFI_UPLOAD_CHUNK_BYTES = 2 * 1024 * 1024,
    WIFI_MAX_HTTP_CHUNK_BYTES = 8 * 1024 * 1024,
    WIFI_SESSION_TIMEOUT = 600,
    WIFI_MIN_FREE_MB = 20,
    WIFI_KEEPALIVE_INTERVAL = 15,
    WIFI_TEMP_SUFFIX = ".kc_uploading",

    COVER_CACHE_MAX = 16,

    ARROW = {
        W = 84,
        H = 68,
        MARGIN_X = 28,
        MARGIN_BOTTOM = 18,
        HIT_W = 156,
        HIT_H = 136,
    },

    UNLOCK_ZONE = {
        X_RATIO = 0.18,
        Y_RATIO = 0.14,
        TAP_COUNT = 3,
        WINDOW_SEC = 3,
    },
}
