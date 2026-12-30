-- Shared high-contrast E-Ink UI components for KindleChild (toddlerlock.koplugin)
-- Namespace: kc.ui.components
--
-- IMPORTANT: Never use KOReader's stock Button with `preselect = true` or black background
-- because stock Button ignores `preselect` and always paints black text.
-- Always use `makeActionButton()` for inverted / active / disabled buttons.

local Blitbuffer = require("ffi/blitbuffer")
local CenterContainer = require("ui/widget/container/centercontainer")
local Font = require("ui/font")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local InputContainer = require("ui/widget/container/inputcontainer")
local TextWidget = require("ui/widget/textwidget")

-- ============================================================================
-- TapCard: Reliable clickable card handling Tap, DoubleTap, and Hold
-- ============================================================================
local TapCard = InputContainer:extend{
    callback = nil,
    hold_callback = nil,
    hold_opens = true,
    enabled = true,
}

function TapCard:init()
    self.dimen = self[1]:getSize()
    self.ges_events = {
        TapCardSelect = {
            GestureRange:new{
                ges = "tap",
                range = self.dimen,
            },
            args = self,
        },
        DoubleTapCardSelect = {
            GestureRange:new{
                ges = "double_tap",
                range = self.dimen,
            },
            args = self,
        },
        HoldCardSelect = {
            GestureRange:new{
                ges = "hold",
                range = self.dimen,
            },
            args = self,
        },
    }
end

function TapCard:paintTo(bb, x, y)
    if self.dimen then
        self.dimen.x = x
        self.dimen.y = y
    end
    InputContainer.paintTo(self, bb, x, y)
end

function TapCard:onTapCardSelect(target)
    if target and target ~= self then
        return false
    end
    if self.enabled ~= false and self.callback then
        self.callback()
    end
    return true
end

function TapCard:onDoubleTapCardSelect(target)
    return self:onTapCardSelect(target)
end

function TapCard:onHoldCardSelect(target)
    if target and target ~= self then
        return false
    end
    if self.enabled == false then
        return true
    end
    if self.hold_callback then
        self.hold_callback()
    elseif self.hold_opens and self.callback then
        self.callback()
    end
    return true
end

-- ============================================================================
-- makeActionButton: Crisp 3-state E-Ink button (normal / inverted / disabled)
-- ============================================================================
local function makeActionButton(opts)
    opts = opts or {}
    local w = opts.width or 200
    local h = opts.height or 72
    local enabled = (opts.enabled ~= false)
    local inverted = enabled and (opts.inverted == true)
    local border = opts.bordersize or (inverted and 3 or 2)
    local radius = (opts.radius ~= nil) and opts.radius or 14
    local pad_h = opts.padding_h or 10
    local font_face = opts.font_face or "cfont"
    local font_size = opts.font_size or 20
    local bold = (opts.bold ~= false)

    local bg = Blitbuffer.COLOR_WHITE
    local border_col = Blitbuffer.COLOR_BLACK
    local fg = Blitbuffer.COLOR_BLACK

    if not enabled then
        border_col = Blitbuffer.COLOR_GRAY
        fg = Blitbuffer.COLOR_GRAY
    elseif inverted then
        bg = Blitbuffer.COLOR_BLACK
        border_col = Blitbuffer.COLOR_BLACK
        fg = Blitbuffer.COLOR_WHITE
    end

    local inner_w = math.max(16, w - border * 2)
    local inner_h = math.max(16, h - border * 2)
    local max_tw = math.max(20, inner_w - pad_h * 2)

    local visual = FrameContainer:new{
        width = w,
        height = h,
        bordersize = border,
        radius = radius,
        padding = 0,
        margin = 0,
        background = bg,
        color = border_col,
        CenterContainer:new{
            dimen = Geom:new{ w = inner_w, h = inner_h },
            TextWidget:new{
                text = opts.text or "",
                face = Font:getFace(font_face, font_size),
                bold = bold,
                fgcolor = fg,
                max_width = max_tw,
            },
        },
    }

    return TapCard:new{
        enabled = enabled,
        hold_opens = (opts.hold_opens ~= false),
        callback = opts.callback,
        hold_callback = opts.hold_callback,
        visual,
    }
end

-- ============================================================================
-- buildProgressBar: High-contrast black-on-white reading progress bar
-- ============================================================================
local function buildProgressBar(bar_w, bar_h, pct)
    local p = math.max(0, math.min(100, pct or 0))
    local inner_w = math.max(4, bar_w - 4)
    local inner_h = math.max(4, bar_h - 4)
    local fill_w = math.floor(inner_w * (p / 100))
    local empty_w = inner_w - fill_w
    local row = HorizontalGroup:new{}
    if fill_w > 0 then
        table.insert(row, FrameContainer:new{
            width = fill_w,
            height = inner_h,
            bordersize = 0,
            padding = 0,
            margin = 0,
            background = Blitbuffer.COLOR_BLACK,
            HorizontalSpan:new{ width = fill_w },
        })
    end
    if empty_w > 0 then
        table.insert(row, HorizontalSpan:new{ width = empty_w })
    end
    return FrameContainer:new{
        width = bar_w,
        height = bar_h,
        bordersize = 2,
        padding = 0,
        margin = 0,
        color = Blitbuffer.COLOR_BLACK,
        background = Blitbuffer.COLOR_WHITE,
        row,
    }
end

return {
    TapCard = TapCard,
    makeActionButton = makeActionButton,
    buildProgressBar = buildProgressBar,
}
