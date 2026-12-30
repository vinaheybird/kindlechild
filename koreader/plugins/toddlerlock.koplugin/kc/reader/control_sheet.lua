-- ParentControlSheet: Bottom control sheet while reading in Books_BoMe
-- Namespace: kc.reader.control_sheet
--
-- Leaves top ~63% visible for live font-size preview (A- / A+) on EPUB,
-- shows accurate reading % for both EPUB (rolling) and PDF/CBZ (paging),
-- and renders crisp high-contrast inverted states via kc.ui.components.makeActionButton.

local Components = require("kc.ui.components")
local Utils = require("kc.utils")
local Blitbuffer = require("ffi/blitbuffer")
local BottomContainer = require("ui/widget/container/bottomcontainer")
local CenterContainer = require("ui/widget/container/centercontainer")
local Device = require("device")
local Event = require("ui/event")
local Font = require("ui/font")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local InputContainer = require("ui/widget/container/inputcontainer")
local LeftContainer = require("ui/widget/container/leftcontainer")
local Screen = Device.screen
local TextWidget = require("ui/widget/textwidget")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")

local function isPdfPath(path)
    return type(path) == "string" and path:lower():sub(-4) == ".pdf"
end

-- Works for both fixed-layout paging docs (PDF/CBZ) and reflowable EPUB/rolling docs.
local function getCurrentDocPercent(reader_ui)
    local ok, pct = pcall(function()
        if not reader_ui or not reader_ui.document then
            return nil
        end
        local pageno = nil
        local total = nil

        if reader_ui.paging and reader_ui.paging.current_page then
            pageno = reader_ui.paging.current_page
            total = reader_ui.paging.number_of_pages
        end
        if not pageno and reader_ui.document.getCurrentPage then
            local ok_cp, cp = pcall(reader_ui.document.getCurrentPage, reader_ui.document)
            if ok_cp and type(cp) == "number" then
                pageno = cp
            end
        end
        if not pageno and reader_ui.rolling and reader_ui.rolling.current_page then
            pageno = reader_ui.rolling.current_page
        end
        if not pageno and reader_ui.view and reader_ui.view.state then
            pageno = reader_ui.view.state.page
        end
        if (not total or total <= 0) and reader_ui.document.getPageCount then
            local ok_tc, tc = pcall(reader_ui.document.getPageCount, reader_ui.document)
            if ok_tc and type(tc) == "number" then
                total = tc
            end
        end
        if pageno and total and total > 0 then
            return math.max(0, math.min(100, math.floor((pageno / total) * 100 + 0.5)))
        end
        return nil
    end)
    if ok and pct then
        return pct
    end
    return nil
end

local function getCurrentFontSize(reader_ui)
    local ok, sz = pcall(function()
        if reader_ui and reader_ui.font and reader_ui.font.configurable then
            return reader_ui.font.configurable.font_size
        end
        return nil
    end)
    if ok and sz then
        return sz
    end
    return nil
end

local ParentControlSheet = InputContainer:extend{
    name = "kc_parent_control_sheet",
    covers_fullscreen = false,
    disable_double_tap = true,
    reader_ui = nil,
    on_parent_shelf = nil,
    on_kids_shelf = nil,
    on_full_menu = nil,
    on_close = nil,
}

function ParentControlSheet:init()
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
    }
end

function ParentControlSheet:closeSelf()
    UIManager:close(self)
    if self.on_close then
        self.on_close()
    end
end

function ParentControlSheet:rebuild()
    local sw = Screen:getWidth()
    local sh = Screen:getHeight()
    local is_landscape = sh < sw
    self.sw = sw
    self.sh = sh
    if self.dimen then
        self.dimen.w = sw
        self.dimen.h = sh
    end

    local pad_h = math.floor(sw * 0.032)
    local gap = math.floor(sw * 0.020)
    local content_w = sw - pad_h * 2
    local third_w = math.floor((content_w - gap * 2) / 3)
    local fourth_w = math.floor((content_w - gap * 3) / 4)
    local row_h = is_landscape and math.floor(sh * 0.086) or math.floor(sh * 0.068)
    local header_h = is_landscape and math.floor(sh * 0.056) or math.floor(sh * 0.044)
    local close_btn_w = math.floor(sw * (is_landscape and 0.068 or 0.088))

    local ui = self.reader_ui
    local doc = ui and ui.document
    local file = doc and doc.file or ""
    local title_text = Utils.shortFileTitle(file)
    local pct = getCurrentDocPercent(ui)
    if pct then
        title_text = title_text .. " · " .. tostring(pct) .. "%"
    end

    local title_box = LeftContainer:new{
        dimen = Geom:new{ w = content_w - close_btn_w - gap, h = header_h },
        TextWidget:new{
            text = title_text,
            face = Font:getFace("cfont", is_landscape and 20 or 21),
            bold = true,
            max_width = content_w - close_btn_w - gap,
        },
    }

    local close_x = Components.makeActionButton{
        text = "✕",
        width = close_btn_w,
        height = header_h,
        bordersize = 2,
        radius = 10,
        padding_h = 0,
        font_size = 20,
        callback = function()
            self:closeSelf()
        end,
    }

    local header_row = HorizontalGroup:new{
        title_box,
        HorizontalSpan:new{ width = gap },
        close_x,
    }

    local function makeBtn(label, w, h, cb, inverted, font_sz)
        return Components.makeActionButton{
            text = label,
            width = w,
            height = h,
            bordersize = inverted and 3 or 2,
            radius = 12,
            inverted = inverted,
            font_size = font_sz or (is_landscape and 19 or 20),
            callback = cb,
        }
    end

    local row1
    local is_paging = ui and ui.paging ~= nil
    if not is_paging then
        -- EPUB / reflowable: keep sheet open for live font-size preview above!
        local cur_size = getCurrentFontSize(ui)
        local size_label = TextWidget:new{
            text = cur_size and ("Cỡ chữ: " .. tostring(cur_size)) or "Cỡ chữ",
            face = Font:getFace("cfont", is_landscape and 20 or 21),
            bold = true,
            max_width = third_w,
        }
        self.font_label = size_label

        row1 = HorizontalGroup:new{
            makeBtn("A− Nhỏ", third_w, row_h, function()
                if ui then
                    ui:handleEvent(Event:new("DecreaseFontSize", 2))
                    local ns = getCurrentFontSize(ui)
                    if ns and self.font_label then
                        self.font_label:setText("Cỡ chữ: " .. tostring(ns))
                    end
                    UIManager:setDirty(nil, "ui")
                end
            end, false, 22),
            HorizontalSpan:new{ width = gap },
            CenterContainer:new{
                dimen = Geom:new{ w = third_w, h = row_h },
                size_label,
            },
            HorizontalSpan:new{ width = gap },
            makeBtn("A+ Lớn", third_w, row_h, function()
                if ui then
                    ui:handleEvent(Event:new("IncreaseFontSize", 2))
                    local ns = getCurrentFontSize(ui)
                    if ns and self.font_label then
                        self.font_label:setText("Cỡ chữ: " .. tostring(ns))
                    end
                    UIManager:setDirty(nil, "ui")
                end
            end, false, 22),
        }
    else
        -- PDF / CBZ paging documents
        local has_cfg = doc and doc.configurable ~= nil
        local is_pdf = isPdfPath(file) and has_cfg
        local trim_page = has_cfg and doc.configurable.trim_page or nil
        local reflow_on = is_pdf and (doc.configurable.text_wrap == 1)

        if is_pdf then
            row1 = HorizontalGroup:new{
                makeBtn("Cắt lề", third_w, row_h, function()
                    self:closeSelf()
                    doc.configurable.trim_page = 1
                    ui:handleEvent(Event:new("PageCrop", "auto"))
                    ui:handleEvent(Event:new("SetZoomMode", "contentwidth"))
                end, trim_page == 1, 20),
                HorizontalSpan:new{ width = gap },
                makeBtn("Trang gốc", third_w, row_h, function()
                    self:closeSelf()
                    doc.configurable.trim_page = 3
                    doc.configurable.page_scroll = 0
                    ui:handleEvent(Event:new("PageCrop", "none"))
                    ui:handleEvent(Event:new("SetScrollMode", false))
                    ui:handleEvent(Event:new("SetZoomMode", "page"))
                end, trim_page == 3, 20),
                HorizontalSpan:new{ width = gap },
                makeBtn("Ngắt dòng", third_w, row_h, function()
                    self:closeSelf()
                    ui:handleEvent(Event:new("ToggleReflow"))
                end, reflow_on, 20),
            }
        elseif has_cfg then
            local rtl_on = (ui and ui.view and ui.view.inverse_reading_order == true) and true or false
            row1 = HorizontalGroup:new{
                makeBtn("Cắt lề", third_w, row_h, function()
                    self:closeSelf()
                    doc.configurable.trim_page = 1
                    ui:handleEvent(Event:new("PageCrop", "auto"))
                    ui:handleEvent(Event:new("SetZoomMode", "contentwidth"))
                end, trim_page == 1, 20),
                HorizontalSpan:new{ width = gap },
                makeBtn("Trang gốc", third_w, row_h, function()
                    self:closeSelf()
                    doc.configurable.trim_page = 3
                    doc.configurable.page_scroll = 0
                    ui:handleEvent(Event:new("PageCrop", "none"))
                    ui:handleEvent(Event:new("SetScrollMode", false))
                    ui:handleEvent(Event:new("SetZoomMode", "page"))
                end, trim_page == 3, 20),
                HorizontalSpan:new{ width = gap },
                makeBtn("Phải→Trái", third_w, row_h, function()
                    self:closeSelf()
                    ui:handleEvent(Event:new("ToggleReadingOrder"))
                end, rtl_on, 20),
            }
        end
    end

    local night_on = false
    pcall(function()
        night_on = G_reader_settings:isTrue("night_mode")
    end)

    local row2 = HorizontalGroup:new{
        makeBtn("Đèn nền", fourth_w, row_h, function()
            self:closeSelf()
            if ui then
                ui:handleEvent(Event:new("ShowFlDialog"))
            end
        end, false, 18),
        HorizontalSpan:new{ width = gap },
        makeBtn("Nền tối", fourth_w, row_h, function()
            self:closeSelf()
            if ui then
                ui:handleEvent(Event:new("ToggleNightMode"))
            end
        end, night_on, 18),
        HorizontalSpan:new{ width = gap },
        makeBtn("Mục lục", fourth_w, row_h, function()
            self:closeSelf()
            if ui then
                ui:handleEvent(Event:new("ShowToc"))
            end
        end, false, 18),
        HorizontalSpan:new{ width = gap },
        makeBtn("Nhảy trang", fourth_w, row_h, function()
            self:closeSelf()
            if ui then
                ui:handleEvent(Event:new("ShowGotoDialog"))
            end
        end, false, 18),
    }

    local row3 = HorizontalGroup:new{
        makeBtn("Xoay màn", fourth_w, row_h, function()
            self:closeSelf()
            if ui then
                ui:handleEvent(Event:new("SwapRotation"))
            end
        end, false, 18),
        HorizontalSpan:new{ width = gap },
        makeBtn("Tủ sách", fourth_w, row_h, function()
            self:closeSelf()
            if self.on_parent_shelf then
                self.on_parent_shelf()
            end
        end, false, 18),
        HorizontalSpan:new{ width = gap },
        makeBtn("Sách Bé", fourth_w, row_h, function()
            self:closeSelf()
            if self.on_kids_shelf then
                self.on_kids_shelf()
            end
        end, false, 18),
        HorizontalSpan:new{ width = gap },
        makeBtn("Đầy đủ", fourth_w, row_h, function()
            self:closeSelf()
            if self.on_full_menu then
                self.on_full_menu()
            end
        end, false, 18),
    }

    local vgroup = VerticalGroup:new{
        align = "center",
        header_row,
        VerticalSpan:new{ width = math.floor(sh * 0.013) },
    }
    if row1 then
        table.insert(vgroup, row1)
        table.insert(vgroup, VerticalSpan:new{ width = math.floor(sh * 0.012) })
    end
    table.insert(vgroup, row2)
    table.insert(vgroup, VerticalSpan:new{ width = math.floor(sh * 0.012) })
    table.insert(vgroup, row3)

    self.sheet_frame = FrameContainer:new{
        background = Blitbuffer.COLOR_WHITE,
        color = Blitbuffer.COLOR_BLACK,
        bordersize = 4,
        radius = 0,
        padding_left = pad_h - 4,
        padding_right = pad_h - 4,
        padding_top = math.floor(sh * 0.015),
        padding_bottom = math.floor(sh * 0.018),
        vgroup,
    }

    self[1] = BottomContainer:new{
        dimen = self.dimen,
        self.sheet_frame,
    }
end

function ParentControlSheet:onScreenResize()
    self:rebuild()
    UIManager:setDirty(self, "ui")
    return false
end

function ParentControlSheet:onTapClose(_, ges)
    if self.sheet_frame and self.sheet_frame.dimen and ges and ges.pos then
        if ges.pos:intersectWith(self.sheet_frame.dimen) then
            return true
        end
    end
    self:closeSelf()
    return true
end

function ParentControlSheet:onDoubleTapClose(_, ges)
    return self:onTapClose(_, ges)
end

return ParentControlSheet
