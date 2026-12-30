-- Pure & platform helpers for KindleChild (toddlerlock.koplugin)
-- Namespace: kc.utils

local Config = require("kc.config")

local ok_dev, Device = pcall(require, "device")
if not ok_dev then
    Device = nil
end

local ok_lfs, lfs = pcall(require, "libs/libkoreader-lfs")
if not ok_lfs then
    lfs = nil
end

local ok_ds, DocSettings = pcall(require, "docsettings")
if not ok_ds then
    DocSettings = nil
end

local M = {}

function M.startsWithIgnoreCase(str, prefix)
    if type(str) ~= "string" or type(prefix) ~= "string" then
        return false
    end
    return str:sub(1, #prefix):lower() == prefix:lower()
end

function M.isInDir(file_path, dir)
    if type(file_path) ~= "string" or file_path == "" or type(dir) ~= "string" or dir == "" then
        return false
    end
    local clean = dir:gsub("/+$", "")
    return M.startsWithIgnoreCase(file_path, clean .. "/") or file_path:lower() == clean:lower()
end

function M.isInBooksBe(file_path)
    return M.isInDir(file_path, Config.BOOKS_BE_DIR)
end

function M.isInBooksBoMe(file_path)
    return M.isInDir(file_path, Config.BOOKS_BOME_DIR)
end

function M.getFileExt(path)
    if type(path) ~= "string" then
        return ""
    end
    return (path:match("%.([^%.]+)$") or ""):lower()
end

function M.isFixedLayoutPictureFile(file_path)
    if type(file_path) ~= "string" then
        return false
    end
    return Config.FIXED_LAYOUT_EXTS[M.getFileExt(file_path)] == true
end

function M.isSidecarDir(name)
    return type(name) == "string" and name:lower():sub(-4) == ".sdr"
end

function M.normalizeDir(dir)
    if type(dir) ~= "string" or dir == "" then
        return ""
    end
    local d = dir:gsub("/+$", "")
    return d ~= "" and d or "/"
end

function M.getParentDir(dir, root_dir)
    local root = M.normalizeDir(root_dir or Config.BOOKS_BOME_DIR)
    local cur = M.normalizeDir(dir)
    if cur == "" or cur:lower() == root:lower() or not M.isInDir(cur, root) then
        return root
    end
    local parent = cur:match("^(.*)/[^/]+$")
    if not parent or parent == "" or not M.isInDir(parent, root) then
        return root
    end
    return parent
end

function M.getFriendlyTitle(path, doc_title)
    if type(doc_title) == "string" and doc_title ~= "" then
        return doc_title
    end
    if type(path) ~= "string" or path == "" then
        return "Sách"
    end
    local name = path:match("([^/\\]+)$") or path
    name = name:gsub("%.[^%.]+$", "")
    -- Strip leading numeric sorting prefixes like "01_" while keeping UTF-8 casing intact
    name = name:gsub("^%d+[ _%-]+", "")
    name = name:gsub("_+", " ")
    name = name:gsub("^%s+", ""):gsub("%s+$", "")
    return name ~= "" and name or path
end

function M.shortFileTitle(path)
    if type(path) ~= "string" or path == "" then
        return "Sách đang đọc"
    end
    local name = path:match("([^/\\]+)$") or path
    name = name:gsub("%.[^%.]+$", "")
    name = name:gsub("_+", " ")
    return name
end

-- Safe UTF-8 truncation by Unicode codepoint count (never splits multi-byte Vietnamese chars).
function M.truncateUtf8(str, max_chars)
    if type(str) ~= "string" then
        return ""
    end
    if not max_chars or max_chars <= 0 then
        return ""
    end
    local len = #str
    local count = 0
    local idx = 1
    local cut_end = nil
    while idx <= len do
        local b = str:byte(idx)
        local char_len = 1
        if b >= 240 then
            char_len = 4
        elseif b >= 224 then
            char_len = 3
        elseif b >= 192 then
            char_len = 2
        end
        count = count + 1
        if count == max_chars then
            cut_end = idx + char_len - 1
        elseif count > max_chars then
            return str:sub(1, cut_end) .. "…"
        end
        idx = idx + char_len
    end
    return str
end

function M.pointInRect(pos, rect)
    if not pos or not rect then
        return false
    end
    return pos.x >= rect.x
        and pos.x <= (rect.x + rect.w)
        and pos.y >= rect.y
        and pos.y <= (rect.y + rect.h)
end

function M.isInUnlockZone(pos, sw, sh)
    if not pos or not sw or not sh or sw <= 0 or sh <= 0 then
        return false
    end
    return pos.x <= sw * Config.UNLOCK_ZONE.X_RATIO
        and pos.y <= sh * Config.UNLOCK_ZONE.Y_RATIO
end

function M.ensureDir(dir)
    if not lfs or not dir or dir == "" then
        return false
    end
    local attr = lfs.attributes(dir)
    if attr and attr.mode == "directory" then
        return true
    end
    local ok = pcall(lfs.mkdir, dir)
    if ok then
        attr = lfs.attributes(dir)
        return attr and attr.mode == "directory"
    end
    return false
end

function M.formatBytes(bytes)
    local n = tonumber(bytes) or 0
    if n >= 1024 * 1024 then
        return string.format("%.1f MB", n / (1024 * 1024))
    elseif n >= 1024 then
        return string.format("%.1f KB", n / 1024)
    end
    return string.format("%d B", n)
end

function M.getFreeSpaceMB(dir)
    if dir ~= Config.BOOKS_BE_DIR and dir ~= Config.BOOKS_BOME_DIR then
        return nil
    end
    local ok_pipe, pipe = pcall(io.popen, "df -k '" .. dir .. "' 2>/dev/null")
    if not ok_pipe or not pipe then
        return nil
    end
    local out = pipe:read("*a") or ""
    pcall(pipe.close, pipe)
    local last_avail_kb = nil
    for line in out:gmatch("[^\r\n]+") do
        local avail_str = line:match("%s+%d+%s+%d+%s+(%d+)%s+%d+%%")
        if avail_str then
            last_avail_kb = tonumber(avail_str)
        end
    end
    if last_avail_kb and last_avail_kb >= 0 then
        return math.floor(last_avail_kb / 1024 + 0.5)
    end
    return nil
end

function M.removeDirRecursive(path)
    if not lfs then
        return false
    end
    local attr = lfs.attributes(path)
    if not attr then
        return true
    end
    if attr.mode ~= "directory" then
        return os.remove(path)
    end
    local ok, iter, dir_obj = pcall(lfs.dir, path)
    if ok and iter then
        for entry in iter, dir_obj do
            if entry ~= "." and entry ~= ".." then
                M.removeDirRecursive(path .. "/" .. entry)
            end
        end
    end
    return lfs.rmdir(path)
end

function M.removeBookSidecar(full_path, base_dir)
    if not lfs or type(full_path) ~= "string" or type(base_dir) ~= "string" then
        return
    end
    local sdr_dir = nil
    if DocSettings and DocSettings.getSidecarDir then
        local ok_sd, res = pcall(DocSettings.getSidecarDir, DocSettings, full_path)
        if ok_sd and type(res) == "string" and res ~= "" then
            sdr_dir = res
        end
    end
    if not sdr_dir then
        sdr_dir = full_path:gsub("%.[^%.]+$", "") .. ".sdr"
    end
    sdr_dir = sdr_dir:gsub("/+$", "")
    local clean_base = base_dir:gsub("/+$", "") .. "/"
    local in_base = sdr_dir:sub(1, #clean_base):lower() == clean_base:lower()
    if in_base and M.isSidecarDir(sdr_dir) then
        if lfs.attributes(sdr_dir, "mode") == "directory" then
            pcall(M.removeDirRecursive, sdr_dir)
        end
    end
end

function M.resolveUniqueFileName(dir, name)
    if not lfs or not lfs.attributes(dir .. "/" .. name) then
        return name
    end
    local stem, ext = name:match("^(.*)%.([^%.]+)$")
    if not stem or not ext then
        return name
    end
    for n = 2, 999 do
        local candidate = string.format("%s (%d).%s", stem, n, ext)
        if not lfs.attributes(dir .. "/" .. candidate) then
            return candidate
        end
    end
    return name
end

function M.getStatusBarText(include_light)
    local parts = {}
    if include_light and Device and Device.getPowerDevice then
        local ok_fl, fl_pct = pcall(function()
            local pd = Device:getPowerDevice()
            if pd and pd.frontlightIntensity and pd.fl_max and pd.fl_max > 0 then
                local cur = pd:frontlightIntensity()
                if type(cur) == "number" then
                    return math.floor((cur / pd.fl_max) * 100 + 0.5)
                end
            end
            return nil
        end)
        if ok_fl and fl_pct then
            table.insert(parts, "Đèn " .. tostring(fl_pct) .. "%")
        end
    end

    if Device and Device.getPowerDevice then
        local ok_bat, bat_pct = pcall(function()
            local pd = Device:getPowerDevice()
            if pd and pd.getCapacity then
                return pd:getCapacity()
            end
            return nil
        end)
        if ok_bat and bat_pct then
            table.insert(parts, "Pin " .. tostring(bat_pct) .. "%")
        end
    end

    table.insert(parts, os.date("%H:%M"))
    return table.concat(parts, " · ")
end

function M.isAutoLockEnabled()
    if G_reader_settings and G_reader_settings.nilOrTrue then
        return G_reader_settings:nilOrTrue(Config.SETTING_AUTO_ENABLE)
    end
    return true
end

function M.isQuickMenuEnabled()
    if G_reader_settings and G_reader_settings.nilOrTrue then
        return G_reader_settings:nilOrTrue(Config.SETTING_QUICK_MENU)
    end
    return true
end

return M
