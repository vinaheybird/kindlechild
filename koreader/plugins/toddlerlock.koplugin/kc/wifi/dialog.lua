-- Full-screen E-Ink dialog for Wi-Fi book receiving (Portrait & Landscape)
-- Namespace: kc.wifi.dialog
--
-- Shows URL, optional QR code, free storage MB, live activity log,
-- and crisp high-contrast buttons ("DỪNG & VỀ TỦ SÁCH" / "DỪNG & TẮT WI-FI").

local Config = require("kc.config")
local Components = require("kc.ui.components")
local Layout = require("kc.ui.layout")
local Utils = require("kc.utils")
local WifiUploadServer = require("kc.wifi.server")

local Blitbuffer = require("ffi/blitbuffer")
local CenterContainer = require("ui/widget/container/centercontainer")
local Device = require("device")
local Event = require("ui/event")
local Font = require("ui/font")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local InfoMessage = require("ui/widget/infomessage")
local InputContainer = require("ui/widget/container/inputcontainer")
local LeftContainer = require("ui/widget/container/leftcontainer")
local Screen = Device.screen
local TextWidget = require("ui/widget/textwidget")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")

local ok_qr, QRWidget = pcall(require, "ui/widget/qrwidget")
if not ok_qr then
    QRWidget = nil
end

local WifiReceiveDialog = InputContainer:extend{
    name = "kc_wifi_receive_dialog",
    covers_fullscreen = true,
    disable_double_tap = true,
    server = nil,
    on_done = nil,
}

function WifiReceiveDialog:init()
    self.sw = Screen:getWidth()
    self.sh = Screen:getHeight()
    self.dimen = Geom:new{ x = 0, y = 0, w = self.sw, h = self.sh }
    self.upload_count = 0
    self.delete_count = 0
    self.logs = {}
    self.has_changes = false
    self.stopped = false
    self.standby_prevented = false
    if UIManager.preventStandby then
        local ok_ps = pcall(UIManager.preventStandby, UIManager)
        if ok_ps then
            self.standby_prevented = true
        end
    end
    self:renderView(false)
end

function WifiReceiveDialog:releaseStandby()
    if self.standby_prevented then
        self.standby_prevented = false
        if UIManager.allowStandby then
            pcall(UIManager.allowStandby, UIManager)
        end
    end
end

function WifiReceiveDialog:recordActivity(kind, target, name, size)
    self.has_changes = true
    local label = Config.WIFI_TARGET_LABELS[target] or target
    local line
    if kind == "upload" then
        self.upload_count = self.upload_count + 1
        line = string.format("+ [%s] %s (%s)", label, name, Utils.formatBytes(size))
    else
        self.delete_count = self.delete_count + 1
        line = string.format("− [%s] Đã xóa %s", label, name)
    end
    table.insert(self.logs, 1, line)
    while #self.logs > 5 do
        table.remove(self.logs)
    end
    self:renderView(true)
end

function WifiReceiveDialog:freeContent()
    if self[1] and self[1].free then
        pcall(self[1].free, self[1])
    end
    self[1] = nil
end

function WifiReceiveDialog:stopAndClose(turn_off_wifi)
    if self.stopped then
        return
    end
    self.stopped = true
    self:releaseStandby()
    if self.server then
        self.server:stop()
    end
    local changed = self.has_changes
    local cb = self.on_done
    UIManager:close(self)
    if turn_off_wifi then
        local ok_nm, NetworkMgr = pcall(require, "ui/network/manager")
        if ok_nm and NetworkMgr and NetworkMgr.turnOffWifi then
            pcall(NetworkMgr.turnOffWifi, NetworkMgr)
        end
    end
    if cb then
        cb(changed)
    end
end

function WifiReceiveDialog:onCloseWidget()
    if not self.stopped then
        self.stopped = true
        if self.server then
            self.server:stop()
        end
    end
    self:releaseStandby()
    self:freeContent()
end

function WifiReceiveDialog:onSuspend()
    self:stopAndClose(true)
    return false
end

function WifiReceiveDialog:onScreenResize()
    self:renderView(true)
    return false
end

function WifiReceiveDialog:renderView(dirty)
    self:freeContent()

    local sw = Screen:getWidth()
    local sh = Screen:getHeight()
    self.sw = sw
    self.sh = sh
    if self.dimen then
        self.dimen.w = sw
        self.dimen.h = sh
    end

    local url = self.server and self.server:getUrl() or ""
    local can_qr = (QRWidget ~= nil and url ~= "")
    local L = Layout.getWifiDialogLayout(sw, sh, can_qr)

    local qr_widget = nil
    if can_qr and L.qr_size > 0 then
        local ok_new, wgt = pcall(function()
            return QRWidget:new{
                text = url,
                width = L.qr_size,
                height = L.qr_size,
            }
        end)
        if ok_new and wgt then
            qr_widget = FrameContainer:new{
                bordersize = 3,
                radius = 16,
                padding = 14,
                background = Blitbuffer.COLOR_WHITE,
                color = Blitbuffer.COLOR_BLACK,
                wgt,
            }
        end
    end

    local free_mb = Utils.getFreeSpaceMB(Config.BOOKS_BE_DIR)
    local log_header = string.format(
        "HOẠT ĐỘNG  ·  Nhận: %d  ·  Xóa: %d",
        self.upload_count,
        self.delete_count
    )
    if type(free_mb) == "number" then
        log_header = log_header .. string.format("  ·  Trống: %d MB", free_mb)
    end

    local log_children = {
        align = "left",
        TextWidget:new{
            text = log_header,
            face = Font:getFace("cfont", L.is_landscape and 18 or 19),
            bold = true,
            max_width = L.log_w - 48,
        },
        VerticalSpan:new{ width = 12 },
    }
    if #self.logs == 0 then
        table.insert(log_children, TextWidget:new{
            text = "Đang chờ kết nối từ trình duyệt...",
            face = Font:getFace("cfont", 19),
            fgcolor = Blitbuffer.COLOR_DARK_GRAY or Blitbuffer.COLOR_BLACK,
            max_width = L.log_w - 48,
        })
        table.insert(log_children, VerticalSpan:new{ width = 8 })
        table.insert(log_children, TextWidget:new{
            text = "Tự chọn tab Sách của Bé hoặc Sách Bố Mẹ trên web.",
            face = Font:getFace("cfont", 18),
            fgcolor = Blitbuffer.COLOR_DARK_GRAY or Blitbuffer.COLOR_BLACK,
            max_width = L.log_w - 48,
        })
    else
        for _, line in ipairs(self.logs) do
            table.insert(log_children, TextWidget:new{
                text = line,
                face = Font:getFace("cfont", 18),
                max_width = L.log_w - 48,
            })
            table.insert(log_children, VerticalSpan:new{ width = 8 })
        end
    end

    local log_panel = FrameContainer:new{
        width = L.log_w,
        height = L.log_h,
        bordersize = 2,
        radius = 16,
        padding = 20,
        background = Blitbuffer.COLOR_WHITE,
        color = Blitbuffer.COLOR_BLACK,
        LeftContainer:new{
            dimen = Geom:new{ w = L.log_w - 44, h = L.log_h - 44 },
            VerticalGroup:new(log_children),
        },
    }

    local url_box = FrameContainer:new{
        width = L.cw,
        height = L.url_box_h,
        bordersize = 4,
        radius = 18,
        padding = 0,
        background = Blitbuffer.COLOR_WHITE,
        color = Blitbuffer.COLOR_BLACK,
        CenterContainer:new{
            dimen = Geom:new{ w = L.cw - 8, h = L.url_box_h - 8 },
            TextWidget:new{
                text = url,
                face = Font:getFace("cfont", L.is_landscape and 32 or 36),
                bold = true,
                max_width = L.cw - 48,
            },
        },
    }

    local buttons = HorizontalGroup:new{
        Components.makeActionButton{
            text = "DỪNG & VỀ TỦ SÁCH",
            width = L.btn_w,
            height = L.btn_h,
            bordersize = 3,
            radius = 16,
            font_size = 21,
            callback = function()
                self:stopAndClose(false)
            end,
        },
        HorizontalSpan:new{ width = L.btn_gap },
        Components.makeActionButton{
            text = "DỪNG & TẮT WI-FI",
            width = L.btn_w,
            height = L.btn_h,
            bordersize = 3,
            radius = 16,
            inverted = true,
            font_size = 21,
            callback = function()
                self:stopAndClose(true)
            end,
        },
    }

    local body_items = {
        align = "center",
        VerticalSpan:new{ width = L.top_pad },
        CenterContainer:new{
            dimen = Geom:new{ w = L.cw, h = L.title_h },
            TextWidget:new{
                text = "NHẬN SÁCH QUA WI-FI",
                face = Font:getFace("cfont", L.is_landscape and 28 or 32),
                bold = true,
                max_width = L.cw,
            },
        },
        CenterContainer:new{
            dimen = Geom:new{ w = L.cw, h = L.subtitle_h },
            TextWidget:new{
                text = "Mở trình duyệt trên máy tính hoặc điện thoại cùng Wi-Fi:",
                face = Font:getFace("cfont", 19),
                max_width = L.cw,
            },
        },
        VerticalSpan:new{ width = L.gap1 },
        url_box,
        VerticalSpan:new{ width = L.gap2 },
    }

    if L.is_landscape then
        if qr_widget then
            local left_col = CenterContainer:new{
                dimen = Geom:new{ w = L.left_col_w, h = L.middle_h },
                VerticalGroup:new{
                    align = "center",
                    qr_widget,
                    VerticalSpan:new{ width = 10 },
                    TextWidget:new{
                        text = "Quét mã QR để mở nhanh",
                        face = Font:getFace("cfont", 16),
                        max_width = L.left_col_w,
                    },
                },
            }
            table.insert(body_items, HorizontalGroup:new{
                left_col,
                HorizontalSpan:new{ width = L.col_gap },
                log_panel,
            })
        else
            table.insert(body_items, log_panel)
        end
    else
        if qr_widget then
            table.insert(body_items, qr_widget)
            table.insert(body_items, VerticalSpan:new{ width = L.qr_caption_gap })
            table.insert(body_items, CenterContainer:new{
                dimen = Geom:new{ w = L.cw, h = L.qr_caption_h },
                TextWidget:new{
                    text = "Quét mã QR bằng điện thoại để mở nhanh",
                    face = Font:getFace("cfont", 18),
                },
            })
            table.insert(body_items, VerticalSpan:new{ width = 22 })
        end
        table.insert(body_items, log_panel)
    end

    table.insert(body_items, VerticalSpan:new{ width = L.gap3 })
    table.insert(body_items, buttons)
    table.insert(body_items, VerticalSpan:new{ width = L.bottom_pad })

    self[1] = FrameContainer:new{
        width = sw,
        height = sh,
        bordersize = 0,
        padding = 0,
        margin = 0,
        background = Blitbuffer.COLOR_WHITE,
        CenterContainer:new{
            dimen = Geom:new{ w = sw, h = sh },
            VerticalGroup:new(body_items),
        },
    }

    if dirty then
        UIManager:setDirty(self, "ui")
    end
end

local M = {}

M.WifiReceiveDialog = WifiReceiveDialog

function M.openWifiReceiver(on_done, on_dialog_created)
    local function startServer()
        local dialog
        local server = WifiUploadServer:new{
            on_activity = function(kind, target, name, size)
                if dialog then
                    dialog:recordActivity(kind, target, name, size)
                end
            end,
            on_keep_alive = function()
                pcall(UIManager.broadcastEvent, UIManager, Event:new("InputEvent"))
            end,
        }
        local ok, err = server:start()
        if not ok then
            UIManager:show(InfoMessage:new{
                text = err or "Không khởi động được máy chủ nhận sách Wi-Fi.",
                timeout = 3.5,
            })
            if on_done then
                on_done(false)
            end
            return
        end
        dialog = WifiReceiveDialog:new{
            server = server,
            on_done = on_done,
        }
        if on_dialog_created then
            on_dialog_created(dialog)
        end
        UIManager:show(dialog)
    end

    local ok_nm, NetworkMgr = pcall(require, "ui/network/manager")
    if ok_nm and NetworkMgr then
        if NetworkMgr.isConnected and NetworkMgr:isConnected() then
            startServer()
        elseif NetworkMgr.runWhenConnected then
            NetworkMgr:runWhenConnected(function()
                UIManager:nextTick(startServer)
            end)
        else
            startServer()
        end
    else
        startServer()
    end
end

return M
