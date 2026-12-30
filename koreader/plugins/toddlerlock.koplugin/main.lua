-- Thin controller for KindleChild Launcher & Toddler Lock plugin
-- Delegates UI, data, cover caching, reader sheets, and Wi-Fi server to kc.* modules.
-- All require("kc....") calls stay at top-level so KOReader PluginLoader resolves them cleanly.

local Event = require("ui/event")
local FileManager = require("apps/filemanager/filemanager")
local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")

local Config = require("kc.config")
local Utils = require("kc.utils")
local KindleChildLauncher = require("kc.views.launcher")
local ToddlerOverlay = require("kc.reader.overlay")
local PictureBook = require("kc.reader.picture_book")
local ParentUnlockSheet = require("kc.reader.unlock_sheet")
local ParentControlSheet = require("kc.reader.control_sheet")
local WifiDialog = require("kc.wifi.dialog")

-- Persists across FileManager <-> ReaderUI transitions within the same KOReader session.
local launcher_state = { active = true, mode = "home", parent_dir = Config.BOOKS_BOME_DIR, parent_sort = "recent" }
local fm_toddlerlock = nil

local ToddlerLock = WidgetContainer:extend{ name = "toddlerlock" }

function ToddlerLock:init()
    self.launcher, self.overlay, self.unlock_sheet, self.control_sheet, self.wifi_dialog = nil, nil, nil, nil, nil
    if self.ui and self.ui.menu then self.ui.menu:registerToMainMenu(self) end
    if self.ui and not self.ui.document then
        fm_toddlerlock = self
        UIManager:nextTick(function()
            if self.ui and launcher_state.active then self:showLauncher(launcher_state.mode or "home") end
        end)
    end
end

function ToddlerLock:closeSheets()
    if self.unlock_sheet then UIManager:close(self.unlock_sheet); self.unlock_sheet = nil end
    if self.control_sheet then UIManager:close(self.control_sheet); self.control_sheet = nil end
end

function ToddlerLock:closeLauncher()
    if self.launcher then UIManager:close(self.launcher); self.launcher = nil end
end

function ToddlerLock:closeWifiReceiver()
    if not self.wifi_dialog then return end
    local dlg = self.wifi_dialog
    self.wifi_dialog = nil
    if dlg.stopAndClose then dlg:stopAndClose(false) else UIManager:close(dlg) end
end

function ToddlerLock:openWifiReceiver()
    self:closeSheets()
    self:closeWifiReceiver()
    WifiDialog.openWifiReceiver(function(has_changes)
        self.wifi_dialog = nil
        if not self.launcher then return end
        if has_changes then
            self.launcher:clearCoverCache()
            self.launcher:reloadAndRender(true)
        else
            UIManager:setDirty(self.launcher, "ui")
        end
    end, function(dialog) self.wifi_dialog = dialog end)
end

function ToddlerLock:showLauncher(mode)
    self:closeSheets()
    self:disableLock()
    launcher_state.active = true
    launcher_state.mode = mode or launcher_state.mode or "home"

    if self.ui and self.ui.document then
        -- Return to FileManager via Home (Close alone empties UIManager's stack and exits KOReader).
        local fm_existed = FileManager.instance ~= nil
        if self.ui.onHome then self.ui:onHome() else self.ui:handleEvent(Event:new("Home")) end
        if fm_existed then
            UIManager:nextTick(function()
                if fm_toddlerlock and fm_toddlerlock.ui and launcher_state.active then
                    fm_toddlerlock:showLauncher(launcher_state.mode or "home")
                end
            end)
        end
        return
    end

    if self.launcher then
        self.launcher.parent_dir = launcher_state.parent_dir or Config.BOOKS_BOME_DIR
        self.launcher.parent_sort = launcher_state.parent_sort or "recent"
        self.launcher:setMode(launcher_state.mode, 1)
        return
    end

    self.launcher = KindleChildLauncher:new{
        ui = self.ui,
        mode = launcher_state.mode,
        parent_dir = launcher_state.parent_dir or Config.BOOKS_BOME_DIR,
        parent_sort = launcher_state.parent_sort or "recent",
        on_parent_state_change = function(dir, sort_mode)
            launcher_state.parent_dir = dir or Config.BOOKS_BOME_DIR
            launcher_state.parent_sort = sort_mode or "recent"
        end,
        on_open_book = function(book_path, source_mode)
            launcher_state.active = true
            launcher_state.mode = source_mode or "home"
            self:closeSheets()
            self:closeLauncher()
            local fm = FileManager.instance or self.ui
            if fm and fm.openFile then fm:openFile(book_path) else require("apps/reader/readerui"):showReader(book_path) end
        end,
        on_request_unlock = function() self:showUnlockSheet(false) end,
        on_open_koreader = function()
            launcher_state.active = false
            self:closeSheets()
            self:closeLauncher()
            if FileManager.instance and FileManager.instance.file_chooser then
                FileManager.instance.file_chooser:changeToPath(Config.BOOKS_BOME_DIR)
            end
        end,
        on_exit_kindle = function()
            self:closeSheets()
            self:closeLauncher()
            if self.ui then self.ui:handleEvent(Event:new("Exit")) end
        end,
        on_frontlight = function()
            if self.ui then self.ui:handleEvent(Event:new("ShowFlDialog")) end
        end,
        on_toggle_night = function()
            if not self.ui then return end
            self.ui:handleEvent(Event:new("ToggleNightMode"))
            UIManager:nextTick(function()
                if self.launcher then self.launcher:renderView(true) end
            end)
        end,
        on_wifi_receive = function() self:openWifiReceiver() end,
    }
    UIManager:show(self.launcher)
end

function ToddlerLock:showUnlockSheet(in_reader)
    self:closeSheets()
    self.unlock_sheet = ParentUnlockSheet:new{
        in_reader = in_reader,
        on_kids_shelf = function() self:showLauncher("kids") end,
        on_parent_shelf = function() self:showLauncher("parent") end,
        on_home = function() self:showLauncher("home") end,
        on_unlock_temp = function()
            self:disableLock()
            UIManager:show(InfoMessage:new{ text = "Đã mở khóa tạm thời", timeout = 1.5 })
        end,
        on_frontlight = function()
            if self.ui then self.ui:handleEvent(Event:new("ShowFlDialog")) end
        end,
        on_wifi_receive = function() self:openWifiReceiver() end,
        on_continue = function() end,
        on_close = function() self.unlock_sheet = nil end,
    }
    UIManager:show(self.unlock_sheet)
end

function ToddlerLock:showControlSheet()
    self:closeSheets()
    self.control_sheet = ParentControlSheet:new{
        reader_ui = self.ui,
        on_parent_shelf = function() self:showLauncher("parent") end,
        on_kids_shelf = function() self:showLauncher("kids") end,
        on_full_menu = function() self:openOriginalMenu() end,
        on_close = function() self.control_sheet = nil end,
    }
    UIManager:show(self.control_sheet)
end

function ToddlerLock:hookReaderTopMenu()
    local menu = self.ui and self.ui.document and self.ui.menu
    if not menu or menu._kindlechild_menu_hooked then return end
    menu._kindlechild_menu_hooked = true
    menu._kindlechild_orig_onTapShowMenu = menu.onTapShowMenu
    menu._kindlechild_orig_onSwipeShowMenu = menu.onSwipeShowMenu
    menu._kindlechild_orig_onShowMenu = menu.onShowMenu

    menu.onTapShowMenu = function(m, ges)
        if m.activation_menu == "swipe" then return end
        if self.overlay then return true end
        if Utils.isQuickMenuEnabled() then self:showControlSheet(); return true end
        if m._kindlechild_orig_onTapShowMenu then return m._kindlechild_orig_onTapShowMenu(m, ges) end
    end
    menu.onSwipeShowMenu = function(m, ges)
        if m.activation_menu == "tap" or not ges or ges.direction ~= "south" then return end
        if self.overlay then return true end
        if Utils.isQuickMenuEnabled() then self:showControlSheet(); return true end
        if m._kindlechild_orig_onSwipeShowMenu then return m._kindlechild_orig_onSwipeShowMenu(m, ges) end
    end
end

function ToddlerLock:openOriginalMenu()
    self:closeSheets()
    local menu = self.ui and self.ui.menu
    if not menu then return end
    if self.ui.document and G_reader_settings:nilOrTrue("show_bottom_menu") then
        self.ui:handleEvent(Event:new("ShowConfigMenu"))
    end
    if menu._kindlechild_orig_onShowMenu then menu._kindlechild_orig_onShowMenu(menu)
    elseif menu.onShowMenu then menu:onShowMenu() end
end

function ToddlerLock:onDocSettingsLoad(doc_settings, document)
    local file = (document and document.file) or (self.ui and self.ui.document and self.ui.document.file)
    PictureBook.applyDocSettings(doc_settings, file, self.ui)
end

function ToddlerLock:onPageUpdate()
    if self.overlay then UIManager:setDirty(self.overlay) end
end

function ToddlerLock:onReaderReady()
    self:hookReaderTopMenu()
    PictureBook.hookEndOfBook(self.ui, function() return self.overlay ~= nil end)
    local file = self.ui and self.ui.document and self.ui.document.file
    if not file then return end
    if Utils.isInBooksBe(file) then
        launcher_state.mode = "kids"
        if (self.ui and self.ui.paging) or Utils.isFixedLayoutPictureFile(file) then
            PictureBook.configure(self.ui)
        end
        if Utils.isAutoLockEnabled() then
            UIManager:nextTick(function()
                if self.ui and self.ui.document then self:enableLock(true) end
            end)
        end
    elseif Utils.isInBooksBoMe(file) then
        launcher_state.mode = "parent"
    end
end

function ToddlerLock:enableLock(silent)
    if not self.ui or not self.ui.document then return end
    self:disableLock()
    self.overlay = ToddlerOverlay:new{
        reader_ui = self.ui,
        on_unlock_request = function() self:showUnlockSheet(true) end,
    }
    UIManager:show(self.overlay)
    if not silent then
        UIManager:show(InfoMessage:new{
            text = "Đã bật Chế độ Bé\n(Chạm 3 lần góc trên-trái để mở khóa)",
            timeout = 1.5,
        })
    end
end

function ToddlerLock:disableLock()
    self:closeSheets()
    if self.overlay then UIManager:close(self.overlay); self.overlay = nil end
end

function ToddlerLock:addToMainMenu(menu_items)
    menu_items.toddler_mode = {
        text = "KindleChild Launcher & Chế độ Bé",
        sorting_hint = "more_tools",
        sub_item_table = {
            { text = "Mở KindleChild Launcher", callback = function() self:showLauncher("home") end },
            { text = "Tủ sách của Bé (Books_Be)", callback = function() self:showLauncher("kids") end },
            { text = "Tủ sách Bố Mẹ (Books_BoMe)", callback = function() self:showLauncher("parent") end },
            { text = "Nhận sách qua Wi-Fi (Trình duyệt)", callback = function() self:openWifiReceiver() end },
            {
                text = "Bật Chế độ Bé cho sách đang mở",
                enabled_func = function() return self.ui and self.ui.document ~= nil end,
                callback = function() self:enableLock(false) end,
            },
            {
                text = "Tự động khóa khi mở sách trong Books_Be",
                checked_func = function() return Utils.isAutoLockEnabled() end,
                callback = function()
                    G_reader_settings:saveSetting(Config.SETTING_AUTO_ENABLE, not Utils.isAutoLockEnabled())
                end,
            },
            {
                text = "Dùng Bottom Control Sheet khi chạm mép trên",
                checked_func = function() return Utils.isQuickMenuEnabled() end,
                callback = function()
                    G_reader_settings:saveSetting(Config.SETTING_QUICK_MENU, not Utils.isQuickMenuEnabled())
                end,
            },
            {
                text = "Khôi phục cài đặt giao diện chuẩn",
                callback = function()
                    G_reader_settings:delSetting("kindlechild_ui_setup_ver")
                    G_reader_settings:delSetting("kindlechild_coverbrowser_setup_ver")
                    local ok = pcall(function()
                        UIManager:askForRestart("Đã đặt lại cài đặt giao diện chuẩn.\nKhởi động lại KOReader để áp dụng?")
                    end)
                    if not ok then
                        UIManager:show(InfoMessage:new{
                            text = "Đã đặt lại. Hãy thoát và mở lại KOReader để áp dụng.",
                            timeout = 2.5,
                        })
                    end
                end,
            },
        },
    }
end

function ToddlerLock:onResume()
    if self.launcher and self.launcher.refreshStatusBar then self.launcher:refreshStatusBar() end
    return false
end

function ToddlerLock:onSuspend()
    self:closeWifiReceiver()
    return false
end

function ToddlerLock:onCloseDocument()
    self:disableLock()
end

function ToddlerLock:onCloseWidget()
    self:closeWifiReceiver()
    self:disableLock()
    self:closeLauncher()
    if fm_toddlerlock == self then fm_toddlerlock = nil end
end

return ToddlerLock
