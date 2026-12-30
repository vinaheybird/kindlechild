-- Non-blocking HTTP book-upload server (LuaSocket + UIManager:scheduleIn)
-- Namespace: kc.wifi.server
--
-- Features:
--   - Chunked resumable upload (/api/upload/init|status|chunk|finish|abort)
--   - Streams uploaded books directly to Books_Be or Books_BoMe in 32KB chunks
--   - Monotonic clock timeouts, periodic flush & incremental GC, free-space check
--   - Opens/closes Kindle iptables rules cleanly on start/stop
--   - Deletes companion .sdr sidecar directories when removing books
--   - Auto-renames duplicate uploads unless overwrite=1 is requested

local Config = require("kc.config")
local Utils = require("kc.utils")
local WebUI = require("kc.wifi.web_ui")
local Device = require("device")
local UIManager = require("ui/uimanager")
local lfs = require("libs/libkoreader-lfs")
local logger = require("logger")

local ok_time, time = pcall(require, "ui/time")
if not ok_time then
    time = nil
end

local ok_sock_top, socket_top = pcall(require, "socket")
if not ok_sock_top then
    socket_top = nil
end

local HTTP_STATUS_TEXT = {
    [200] = "OK",
    [204] = "No Content",
    [400] = "Bad Request",
    [404] = "Not Found",
    [405] = "Method Not Allowed",
    [409] = "Conflict",
    [413] = "Payload Too Large",
    [500] = "Internal Server Error",
    [507] = "Insufficient Storage",
}

local function getMonotonicSec()
    if time and time.now and time.to_number then
        local ok, sec = pcall(function()
            return time.to_number(time.now())
        end)
        if ok and type(sec) == "number" then
            return sec
        end
    end
    if socket_top and socket_top.gettime then
        local ok, sec = pcall(socket_top.gettime)
        if ok and type(sec) == "number" then
            return sec
        end
    end
    return os.time()
end

local function hasEnoughFreeSpace(dir, size_bytes)
    local free_mb = Utils.getFreeSpaceMB(dir)
    if type(free_mb) ~= "number" then
        return true, nil
    end
    local required_mb = (size_bytes / (1024 * 1024)) + Config.WIFI_MIN_FREE_MB
    return free_mb >= required_mb, free_mb
end

local function sweepTempFiles()
    local suffix = Config.WIFI_TEMP_SUFFIX
    if type(suffix) ~= "string" or suffix == "" then
        return
    end
    local slen = #suffix
    for _, dir in pairs(Config.WIFI_TARGET_DIRS) do
        local ok, iter, dir_obj = pcall(lfs.dir, dir)
        if ok and iter then
            for entry in iter, dir_obj do
                if #entry > slen and entry:sub(-slen) == suffix then
                    local full = dir .. "/" .. entry
                    local attr = lfs.attributes(full)
                    if attr and attr.mode == "file" then
                        pcall(os.remove, full)
                    end
                end
            end
        end
    end
end

local function urlDecode(str)
    if type(str) ~= "string" then
        return ""
    end
    local s = str:gsub("+", " ")
    s = s:gsub("%%(%x%x)", function(hex)
        return string.char(tonumber(hex, 16))
    end)
    return s
end

local function parseQueryString(qs)
    local params = {}
    if type(qs) ~= "string" or qs == "" then
        return params
    end
    for pair in qs:gmatch("[^&]+") do
        local k, v = pair:match("^([^=]+)=(.*)$")
        if k then
            params[urlDecode(k)] = urlDecode(v)
        else
            params[urlDecode(pair)] = ""
        end
    end
    return params
end

local function jsonEscape(str)
    if str == nil then
        return ""
    end
    local s = tostring(str)
    s = s:gsub("\\", "\\\\")
    s = s:gsub('"', '\\"')
    s = s:gsub("\b", "\\b")
    s = s:gsub("\f", "\\f")
    s = s:gsub("\n", "\\n")
    s = s:gsub("\r", "\\r")
    s = s:gsub("\t", "\\t")
    s = s:gsub("[%z\1-\31]", function(c)
        return string.format("\\u%04x", string.byte(c))
    end)
    return s
end

local function sanitizeFileName(raw_name)
    if type(raw_name) ~= "string" then
        return nil, "Thiếu tên file."
    end
    local name = raw_name:gsub("[%z\1-\31\127]", "")
    name = name:gsub(".*[/\\]", "")
    name = name:gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" or name == "." or name == ".." then
        return nil, "Tên file không hợp lệ."
    end
    if name:find("..", 1, true) then
        return nil, "Tên file không được chứa '..'."
    end
    local ext = Utils.getFileExt(name)
    if not Config.SUPPORTED_EXTS[ext] then
        return nil, "Định dạng file không được hỗ trợ (." .. ext .. ")."
    end
    return name, nil
end

local function isValidLanIPv4(ip)
    if type(ip) ~= "string" then
        return false
    end
    local a, b, c, d = ip:match("^(%d+)%.(%d+)%.(%d+)%.(%d+)$")
    if not a then
        return false
    end
    a, b, c, d = tonumber(a), tonumber(b), tonumber(c), tonumber(d)
    if a > 255 or b > 255 or c > 255 or d > 255 then
        return false
    end
    if a == 127 or a == 0 or a == 255 then
        return false
    end
    return true
end

local function detectLocalIp()
    local ok_sock, socket = pcall(require, "socket")
    if ok_sock and socket and socket.udp then
        local targets = { "1.1.1.1", "192.168.1.1", "10.0.0.1" }
        for _, host in ipairs(targets) do
            local ok, ip = pcall(function()
                local udp = socket.udp()
                if not udp then
                    return nil
                end
                udp:setpeername(host, 80)
                local local_ip = udp:getsockname()
                udp:close()
                return local_ip
            end)
            if ok and isValidLanIPv4(ip) then
                return ip
            end
        end
    end

    if Device.retrieveNetworkInfo then
        local ok, info = pcall(Device.retrieveNetworkInfo, Device)
        if ok and type(info) == "string" then
            for ip in info:gmatch("(%d+%.%d+%.%d+%.%d+)") do
                if isValidLanIPv4(ip) then
                    return ip
                end
            end
        end
    end

    local ok_pipe, pipe = pcall(io.popen, "ip -4 addr show wlan0 2>/dev/null || ifconfig wlan0 2>/dev/null")
    if ok_pipe and pipe then
        local out = pipe:read("*a") or ""
        pipe:close()
        for ip in out:gmatch("(%d+%.%d+%.%d+%.%d+)") do
            if isValidLanIPv4(ip) then
                return ip
            end
        end
    end

    return nil
end

local function listFolderBooks(target)
    local dir = Config.WIFI_TARGET_DIRS[target]
    if not dir then
        return nil, "Thư mục đích không hợp lệ."
    end
    Utils.ensureDir(dir)
    local files = {}
    local ok, iter, dir_obj = pcall(lfs.dir, dir)
    if ok and iter then
        for entry in iter, dir_obj do
            if entry ~= "." and entry ~= ".." and entry:sub(1, 1) ~= "." then
                local ext = Utils.getFileExt(entry)
                if Config.SUPPORTED_EXTS[ext] then
                    local full = dir .. "/" .. entry
                    local attr = lfs.attributes(full)
                    if attr and attr.mode == "file" then
                        table.insert(files, {
                            name = entry,
                            size = attr.size or 0,
                            ext = ext:upper(),
                            mtime = attr.modification or 0,
                        })
                    end
                end
            end
        end
    end
    table.sort(files, function(a, b)
        return a.name:lower() < b.name:lower()
    end)
    return files, nil
end

local function buildHttpResponse(status, content_type, body, extra_headers)
    local text = HTTP_STATUS_TEXT[status] or "OK"
    local payload = body or ""
    local lines = {
        string.format("HTTP/1.1 %d %s", status, text),
        "Connection: close",
        "Cache-Control: no-store",
    }
    if status ~= 204 then
        table.insert(lines, "Content-Type: " .. (content_type or "text/plain; charset=utf-8"))
        table.insert(lines, "Content-Length: " .. tostring(#payload))
    end
    if extra_headers then
        for _, h in ipairs(extra_headers) do
            table.insert(lines, h)
        end
    end
    table.insert(lines, "")
    table.insert(lines, "")
    return table.concat(lines, "\r\n") .. payload
end

local function buildJsonResponse(status, raw_json)
    return buildHttpResponse(status, "application/json; charset=utf-8", raw_json)
end

local function buildJsonError(status, message)
    return buildJsonResponse(status, string.format('{"ok":false,"error":"%s"}', jsonEscape(message)))
end

local WifiUploadServer = {}
WifiUploadServer.__index = WifiUploadServer

function WifiUploadServer:new(opts)
    opts = opts or {}
    local o = {
        running = false,
        port = nil,
        ip = nil,
        server = nil,
        clients = {},
        sessions = {},
        finished_sessions = {},
        next_session_seq = 0,
        last_session_gc = 0,
        last_keep_alive = 0,
        _in_tick = false,
        on_activity = opts.on_activity,
        on_keep_alive = opts.on_keep_alive,
        firewall_opened = false,
        tick_fn = nil,
    }
    return setmetatable(o, self)
end

function WifiUploadServer:openFirewall(port)
    if not Device:isKindle() or not port then
        return
    end
    local p = tostring(port)
    os.execute(string.format(
        "iptables -I INPUT -p tcp --dport %s -m conntrack --ctstate NEW,ESTABLISHED -j ACCEPT 2>/dev/null || iptables -I INPUT -p tcp --dport %s -j ACCEPT 2>/dev/null",
        p, p
    ))
    os.execute(string.format(
        "iptables -I OUTPUT -p tcp --sport %s -m conntrack --ctstate ESTABLISHED -j ACCEPT 2>/dev/null || iptables -I OUTPUT -p tcp --sport %s -j ACCEPT 2>/dev/null",
        p, p
    ))
    self.firewall_opened = true
end

function WifiUploadServer:closeFirewall(port)
    if not Device:isKindle() or not port or not self.firewall_opened then
        return
    end
    local p = tostring(port)
    os.execute(string.format(
        "iptables -D INPUT -p tcp --dport %s -m conntrack --ctstate NEW,ESTABLISHED -j ACCEPT 2>/dev/null || iptables -D INPUT -p tcp --dport %s -j ACCEPT 2>/dev/null",
        p, p
    ))
    os.execute(string.format(
        "iptables -D OUTPUT -p tcp --sport %s -m conntrack --ctstate ESTABLISHED -j ACCEPT 2>/dev/null || iptables -D OUTPUT -p tcp --sport %s -j ACCEPT 2>/dev/null",
        p, p
    ))
    self.firewall_opened = false
end

function WifiUploadServer:start()
    if self.running then
        return true, nil
    end

    local ok_sock, socket = pcall(require, "socket")
    if not ok_sock or not socket or not socket.tcp then
        return false, "Không nạp được thư viện mạng LuaSocket."
    end

    local ip = detectLocalIp()
    if not ip then
        return false, "Không tìm thấy địa chỉ IP Wi-Fi.\nHãy kiểm tra Kindle đã kết nối Wi-Fi chưa."
    end

    local bound_sock = nil
    local bound_port = nil
    for _, port in ipairs(Config.WIFI_PORTS) do
        local srv = socket.tcp()
        if srv then
            srv:setoption("reuseaddr", true)
            local ok_bind = srv:bind("*", port)
            if ok_bind then
                local ok_listen = srv:listen(8)
                if ok_listen then
                    srv:settimeout(0)
                    bound_sock = srv
                    bound_port = port
                    break
                end
            end
            pcall(srv.close, srv)
        end
    end

    if not bound_sock then
        return false, "Không mở được cổng mạng (8080–8085 đều đang bận)."
    end

    Utils.ensureDir(Config.BOOKS_BE_DIR)
    Utils.ensureDir(Config.BOOKS_BOME_DIR)
    sweepTempFiles()

    local now = getMonotonicSec()
    self.server = bound_sock
    self.port = bound_port
    self.ip = ip
    self.running = true
    self.clients = {}
    self.sessions = {}
    self.finished_sessions = {}
    self.last_session_gc = now
    self.last_keep_alive = now
    self._in_tick = false
    self:openFirewall(bound_port)

    self.tick_fn = function()
        self:tick()
    end
    UIManager:scheduleIn(Config.WIFI_IDLE_POLL_INTERVAL, self.tick_fn)
    logger.info("KindleChild Wi-Fi server started at http://" .. ip .. ":" .. tostring(bound_port))
    return true, nil
end

function WifiUploadServer:getUrl()
    if self.ip and self.port then
        return "http://" .. self.ip .. ":" .. tostring(self.port)
    end
    return ""
end

function WifiUploadServer:cleanupClient(client)
    if client.file then
        pcall(client.file.close, client.file)
        client.file = nil
    end
    if client.session then
        -- Temp file belongs to the resumable session so retries can resume cleanly.
        if client.session.active_client == client then
            client.session.active_client = nil
        end
        client.session = nil
    elseif client.tmp_path and not client.committed then
        pcall(os.remove, client.tmp_path)
    end
    client.tmp_path = nil
    if client.sock then
        pcall(client.sock.close, client.sock)
        client.sock = nil
    end
end

function WifiUploadServer:abortClient(client)
    if not client then
        return
    end
    client.aborted = true
    self:cleanupClient(client)
    if not self._in_tick then
        for i = #self.clients, 1, -1 do
            if self.clients[i] == client then
                table.remove(self.clients, i)
                break
            end
        end
    end
end

function WifiUploadServer:cleanupSession(session_id, delete_tmp)
    local session = self.sessions and self.sessions[session_id]
    if not session then
        return
    end
    if session.active_client then
        self:abortClient(session.active_client)
        session.active_client = nil
    end
    if delete_tmp and session.tmp_path then
        pcall(os.remove, session.tmp_path)
    end
    self.sessions[session_id] = nil
end

function WifiUploadServer:expireSessions(now)
    local ts = now or getMonotonicSec()
    local expired = {}
    for id, s in pairs(self.sessions) do
        if ts < (s.last_active or ts) then
            s.last_active = ts
        elseif not s.active_client and (ts - (s.last_active or ts)) > Config.WIFI_SESSION_TIMEOUT then
            table.insert(expired, id)
        end
    end
    for _, id in ipairs(expired) do
        self:cleanupSession(id, true)
    end
    local expired_fin = {}
    for id, fin in pairs(self.finished_sessions) do
        if ts < (fin.at or ts) then
            fin.at = ts
        elseif (ts - (fin.at or ts)) > 60 then
            table.insert(expired_fin, id)
        end
    end
    for _, id in ipairs(expired_fin) do
        self.finished_sessions[id] = nil
    end
    self.last_session_gc = ts
end

function WifiUploadServer:stop()
    if not self.running and not self.server and not self.firewall_opened then
        return
    end
    self.running = false
    if self.tick_fn then
        UIManager:unschedule(self.tick_fn)
        self.tick_fn = nil
    end
    local ids = {}
    for id in pairs(self.sessions or {}) do
        table.insert(ids, id)
    end
    for _, id in ipairs(ids) do
        self:cleanupSession(id, true)
    end
    self.sessions = {}
    self.finished_sessions = {}
    for i = #self.clients, 1, -1 do
        self:cleanupClient(self.clients[i])
        table.remove(self.clients, i)
    end
    if self.server then
        pcall(self.server.close, self.server)
        self.server = nil
    end
    if self.port then
        self:closeFirewall(self.port)
    end
    logger.info("KindleChild Wi-Fi server stopped")
end

function WifiUploadServer:queueResponse(client, raw_response)
    client.resp_buf = raw_response
    client.resp_pos = 1
    client.state = "sending"
    client.last_active = getMonotonicSec()
end

function WifiUploadServer:handleRequestHeaders(client)
    local method = client.method or ""
    local path = client.path or "/"
    local params = client.params or {}

    if path == "/favicon.ico" and method == "GET" then
        self:queueResponse(client, buildHttpResponse(204, nil, ""))
        return
    end

    if path == "/" and method == "GET" then
        self:queueResponse(client, buildHttpResponse(200, "text/html; charset=utf-8", WebUI.HTML))
        return
    end

    if path == "/api/list" then
        if method ~= "GET" then
            self:queueResponse(client, buildJsonError(405, "Chỉ hỗ trợ GET."))
            return
        end
        local target = params.target
        if not Config.WIFI_TARGET_DIRS[target] then
            self:queueResponse(client, buildJsonError(400, "Tham số target phải là 'be' hoặc 'bome'."))
            return
        end
        local files, err = listFolderBooks(target)
        if not files then
            self:queueResponse(client, buildJsonError(500, err or "Không đọc được thư mục."))
            return
        end
        local items = {}
        for _, f in ipairs(files) do
            table.insert(items, string.format(
                '{"name":"%s","size":%d,"ext":"%s"}',
                jsonEscape(f.name), f.size, jsonEscape(f.ext)
            ))
        end
        local free_mb = Utils.getFreeSpaceMB(Config.WIFI_TARGET_DIRS[target])
        local free_json = (type(free_mb) == "number") and tostring(free_mb) or "null"
        local raw = string.format(
            '{"ok":true,"target":"%s","dir":"%s","free_mb":%s,"files":[%s]}',
            jsonEscape(target), jsonEscape(Config.WIFI_TARGET_DIRS[target]), free_json, table.concat(items, ",")
        )
        self:queueResponse(client, buildJsonResponse(200, raw))
        return
    end

    if path == "/api/delete" then
        if method ~= "POST" then
            self:queueResponse(client, buildJsonError(405, "Chỉ hỗ trợ POST."))
            return
        end
        local target = params.target
        local dir = Config.WIFI_TARGET_DIRS[target]
        if not dir then
            self:queueResponse(client, buildJsonError(400, "Tham số target phải là 'be' hoặc 'bome'."))
            return
        end
        local name, err = sanitizeFileName(params.name)
        if not name then
            self:queueResponse(client, buildJsonError(400, err))
            return
        end
        local full_path = dir .. "/" .. name
        local attr = lfs.attributes(full_path)
        if not attr or attr.mode ~= "file" then
            self:queueResponse(client, buildJsonError(404, "Không tìm thấy file."))
            return
        end
        local ok_rm, rm_err = os.remove(full_path)
        if not ok_rm then
            self:queueResponse(client, buildJsonError(500, "Không xóa được file: " .. tostring(rm_err)))
            return
        end
        Utils.removeBookSidecar(full_path, dir)
        if self.on_activity then
            self.on_activity("delete", target, name)
        end
        self:queueResponse(client, buildJsonResponse(200, string.format(
            '{"ok":true,"target":"%s","name":"%s"}',
            jsonEscape(target), jsonEscape(name)
        )))
        return
    end

    if path == "/api/upload/init" then
        if method ~= "POST" then
            self:queueResponse(client, buildJsonError(405, "Chỉ hỗ trợ POST."))
            return
        end
        local target = params.target
        local dir = Config.WIFI_TARGET_DIRS[target]
        if not dir then
            self:queueResponse(client, buildJsonError(400, "Tham số target phải là 'be' hoặc 'bome'."))
            return
        end
        local name, err = sanitizeFileName(params.name)
        if not name then
            self:queueResponse(client, buildJsonError(400, err))
            return
        end
        local size = tonumber(params.size)
        if not size or size < 0 or size ~= math.floor(size) then
            self:queueResponse(client, buildJsonError(400, "Thiếu hoặc sai tham số size."))
            return
        end
        if size > Config.WIFI_MAX_UPLOAD_BYTES then
            self:queueResponse(client, buildJsonError(413, "File quá lớn (giới hạn 1 GB)."))
            return
        end
        local ok_space, free_mb = hasEnoughFreeSpace(dir, size)
        if not ok_space then
            local need_mb = math.ceil((size / (1024 * 1024)) + Config.WIFI_MIN_FREE_MB)
            self:queueResponse(client, buildJsonError(507, string.format(
                "Bộ nhớ Kindle không đủ (cần ~%d MB, còn trống %d MB).",
                need_mb, free_mb or 0
            )))
            return
        end
        if not Utils.ensureDir(dir) then
            self:queueResponse(client, buildJsonError(500, "Không tạo được thư mục đích trên Kindle."))
            return
        end

        local overwrite = (params.overwrite == "1" or params.overwrite == "true")
        if not overwrite then
            name = Utils.resolveUniqueFileName(dir, name)
        end

        local now = getMonotonicSec()
        self:expireSessions(now)

        if size == 0 then
            local final_path = dir .. "/" .. name
            local tmp_path = final_path .. Config.WIFI_TEMP_SUFFIX
            local f, f_err = io.open(tmp_path, "wb")
            if not f then
                self:queueResponse(client, buildJsonError(500, "Không mở được file để ghi: " .. tostring(f_err)))
                return
            end
            f:close()
            local ok_rename = os.rename(tmp_path, final_path)
            if not ok_rename then
                pcall(os.remove, final_path)
                local ok_retry, err_retry = os.rename(tmp_path, final_path)
                if not ok_retry then
                    pcall(os.remove, tmp_path)
                    self:queueResponse(client, buildJsonError(500, "Không lưu được file: " .. tostring(err_retry)))
                    return
                end
            end
            if self.on_activity then
                self.on_activity("upload", target, name, 0)
            end
            self:queueResponse(client, buildJsonResponse(200, string.format(
                '{"ok":true,"done":true,"target":"%s","name":"%s","size":0}',
                jsonEscape(target), jsonEscape(name)
            )))
            return
        end

        self.next_session_seq = (self.next_session_seq or 0) + 1
        local session_id = string.format("%x_%d", os.time(), self.next_session_seq)
        local tmp_path = dir .. "/.kc_up_" .. session_id .. Config.WIFI_TEMP_SUFFIX
        local f, f_err = io.open(tmp_path, "wb")
        if not f then
            self:queueResponse(client, buildJsonError(500, "Không tạo được file tạm trên Kindle: " .. tostring(f_err)))
            return
        end
        f:close()

        self.sessions[session_id] = {
            id = session_id,
            target = target,
            dir = dir,
            file_name = name,
            final_path = dir .. "/" .. name,
            tmp_path = tmp_path,
            overwrite = overwrite,
            total_size = size,
            received_bytes = 0,
            last_active = now,
            active_client = nil,
        }
        self:queueResponse(client, buildJsonResponse(200, string.format(
            '{"ok":true,"id":"%s","target":"%s","name":"%s","chunk_size":%d,"received":0}',
            jsonEscape(session_id), jsonEscape(target), jsonEscape(name), Config.WIFI_UPLOAD_CHUNK_BYTES
        )))
        return
    end

    if path == "/api/upload/status" then
        if method ~= "GET" then
            self:queueResponse(client, buildJsonError(405, "Chỉ hỗ trợ GET."))
            return
        end
        local id = params.id or ""
        local session = self.sessions[id]
        if not session then
            local fin = self.finished_sessions[id]
            if fin then
                self:queueResponse(client, buildJsonResponse(200, string.format(
                    '{"ok":true,"done":true,"id":"%s","target":"%s","name":"%s","received":%d,"total":%d,"size":%d}',
                    jsonEscape(id), jsonEscape(fin.target), jsonEscape(fin.name), fin.size, fin.size, fin.size
                )))
                return
            end
            self:queueResponse(client, buildJsonError(404, "Không tìm thấy phiên gửi."))
            return
        end
        session.last_active = getMonotonicSec()
        self:queueResponse(client, buildJsonResponse(200, string.format(
            '{"ok":true,"id":"%s","received":%d,"total":%d,"name":"%s"}',
            jsonEscape(id), session.received_bytes, session.total_size, jsonEscape(session.file_name)
        )))
        return
    end

    if path == "/api/upload/chunk" then
        if method ~= "POST" then
            self:queueResponse(client, buildJsonError(405, "Chỉ hỗ trợ POST."))
            return
        end
        local id = params.id or ""
        local session = self.sessions[id]
        if not session then
            self:queueResponse(client, buildJsonError(404, "Không tìm thấy phiên gửi."))
            return
        end
        local offset = tonumber(params.offset)
        if not offset or offset < 0 or offset ~= math.floor(offset) then
            self:queueResponse(client, buildJsonError(400, "Thiếu hoặc sai tham số offset."))
            return
        end
        local cl_header = client.headers["content-length"]
        local content_length = tonumber(cl_header)
        if not content_length or content_length <= 0 or content_length ~= math.floor(content_length) then
            self:queueResponse(client, buildJsonError(400, "Thiếu hoặc sai Content-Length."))
            return
        end
        if content_length > Config.WIFI_MAX_HTTP_CHUNK_BYTES then
            self:queueResponse(client, buildJsonError(413, "Mảnh dữ liệu quá lớn."))
            return
        end
        if offset + content_length > session.total_size then
            self:queueResponse(client, buildJsonError(400, "Dữ liệu vượt quá kích thước file đã khai báo."))
            return
        end

        -- Take over from any stale half-open socket on the same resumable session.
        if session.active_client and session.active_client ~= client then
            self:abortClient(session.active_client)
        end

        if offset ~= session.received_bytes then
            session.last_active = getMonotonicSec()
            self:queueResponse(client, buildJsonResponse(409, string.format(
                '{"ok":false,"error":"Lệch vị trí dữ liệu.","received":%d}',
                session.received_bytes
            )))
            return
        end

        local f, f_err = io.open(session.tmp_path, "r+b")
        if not f then
            self:queueResponse(client, buildJsonError(500, "Không mở được file tạm để ghi tiếp: " .. tostring(f_err)))
            return
        end
        local pos, seek_err = f:seek("set", offset)
        if not pos then
            pcall(f.close, f)
            self:queueResponse(client, buildJsonError(500, "Không định vị được vị trí ghi file: " .. tostring(seek_err)))
            return
        end

        local now = getMonotonicSec()
        client.is_chunk = true
        client.session = session
        client.chunk_offset = offset
        client.file = f
        client.expected_bytes = content_length
        client.received_bytes = 0
        client.unflushed_bytes = 0
        session.active_client = client
        session.last_active = now

        local expect = client.headers["expect"]
        if expect and expect:lower():find("100%-continue") then
            pcall(client.sock.send, client.sock, "HTTP/1.1 100 Continue\r\n\r\n")
        end

        client.state = "uploading"
        client.last_active = now
        return
    end

    if path == "/api/upload/finish" then
        if method ~= "POST" then
            self:queueResponse(client, buildJsonError(405, "Chỉ hỗ trợ POST."))
            return
        end
        local id = params.id or ""
        local fin = self.finished_sessions[id]
        if fin then
            self:queueResponse(client, buildJsonResponse(200, fin.json))
            return
        end
        local session = self.sessions[id]
        if not session then
            self:queueResponse(client, buildJsonError(404, "Không tìm thấy phiên gửi."))
            return
        end
        if session.active_client then
            if session.received_bytes < session.total_size then
                self:queueResponse(client, buildJsonResponse(409, string.format(
                    '{"ok":false,"error":"Đang nhận dữ liệu.","received":%d}',
                    session.received_bytes
                )))
                return
            end
            self:abortClient(session.active_client)
        end
        if session.received_bytes ~= session.total_size then
            self:queueResponse(client, buildJsonError(400, string.format(
                "File chưa đầy đủ (%d/%d bytes).",
                session.received_bytes, session.total_size
            )))
            return
        end
        local attr = lfs.attributes(session.tmp_path)
        if not attr or attr.size ~= session.total_size then
            self:queueResponse(client, buildJsonError(500, "Kích thước file tạm không khớp."))
            return
        end

        local final_name = session.file_name
        if not session.overwrite then
            final_name = Utils.resolveUniqueFileName(session.dir, final_name)
        end
        local final_path = session.dir .. "/" .. final_name

        local ok_rename = os.rename(session.tmp_path, final_path)
        if not ok_rename then
            pcall(os.remove, final_path)
            local ok_retry, err_retry = os.rename(session.tmp_path, final_path)
            if not ok_retry then
                pcall(os.remove, session.tmp_path)
                self.sessions[id] = nil
                self:queueResponse(client, buildJsonError(500, "Không lưu được file: " .. tostring(err_retry)))
                return
            end
        end

        local now = getMonotonicSec()
        local resp_json = string.format(
            '{"ok":true,"target":"%s","name":"%s","size":%d}',
            jsonEscape(session.target), jsonEscape(final_name), session.total_size
        )
        self.sessions[id] = nil
        self.finished_sessions[id] = {
            json = resp_json,
            at = now,
            target = session.target,
            name = final_name,
            size = session.total_size,
        }
        if self.on_activity then
            self.on_activity("upload", session.target, final_name, session.total_size)
        end
        self:queueResponse(client, buildJsonResponse(200, resp_json))
        return
    end

    if path == "/api/upload/abort" then
        if method ~= "POST" then
            self:queueResponse(client, buildJsonError(405, "Chỉ hỗ trợ POST."))
            return
        end
        local id = params.id or ""
        if self.sessions[id] then
            self:cleanupSession(id, true)
        end
        self:queueResponse(client, buildJsonResponse(200, '{"ok":true}'))
        return
    end

    if path == "/api/upload" then
        if method ~= "POST" then
            self:queueResponse(client, buildJsonError(405, "Chỉ hỗ trợ POST."))
            return
        end
        local target = params.target
        local dir = Config.WIFI_TARGET_DIRS[target]
        if not dir then
            self:queueResponse(client, buildJsonError(400, "Tham số target phải là 'be' hoặc 'bome'."))
            return
        end
        local name, err = sanitizeFileName(params.name)
        if not name then
            self:queueResponse(client, buildJsonError(400, err))
            return
        end
        local cl_header = client.headers["content-length"]
        local content_length = tonumber(cl_header)
        if not content_length or content_length < 0 or content_length ~= math.floor(content_length) then
            self:queueResponse(client, buildJsonError(400, "Thiếu hoặc sai Content-Length."))
            return
        end
        if content_length > Config.WIFI_MAX_UPLOAD_BYTES then
            self:queueResponse(client, buildJsonError(413, "File quá lớn (giới hạn 1 GB)."))
            return
        end
        local ok_space, free_mb = hasEnoughFreeSpace(dir, content_length)
        if not ok_space then
            local need_mb = math.ceil((content_length / (1024 * 1024)) + Config.WIFI_MIN_FREE_MB)
            self:queueResponse(client, buildJsonError(507, string.format(
                "Bộ nhớ Kindle không đủ (cần ~%d MB, còn trống %d MB).",
                need_mb, free_mb or 0
            )))
            return
        end
        if not Utils.ensureDir(dir) then
            self:queueResponse(client, buildJsonError(500, "Không tạo được thư mục đích trên Kindle."))
            return
        end

        local overwrite = (params.overwrite == "1" or params.overwrite == "true")
        if not overwrite then
            name = Utils.resolveUniqueFileName(dir, name)
        end

        local final_path = dir .. "/" .. name
        local tmp_path = final_path .. Config.WIFI_TEMP_SUFFIX
        local f, f_err = io.open(tmp_path, "wb")
        if not f then
            self:queueResponse(client, buildJsonError(500, "Không mở được file để ghi: " .. tostring(f_err)))
            return
        end

        client.target = target
        client.file_name = name
        client.final_path = final_path
        client.tmp_path = tmp_path
        client.file = f
        client.expected_bytes = content_length
        client.received_bytes = 0
        client.unflushed_bytes = 0
        client.committed = false

        local expect = client.headers["expect"]
        if expect and expect:lower():find("100%-continue") then
            pcall(client.sock.send, client.sock, "HTTP/1.1 100 Continue\r\n\r\n")
        end

        if content_length == 0 then
            self:finishUpload(client)
            return
        end

        client.state = "uploading"
        client.last_active = getMonotonicSec()
        return
    end

    self:queueResponse(client, buildJsonError(404, "Không tìm thấy đường dẫn."))
end

function WifiUploadServer:finishUpload(client)
    if client.file then
        client.file:flush()
        client.file:close()
        client.file = nil
    end

    local ok_rename = os.rename(client.tmp_path, client.final_path)
    if not ok_rename then
        pcall(os.remove, client.final_path)
        local ok_retry, err_retry = os.rename(client.tmp_path, client.final_path)
        if not ok_retry then
            pcall(os.remove, client.tmp_path)
            client.tmp_path = nil
            self:queueResponse(client, buildJsonError(500, "Không lưu được file: " .. tostring(err_retry)))
            return
        end
    end

    client.committed = true
    client.tmp_path = nil
    if self.on_activity then
        self.on_activity("upload", client.target, client.file_name, client.received_bytes)
    end
    self:queueResponse(client, buildJsonResponse(200, string.format(
        '{"ok":true,"target":"%s","name":"%s","size":%d}',
        jsonEscape(client.target), jsonEscape(client.file_name), client.received_bytes or 0
    )))
end

function WifiUploadServer:processReadHeaders(client, now)
    local progressed = false
    for _ = 1, 64 do
        local line, err, partial = client.sock:receive("*l")
        if line then
            local full_line = (client.line_buf or "") .. line
            client.line_buf = ""
            client.header_bytes = (client.header_bytes or 0) + #full_line + 2
            client.last_active = now
            progressed = true
            if client.header_bytes > Config.WIFI_MAX_HEADER_BYTES then
                self:queueResponse(client, buildJsonError(400, "Header quá lớn."))
                return progressed, false
            end
            full_line = full_line:gsub("\r$", "")
            if not client.request_line then
                client.request_line = full_line
                local m, raw_target = full_line:match("^(%u+)%s+(%S+)%s+HTTP/")
                if not m or not raw_target then
                    self:queueResponse(client, buildJsonError(400, "HTTP request không hợp lệ."))
                    return progressed, false
                end
                local p, qs = raw_target:match("^([^?]+)%??(.*)$")
                client.method = m
                client.path = p or "/"
                client.params = parseQueryString(qs)
                client.headers = {}
            elseif full_line == "" then
                self:handleRequestHeaders(client)
                return progressed, false
            else
                local k, v = full_line:match("^([^:]+):%s*(.*)$")
                if k then
                    client.headers[k:lower()] = v
                end
            end
        elseif err == "timeout" then
            if partial and #partial > 0 then
                client.line_buf = (client.line_buf or "") .. partial
                client.header_bytes = (client.header_bytes or 0) + #partial
                client.last_active = now
                if client.header_bytes > Config.WIFI_MAX_HEADER_BYTES then
                    self:queueResponse(client, buildJsonError(400, "Header quá lớn."))
                    return progressed, false
                end
                progressed = true
            end
            return progressed, false
        else
            return progressed, true
        end
    end
    return progressed, false
end

function WifiUploadServer:finishChunk(client)
    local session = client.session
    local ok_flush = true
    if client.file then
        local fl = client.file:flush()
        if not fl then
            ok_flush = false
        end
        pcall(client.file.close, client.file)
        client.file = nil
    end
    if not session then
        self:queueResponse(client, buildJsonError(500, "Phiên gửi không tồn tại."))
        return
    end
    if session.active_client == client then
        session.active_client = nil
    end
    client.session = nil

    if not ok_flush then
        self:queueResponse(client, buildJsonError(500, "Lỗi ghi file (kiểm tra bộ nhớ trống Kindle)."))
        return
    end

    session.received_bytes = client.chunk_offset + client.expected_bytes
    session.last_active = getMonotonicSec()
    collectgarbage("step", 64)
    self:queueResponse(client, buildJsonResponse(200, string.format(
        '{"ok":true,"id":"%s","received":%d,"total":%d}',
        jsonEscape(session.id), session.received_bytes, session.total_size
    )))
end

function WifiUploadServer:processUpload(client, now)
    local progressed = false
    for _ = 1, Config.WIFI_MAX_CHUNKS_PER_TICK do
        local remaining = client.expected_bytes - client.received_bytes
        if remaining <= 0 then
            if client.is_chunk then
                self:finishChunk(client)
            else
                self:finishUpload(client)
            end
            return true, false
        end
        local want = math.min(Config.WIFI_CHUNK_SIZE, remaining)
        local chunk, err, partial = client.sock:receive(want)
        local data = chunk or partial
        if data and #data > 0 then
            local ok_write = client.file:write(data)
            local ok_flush = true
            if ok_write then
                client.received_bytes = client.received_bytes + #data
                client.unflushed_bytes = (client.unflushed_bytes or 0) + #data
                if client.unflushed_bytes >= Config.WIFI_FLUSH_INTERVAL_BYTES then
                    local fl = client.file:flush()
                    if not fl then
                        ok_flush = false
                    end
                    client.unflushed_bytes = 0
                    collectgarbage("step", 32)
                end
            end
            if not ok_write or not ok_flush then
                if client.file then
                    pcall(client.file.close, client.file)
                    client.file = nil
                end
                if client.session then
                    if client.session.active_client == client then
                        client.session.active_client = nil
                    end
                    client.session = nil
                elseif client.tmp_path then
                    pcall(os.remove, client.tmp_path)
                    client.tmp_path = nil
                end
                self:queueResponse(client, buildJsonError(500, "Lỗi ghi file (kiểm tra bộ nhớ trống Kindle)."))
                return true, false
            end
            local cur_now = getMonotonicSec()
            client.last_active = cur_now
            if client.session then
                client.session.last_active = cur_now
            end
            progressed = true
            if client.received_bytes >= client.expected_bytes then
                if client.is_chunk then
                    self:finishChunk(client)
                else
                    self:finishUpload(client)
                end
                return true, false
            end
        end
        if err == "timeout" then
            return progressed, false
        elseif err and err ~= "timeout" then
            return progressed, true
        end
    end
    return progressed, false
end

function WifiUploadServer:processSending(client, now)
    if not client.resp_buf then
        return false, true
    end
    local total = #client.resp_buf
    local pos = client.resp_pos or 1
    if pos > total then
        return false, true
    end
    local sent, err, last = client.sock:send(client.resp_buf, pos, total)
    if sent then
        client.resp_pos = sent + 1
        client.last_active = now
        return true, (client.resp_pos > total)
    elseif err == "timeout" then
        if last and last >= pos then
            client.resp_pos = last + 1
            client.last_active = now
            return true, false
        end
        return false, false
    else
        return false, true
    end
end

function WifiUploadServer:tick()
    if not self.running or not self.server then
        return
    end

    local now = getMonotonicSec()
    local had_activity = false
    local had_upload_progress = false

    for _ = 1, 8 do
        local csock, err = self.server:accept()
        if csock then
            csock:settimeout(0)
            pcall(csock.setoption, csock, "keepalive", true)
            pcall(csock.setoption, csock, "tcp-nodelay", true)
            table.insert(self.clients, {
                sock = csock,
                state = "headers",
                line_buf = "",
                header_bytes = 0,
                last_active = now,
            })
            had_activity = true
        elseif err == "timeout" then
            break
        else
            break
        end
    end

    self._in_tick = true
    for i = #self.clients, 1, -1 do
        local c = self.clients[i]
        local done = false
        local progressed = false

        if not c or c.aborted then
            done = true
        else
            if now < (c.last_active or now) then
                c.last_active = now
            end
            if c.state == "headers" then
                progressed, done = self:processReadHeaders(c, now)
            elseif c.state == "uploading" then
                progressed, done = self:processUpload(c, now)
                if progressed then
                    had_upload_progress = true
                end
            elseif c.state == "sending" then
                progressed, done = self:processSending(c, now)
            else
                done = true
            end
            if not progressed and not done and (now - (c.last_active or now)) > Config.WIFI_CLIENT_IDLE_TIMEOUT then
                done = true
            end
        end

        if progressed then
            had_activity = true
        end
        if done then
            if c then
                self:cleanupClient(c)
            end
            table.remove(self.clients, i)
        end
    end
    self._in_tick = false

    if had_upload_progress and self.on_keep_alive then
        if now < (self.last_keep_alive or now) then
            self.last_keep_alive = now
        elseif (now - (self.last_keep_alive or 0)) >= Config.WIFI_KEEPALIVE_INTERVAL then
            self.last_keep_alive = now
            pcall(self.on_keep_alive)
        end
    end

    if (now - (self.last_session_gc or 0)) >= 30 or now < (self.last_session_gc or now) then
        self:expireSessions(now)
    end

    if self.running then
        local delay = (had_activity or #self.clients > 0)
            and Config.WIFI_ACTIVE_POLL_INTERVAL
            or Config.WIFI_IDLE_POLL_INTERVAL
        UIManager:scheduleIn(delay, self.tick_fn)
    end
end

return WifiUploadServer
