-- Home Hub view for KindleChild Launcher (Portrait stacked & Landscape 2-column)
-- Namespace: kc.views.home_view

local Components = require("kc.ui.components")
local Layout = require("kc.ui.layout")
local Utils = require("kc.utils")
local Blitbuffer = require("ffi/blitbuffer")
local CenterContainer = require("ui/widget/container/centercontainer")
local Font = require("ui/font")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local LeftContainer = require("ui/widget/container/leftcontainer")
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")

local M = {}

function M.build(launcher)
    local L = Layout.getHomeLayout(launcher.sw, launcher.sh)
    local status_w = TextWidget:new{
        text = Utils.getStatusBarText(true),
        face = Font:getFace("cfont", L.is_landscape and 18 or 19),
        max_width = math.floor(L.cw * 0.55),
    }

    local header = HorizontalGroup:new{
        LeftContainer:new{
            dimen = Geom:new{ w = math.floor(L.cw * 0.45), h = L.header_h },
            TextWidget:new{
                text = "KINDLECHILD",
                face = Font:getFace("cfont", L.is_landscape and 22 or 23),
                bold = true,
            },
        },
        CenterContainer:new{
            dimen = Geom:new{ w = math.floor(L.cw * 0.55), h = L.header_h },
            status_w,
        },
    }

    -- Card 1: SÁCH CỦA BÉ
    local kids_count = launcher.kids_count or #(launcher.kids_books or {})
    local kids_subtitle = tostring(kids_count) .. " cuốn sách tranh · Tự động khóa"

    local kids_cta = FrameContainer:new{
        width = L.cta_w,
        height = L.cta_h,
        bordersize = 3,
        radius = 16,
        padding = 0,
        background = Blitbuffer.COLOR_BLACK,
        color = Blitbuffer.COLOR_BLACK,
        CenterContainer:new{
            dimen = Geom:new{ w = L.cta_w - 6, h = L.cta_h - 6 },
            TextWidget:new{
                text = L.is_landscape and "MỞ TỦ SÁCH BÉ   ▶" or "MỞ TỦ SÁCH CỦA BÉ   ▶",
                face = Font:getFace("cfont", L.is_landscape and 23 or 26),
                bold = true,
                fgcolor = Blitbuffer.COLOR_WHITE,
                max_width = L.cta_w - 24,
            },
        },
    }

    local kids_card_visual = FrameContainer:new{
        width = L.card_w,
        height = L.card_h,
        bordersize = 4,
        radius = 24,
        padding = 0,
        background = Blitbuffer.COLOR_WHITE,
        color = Blitbuffer.COLOR_BLACK,
        CenterContainer:new{
            dimen = Geom:new{ w = L.card_w - 8, h = L.card_h - 8 },
            VerticalGroup:new{
                align = "center",
                TextWidget:new{
                    text = "SÁCH CỦA BÉ",
                    face = Font:getFace("cfont", L.is_landscape and 36 or 44),
                    bold = true,
                    max_width = L.card_w - 36,
                },
                VerticalSpan:new{ width = L.is_landscape and 14 or 18 },
                TextWidget:new{
                    text = kids_subtitle,
                    face = Font:getFace("cfont", L.is_landscape and 20 or 23),
                    max_width = L.card_w - 40,
                },
                VerticalSpan:new{ width = L.is_landscape and 34 or 44 },
                kids_cta,
            },
        },
    }

    local kids_card = Components.TapCard:new{
        callback = function()
            launcher:setMode("kids", 1)
        end,
        kids_card_visual,
    }

    -- Card 2: SÁCH BỐ MẸ (with optional 1-tap "ĐỌC TIẾP" button keeping percentage intact)
    local parent_count = launcher.parent_count or #(launcher.parent_entries or {})
    local parent_sub = tostring(parent_count) .. " cuốn · EPUB · PDF · CBZ"
    local parent_children = {
        align = "center",
        TextWidget:new{
            text = "SÁCH BỐ MẸ",
            face = Font:getFace("cfont", L.is_landscape and 34 or 40),
            bold = true,
            max_width = L.card_w - 36,
        },
        VerticalSpan:new{ width = 14 },
        TextWidget:new{
            text = parent_sub,
            face = Font:getFace("cfont", L.is_landscape and 19 or 22),
            max_width = L.card_w - 40,
        },
    }

    if launcher.last_parent_book then
        local lb = launcher.last_parent_book
        local max_title_chars = L.is_landscape and 18 or 26
        local short_title = Utils.truncateUtf8(lb.title or "Sách", max_title_chars)
        local resume_label = string.format("▶ ĐỌC TIẾP (%d%%): %s", lb.pct or 0, short_title)
        local resume_btn_h = math.max(70, math.floor(L.card_h * (L.is_landscape and 0.14 or 0.16)))
        local open_btn_h = math.max(66, math.floor(L.card_h * (L.is_landscape and 0.13 or 0.15)))

        table.insert(parent_children, VerticalSpan:new{ width = L.is_landscape and 20 or 24 })
        table.insert(parent_children, Components.makeActionButton{
            text = resume_label,
            width = L.cta_w,
            height = resume_btn_h,
            bordersize = 3,
            radius = 14,
            font_size = L.is_landscape and 19 or 21,
            hold_opens = true,
            callback = function()
                if launcher.on_open_book then
                    launcher.on_open_book(lb.path, "parent")
                end
            end,
        })
        table.insert(parent_children, VerticalSpan:new{ width = L.is_landscape and 14 or 16 })
        table.insert(parent_children, Components.makeActionButton{
            text = L.is_landscape and "MỞ TỦ BỐ MẸ   ▶" or "MỞ TỦ SÁCH BỐ MẸ   ▶",
            width = L.cta_w,
            height = open_btn_h,
            bordersize = 2,
            radius = 14,
            font_size = L.is_landscape and 20 or 22,
            hold_opens = true,
            callback = function()
                launcher:setMode("parent", 1)
            end,
        })
    else
        local open_parent_btn = FrameContainer:new{
            width = L.cta_w,
            height = L.cta_h,
            bordersize = 3,
            radius = 16,
            padding = 0,
            background = Blitbuffer.COLOR_WHITE,
            color = Blitbuffer.COLOR_BLACK,
            CenterContainer:new{
                dimen = Geom:new{ w = L.cta_w - 6, h = L.cta_h - 6 },
                TextWidget:new{
                    text = L.is_landscape and "MỞ TỦ BỐ MẸ   ▶" or "MỞ TỦ SÁCH BỐ MẸ   ▶",
                    face = Font:getFace("cfont", L.is_landscape and 22 or 24),
                    bold = true,
                    max_width = L.cta_w - 24,
                },
            },
        }
        table.insert(parent_children, VerticalSpan:new{ width = L.is_landscape and 34 or 44 })
        table.insert(parent_children, open_parent_btn)
    end

    local parent_card_visual = FrameContainer:new{
        width = L.card_w,
        height = L.card_h,
        bordersize = 3,
        radius = 24,
        padding = 0,
        background = Blitbuffer.COLOR_WHITE,
        color = Blitbuffer.COLOR_BLACK,
        CenterContainer:new{
            dimen = Geom:new{ w = L.card_w - 6, h = L.card_h - 6 },
            VerticalGroup:new(parent_children),
        },
    }

    local parent_card = Components.TapCard:new{
        callback = function()
            launcher:setMode("parent", 1)
        end,
        parent_card_visual,
    }

    -- Bottom Dock (4 equal thumb-friendly buttons)
    local function makeDockBtn(label, cb)
        return Components.makeActionButton{
            text = label,
            width = L.dock_btn_w,
            height = L.dock_h,
            bordersize = 2,
            radius = 14,
            font_size = 20,
            callback = cb,
        }
    end

    local dock = HorizontalGroup:new{
        makeDockBtn("Nhận Wi-Fi", function()
            if launcher.on_wifi_receive then launcher.on_wifi_receive() end
        end),
        HorizontalSpan:new{ width = L.dock_btn_gap },
        makeDockBtn("Đèn nền", function()
            if launcher.on_frontlight then launcher.on_frontlight() end
        end),
        HorizontalSpan:new{ width = L.dock_btn_gap },
        makeDockBtn("KOReader", function()
            if launcher.on_open_koreader then launcher.on_open_koreader() end
        end),
        HorizontalSpan:new{ width = L.dock_btn_gap },
        makeDockBtn("Về Kindle", function()
            if launcher.on_exit_kindle then launcher.on_exit_kindle() end
        end),
    }

    local cards_section
    if L.is_landscape then
        cards_section = HorizontalGroup:new{
            kids_card,
            HorizontalSpan:new{ width = L.card_gap },
            parent_card,
        }
    else
        cards_section = VerticalGroup:new{
            align = "center",
            kids_card,
            VerticalSpan:new{ width = L.card_gap },
            parent_card,
        }
    end

    local widget = CenterContainer:new{
        dimen = Geom:new{ w = L.sw, h = L.sh },
        VerticalGroup:new{
            align = "center",
            VerticalSpan:new{ width = L.top_pad },
            header,
            VerticalSpan:new{ width = L.header_gap },
            cards_section,
            VerticalSpan:new{ width = L.dock_gap },
            dock,
            VerticalSpan:new{ width = L.bottom_pad },
        },
    }

    return widget, status_w
end

return M
