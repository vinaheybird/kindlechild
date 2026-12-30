-- Kids Shelf view: Locked 2x2 large-cover grid (0 system buttons)
-- Namespace: kc.views.kids_view

local Components = require("kc.ui.components")
local Layout = require("kc.ui.layout")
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
    local books = launcher.kids_books or {}
    local total = #books
    local per_page = 4
    local total_pages = math.max(1, math.ceil(total / per_page))
    launcher.page = math.max(1, math.min(launcher.page, total_pages))

    local L = Layout.getKidsLayout(launcher.sw, launcher.sh, total_pages > 1)

    -- Minimal header: title + optional page dots (NO system buttons!)
    -- Top-left corner stays clear so 3 quick taps unlock ParentUnlockSheet.
    local dots = ""
    if total_pages > 1 then
        local d = {}
        for i = 1, total_pages do
            table.insert(d, i == launcher.page and "●" or "○")
        end
        dots = table.concat(d, " ")
    end

    local header = HorizontalGroup:new{
        LeftContainer:new{
            dimen = Geom:new{ w = math.floor(L.sw * 0.22), h = L.header_h },
            TextWidget:new{
                text = "  ·",
                face = Font:getFace("cfont", 16),
                fgcolor = Blitbuffer.COLOR_GRAY,
            },
        },
        CenterContainer:new{
            dimen = Geom:new{ w = math.floor(L.sw * 0.56), h = L.header_h },
            TextWidget:new{
                text = "SÁCH CỦA BÉ",
                face = Font:getFace("cfont", L.is_landscape and 28 or 32),
                bold = true,
            },
        },
        CenterContainer:new{
            dimen = Geom:new{ w = math.floor(L.sw * 0.22), h = L.header_h },
            TextWidget:new{
                text = dots,
                face = Font:getFace("cfont", L.is_landscape and 20 or 22),
            },
        },
    }

    local start_idx = (launcher.page - 1) * per_page + 1

    local function buildKidsCard(idx)
        local book = books[idx]
        if not book then
            -- Fixed-height placeholder keeps pagination bar anchored at the bottom
            return CenterContainer:new{
                dimen = Geom:new{ w = L.card_w, h = L.card_h },
                HorizontalSpan:new{ width = 1 },
            }
        end

        local cover_wgt = launcher.cover_cache:getCoverWidget(
            book.path, book.title, book.ext, L.cover_w, L.cover_h, book.mtime
        )
        local title_wgt = CenterContainer:new{
            dimen = Geom:new{ w = L.card_w - 24, h = L.label_h },
            TextWidget:new{
                text = book.title,
                face = Font:getFace("cfont", L.is_landscape and 22 or 25),
                bold = true,
                max_width = L.card_w - 28,
            },
        }

        local visual = FrameContainer:new{
            width = L.card_w,
            height = L.card_h,
            bordersize = 3,
            radius = 20,
            padding = 0,
            background = Blitbuffer.COLOR_WHITE,
            color = Blitbuffer.COLOR_BLACK,
            VerticalGroup:new{
                align = "center",
                VerticalSpan:new{ width = L.cover_pad },
                cover_wgt,
                title_wgt,
            },
        }

        return Components.TapCard:new{
            hold_opens = true,
            callback = function()
                if launcher.on_open_book then
                    launcher.on_open_book(book.path, "kids")
                end
            end,
            visual,
        }
    end

    local vgroup = VerticalGroup:new{
        align = "center",
        VerticalSpan:new{ width = L.top_pad },
        header,
    }

    if total == 0 then
        table.insert(vgroup, CenterContainer:new{
            dimen = Geom:new{ w = L.cw, h = L.avail_h },
            VerticalGroup:new{
                align = "center",
                TextWidget:new{
                    text = "Chưa có sách trong Books_Be",
                    face = Font:getFace("cfont", 28),
                    bold = true,
                },
                VerticalSpan:new{ width = 16 },
                TextWidget:new{
                    text = "(Chạm 3 lần góc trên-trái để mở menu Bố Mẹ)",
                    face = Font:getFace("cfont", 20),
                },
            },
        })
    else
        local row1 = HorizontalGroup:new{
            buildKidsCard(start_idx),
            HorizontalSpan:new{ width = L.gap },
            buildKidsCard(start_idx + 1),
        }
        local row2 = HorizontalGroup:new{
            buildKidsCard(start_idx + 2),
            HorizontalSpan:new{ width = L.gap },
            buildKidsCard(start_idx + 3),
        }
        table.insert(vgroup, row1)
        table.insert(vgroup, VerticalSpan:new{ width = L.gap })
        table.insert(vgroup, row2)
    end

    if total_pages > 1 then
        local mid_w = math.max(80, L.cw - L.nav_w * 2)
        local prev_btn = Components.makeActionButton{
            text = "◀  TRƯỚC",
            width = L.nav_w,
            height = L.nav_h,
            bordersize = 3,
            radius = 16,
            enabled = launcher.page > 1,
            font_size = L.is_landscape and 22 or 24,
            callback = function()
                if launcher.page > 1 then
                    launcher.page = launcher.page - 1
                    launcher:renderView(true)
                end
            end,
        }
        local next_btn = Components.makeActionButton{
            text = "SAU  ▶",
            width = L.nav_w,
            height = L.nav_h,
            bordersize = 3,
            radius = 16,
            enabled = launcher.page < total_pages,
            font_size = L.is_landscape and 22 or 24,
            callback = function()
                if launcher.page < total_pages then
                    launcher.page = launcher.page + 1
                    launcher:renderView(true)
                end
            end,
        }
        table.insert(vgroup, VerticalSpan:new{ width = L.pager_gap })
        table.insert(vgroup, HorizontalGroup:new{
            prev_btn,
            CenterContainer:new{
                dimen = Geom:new{ w = mid_w, h = L.nav_h },
                TextWidget:new{
                    text = tostring(launcher.page) .. " / " .. tostring(total_pages),
                    face = Font:getFace("cfont", 22),
                    bold = true,
                },
            },
            next_btn,
        })
    end

    table.insert(vgroup, VerticalSpan:new{ width = L.bottom_pad })

    local widget = CenterContainer:new{
        dimen = Geom:new{ w = L.sw, h = L.sh },
        vgroup,
    }

    return widget
end

return M
