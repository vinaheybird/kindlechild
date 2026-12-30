-- KOReader user patch: fix SSH.koplugin hang ("still shutting down") & Kindle firewall order
-- Placed at /mnt/us/koreader/patches/2-kindlechild-ssh-fix.lua
--
-- Fixes 3 bugs in stock SSH.koplugin on Kindle Paperwhite 4 (BusyBox + iptables):
-- 1. Stock stopPlugin() runs `pkill -TERM -P <pid> && kill -TERM <pid>`. When no child exists
--    (or BusyBox pkill returns 1), `&&` skips `kill -TERM <pid>` so dropbear never exits.
-- 2. Stock start() uses `iptables -A INPUT` (appended after Kindle's DROP/REJECT rules)
--    instead of `iptables -I INPUT` (inserted at the top).
-- 3. Stock isRunning() only checks if /tmp/dropbear_koreader.pid exists without checking /proc/<pid>.

local DataStorage = require("datastorage")
local Device = require("device")
local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local ffiutil = require("ffi/util")
local logger = require("logger")
local userpatch = require("userpatch")
local util = require("util")
local _ = require("gettext")
local T = ffiutil.template

local PID_PATH = "/tmp/dropbear_koreader.pid"

local function readPID()
    local f = io.open(PID_PATH, "r")
    if not f then
        return nil
    end
    local s = f:read("*l")
    f:close()
    return s and tonumber(s) or nil
end

local function isProcAlive(pid)
    return pid and util.pathExists("/proc/" .. tostring(pid))
end

local function openKindleFirewall(port)
    if not Device:isKindle() or not port then
        return
    end
    local p = tostring(port)
    os.execute(string.format(
        "iptables -C INPUT -p tcp --dport %s -m conntrack --ctstate NEW,ESTABLISHED -j ACCEPT 2>/dev/null "
        .. "|| iptables -I INPUT -p tcp --dport %s -m conntrack --ctstate NEW,ESTABLISHED -j ACCEPT 2>/dev/null "
        .. "|| iptables -I INPUT -p tcp --dport %s -j ACCEPT 2>/dev/null",
        p, p, p
    ))
    os.execute(string.format(
        "iptables -C OUTPUT -p tcp --sport %s -m conntrack --ctstate ESTABLISHED -j ACCEPT 2>/dev/null "
        .. "|| iptables -I OUTPUT -p tcp --sport %s -m conntrack --ctstate ESTABLISHED -j ACCEPT 2>/dev/null "
        .. "|| iptables -I OUTPUT -p tcp --sport %s -j ACCEPT 2>/dev/null",
        p, p, p
    ))
end

local function closeKindleFirewall(port)
    if not Device:isKindle() or not port then
        return
    end
    local p = tostring(port)
    os.execute(string.format(
        "iptables -D INPUT -p tcp --dport %s -m conntrack --ctstate NEW,ESTABLISHED -j ACCEPT 2>/dev/null "
        .. "|| iptables -D INPUT -p tcp --dport %s -j ACCEPT 2>/dev/null",
        p, p
    ))
    os.execute(string.format(
        "iptables -D OUTPUT -p tcp --sport %s -m conntrack --ctstate ESTABLISHED -j ACCEPT 2>/dev/null "
        .. "|| iptables -D OUTPUT -p tcp --sport %s -j ACCEPT 2>/dev/null",
        p, p
    ))
end

userpatch.registerPatchPluginFunc("SSH", function(SSH)
    if not SSH or SSH._kindlechild_ssh_patched then
        return
    end
    SSH._kindlechild_ssh_patched = true

    local data_dir = DataStorage:getFullDataDir()

    SSH.isRunning = function(self)
        if not util.pathExists(PID_PATH) then
            return false
        end
        local pid = readPID()
        if isProcAlive(pid) then
            return true
        end
        -- Remove stale PID file left behind after a crash or reboot
        os.remove(PID_PATH)
        return false
    end

    SSH.start = function(self)
        if self:isRunning() then
            logger.dbg("[Network] Not starting SSH server, already running.")
            return
        end

        local cmd = string.format(
            "./dropbear -E -R -p%s -P %s",
            tostring(self.SSH_port),
            PID_PATH
        )
        if self.key_only_auth then
            cmd = cmd .. " -s"
        elseif self.allow_no_password then
            cmd = cmd .. " -n"
        end

        openKindleFirewall(self.SSH_port)

        local ssh_dir = data_dir .. "/settings/SSH"
        if not util.pathExists(ssh_dir .. "/") then
            os.execute(string.format('mkdir -p "%s"', ssh_dir))
        end

        logger.info("kindlechild: launching SSH server:", cmd)
        if os.execute(cmd) == 0 then
            UIManager:show(InfoMessage:new{
                timeout = 10,
                text = T(_("SSH server started.\n\nSSH port: %1\n%2"),
                    self.SSH_port,
                    Device.retrieveNetworkInfo and Device:retrieveNetworkInfo() or _("Could not retrieve network info.")),
            })
        else
            closeKindleFirewall(self.SSH_port)
            UIManager:show(InfoMessage:new{
                icon = "notice-warning",
                text = _("Failed to start SSH server."),
            })
        end
    end

    SSH.stopPlugin = function(self, force)
        if not self:isRunning() then
            closeKindleFirewall(self.SSH_port)
            return true
        end

        local pid = readPID()

        local function send(sig, p)
            if not p then
                return false
            end
            -- Use `;` (never `&&`) so dropbear is killed even when pkill finds 0 child processes.
            return os.execute(string.format(
                "pkill -%s -P %d 2>/dev/null; kill -%s %d 2>/dev/null",
                sig, p, sig, p
            )) == 0
        end

        send("TERM", pid)
        for _ = 1, 20 do
            if not isProcAlive(pid) then
                break
            end
            ffiutil.sleep(0.1)
        end

        if isProcAlive(pid) and force then
            send("KILL", pid)
            for _ = 1, 10 do
                if not isProcAlive(pid) then
                    break
                end
                ffiutil.sleep(0.1)
            end
        end

        closeKindleFirewall(self.SSH_port)

        if not isProcAlive(pid) then
            os.remove(PID_PATH)
            return true
        end
        return false, "dropbear process did not exit"
    end

    logger.info("kindlechild: applied SSH.koplugin shutdown & iptables fix")
end)
