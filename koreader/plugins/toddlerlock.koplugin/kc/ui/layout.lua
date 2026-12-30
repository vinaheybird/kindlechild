-- Pure responsive layout math for Portrait (1072x1448) & Landscape (1448x1072)
-- Namespace: kc.ui.layout

local M = {}

function M.getMetrics(sw, sh)
    local is_landscape = sh < sw
    local margin_h = is_landscape and 40 or math.floor(sw * 0.037)
    return {
        sw = sw,
        sh = sh,
        is_landscape = is_landscape,
        margin_h = margin_h,
        cw = sw - margin_h * 2,
    }
end

function M.getHomeLayout(sw, sh)
    local m = M.getMetrics(sw, sh)
    local top_pad = m.is_landscape and 16 or math.floor(sh * 0.020)
    local header_h = m.is_landscape and 58 or math.floor(sh * 0.055)
    local header_gap = m.is_landscape and 14 or math.floor(sh * 0.014)
    local card_gap = m.is_landscape and 24 or math.floor(sh * 0.025)
    local dock_gap = m.is_landscape and 18 or math.floor(sh * 0.025)
    local dock_h = m.is_landscape and 88 or math.floor(sh * 0.075)
    local bottom_pad = m.is_landscape and 16 or math.floor(sh * 0.018)

    local fixed_h = top_pad + header_h + header_gap + dock_gap + dock_h + bottom_pad
    if m.is_landscape then
        local card_w = math.floor((m.cw - card_gap) / 2)
        local card_h = math.max(300, sh - fixed_h)
        return {
            sw = sw,
            sh = sh,
            is_landscape = true,
            margin_h = m.margin_h,
            cw = m.cw,
            top_pad = top_pad,
            header_h = header_h,
            header_gap = header_gap,
            card_gap = card_gap,
            dock_gap = dock_gap,
            dock_h = dock_h,
            bottom_pad = bottom_pad,
            card_w = card_w,
            card_h = card_h,
            cta_w = card_w - 64,
            cta_h = math.max(76, math.floor(card_h * 0.16)),
            dock_btn_gap = 16,
            dock_btn_w = math.floor((m.cw - 16 * 3) / 4),
            total_h = fixed_h + card_h,
        }
    end

    local card_h = math.max(260, math.floor((sh - fixed_h - card_gap) / 2))
    return {
        sw = sw,
        sh = sh,
        is_landscape = false,
        margin_h = m.margin_h,
        cw = m.cw,
        top_pad = top_pad,
        header_h = header_h,
        header_gap = header_gap,
        card_gap = card_gap,
        dock_gap = dock_gap,
        dock_h = dock_h,
        bottom_pad = bottom_pad,
        card_w = m.cw,
        card_h = card_h,
        cta_w = m.cw - 80,
        cta_h = math.max(78, math.floor(card_h * 0.21)),
        dock_btn_gap = 14,
        dock_btn_w = math.floor((m.cw - 14 * 3) / 4),
        total_h = fixed_h + card_h * 2 + card_gap,
    }
end

function M.getKidsLayout(sw, sh, has_pager)
    local is_landscape = sh < sw
    local margin_h = is_landscape and 44 or 36
    local gap = is_landscape and 22 or 28
    local top_pad = is_landscape and 10 or 16
    local header_h = is_landscape and 76 or 104
    local pager_gap = has_pager and (is_landscape and 12 or 16) or 0
    local nav_h = has_pager and (is_landscape and 76 or 88) or 0
    local footer_h = pager_gap + nav_h
    local bottom_pad = is_landscape and 14 or 24

    local avail_h = math.max(200, sh - top_pad - header_h - footer_h - bottom_pad)
    local card_w = math.floor((sw - margin_h * 2 - gap) / 2)
    local card_h = math.floor((avail_h - gap) / 2)
    local label_h = is_landscape and 50 or 62
    local cover_pad = is_landscape and 12 or 16
    local cover_w = math.max(80, card_w - cover_pad * 2 - 6)
    local cover_h = math.max(80, card_h - label_h - cover_pad * 2 - 6)
    local nav_w = is_landscape and 280 or 320

    return {
        sw = sw,
        sh = sh,
        is_landscape = is_landscape,
        margin_h = margin_h,
        cw = sw - margin_h * 2,
        gap = gap,
        top_pad = top_pad,
        header_h = header_h,
        pager_gap = pager_gap,
        nav_w = nav_w,
        nav_h = nav_h,
        footer_h = footer_h,
        bottom_pad = bottom_pad,
        avail_h = avail_h,
        card_w = card_w,
        card_h = card_h,
        label_h = label_h,
        cover_pad = cover_pad,
        cover_w = cover_w,
        cover_h = cover_h,
        total_h = top_pad + header_h + card_h * 2 + gap + footer_h + bottom_pad,
    }
end

function M.getParentLayout(sw, sh, has_hero, total_items)
    local is_landscape = sh < sw
    local margin_h = is_landscape and 40 or 36
    local cw = sw - margin_h * 2
    local top_pad = is_landscape and 12 or 18
    local top_bar_h = is_landscape and 72 or 84
    local top_bar_gap = is_landscape and 12 or 18
    local dock_h = is_landscape and 84 or 96
    local bottom_pad = is_landscape and 12 or 18

    -- Single clean list without redundant Hero Card (Home Hub already has 1-tap Resume).
    local hero_h = 0
    local hero_gap = 0
    local per_page = is_landscape and 3 or 5
    local count = total_items or 0
    local total_pages = math.max(1, math.ceil(count / per_page))
    local has_pager = total_pages > 1
    local pager_h = has_pager and (is_landscape and 64 or 72) or 0
    local pager_gap = has_pager and (is_landscape and 10 or 14) or 16

    local list_avail_h = math.max(
        120,
        sh - top_pad - top_bar_h - top_bar_gap - hero_h - hero_gap - pager_h - pager_gap - dock_h - bottom_pad
    )
    local row_gap = is_landscape and 12 or 14
    local card_h = math.floor((list_avail_h - row_gap * (per_page - 1)) / per_page)
    -- Subtract 2 * padding(12) + 2 * card_active_border(3) = 30 so active cards never overflow height
    local card_pad = 12
    local card_border = 2
    local card_active_border = 3
    local cov_h = math.max(60, card_h - (card_pad * 2 + card_active_border * 2))
    local cov_w = math.floor(cov_h * 0.72)

    local dock_gap = 10
    local dock_btn_w = math.floor((cw - dock_gap * 4) / 5)

    return {
        sw = sw,
        sh = sh,
        is_landscape = is_landscape,
        margin_h = margin_h,
        cw = cw,
        top_pad = top_pad,
        top_bar_h = top_bar_h,
        top_bar_gap = top_bar_gap,
        hero_h = hero_h,
        hero_gap = hero_gap,
        per_page = per_page,
        total_pages = total_pages,
        has_pager = has_pager,
        pager_h = pager_h,
        pager_gap = pager_gap,
        dock_h = dock_h,
        dock_gap = dock_gap,
        dock_btn_w = dock_btn_w,
        bottom_pad = bottom_pad,
        list_avail_h = list_avail_h,
        row_gap = row_gap,
        card_h = card_h,
        card_pad = card_pad,
        card_border = card_border,
        card_active_border = card_active_border,
        cov_h = cov_h,
        cov_w = cov_w,
        total_h = top_pad + top_bar_h + top_bar_gap + hero_h + hero_gap
            + list_avail_h + pager_h + pager_gap + dock_h + bottom_pad,
    }
end

function M.getWifiDialogLayout(sw, sh, has_qr)
    local is_landscape = sh < sw
    local margin_h = is_landscape and 44 or 40
    local cw = sw - margin_h * 2
    local btn_gap = 20
    local btn_w = math.floor((cw - btn_gap) / 2)

    if is_landscape then
        local top_pad = 18
        local title_h = 44
        local subtitle_h = 30
        local gap1 = 10
        local url_box_h = 84
        local gap2 = 22
        local btn_h = 88
        local gap3 = 22
        local bottom_pad = 18
        local middle_h = math.max(
            260,
            sh - top_pad - title_h - subtitle_h - gap1 - url_box_h - gap2 - gap3 - btn_h - bottom_pad
        )
        local qr_size = has_qr and math.min(240, middle_h - 68) or 0
        local col_gap = has_qr and 26 or 0
        local left_col_w = has_qr and (qr_size + 36) or 0
        local log_w = has_qr and (cw - left_col_w - col_gap) or cw
        local log_h = middle_h

        return {
            sw = sw,
            sh = sh,
            is_landscape = true,
            margin_h = margin_h,
            cw = cw,
            top_pad = top_pad,
            title_h = title_h,
            subtitle_h = subtitle_h,
            gap1 = gap1,
            url_box_h = url_box_h,
            gap2 = gap2,
            middle_h = middle_h,
            qr_size = qr_size,
            col_gap = col_gap,
            left_col_w = left_col_w,
            log_w = log_w,
            log_h = log_h,
            gap3 = gap3,
            btn_gap = btn_gap,
            btn_w = btn_w,
            btn_h = btn_h,
            bottom_pad = bottom_pad,
            total_h = top_pad + title_h + subtitle_h + gap1 + url_box_h + gap2
                + middle_h + gap3 + btn_h + bottom_pad,
        }
    end

    local top_pad = 26
    local title_h = 46
    local subtitle_h = 34
    local gap1 = 20
    local url_box_h = 104
    local gap2 = 22
    local qr_size = has_qr and 280 or 0
    local qr_caption_gap = has_qr and 8 or 0
    local qr_caption_h = has_qr and 28 or 0
    local qr_block_h = has_qr and (qr_size + 34 + qr_caption_gap + qr_caption_h + 22) or 0
    local gap3 = 24
    local btn_h = 96
    local bottom_pad = 24
    local log_h = math.max(
        220,
        math.min(
            has_qr and 320 or 540,
            sh - top_pad - title_h - subtitle_h - gap1 - url_box_h - gap2 - qr_block_h - gap3 - btn_h - bottom_pad
        )
    )

    return {
        sw = sw,
        sh = sh,
        is_landscape = false,
        margin_h = margin_h,
        cw = cw,
        top_pad = top_pad,
        title_h = title_h,
        subtitle_h = subtitle_h,
        gap1 = gap1,
        url_box_h = url_box_h,
        gap2 = gap2,
        qr_size = qr_size,
        qr_caption_gap = qr_caption_gap,
        qr_caption_h = qr_caption_h,
        qr_block_h = qr_block_h,
        log_w = cw,
        log_h = log_h,
        gap3 = gap3,
        btn_gap = btn_gap,
        btn_w = btn_w,
        btn_h = btn_h,
        bottom_pad = bottom_pad,
        total_h = top_pad + title_h + subtitle_h + gap1 + url_box_h + gap2
            + qr_block_h + log_h + gap3 + btn_h + bottom_pad,
    }
end

return M
