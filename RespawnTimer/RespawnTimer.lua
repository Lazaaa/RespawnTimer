-- RespawnTimer by Kharon (Emberveil / 1.12)
-- When you kill a mob, a countdown bar shows how long until it is back:
-- the respawn time comes from the built-in database (pfQuest) or from your
-- own setting (/rpt add). Several timers can run at once.
--
-- /rpt add 5:00 Mob Name   set your own respawn time (no name = your target)
-- /rpt del Mob Name        forget a mob
-- /rpt start Mob Name      start its timer now (e.g. someone else killed it)
-- /rpt list                the mobs you set up
-- /rpt clear               stop all running timers
-- /rpt show | hide | lock | reset | sound

RespawnTimerDB = RespawnTimerDB or {}

local getn = table.getn
local FLAT = "Interface\\Tooltips\\UI-Tooltip-Background"
local BAR_W, BAR_H, GAP, HEAD_H = 200, 16, 2, 16
local MAX_BARS = 15

local db
local timers = {}        -- running: { name = , start = , duration = }
local pending = {}       -- armed with "+ target": lower(name) -> { name, duration }
local bars = {}

local function msg(t) DEFAULT_CHAT_FRAME:AddMessage("|cffffd200RespawnTimer:|r " .. t) end
local function lower(s) return string.lower(s or "") end
local function trim(s)
    s = string.gsub(s or "", "^%s+", "")
    s = string.gsub(s, "%s+$", "")
    return s
end
local function modulo(a, b) return a - math.floor(a / b) * b end

local function fmt(sec)
    sec = math.floor(sec + 0.5)
    if sec < 0 then sec = 0 end
    local h = math.floor(sec / 3600)
    local m = math.floor(modulo(sec, 3600) / 60)
    local s = modulo(sec, 60)
    if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
    return string.format("%d:%02d", m, s)
end

-- "300", "5:00", "1:02:00", "5m", "90s", "1h30m"
local function parseTime(s)
    s = lower(s or "")
    if s == "" then return nil end
    local _, _, a, b, c = string.find(s, "^(%d+):(%d+):(%d+)$")
    if a then return tonumber(a) * 3600 + tonumber(b) * 60 + tonumber(c) end
    _, _, a, b = string.find(s, "^(%d+):(%d+)$")
    if a then return tonumber(a) * 60 + tonumber(b) end
    if string.find(s, "^%d+$") then return tonumber(s) end
    local total, any = 0, false
    local num, unit
    for num, unit in (string.gfind or string.gmatch)(s, "(%d+)([hms])") do
        any = true
        if unit == "h" then total = total + tonumber(num) * 3600
        elseif unit == "m" then total = total + tonumber(num) * 60
        else total = total + tonumber(num) end
    end
    if any then return total end
    return nil
end

local function findMob(name)
    local key = lower(name)
    local k, v
    for k, v in pairs(db.mobs) do
        if lower(k) == key then return k, v end
    end
    return nil
end

-- respawn time of a mob: your own setting first, then the built-in
-- database (pfQuest), returns name, seconds, source ("own" / "db")
local function respawnOf(name)
    if not name then return nil end
    local k, v = findMob(name)
    if k then return k, v, "own" end
    if RespawnTimerData then
        local t = RespawnTimerData[name]
        if t and t > 0 then return name, t, "db" end
    end
    return nil
end

----------------------------------------------------------------------
-- window: a header to drag, then one bar per running timer
----------------------------------------------------------------------

local anchor = CreateFrame("Button", "RespawnTimerAnchor", UIParent)
anchor:SetWidth(BAR_W)
anchor:SetHeight(HEAD_H)
anchor:SetFrameStrata("MEDIUM")
anchor:EnableMouse(true)
anchor:RegisterForClicks("LeftButtonUp", "RightButtonUp")
local headBg = anchor:CreateTexture(nil, "BACKGROUND")
headBg:SetTexture(FLAT)
headBg:SetVertexColor(0, 0, 0, 0.6)
headBg:SetWidth(BAR_W)
headBg:SetHeight(HEAD_H)
headBg:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, 0)
local headText = anchor:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
headText:SetPoint("LEFT", anchor, "LEFT", 4, 0)
headText:SetText("Respawn timers")
-- "start" button: starts the timer of your current target by hand
local plus = CreateFrame("Button", nil, anchor)
plus:SetWidth(44)
plus:SetHeight(HEAD_H)
plus:SetPoint("RIGHT", anchor, "RIGHT", 0, 0)
plus:SetFrameLevel(anchor:GetFrameLevel() + 2)
local plusBg = plus:CreateTexture(nil, "ARTWORK")
plusBg:SetTexture(FLAT)
plusBg:SetVertexColor(0.25, 0.35, 0.6, 0.8)
plusBg:SetWidth(44)
plusBg:SetHeight(HEAD_H)
plusBg:SetPoint("TOPLEFT", plus, "TOPLEFT", 0, 0)
local plusText = plus:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
plusText:SetPoint("CENTER", plus, "CENTER", 0, 0)
plusText:SetText("+ target")
plus:SetScript("OnClick", function() SlashCmdList["RESPAWNTIMER"]("start") end)
plus:SetScript("OnEnter", function()
    GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
    GameTooltip:SetText("Start the timer of your target", 1, 0.82, 0)
    GameTooltip:AddLine("(known respawn time, or the default 5:00)", 0.8, 0.8, 0.8)
    GameTooltip:Show()
end)
plus:SetScript("OnLeave", function() GameTooltip:Hide() end)

local function place(x, y)
    anchor:ClearAllPoints()
    anchor:SetPoint("CENTER", UIParent, "CENTER", x, y)
end

-- dragging by hand (StartMoving snaps back on this client)
local drag
anchor:SetScript("OnMouseDown", function()
    if arg1 ~= "LeftButton" or db.locked then return end
    local cx, cy = GetCursorPosition()
    local x, y = anchor:GetCenter()
    local ux, uy = UIParent:GetCenter()
    local s = UIParent:GetEffectiveScale() or 1
    local l, r, t, b = anchor:GetLeft(), anchor:GetRight(), anchor:GetTop(), anchor:GetBottom()
    if l and not (cx / s >= l - 4 and cx / s <= r + 4 and cy / s >= b - 4 and cy / s <= t + 4) then s = 1 end
    drag = { sx = cx, sy = cy, x = (x or 0) - (ux or 0), y = (y or 0) - (uy or 0), s = s, moved = false }
end)
anchor:SetScript("OnMouseUp", function()
    if drag and drag.moved then
        db.x, db.y = math.floor(drag.cx + 0.5), math.floor(drag.cy + 0.5)
        drag = nil
        return
    end
    drag = nil
end)

local function sortTimers()
    table.sort(timers, function(a, b) return (a.start + a.duration) < (b.start + b.duration) end)
end

local function makeBar(i)
    local b = CreateFrame("Button", nil, anchor)
    b:SetWidth(BAR_W)
    b:SetHeight(BAR_H)
    b:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, -HEAD_H - GAP - (i - 1) * (BAR_H + GAP))
    b:RegisterForClicks("RightButtonUp")
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetTexture(FLAT)
    b.bg:SetVertexColor(0, 0, 0, 0.55)
    b.bg:SetWidth(BAR_W)
    b.bg:SetHeight(BAR_H)
    b.bg:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    b.fill = b:CreateTexture(nil, "ARTWORK")
    b.fill:SetTexture(FLAT)
    b.fill:SetHeight(BAR_H)
    b.fill:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    b.name = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.name:SetPoint("LEFT", b, "LEFT", 4, 0)
    b.time = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.time:SetPoint("RIGHT", b, "RIGHT", -4, 0)
    b:SetScript("OnClick", function()
        -- right click: stop this timer
        if this.timer then
            local k
            for k = getn(timers), 1, -1 do
                if timers[k] == this.timer then table.remove(timers, k) end
            end
        end
    end)
    b:SetScript("OnEnter", function()
        if not this.timer then return end
        GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
        GameTooltip:SetText(this.timer.name, 1, 0.82, 0)
        GameTooltip:AddLine("Respawn time: " .. fmt(this.timer.duration), 1, 1, 1)
        GameTooltip:AddLine("Right-click: stop this timer", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    bars[i] = b
    return b
end

local function refresh()
    local now = GetTime()
    local shown = db.shown ~= false and (getn(timers) > 0 or not db.autoHide)
    if shown then anchor:Show() else anchor:Hide() return end
    local i
    for i = 1, MAX_BARS do
        local t = timers[i]
        local b = bars[i]
        if t then
            b = b or makeBar(i)
            b.timer = t
            local left = t.start + t.duration - now
            local frac = left / t.duration
            if frac < 0 then frac = 0 elseif frac > 1 then frac = 1 end
            local w = BAR_W * frac
            if w < 1 then w = 1 end
            b.fill:SetWidth(w)
            -- green -> yellow -> red as the respawn comes close
            if left > 60 then b.fill:SetVertexColor(0.2, 0.6, 0.2, 0.85)
            elseif left > 20 then b.fill:SetVertexColor(0.8, 0.6, 0.1, 0.85)
            else b.fill:SetVertexColor(0.8, 0.2, 0.15, 0.9) end
            b.name:SetText(t.name)
            b.time:SetText(fmt(left))
            b:Show()
        elseif b then
            b.timer = nil
            b:Hide()
        end
    end
end

local function startTimer(name, duration)
    local t = { name = name, start = GetTime(), duration = duration }
    table.insert(timers, t)
    sortTimers()
    while getn(timers) > MAX_BARS do table.remove(timers) end
    refresh()
end

local elapsed = 0
anchor:SetScript("OnUpdate", function()
    if drag then
        local cx, cy = GetCursorPosition()
        if math.abs(cx - drag.sx) + math.abs(cy - drag.sy) > 3 then drag.moved = true end
        if drag.moved then
            drag.cx = drag.x + (cx - drag.sx) / drag.s
            drag.cy = drag.y + (cy - drag.sy) / drag.s
            place(drag.cx, drag.cy)
        end
    end
    elapsed = elapsed + (arg1 or 0)
    if elapsed < 0.2 then return end
    elapsed = 0
    local now = GetTime()
    local k
    for k = getn(timers), 1, -1 do
        local t = timers[k]
        if t.start + t.duration <= now then
            table.remove(timers, k)
            msg("|cff40ff40" .. t.name .. " has respawned.|r")
            if db.sound ~= false then PlaySound("RaidWarning") end
            if RaidWarningFrame and RaidWarningFrame.AddMessage then
                pcall(RaidWarningFrame.AddMessage, RaidWarningFrame, t.name .. " respawned", 0.3, 1, 0.3)
            end
        end
    end
    refresh()
end)

-- the window has to tick even when empty and hidden, so a hidden helper
-- frame keeps the timers running
local ticker = CreateFrame("Frame")
ticker:SetScript("OnUpdate", function()
    if not anchor:IsVisible() and getn(timers) > 0 then refresh() end
end)

----------------------------------------------------------------------
-- kill detection: "You have slain X!" and "X dies."
----------------------------------------------------------------------

local function toPattern(fmtstr)
    if not fmtstr then return nil end
    local p = string.gsub(fmtstr, "([%^%$%(%)%.%[%]%*%+%-%?])", "%%%1")
    p = string.gsub(p, "%%s", "(.+)")
    p = string.gsub(p, "%%d", "(%%d+)")
    return "^" .. p .. "$"
end

local PATTERNS = {}
local function buildPatterns()
    PATTERNS = {}
    local list = { SELFKILLOTHER or "You have slain %s!", UNITDIESOTHER or "%s dies.",
                   PARTYKILLOTHER or "%s is slain by %s!" }
    local i
    for i = 1, getn(list) do
        local p = toPattern(list[i])
        if p then table.insert(PATTERNS, p) end
    end
end

local lastKill
local function onDeath(text)
    local i
    for i = 1, getn(PATTERNS) do
        local _, _, who = string.find(text, PATTERNS[i])
        if who then
            -- the same kill can come as "You have slain X" and "X dies"
            local now = GetTime()
            if lastKill and lastKill.name == who and now - lastKill.time < 1 then return end
            lastKill = { name = who, time = now }
            local armed = pending[lower(who)]
            if armed then
                pending[lower(who)] = nil
                startTimer(armed.name, armed.duration)
                return
            end
            local mob, secs, src = respawnOf(who)
            if mob and (src == "own" or db.auto ~= false) then startTimer(mob, secs) end
            return
        end
    end
end

----------------------------------------------------------------------
-- events and commands
----------------------------------------------------------------------

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("CHAT_MSG_COMBAT_HOSTILE_DEATH")
local ready = false
local function init()
    if ready then return end
    ready = true
    db = RespawnTimerDB
    db.mobs = db.mobs or {}
    -- 1.0.1: the window is shown by default, also when no timer runs
    if not db.shownByDefault101 then
        db.shownByDefault101 = true
        db.autoHide = false
        db.shown = true
    end
    buildPatterns()
    place(db.x or 0, db.y or 200)
    refresh()
end
ev:SetScript("OnEvent", function()
    if event == "ADDON_LOADED" then
        if arg1 == "RespawnTimer" then init() end
    elseif event == "PLAYER_LOGIN" then
        init()
        msg("loaded. /rpt for help.")
    elseif event == "CHAT_MSG_COMBAT_HOSTILE_DEATH" then
        if ready and arg1 then onDeath(arg1) end
    end
end)

local function help()
    msg("commands:")
    DEFAULT_CHAT_FRAME:AddMessage("  /rpt add 5:00 Mob Name - set a respawn time (no name = your target)")
    DEFAULT_CHAT_FRAME:AddMessage("  /rpt del Mob Name - forget a mob")
    DEFAULT_CHAT_FRAME:AddMessage("  /rpt start [Mob Name] - start its timer now (no name = your target)")
    DEFAULT_CHAT_FRAME:AddMessage("  /rpt list - the mobs you set up")
    DEFAULT_CHAT_FRAME:AddMessage("  /rpt time [Mob Name] - the respawn time the addon knows")
    DEFAULT_CHAT_FRAME:AddMessage("  /rpt auto - timer for every killed mob (on by default)")
    DEFAULT_CHAT_FRAME:AddMessage("  /rpt default 5:00 - time used for mobs with no known respawn")
    DEFAULT_CHAT_FRAME:AddMessage("  /rpt clear - stop all running timers")
    DEFAULT_CHAT_FRAME:AddMessage("  /rpt show | hide | lock | reset | sound | autohide")
    DEFAULT_CHAT_FRAME:AddMessage("  Times: 300, 5:00, 1:30:00, 5m, 1h30m")
end

SLASH_RESPAWNTIMER1 = "/rpt"
SLASH_RESPAWNTIMER2 = "/respawn"
SlashCmdList["RESPAWNTIMER"] = function(text)
    init()
    text = trim(text)
    local _, _, cmd, rest = string.find(text, "^(%S*)%s*(.-)$")
    cmd = lower(cmd)
    rest = trim(rest)
    if cmd == "add" or cmd == "set" then
        local _, _, t, name = string.find(rest, "^(%S+)%s*(.-)$")
        local duration = parseTime(t)
        if not duration or duration <= 0 then msg("give a time, e.g. /rpt add 5:00 Mob Name") return end
        name = trim(name or "")
        if name == "" then name = UnitName("target") end
        if not name or name == "" then msg("give a mob name or target the mob.") return end
        local old = findMob(name)
        if old then db.mobs[old] = nil end
        db.mobs[name] = duration
        msg(name .. ": respawn " .. fmt(duration) .. ". Its timer starts when it dies.")
    elseif cmd == "del" or cmd == "remove" then
        local name = findMob(rest ~= "" and rest or UnitName("target"))
        if name then db.mobs[name] = nil msg(name .. " removed.") else msg("not in the list: " .. rest) end
    elseif cmd == "start" then
        local who = rest ~= "" and rest or UnitName("target")
        if not who then msg("give a mob name or target the mob.") return end
        local name, duration = respawnOf(who)
        if not name then
            -- unknown mob: the default time, set its own with /rpt add
            name, duration = who, db.defaultTime or 300
            msg(who .. ": no known respawn time, using " .. fmt(duration) .. " (set it: /rpt add 5:00 " .. who .. ")")
        end
        -- your target still alive: the countdown starts when it dies
        local targetAlive = rest == "" and UnitExists and UnitExists("target") and not UnitIsDead("target")
        if targetAlive then
            pending[lower(name)] = { name = name, duration = duration }
            msg(name .. ": the " .. fmt(duration) .. " countdown starts when it dies.")
        else
            startTimer(name, duration)
        end
    elseif cmd == "list" then
        local any = false
        local k, v
        for k, v in pairs(db.mobs) do
            any = true
            DEFAULT_CHAT_FRAME:AddMessage("  " .. k .. " - " .. fmt(v))
        end
        if not any then msg("no mobs yet. /rpt add 5:00 Mob Name") end
    elseif cmd == "auto" then
        db.auto = (db.auto == false)
        msg("timer for every killed mob with a known respawn time: " .. (db.auto and "on" or "off"))
    elseif cmd == "default" then
        local d = parseTime(rest)
        if not d or d <= 0 then msg("e.g. /rpt default 5:00") return end
        db.defaultTime = d
        msg("default respawn time for unknown mobs: " .. fmt(d))
    elseif cmd == "time" then
        local who = rest ~= "" and rest or UnitName("target")
        local name, d, src = respawnOf(who)
        if name then msg(name .. ": " .. fmt(d) .. (src == "own" and " (your setting)" or " (database)"))
        else msg((who or "?") .. ": unknown") end
    elseif cmd == "clear" then
        timers = {}
        refresh()
        msg("timers stopped.")
    elseif cmd == "show" then
        db.shown = true db.autoHide = false refresh()
    elseif cmd == "hide" then
        db.shown = false refresh()
    elseif cmd == "autohide" then
        db.autoHide = not db.autoHide
        msg("hide when no timer runs: " .. (db.autoHide and "on" or "off"))
        refresh()
    elseif cmd == "lock" then
        db.locked = not db.locked
        msg(db.locked and "window locked." or "window unlocked.")
    elseif cmd == "reset" then
        db.x, db.y = 0, 200
        place(0, 200)
    elseif cmd == "sound" then
        db.sound = (db.sound == false)
        msg("sound: " .. (db.sound and "on" or "off"))
    else
        help()
    end
end
