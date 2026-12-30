-- KOReader user patch: one-time friendly UI setup for Kindle Paperwhite 4 (kindlechild)
-- Placed at /mnt/us/koreader/patches/2-kindlechild-ui.lua
--
-- Runs at userpatch.early / plugin instantiation time:
-- 1. Switches UI language to Vietnamese ("vi") immediately on first launch.
-- 2. Skips Quickstart Guide and opens FileManager directly in /mnt/us/documents/Books_Be.
-- 3. Hides parent folder shortcut ("..") and dotfiles so toddlers stay inside the bookshelf.
-- 4. Configures screensaver image folder (/mnt/us/koreader/screensaver).
-- 5. Configures CoverBrowser plugin to 2x2 Mosaic with clean cover images (no clutter).
--
-- Guarded by versioned keys in G_reader_settings so later parent adjustments are preserved.

local userpatch = require("userpatch")
local logger = require("logger")

local BOOKS_BE_DIR = "/mnt/us/documents/Books_Be"
local SCREENSAVER_DIR = "/mnt/us/koreader/screensaver"
local UI_SETUP_VER = 1
local COVERBROWSER_SETUP_VER = 1

local function applyOnceUiSettings()
    if not G_reader_settings then
        return
    end
    if G_reader_settings:readSetting("kindlechild_ui_setup_ver") == UI_SETUP_VER then
        return
    end

    G_reader_settings:saveSetting("language", "vi")
    local ok_gt, gettext = pcall(require, "gettext")
    if ok_gt and gettext and gettext.changeLang then
        pcall(gettext.changeLang, "vi")
    end

    -- Skip Quickstart Guide on first boot
    G_reader_settings:saveSetting("quickstart_shown_version", 2099010100)

    -- Start in FileManager at Books_Be with clean folder listing
    G_reader_settings:saveSetting("start_with", "filemanager")
    G_reader_settings:saveSetting("home_dir", BOOKS_BE_DIR)
    G_reader_settings:saveSetting("show_parent_folder", false)
    G_reader_settings:saveSetting("show_hidden", false)
    G_reader_settings:saveSetting("lock_home_folder", false)

    -- Configure custom screensaver folder
    G_reader_settings:saveSetting("screensaver_type", "random_image")
    G_reader_settings:saveSetting("screensaver_dir", SCREENSAVER_DIR)
    G_reader_settings:saveSetting("screensaver_stretch_images", false)

    G_reader_settings:saveSetting("kindlechild_ui_setup_ver", UI_SETUP_VER)
    logger.info("kindlechild: applied one-time UI settings v" .. UI_SETUP_VER)
end

local ok_ui, err_ui = pcall(applyOnceUiSettings)
if not ok_ui then
    logger.warn("kindlechild: failed applying UI settings:", err_ui)
end

-- Configure CoverBrowser plugin once before its init() applies filemanager display mode
userpatch.registerPatchPluginFunc("coverbrowser", function(CoverBrowser)
    if not CoverBrowser or CoverBrowser._kindlechild_cb_hooked then
        return
    end
    CoverBrowser._kindlechild_cb_hooked = true

    local orig_init = CoverBrowser.init
    CoverBrowser.init = function(self)
        if G_reader_settings and G_reader_settings:readSetting("kindlechild_coverbrowser_setup_ver") ~= COVERBROWSER_SETUP_VER then
            local ok_bi, BookInfoManager = pcall(require, "bookinfomanager")
            if ok_bi and BookInfoManager then
                local ok_cb, err_cb = pcall(function()
                    BookInfoManager:saveSetting("filemanager_display_mode", "mosaic_image")
                    BookInfoManager:saveSetting("nb_cols_portrait", 2)
                    BookInfoManager:saveSetting("nb_rows_portrait", 2)
                    BookInfoManager:saveSetting("nb_cols_landscape", 3)
                    BookInfoManager:saveSetting("nb_rows_landscape", 2)
                    BookInfoManager:saveSetting("hide_file_info", true)
                    BookInfoManager:saveSetting("no_hint_description", true)
                    G_reader_settings:makeTrue("coverbrowser_initial_default_setup_done")
                    G_reader_settings:saveSetting("kindlechild_coverbrowser_setup_ver", COVERBROWSER_SETUP_VER)
                    logger.info("kindlechild: applied one-time CoverBrowser 2x2 mosaic settings v" .. COVERBROWSER_SETUP_VER)
                end)
                if not ok_cb then
                    logger.warn("kindlechild: failed applying CoverBrowser settings:", err_cb)
                end
            else
                logger.warn("kindlechild: could not load bookinfomanager")
            end
        end
        return orig_init(self)
    end
end)
