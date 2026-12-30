-- ToddlerOverlay: Locks ReaderUI during Books_Be reading sessions.
-- Namespace: kc.reader.overlay
--
-- MUST keep covers_fullscreen = false so ReaderUI renders underneath.
-- MUST keep disable_double_tap = true for 0ms tap response on arrow badges & unlock taps.
-- Paints only two compact bottom-corner arrow badges (84x68 px, no fullscreen background).

local Config = require("kc.config")
local Utils = require("kc.utils")
local Blitbuffer = require("ffi/blitbuffer")
local CenterContainer = require("ui/widget/container/centercontainer")
local Device = require("device")
local Event = require("ui/event")
local Font = require("ui/font")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local Screen = Device.screen
local TextWidget = require("ui/widget/textwidget")
local UIManager = require("ui/uimanager")

local function buildArrowBadge(symbol)
    local A = Config.ARROW
    return FrameContainer:new{
        width = A.W,
        height = A.H,
        bordersize = 2,
        radius = 16,
        padding = 0,
        margin = 0,
        background = Blitbuffer.COLOR_WHITE,
        color = Blitbuffer.COLOR_DARK_GRAY or Blitbuffer.COLOR_BLACK,
        CenterContainer:new{
            dimen = Geom:new{ w = A.W - 4, h = A.H - 4 },
            TextWidget:new{
                text = symbol,
                face = Font:getFace("cfont", 24),
                fgcolor = Blitbuffer.COLOR_BLACK,
            },
        },
    }
end

local ToddlerOverlay = InputContainer:extend{
    name = "toddler_overlay",
    covers_fullscreen = false,
    disable_double_tap = true,
    reader_ui = nil,
    on_unlock_request = nil,
}

function ToddlerOverlay:init()
    self.tap_timestamps = {}
    self.sw = 0
    self.sh = 0
    self.dimen = Geom:new{
        x = 0,
        y = 0,
        w = Screen:getWidth(),
        h = Screen:getHeight(),
    }
    self:updateLayout()
    self.prev_badge = buildArrowBadge("◀")
    self.next_badge = buildArrowBadge("▶")
    self.ges_events = {
        Tap = { GestureRange:new{ ges = "tap", range = self.dimen } },
        DoubleTap = { GestureRange:new{ ges = "double_tap", range = self.dimen } },
        Hold = { GestureRange:new{ ges = "hold", range = self.dimen } },
        HoldRelease = { GestureRange:new{ ges = "hold_release", range = self.dimen } },
        Swipe = { GestureRange:new{ ges = "swipe", range = self.dimen } },
        Pan = { GestureRange:new{ ges = "pan", range = self.dimen } },
        PanRelease = { GestureRange:new{ ges = "pan_release", range = self.dimen } },
        Pinch = { GestureRange:new{ ges = "pinch", range = self.dimen } },
        Spread = { GestureRange:new{ ges = "spread", range = self.dimen } },
        Rotate = { GestureRange:new{ ges = "rotate", range = self.dimen } },
        TwoFingerTap = { GestureRange:new{ ges = "two_finger_tap", range = self.dimen } },
        MultiSwipe = { GestureRange:new{ ges = "multiswipe", range = self.dimen } },
    }
end

function ToddlerOverlay:updateLayout()
    local sw = Screen:getWidth()
    local sh = Screen:getHeight()
    if sw == self.sw and sh == self.sh then
        return
    end
    self.sw = sw
    self.sh = sh
    if self.dimen then
        self.dimen.w = sw
        self.dimen.h = sh
    end
    local A = Config.ARROW
    local btn_y = sh - A.MARGIN_BOTTOM - A.H
    self.prev_pos = { x = A.MARGIN_X, y = btn_y }
    self.next_pos = { x = sw - A.MARGIN_X - A.W, y = btn_y }
    self.prev_hit = { x = 0, y = sh - A.HIT_H, w = A.HIT_W, h = A.HIT_H }
    self.next_hit = { x = sw - A.HIT_W, y = sh - A.HIT_H, w = A.HIT_W, h = A.HIT_H }
end

function ToddlerOverlay:onScreenResize()
    self:updateLayout()
    return false
end

function ToddlerOverlay:onCloseWidget()
    if self.prev_badge and self.prev_badge.free then
        pcall(self.prev_badge.free, self.prev_badge)
    end
    self.prev_badge = nil
    if self.next_badge and self.next_badge.free then
        pcall(self.next_badge.free, self.next_badge)
    end
    self.next_badge = nil
end

function ToddlerOverlay:getPageInfo()
    local ui = self.reader_ui
    if not ui then
        return nil, nil
    end
    local cur = nil
    local total = nil
    if ui.paging then
        cur = ui.paging.current_page
        total = ui.paging.number_of_pages
    end
    if not cur and ui.view and ui.view.state then
        cur = ui.view.state.page
    end
    if (not total or total <= 0) and ui.document and ui.document.getPageCount then
        local ok, cnt = pcall(ui.document.getPageCount, ui.document)
        if ok and type(cnt) == "number" then
            total = cnt
        end
    end
    return cur, total
end

function ToddlerOverlay:canGoPrev()
    local cur = self:getPageInfo()
    if not cur then
        return true
    end
    return cur > 1
end

function ToddlerOverlay:canGoNext()
    local cur, total = self:getPageInfo()
    if not cur or not total or total <= 0 then
        return true
    end
    return cur < total
end

-- Paint only the two compact bottom-corner arrow badges (no fullscreen background).
function ToddlerOverlay:paintTo(bb, x, y)
    self:updateLayout()
    local ox = x or 0
    local oy = y or 0
    if self.prev_badge and self:canGoPrev() then
        self.prev_badge:paintTo(bb, ox + self.prev_pos.x, oy + self.prev_pos.y)
    end
    if self.next_badge and self:canGoNext() then
        self.next_badge:paintTo(bb, ox + self.next_pos.x, oy + self.next_pos.y)
    end
end

function ToddlerOverlay:turnPage(delta)
    if not self.reader_ui or not delta or delta == 0 then
        return
    end
    local cur, total = self:getPageInfo()
    if delta > 0 and cur and total and total > 0 and cur >= total then
        return
    end
    if delta < 0 and cur and cur <= 1 then
        return
    end
    if self.reader_ui.paging then
        -- Jump strictly by full image/page so fixed-layout picture books never stop mid-page.
        self.reader_ui:handleEvent(Event:new("GotoRelativePage", delta))
    else
        self.reader_ui:handleEvent(Event:new("GotoViewRel", delta))
    end
    -- Re-composite arrow badges in the same refresh cycle as ReaderUI (0 extra E-Ink flashes).
    UIManager:setDirty(self)
end

function ToddlerOverlay:recordUnlockTaps(count)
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
        if self.on_unlock_request then
            self.on_unlock_request()
        end
    end
end

function ToddlerOverlay:handleCornerTap(ges, tap_count)
    if not ges or not ges.pos then
        return true
    end
    self:updateLayout()

    -- Secret parent unlock zone: top-left corner, 3 taps within 3 seconds.
    if Utils.isInUnlockZone(ges.pos, self.sw, self.sh) then
        self:recordUnlockTaps(tap_count)
        return true
    end

    self.tap_timestamps = {}
    if self.reader_ui then
        if Utils.pointInRect(ges.pos, self.next_hit) and self:canGoNext() then
            self:turnPage(1)
        elseif Utils.pointInRect(ges.pos, self.prev_hit) and self:canGoPrev() then
            self:turnPage(-1)
        end
    end
    return true
end

function ToddlerOverlay:onTap(_, ges)
    return self:handleCornerTap(ges, 1)
end

function ToddlerOverlay:onDoubleTap(_, ges)
    return self:handleCornerTap(ges, 2)
end

function ToddlerOverlay:onSwipe() return true end
function ToddlerOverlay:onHold() return true end
function ToddlerOverlay:onHoldRelease() return true end
function ToddlerOverlay:onPan() return true end
function ToddlerOverlay:onPanRelease() return true end
function ToddlerOverlay:onPinch() return true end
function ToddlerOverlay:onSpread() return true end
function ToddlerOverlay:onRotate() return true end
function ToddlerOverlay:onTwoFingerTap() return true end
function ToddlerOverlay:onMultiSwipe() return true end

return ToddlerOverlay
