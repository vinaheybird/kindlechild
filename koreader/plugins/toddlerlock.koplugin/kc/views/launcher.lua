-- Full-screen E-Ink Launcher container for Kindle Paperwhite 4
-- Namespace: kc.views.launcher
--
-- Coordinates state, LRU CoverCache, Portrait/Landscape resize, status bar updates,
-- and renders HomeView / KidsView / ParentView.

local Config = require("kc.config")
local CoverCache = require("kc.data.cover_cache")
local HomeView = require("kc.views.home_view")
local KidsView = require("kc.views.kids_view")
local Layout = require("kc.ui.layout")
local Library = require("kc.data.library")
local ParentView = require("kc.views.parent_view")
local Utils = require("kc.utils")

local Blitbuffer = require("ffi/blitbuffer")
local Device = require("device")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local Screen = Device.screen
local UIManager = require("ui/uimanager")
local lfs = require("libs/libkoreader-lfs")

local KindleChildLauncher = InputContainer:extend{
    name = "kindlechild_launcher",
    covers_fullscreen = true,
    disable_double_tap = true,
    mode = "home",
    page = 1,
    parent_dir = Config.BOOKS_BOME_DIR,
    parent_sort = "recent",
    ui = nil,
    on_open_book = nil,         -- function(path, source_mode)
    on_request_unlock = nil,    -- function()
    on_open_koreader = nil,     -- function()
    on_exit_kindle = nil,       -- function()
    on_frontlight = nil,        -- function()
    on_toggle_night = nil,      -- function()
    on_wifi_receive = nil,      -- function()
    on_parent_state_change = nil, -- function(dir, sort_mode)
}

function KindleChildLauncher:init()
    self.sw = Screen:getWidth()
    self.sh = Screen:getHeight()
    self.dimen = Geom:new{ x = 0, y = 0, w = self.sw, h = self.sh }
    self.tap_timestamps = {}
    self.refresh_count = 0
    self.kids_books = {}
    self.kids_count = 0
    self.parent_entries = {}
    self.parent_count = 0
    self.last_parent_book = nil
    self.status_widget = nil
    self.cover_cache = CoverCache:new(Config.COVER_CACHE_MAX)
    self.parent_sort = (self.parent_sort == "name") and "name" or "recent"
    if not self.parent_dir
        or not Utils.isInDir(self.parent_dir, Config.BOOKS_BOME_DIR)
        or lfs.attributes(self.parent_dir, "mode") ~= "directory" then
        self.parent_dir = Config.BOOKS_BOME_DIR
    end

    -- Outer gesture handlers ONLY run if no child TapCard consumed the event.
    self.ges_events = {
        TapLauncher = {
            GestureRange:new{
                ges = "tap",
                range = self.dimen,
            },
        },
        DoubleTapLauncher = {
            GestureRange:new{
                ges = "double_tap",
                range = self.dimen,
            },
        },
        SwipeLauncher = {
            GestureRange:new{
                ges = "swipe",
                range = self.dimen,
            },
        },
    }

    self:reloadAndRender(false)
end

function KindleChildLauncher:freeContent()
    self.status_widget = nil
    if self[1] and self[1].free then
        pcall(self[1].free, self[1])
    end
    self[1] = nil
end

function KindleChildLauncher:clearCoverCache()
    if self.cover_cache then
        self.cover_cache:clear()
    end
end

function KindleChildLauncher:onCloseWidget()
    self:freeContent()
    self:clearCoverCache()
end

function KindleChildLauncher:setMode(new_mode, new_page)
    self.mode = new_mode or "home"
    self.page = new_page or 1
    self.tap_timestamps = {}
    self:reloadAndRender(true)
end

function KindleChildLauncher:notifyParentState()
    if self.on_parent_state_change then
        self.on_parent_state_change(self.parent_dir, self.parent_sort)
    end
end

function KindleChildLauncher:refreshStatusBar()
    if not self.status_widget or (self.mode ~= "home" and self.mode ~= "parent") then
        return
    end
    local include_light = (self.mode == "home")
    local new_text = Utils.getStatusBarText(include_light)
    if self.status_widget.text == new_text then
        return
    end
    if self.status_widget.setText then
        self.status_widget:setText(new_text)
        UIManager:setDirty(self, "ui")
    end
end

function KindleChildLauncher:refreshBooksForMode(mode)
    local m = mode or self.mode or "home"
    if m == "kids" then
        self.kids_books = Library.scanBooks(Config.BOOKS_BE_DIR)
        self.kids_count = #self.kids_books
    elseif m == "parent" then
        local entries, resolved_dir = Library.scanParentEntries(self.parent_dir, self.parent_sort)
        self.parent_dir = resolved_dir
        self.parent_entries = entries
        local in_subdir = Utils.normalizeDir(self.parent_dir):lower() ~= Utils.normalizeDir(Config.BOOKS_BOME_DIR):lower()
        self.last_parent_book = (not in_subdir) and Library.getLastParentBook() or nil
    else
        self.kids_count = Library.countBooksRecursive(Config.BOOKS_BE_DIR, 1)
        self.parent_count = Library.countBooksRecursive(Config.BOOKS_BOME_DIR, 3)
        self.last_parent_book = Library.getLastParentBook()
    end
end

function KindleChildLauncher:reloadAndRender(dirty)
    self:refreshBooksForMode(self.mode)
    self:renderView(dirty)
end

function KindleChildLauncher:renderView(dirty)
    self:freeContent()

    self.sw = Screen:getWidth()
    self.sh = Screen:getHeight()
    if self.dimen then
        self.dimen.w = self.sw
        self.dimen.h = self.sh
    end

    local body
    local status_w = nil
    if self.mode == "kids" then
        body = KidsView.build(self)
    elseif self.mode == "parent" then
        body, status_w = ParentView.build(self)
    else
        self.mode = "home"
        body, status_w = HomeView.build(self)
    end
    self.status_widget = status_w

    CoverCache.closeBookInfoDb()

    self[1] = FrameContainer:new{
        width = self.sw,
        height = self.sh,
        bordersize = 0,
        padding = 0,
        margin = 0,
        background = Blitbuffer.COLOR_WHITE,
        body,
    }

    if dirty then
        self.refresh_count = (self.refresh_count or 0) + 1
        local refresh_mode = (self.refresh_count % 8 == 0) and "full" or "ui"
        UIManager:setDirty(self, refresh_mode)
    end
end

function KindleChildLauncher:recordUnlockTaps(count)
    local now = os.time()
    local window = Config.UNLOCK_ZONE.WINDOW_SEC
    local recent = {}
    for _, ts in ipairs(self.tap_timestamps) do
        if now - ts <= window then
            table.insert(recent, ts)
        end
    end
    for _ = 1, (count or 1) do
        table.insert(recent, now)
    end
    self.tap_timestamps = recent
    if #self.tap_timestamps >= Config.UNLOCK_ZONE.TAP_COUNT then
        self.tap_timestamps = {}
        if self.on_request_unlock then
            self.on_request_unlock()
        end
    end
end

function KindleChildLauncher:onTapLauncher(_, ges)
    if self.mode == "kids" and ges and ges.pos then
        -- Secret parent unlock zone: top-left corner, 3 taps within 3 seconds.
        -- Zero toast and zero setDirty on taps 1-2 to prevent E-Ink flashes for toddlers.
        if Utils.isInUnlockZone(ges.pos, self.sw, self.sh) then
            self:recordUnlockTaps(1)
            return true
        end
        self.tap_timestamps = {}
    end
    return true
end

function KindleChildLauncher:onDoubleTapLauncher(_, ges)
    if self.mode == "kids" and ges and ges.pos then
        if Utils.isInUnlockZone(ges.pos, self.sw, self.sh) then
            self:recordUnlockTaps(2)
            return true
        end
        self.tap_timestamps = {}
    end
    return true
end

function KindleChildLauncher:onSwipeLauncher(_, ges)
    if not ges then
        return true
    end
    if self.mode == "kids" or self.mode == "parent" then
        local total_pages = 1
        if self.mode == "kids" then
            total_pages = math.max(1, math.ceil(#(self.kids_books or {}) / 4))
        else
            local L = Layout.getParentLayout(self.sw, self.sh, false, #(self.parent_entries or {}))
            total_pages = L.total_pages
        end
        if total_pages > 1 then
            if ges.direction == "west" and self.page < total_pages then
                self.page = self.page + 1
                self:renderView(true)
            elseif ges.direction == "east" and self.page > 1 then
                self.page = self.page - 1
                self:renderView(true)
            end
        end
    end
    return true
end

function KindleChildLauncher:onScreenResize()
    self:renderView(true)
    return false
end

function KindleChildLauncher:onResume()
    self:refreshStatusBar()
    return false
end

function KindleChildLauncher:onSetFlIntensity()
    UIManager:nextTick(function()
        if self.status_widget then
            self:refreshStatusBar()
        end
    end)
    return false
end

function KindleChildLauncher:onFrontlightStateChanged()
    UIManager:nextTick(function()
        if self.status_widget then
            self:refreshStatusBar()
        end
    end)
    return false
end

return KindleChildLauncher
