-- LRU RAM cache for scaled book cover thumbnails (Kindle PW4, 512MB RAM)
-- Namespace: kc.data.cover_cache
--
-- Keeps at most Config.COVER_CACHE_MAX (16) pre-scaled thumbnail Blitbuffers in RAM
-- so flipping bookshelf pages is instant without re-decoding 1072x1448 PNGs.

local Config = require("kc.config")
local Blitbuffer = require("ffi/blitbuffer")
local CenterContainer = require("ui/widget/container/centercontainer")
local DocumentRegistry = require("document/documentregistry")
local Font = require("ui/font")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local ImageWidget = require("ui/widget/imagewidget")
local TextBoxWidget = require("ui/widget/textboxwidget")
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")

local ok_ri, RenderImage = pcall(require, "ui/renderimage")
if not ok_ri then
    RenderImage = nil
end

local CoverCache = {}
CoverCache.__index = CoverCache

function CoverCache:new(max_entries)
    local o = {
        max_entries = max_entries or Config.COVER_CACHE_MAX or 16,
        entries = {}, -- key -> Blitbuffer
        order = {},   -- oldest at index 1, newest at #order
    }
    return setmetatable(o, self)
end

function CoverCache:touch(key)
    for i, k in ipairs(self.order) do
        if k == key then
            table.remove(self.order, i)
            break
        end
    end
    table.insert(self.order, key)
end

function CoverCache:put(key, bb)
    if not bb then
        return
    end
    local existing = self.entries[key]
    if existing and existing ~= bb then
        if existing.free then
            pcall(existing.free, existing)
        end
    end
    self.entries[key] = bb
    self:touch(key)
    while #self.order > self.max_entries do
        local oldest_key = table.remove(self.order, 1)
        local oldest_bb = self.entries[oldest_key]
        self.entries[oldest_key] = nil
        if oldest_bb and oldest_bb.free then
            pcall(oldest_bb.free, oldest_bb)
        end
    end
end

function CoverCache:clear()
    for _, bb in pairs(self.entries) do
        if bb and bb.free then
            pcall(bb.free, bb)
        end
    end
    self.entries = {}
    self.order = {}
end

local function scaleDownIfNeeded(bb, max_w, max_h)
    if not bb or not bb.getWidth or not bb.getHeight then
        return bb
    end
    local bw = bb:getWidth()
    local bh = bb:getHeight()
    if not bw or not bh or bw <= 0 or bh <= 0 then
        return bb
    end
    if bw <= max_w and bh <= max_h then
        return bb
    end
    if not RenderImage or not RenderImage.scaleBlitBuffer then
        return bb
    end
    local scale = math.min(max_w / bw, max_h / bh)
    local target_w = math.max(1, math.floor(bw * scale + 0.5))
    local target_h = math.max(1, math.floor(bh * scale + 0.5))
    local ok, scaled = pcall(RenderImage.scaleBlitBuffer, RenderImage, bb, target_w, target_h, true)
    if ok and scaled and scaled ~= bb then
        if bb.free then
            pcall(bb.free, bb)
        end
        return scaled
    end
    return bb
end

local function buildFallbackCover(title, ext, w, h)
    local pad = 12
    local badge_text = (ext and ext ~= "") and ("[" .. ext .. "]") or ""
    return FrameContainer:new{
        width = w,
        height = h,
        background = Blitbuffer.COLOR_WHITE,
        color = Blitbuffer.COLOR_BLACK,
        bordersize = 2,
        padding = pad,
        CenterContainer:new{
            dimen = Geom:new{ w = math.max(16, w - pad * 2 - 4), h = math.max(16, h - pad * 2 - 4) },
            VerticalGroup:new{
                align = "center",
                TextBoxWidget:new{
                    text = title or "Sách",
                    face = Font:getFace("cfont", w >= 200 and 24 or 16),
                    bold = true,
                    width = math.max(24, w - pad * 2 - 12),
                    alignment = "center",
                },
                VerticalSpan:new{ width = 8 },
                TextWidget:new{
                    text = badge_text,
                    face = Font:getFace("cfont", w >= 200 and 18 or 13),
                    max_width = math.max(24, w - pad * 2 - 12),
                },
            },
        },
    }
end

function CoverCache:getCoverWidget(path, title, ext, w, h, mtime)
    local key = string.format("%s|%s|%dx%d", tostring(path), tostring(mtime or 0), w, h)
    local cached_bb = self.entries[key]
    if cached_bb then
        self:touch(key)
        return CenterContainer:new{
            dimen = Geom:new{ w = w, h = h },
            ImageWidget:new{
                image = cached_bb,
                image_disposable = false,
                width = w,
                height = h,
                scale_factor = 0,
                original_in_nightmode = true,
            },
        }
    end

    local cover_bb = nil

    -- 1. Try CoverBrowser BookInfoManager SQLite cache first (fast, pre-scaled)
    pcall(function()
        local BookInfoManager = require("bookinfomanager")
        if BookInfoManager then
            local info = BookInfoManager:getBookInfo(path, true)
            if info and info.cover_bb then
                cover_bb = info.cover_bb
            end
        end
    end)

    -- 2. Fallback: open document directly to extract cover image (instant for ZIP_STORED CBZ!)
    if not cover_bb then
        pcall(function()
            local doc = DocumentRegistry:openDocument(path)
            if doc then
                local ok_cov, bb = pcall(doc.getCoverPageImage, doc)
                if ok_cov and bb then
                    cover_bb = bb
                end
                pcall(doc.close, doc)
            end
        end)
    end

    if cover_bb then
        local final_bb = scaleDownIfNeeded(cover_bb, w, h)
        self:put(key, final_bb)
        return CenterContainer:new{
            dimen = Geom:new{ w = w, h = h },
            ImageWidget:new{
                image = final_bb,
                image_disposable = false,
                width = w,
                height = h,
                scale_factor = 0,
                original_in_nightmode = true,
            },
        }
    end

    return buildFallbackCover(title, ext, w, h)
end

function CoverCache.closeBookInfoDb()
    pcall(function()
        local BookInfoManager = require("bookinfomanager")
        if BookInfoManager and BookInfoManager.closeDbConnection then
            BookInfoManager:closeDbConnection()
        end
    end)
end

return CoverCache
