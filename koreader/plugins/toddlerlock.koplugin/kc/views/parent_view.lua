-- Parent Launcher view: Book/Folder cards (active book highlighted) + Bottom Dock
-- Namespace: kc.views.parent_view

local Config = require("kc.config")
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
    local entries = launcher.parent_entries or {}
    local in_subdir = Utils.normalizeDir(launcher.parent_dir):lower() ~= Utils.normalizeDir(Config.BOOKS_BOME_DIR):lower()
    local last = (not in_subdir) and launcher.last_parent_book or nil
    local total = #entries

    local L = Layout.getParentLayout(launcher.sw, launcher.sh, false, total)
    launcher.page = math.max(1, math.min(launcher.page, L.total_pages))

    -- Top Bar: [⌂] + [Sách Bé / ◀ Lên] + Center (Title + Pin/Giờ) + [Gần đây / Tên A–Z]
    local home_btn_w = L.is_landscape and 76 or 84
    local second_btn_w = in_subdir and (L.is_landscape and 164 or 178) or (L.is_landscape and 164 or 178)
    local sort_btn_w = L.is_landscape and 166 or 174
    local nav_gap = 8
    local title_w = math.max(160, L.cw - home_btn_w - second_btn_w - sort_btn_w - nav_gap * 3)

    local center_title = in_subdir and Utils.getFriendlyTitle(launcher.parent_dir, nil) or "SÁCH BỐ MẸ"
    local sort_label = (launcher.parent_sort == "recent") and "Gần đây" or "Tên A–Z"

    local status_w = TextWidget:new{
        text = Utils.getStatusBarText(false),
        face = Font:getFace("cfont", 15),
        fgcolor = Blitbuffer.COLOR_DARK_GRAY or Blitbuffer.COLOR_BLACK,
        max_width = title_w - 8,
    }

    local home_btn = Components.makeActionButton{
        text = "⌂",
        width = home_btn_w,
        height = L.top_bar_h,
        bordersize = 2,
        radius = 14,
        font_size = 28,
        callback = function()
            launcher:setMode("home", 1)
        end,
    }

    local second_btn = Components.makeActionButton{
        text = in_subdir and "◀ Lên" or "Sách Bé",
        width = second_btn_w,
        height = L.top_bar_h,
        bordersize = 3,
        radius = 14,
        font_size = 19,
        callback = function()
            if in_subdir then
                launcher.parent_dir = Utils.getParentDir(launcher.parent_dir, Config.BOOKS_BOME_DIR)
                launcher.page = 1
                launcher:notifyParentState()
                launcher:reloadAndRender(true)
            else
                launcher:setMode("kids", 1)
            end
        end,
    }

    local sort_btn = Components.makeActionButton{
        text = sort_label,
        width = sort_btn_w,
        height = L.top_bar_h,
        bordersize = 2,
        radius = 14,
        font_size = 19,
        callback = function()
            launcher.parent_sort = (launcher.parent_sort == "recent") and "name" or "recent"
            launcher.page = 1
            launcher:notifyParentState()
            launcher:reloadAndRender(true)
        end,
    }

    local top_bar = HorizontalGroup:new{
        home_btn,
        HorizontalSpan:new{ width = nav_gap },
        second_btn,
        HorizontalSpan:new{ width = nav_gap },
        CenterContainer:new{
            dimen = Geom:new{ w = title_w, h = L.top_bar_h },
            VerticalGroup:new{
                align = "center",
                TextWidget:new{
                    text = center_title,
                    face = Font:getFace("cfont", in_subdir and 21 or 23),
                    bold = true,
                    max_width = title_w - 8,
                },
                VerticalSpan:new{ width = 3 },
                status_w,
            },
        },
        HorizontalSpan:new{ width = nav_gap },
        sort_btn,
    }

    local vgroup = VerticalGroup:new{
        align = "center",
        VerticalSpan:new{ width = L.top_pad },
        top_bar,
        VerticalSpan:new{ width = L.top_bar_gap },
    }

    -- Book / Folder List Area (single clean list; currently-reading book gets bold border & label)
    if total == 0 then
        local empty_title = in_subdir and "Thư mục này chưa có sách" or "Chưa có sách trong Books_BoMe"
        local empty_path = in_subdir and launcher.parent_dir or Config.BOOKS_BOME_DIR
        table.insert(vgroup, CenterContainer:new{
            dimen = Geom:new{ w = L.cw, h = L.list_avail_h },
            VerticalGroup:new{
                align = "center",
                TextWidget:new{
                    text = empty_title,
                    face = Font:getFace("cfont", 26),
                    bold = true,
                },
                VerticalSpan:new{ width = 14 },
                TextWidget:new{
                    text = "Bấm \"Nhận Wi-Fi\" bên dưới hoặc chép qua USB vào",
                    face = Font:getFace("cfont", 20),
                },
                VerticalSpan:new{ width = 6 },
                TextWidget:new{
                    text = empty_path,
                    face = Font:getFace("cfont", 19),
                    bold = true,
                    max_width = L.cw - 32,
                },
            },
        })
    else
        local start_idx = (launcher.page - 1) * L.per_page + 1
        local used_h = 0
        for slot = 1, L.per_page do
            local entry = entries[start_idx + slot - 1]
            if entry then
                local is_reading = (not entry.is_dir) and (last ~= nil) and (entry.path == last.path)
                local border = is_reading and (L.card_active_border or 3) or L.card_border
                local inner_w = L.cw - (L.card_pad * 2 + border * 2)
                local text_w = math.max(120, inner_w - L.cov_w - 18)
                local card_vis
                local tap_cb

                if entry.is_dir then
                    local folder_badge = FrameContainer:new{
                        width = L.cov_w,
                        height = L.cov_h,
                        bordersize = 3,
                        radius = 10,
                        padding = 4,
                        background = Blitbuffer.COLOR_BLACK,
                        color = Blitbuffer.COLOR_BLACK,
                        CenterContainer:new{
                            dimen = Geom:new{ w = math.max(20, L.cov_w - 14), h = math.max(20, L.cov_h - 14) },
                            TextWidget:new{
                                text = "THƯ MỤC",
                                face = Font:getFace("cfont", L.cov_w >= 90 and 15 or 13),
                                bold = true,
                                fgcolor = Blitbuffer.COLOR_WHITE,
                                max_width = math.max(20, L.cov_w - 16),
                            },
                        },
                    }
                    local info_col = VerticalGroup:new{
                        align = "left",
                        TextWidget:new{
                            text = entry.title,
                            face = Font:getFace("cfont", 23),
                            bold = true,
                            max_width = text_w,
                        },
                        VerticalSpan:new{ width = 10 },
                        TextWidget:new{
                            text = tostring(entry.count or 0) .. " cuốn · Bấm để mở",
                            face = Font:getFace("cfont", 18),
                            max_width = text_w,
                        },
                    }
                    card_vis = FrameContainer:new{
                        width = L.cw,
                        height = L.card_h,
                        bordersize = border,
                        radius = 14,
                        padding = L.card_pad,
                        background = Blitbuffer.COLOR_WHITE,
                        color = Blitbuffer.COLOR_BLACK,
                        HorizontalGroup:new{
                            folder_badge,
                            HorizontalSpan:new{ width = 18 },
                            CenterContainer:new{
                                dimen = Geom:new{ w = text_w, h = L.cov_h },
                                LeftContainer:new{
                                    dimen = Geom:new{ w = text_w, h = L.cov_h },
                                    info_col,
                                },
                            },
                        },
                    }
                    tap_cb = function()
                        launcher.parent_dir = entry.path
                        launcher.page = 1
                        launcher:notifyParentState()
                        launcher:reloadAndRender(true)
                    end
                else
                    local cov = launcher.cover_cache:getCoverWidget(
                        entry.path, entry.title, entry.ext, L.cov_w, L.cov_h, entry.mtime
                    )
                    local meta_parts = {}
                    if is_reading then
                        table.insert(meta_parts, "Đang đọc")
                    end
                    if entry.authors and entry.authors ~= "" then
                        table.insert(meta_parts, entry.authors)
                    end
                    table.insert(meta_parts, "[" .. entry.ext .. "]")
                    local meta_line = table.concat(meta_parts, " · ")

                    local prog_widget
                    if entry.pct and entry.pct > 0 then
                        prog_widget = HorizontalGroup:new{
                            Components.buildProgressBar(math.floor(text_w * 0.55), 14, entry.pct),
                            HorizontalSpan:new{ width = 12 },
                            TextWidget:new{
                                text = tostring(entry.pct) .. "%",
                                face = Font:getFace("cfont", 17),
                            },
                        }
                    else
                        prog_widget = TextWidget:new{
                            text = "Chưa đọc",
                            face = Font:getFace("cfont", 17),
                        }
                    end

                    local info_col = VerticalGroup:new{
                        align = "left",
                        TextWidget:new{
                            text = entry.title,
                            face = Font:getFace("cfont", 23),
                            bold = true,
                            max_width = text_w,
                        },
                        VerticalSpan:new{ width = 8 },
                        TextWidget:new{
                            text = meta_line,
                            face = Font:getFace("cfont", 18),
                            max_width = text_w,
                        },
                        VerticalSpan:new{ width = 12 },
                        prog_widget,
                    }

                    card_vis = FrameContainer:new{
                        width = L.cw,
                        height = L.card_h,
                        bordersize = border,
                        radius = 14,
                        padding = L.card_pad,
                        background = Blitbuffer.COLOR_WHITE,
                        color = Blitbuffer.COLOR_BLACK,
                        HorizontalGroup:new{
                            cov,
                            HorizontalSpan:new{ width = 18 },
                            CenterContainer:new{
                                dimen = Geom:new{ w = text_w, h = L.cov_h },
                                LeftContainer:new{
                                    dimen = Geom:new{ w = text_w, h = L.cov_h },
                                    info_col,
                                },
                            },
                        },
                    }
                    tap_cb = function()
                        if launcher.on_open_book then
                            launcher.on_open_book(entry.path, "parent")
                        end
                    end
                end

                table.insert(vgroup, Components.TapCard:new{
                    callback = tap_cb,
                    card_vis,
                })
                used_h = used_h + L.card_h
                if slot < L.per_page then
                    table.insert(vgroup, VerticalSpan:new{ width = L.row_gap })
                    used_h = used_h + L.row_gap
                end
            end
        end
        if L.list_avail_h > used_h then
            table.insert(vgroup, VerticalSpan:new{ width = L.list_avail_h - used_h })
        end
    end

    -- Pagination (only when >1 page)
    if L.has_pager then
        local pw = L.is_landscape and 210 or 220
        local mid_w = math.max(100, L.cw - pw * 2)
        table.insert(vgroup, HorizontalGroup:new{
            Components.makeActionButton{
                text = "◀ Trước",
                width = pw,
                height = L.pager_h,
                bordersize = 2,
                radius = 12,
                enabled = launcher.page > 1,
                font_size = 20,
                callback = function()
                    if launcher.page > 1 then
                        launcher.page = launcher.page - 1
                        launcher:renderView(true)
                    end
                end,
            },
            CenterContainer:new{
                dimen = Geom:new{ w = mid_w, h = L.pager_h },
                TextWidget:new{
                    text = "Trang " .. tostring(launcher.page) .. " / " .. tostring(L.total_pages),
                    face = Font:getFace("cfont", 19),
                    bold = true,
                },
            },
            Components.makeActionButton{
                text = "Sau ▶",
                width = pw,
                height = L.pager_h,
                bordersize = 2,
                radius = 12,
                enabled = launcher.page < L.total_pages,
                font_size = 20,
                callback = function()
                    if launcher.page < L.total_pages then
                        launcher.page = launcher.page + 1
                        launcher:renderView(true)
                    end
                end,
            },
        })
    end
    table.insert(vgroup, VerticalSpan:new{ width = L.pager_gap })

    -- Bottom Dock (5 thumb-friendly buttons, crisp active state on "Nền tối")
    local night_on = false
    pcall(function()
        night_on = G_reader_settings:isTrue("night_mode")
    end)

    local function makeDock5(label, cb, inverted)
        return Components.makeActionButton{
            text = label,
            width = L.dock_btn_w,
            height = L.dock_h,
            bordersize = inverted and 3 or 2,
            radius = 14,
            padding_h = 6,
            inverted = inverted,
            font_size = 18,
            callback = cb,
        }
    end

    table.insert(vgroup, HorizontalGroup:new{
        makeDock5("Wi-Fi", function()
            if launcher.on_wifi_receive then launcher.on_wifi_receive() end
        end),
        HorizontalSpan:new{ width = L.dock_gap },
        makeDock5("Đèn nền", function()
            if launcher.on_frontlight then launcher.on_frontlight() end
        end),
        HorizontalSpan:new{ width = L.dock_gap },
        makeDock5("Nền tối", function()
            if launcher.on_toggle_night then launcher.on_toggle_night() end
        end, night_on),
        HorizontalSpan:new{ width = L.dock_gap },
        makeDock5("KOReader", function()
            if launcher.on_open_koreader then launcher.on_open_koreader() end
        end),
        HorizontalSpan:new{ width = L.dock_gap },
        makeDock5("Về Kindle", function()
            if launcher.on_exit_kindle then launcher.on_exit_kindle() end
        end),
    })

    table.insert(vgroup, VerticalSpan:new{ width = L.bottom_pad })

    local widget = CenterContainer:new{
        dimen = Geom:new{ w = L.sw, h = L.sh },
        vgroup,
    }

    return widget, status_w
end

return M
