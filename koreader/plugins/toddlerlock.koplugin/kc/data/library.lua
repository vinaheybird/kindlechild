-- Library scanning & metadata helpers for KindleChild (toddlerlock.koplugin)
-- Namespace: kc.data.library
--
-- Performance: opens DocSettings sidecar at most ONCE per book file during scans.

local Config = require("kc.config")
local Utils = require("kc.utils")
local DocSettings = require("docsettings")
local DocumentRegistry = require("document/documentregistry")
local lfs = require("libs/libkoreader-lfs")
local logger = require("logger")

local M = {}

function M.isSupportedBookFile(full_path, entry_name)
    local ext = Utils.getFileExt(entry_name)
    if Config.SUPPORTED_EXTS[ext] then
        return true, ext
    end
    local ok_p, has_p = pcall(DocumentRegistry.hasProvider, DocumentRegistry, full_path)
    if ok_p and has_p then
        return true, ext
    end
    return false, ext
end

function M.countBooksRecursive(dir, max_depth)
    local depth = (max_depth == nil) and 3 or max_depth
    local count = 0
    if depth < 0 then
        return 0
    end
    pcall(function()
        if lfs.attributes(dir, "mode") ~= "directory" then
            return
        end
        for entry in lfs.dir(dir) do
            if entry:sub(1, 1) ~= "." then
                local full = dir .. "/" .. entry
                local mode = lfs.attributes(full, "mode")
                if mode == "file" then
                    if Config.SUPPORTED_EXTS[Utils.getFileExt(entry)] then
                        count = count + 1
                    end
                elseif mode == "directory" and depth > 0 and not Utils.isSidecarDir(entry) then
                    count = count + M.countBooksRecursive(full, depth - 1)
                end
            end
        end
    end)
    return count
end

function M.getReadHistoryRankMap()
    local ranks = {}
    pcall(function()
        local ReadHistory = require("readhistory")
        if not ReadHistory or not ReadHistory.hist then
            return
        end
        for idx, entry in ipairs(ReadHistory.hist) do
            local f = entry and entry.file
            if type(f) == "string" and f ~= "" and not ranks[f] then
                ranks[f] = idx
            end
        end
    end)
    return ranks
end

-- Reads doc_props (title, authors) and percent_finished in a SINGLE DocSettings:open() call.
function M.getBookSidecarInfo(path)
    local info = { title = nil, authors = nil, pct = nil }
    pcall(function()
        if not DocSettings:hasSidecarFile(path) then
            return
        end
        local ds = DocSettings:open(path)
        if not ds then
            return
        end
        local props = ds:readSetting("doc_props")
        if type(props) == "table" then
            if type(props.title) == "string" and props.title ~= "" then
                info.title = props.title
            end
            if type(props.authors) == "string" and props.authors ~= "" then
                info.authors = props.authors
            end
        end
        local pf = ds:readSetting("percent_finished")
        if type(pf) == "number" then
            info.pct = math.max(0, math.min(100, math.floor(pf * 100 + 0.5)))
        end
    end)
    return info
end

function M.scanBooks(dir)
    local books = {}
    local ok = pcall(function()
        if lfs.attributes(dir, "mode") ~= "directory" then
            return
        end
        for entry in lfs.dir(dir) do
            if entry:sub(1, 1) ~= "." then
                local full = dir .. "/" .. entry
                local attr = lfs.attributes(full)
                if attr and attr.mode == "file" then
                    local supported, ext = M.isSupportedBookFile(full, entry)
                    if supported then
                        local info = M.getBookSidecarInfo(full)
                        table.insert(books, {
                            path = full,
                            filename = entry,
                            ext = ext:upper(),
                            title = Utils.getFriendlyTitle(full, info.title),
                            authors = info.authors,
                            pct = info.pct,
                            mtime = attr.modification or 0,
                        })
                    end
                end
            end
        end
    end)
    if not ok then
        logger.warn("kindlechild: failed scanning dir", dir)
    end
    table.sort(books, function(a, b)
        return a.filename:lower() < b.filename:lower()
    end)
    return books
end

function M.scanParentEntries(dir, sort_mode)
    local target = Utils.normalizeDir(dir)
    if target == ""
        or not Utils.isInDir(target, Config.BOOKS_BOME_DIR)
        or lfs.attributes(target, "mode") ~= "directory" then
        target = Config.BOOKS_BOME_DIR
    end
    local dirs = {}
    local files = {}
    local rank_map = (sort_mode == "recent") and M.getReadHistoryRankMap() or {}

    local ok = pcall(function()
        for entry in lfs.dir(target) do
            if entry:sub(1, 1) ~= "." then
                local full = target .. "/" .. entry
                local attr = lfs.attributes(full)
                if attr and attr.mode == "directory" then
                    if not Utils.isSidecarDir(entry) then
                        table.insert(dirs, {
                            is_dir = true,
                            path = full,
                            filename = entry,
                            title = Utils.getFriendlyTitle(full, nil),
                            count = M.countBooksRecursive(full, 2),
                        })
                    end
                elseif attr and attr.mode == "file" then
                    local supported, ext = M.isSupportedBookFile(full, entry)
                    if supported then
                        local info = M.getBookSidecarInfo(full)
                        table.insert(files, {
                            is_dir = false,
                            path = full,
                            filename = entry,
                            ext = ext:upper(),
                            title = Utils.getFriendlyTitle(full, info.title),
                            authors = info.authors,
                            pct = info.pct,
                            mtime = attr.modification or 0,
                            hist_rank = rank_map[full],
                        })
                    end
                end
            end
        end
    end)
    if not ok then
        logger.warn("kindlechild: failed scanning parent dir", target)
    end

    table.sort(dirs, function(a, b)
        return a.filename:lower() < b.filename:lower()
    end)

    if sort_mode == "recent" then
        table.sort(files, function(a, b)
            local ra = a.hist_rank
            local rb = b.hist_rank
            if ra and rb then
                return ra < rb
            elseif ra then
                return true
            elseif rb then
                return false
            end
            if a.mtime ~= b.mtime then
                return a.mtime > b.mtime
            end
            return a.filename:lower() < b.filename:lower()
        end)
    else
        table.sort(files, function(a, b)
            return a.filename:lower() < b.filename:lower()
        end)
    end

    local entries = {}
    for _, d in ipairs(dirs) do
        table.insert(entries, d)
    end
    for _, f in ipairs(files) do
        table.insert(entries, f)
    end
    return entries, target
end

function M.getLastParentBook()
    local ok, result = pcall(function()
        local ReadHistory = require("readhistory")
        if not ReadHistory or not ReadHistory.hist then
            return nil
        end
        for _, entry in ipairs(ReadHistory.hist) do
            local f = entry and entry.file
            if f and Utils.isInDir(f, Config.BOOKS_BOME_DIR) then
                local attr = lfs.attributes(f)
                if attr and attr.mode == "file" then
                    local info = M.getBookSidecarInfo(f)
                    return {
                        path = f,
                        filename = f:match("([^/\\]+)$") or f,
                        ext = Utils.getFileExt(f):upper(),
                        title = Utils.getFriendlyTitle(f, info.title),
                        authors = info.authors,
                        pct = info.pct or 0,
                        mtime = attr.modification or 0,
                    }
                end
            end
        end
        return nil
    end)
    if ok then
        return result
    end
    return nil
end

return M
