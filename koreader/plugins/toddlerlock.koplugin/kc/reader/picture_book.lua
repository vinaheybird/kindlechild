-- Picture-book configuration helpers for Books_Be (CBZ/CBR/PDF)
-- Namespace: kc.reader.picture_book
--
-- Enforces single-page, uncropped, full-page fit with hidden footer,
-- resets finished books back to Page 1 BEFORE the single dirty refresh,
-- and suppresses the EndOfBook popup.

local Utils = require("kc.utils")
local Event = require("ui/event")
local UIManager = require("ui/uimanager")

local M = {}

function M.applyDocSettings(doc_settings, file, ui)
    if not doc_settings or not Utils.isInBooksBe(file) then
        return
    end
    if not ((ui and ui.paging) or Utils.isFixedLayoutPictureFile(file)) then
        return
    end
    pcall(function()
        doc_settings:saveSetting("kopt_page_scroll", 0)
        doc_settings:saveSetting("kopt_trim_page", 3)
        doc_settings:saveSetting("kopt_text_wrap", 0)
        doc_settings:saveSetting("zoom_mode", "page")
        doc_settings:saveSetting("normal_zoom_mode", "page")
        doc_settings:delSetting("page_positions")
    end)
end

function M.hideFooter(ui)
    pcall(function()
        if ui.view then
            ui.view.footer_visible = false
        end
        if ui.footer then
            if ui.footer.mode_list and ui.footer.mode_list.off ~= nil then
                ui.footer.mode = ui.footer.mode_list.off
            end
            if ui.footer.resetLayout then
                ui.footer:resetLayout()
            end
        end
        if ui.view and ui.view.recalculate then
            ui.view:recalculate()
        end
    end)
end

function M.resetIfFinished(ui)
    pcall(function()
        if not ui then
            return
        end
        local cur = (ui.paging and ui.paging.current_page)
            or (ui.view and ui.view.state and ui.view.state.page)
        local total = (ui.paging and ui.paging.number_of_pages)
            or (ui.document and ui.document.getPageCount and ui.document:getPageCount())
        if cur and total and total > 1 and cur >= total then
            if ui.paging then
                ui:handleEvent(Event:new("GotoPage", 1))
            else
                ui:handleEvent(Event:new("GotoPercent", 0))
            end
        end
    end)
end

function M.configure(ui)
    if not ui then
        return
    end
    -- Hide footer first so zoom_h is computed against the full 1072x1448 screen.
    M.hideFooter(ui)

    pcall(function()
        local doc = ui.document
        if doc and doc.configurable then
            doc.configurable.page_scroll = 0
            doc.configurable.trim_page = 3
            doc.configurable.text_wrap = 0
        end

        if ui.view and ui.view.page_scroll then
            ui:handleEvent(Event:new("SetScrollMode", false))
        elseif ui.view then
            ui.view.page_scroll = false
        end

        ui:handleEvent(Event:new("SetZoomMode", "page"))

        if ui.zooming and ui.zooming.setZoom then
            ui.zooming:setZoom()
        end

        if ui.paging then
            ui.paging.page_positions = {}
            if ui.paging.current_page and ui.paging.setPagePosition then
                ui.paging:setPagePosition(ui.paging.current_page, 0)
            end
        end

        if ui.view and ui.view.recalculate then
            ui.view:recalculate()
        end
    end)

    -- Reset finished picture books BEFORE emitting the single partial refresh.
    M.resetIfFinished(ui)

    UIManager:setDirty(ui, "partial")
end

function M.hookEndOfBook(ui, is_locked_fn)
    if not ui or not ui.document then
        return
    end
    if ui._kindlechild_eob_hooked then
        return
    end
    ui._kindlechild_eob_hooked = true
    local orig_onEndOfBook = ui.onEndOfBook

    ui.onEndOfBook = function(self_ui, ...)
        local file = self_ui.document and self_ui.document.file
        local locked = is_locked_fn and is_locked_fn() or false
        if locked or Utils.isInBooksBe(file) then
            return true
        end
        if orig_onEndOfBook then
            return orig_onEndOfBook(self_ui, ...)
        end
        return false
    end
end

return M
