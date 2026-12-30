-- ParentUnlockSheet: Bottom sheet shown after 3 quick taps in top-left corner
-- Namespace: kc.reader.unlock_sheet

local Components = require("kc.ui.components")
local Blitbuffer = require("ffi/blitbuffer")
local BottomContainer = require("ui/widget/container/bottomcontainer")
local CenterContainer = require("ui/widget/container/centercontainer")
local Device = require("device")
local Font = require("ui/font")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local InputContainer = require("ui/widget/container/inputcontainer")
local Screen = Device.screen
local TextWidget = require("ui/widget/textwidget")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")

local ParentUnlockSheet = InputContainer:extend{
    name = "kc_parent_unlock_sheet",
    covers_fullscreen = false,
    disable_double_tap = true,
    in_reader = false,
    on_kids_shelf = nil,
    on_parent_shelf = nil,
    on_home = nil,
    on_unlock_temp = nil,
    on_frontlight = nil,
    on_wifi_receive = nil,
    on_continue = nil,
    on_close = nil,
}

function ParentUnlockSheet:init()
    self.dimen = Geom:new{ x = 0, y = 0, w = Screen:getWidth(), h = Screen:getHeight() }
    self:rebuild()

    -- Tap outside the bottom sheet closes it cleanly (child buttons consume taps first).
    self.ges_events = {
        TapClose = {
            GestureRange:new{
                ges = "tap",
                range = self.dimen,
            },
        },
        DoubleTapClose = {
            GestureRange:new{
                ges = "double_tap",
                range = self.dimen,
            },
        },
        HoldBlock = {
            GestureRange:new{
                ges = "hold",
                range = self.dimen,
            },
        },
        SwipeBlock = {
            GestureRange:new{
                ges = "swipe",
                range = self.dimen,
            },
        },
    }
end

function ParentUnlockSheet:closeAndRun(fn)
    UIManager:close(self)
    if self.on_close then
        self.on_close()
    end
    if fn then
        fn()
    end
end

function ParentUnlockSheet:rebuild()
    local sw = Screen:getWidth()
    local sh = Screen:getHeight()
    local is_landscape = sh < sw
    self.sw = sw
    self.sh = sh
    if self.dimen then
        self.dimen.w = sw
        self.dimen.h = sh
    end

    local pad_h = math.floor(sw * 0.035)
    local gap = math.floor(sw * 0.022)
    local content_w = sw - pad_h * 2
    local half_w = math.floor((content_w - gap) / 2)
    local btn_h
    if is_landscape then
        btn_h = self.in_reader and math.floor(sh * 0.088) or math.floor(sh * 0.098)
    else
        btn_h = self.in_reader and math.floor(sh * 0.068) or math.floor(sh * 0.082)
    end
    local close_h = is_landscape and math.floor(sh * 0.086) or math.floor(sh * 0.068)

    local function makeGridBtn(label, cb, inverted, font_sz)
        return Components.makeActionButton{
            text = label,
            width = half_w,
            height = btn_h,
            bordersize = 3,
            radius = 14,
            inverted = inverted,
            font_size = font_sz or (is_landscape and 21 or 23),
            callback = cb,
        }
    end

    local title_w = CenterContainer:new{
        dimen = Geom:new{ w = content_w, h = math.floor(sh * 0.042) },
        TextWidget:new{
            text = "CHẾ ĐỘ BỐ MẸ — CHỌN NHANH",
            face = Font:getFace("cfont", is_landscape and 22 or 24),
            bold = true,
            max_width = content_w,
        },
    }

    local inner
    if self.in_reader then
        local row1 = HorizontalGroup:new{
            makeGridBtn("ĐỔI SÁCH BÉ", function()
                self:closeAndRun(self.on_kids_shelf)
            end),
            HorizontalSpan:new{ width = gap },
            makeGridBtn("SÁCH BỐ MẸ", function()
                self:closeAndRun(self.on_parent_shelf)
            end),
        }

        local row2 = HorizontalGroup:new{
            makeGridBtn("MÀN HÌNH CHÍNH", function()
                self:closeAndRun(self.on_home)
            end),
            HorizontalSpan:new{ width = gap },
            makeGridBtn("ĐÈN NỀN", function()
                self:closeAndRun(self.on_frontlight)
            end),
        }

        local row3 = HorizontalGroup:new{
            makeGridBtn("MỞ KHÓA TẠM", function()
                self:closeAndRun(self.on_unlock_temp)
            end),
            HorizontalSpan:new{ width = gap },
            makeGridBtn("✕ TIẾP TỤC BÉ", function()
                self:closeAndRun(self.on_continue)
            end, true, is_landscape and 20 or 22),
        }

        inner = VerticalGroup:new{
            align = "center",
            title_w,
            VerticalSpan:new{ width = math.floor(sh * 0.012) },
            row1,
            VerticalSpan:new{ width = math.floor(sh * 0.012) },
            row2,
            VerticalSpan:new{ width = math.floor(sh * 0.012) },
            row3,
        }
    else
        local row1 = HorizontalGroup:new{
            makeGridBtn("SÁCH BỐ MẸ", function()
                self:closeAndRun(self.on_parent_shelf)
            end),
            HorizontalSpan:new{ width = gap },
            makeGridBtn("MÀN HÌNH CHÍNH", function()
                self:closeAndRun(self.on_home)
            end),
        }

        local row2 = HorizontalGroup:new{
            makeGridBtn("ĐÈN NỀN", function()
                self:closeAndRun(self.on_frontlight)
            end),
            HorizontalSpan:new{ width = gap },
            makeGridBtn("NHẬN WI-FI", function()
                self:closeAndRun(self.on_wifi_receive)
            end),
        }

        local close_btn = Components.makeActionButton{
            text = "✕   TIẾP TỤC CHẾ ĐỘ BÉ",
            width = content_w,
            height = close_h,
            bordersize = 3,
            radius = 14,
            inverted = true,
            font_size = is_landscape and 20 or 22,
            callback = function()
                self:closeAndRun(self.on_continue)
            end,
        }

        inner = VerticalGroup:new{
            align = "center",
            title_w,
            VerticalSpan:new{ width = math.floor(sh * 0.014) },
            row1,
            VerticalSpan:new{ width = math.floor(sh * 0.014) },
            row2,
            VerticalSpan:new{ width = math.floor(sh * 0.016) },
            close_btn,
        }
    end

    self.sheet_frame = FrameContainer:new{
        background = Blitbuffer.COLOR_WHITE,
        color = Blitbuffer.COLOR_BLACK,
        bordersize = 4,
        radius = 0,
        padding_left = pad_h - 4,
        padding_right = pad_h - 4,
        padding_top = math.floor(sh * 0.016),
        padding_bottom = math.floor(sh * 0.020),
        inner,
    }

    self[1] = BottomContainer:new{
        dimen = self.dimen,
        self.sheet_frame,
    }
end

function ParentUnlockSheet:onScreenResize()
    self:rebuild()
    UIManager:setDirty(self, "ui")
    return false
end

function ParentUnlockSheet:onTapClose(_, ges)
    if self.sheet_frame and self.sheet_frame.dimen and ges and ges.pos then
        if ges.pos:intersectWith(self.sheet_frame.dimen) then
            return true
        end
    end
    self:closeAndRun(self.on_continue)
    return true
end

function ParentUnlockSheet:onDoubleTapClose(_, ges)
    return self:onTapClose(_, ges)
end

function ParentUnlockSheet:onHoldBlock() return true end
function ParentUnlockSheet:onSwipeBlock() return true end

return ParentUnlockSheet
