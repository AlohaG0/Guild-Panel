-- Optional, local pre-pull checks. Read only public values outside combat.
TankToolsForeverRegisterModule(function()
local db = TankAlertsForeverDB
if type(db.ready) ~= "table" then db.ready = {} end
local cfg = db.ready
local Style = TankToolsForeverStyle
local function text(ru, en)
    if db.language == "en" then return en end
    return ru
end

local function public(fn, ...)
    if not issecretvalue or type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, ...)
    if not ok or issecretvalue(value) then return nil end
    return value
end

local function stance()
    local count = public(GetNumShapeshiftForms)
    if type(count) ~= "number" or not GetShapeshiftFormInfo then return nil end
    for i = 1, count do
        local ok, _, active, _, spell = pcall(GetShapeshiftFormInfo, i)
        if ok and not issecretvalue(spell) and spell == 71 then
            if not issecretvalue(active) then return active end
            return nil
        end
    end
end

local function durability()
    -- Native inventory alert indices, not inventory slot IDs.
    if not GetInventoryAlertStatus then return nil end
    local worst, incomplete = 0, false
    for index = 1, 11 do
        local value = public(GetInventoryAlertStatus, index)
        if value == 2 then return 2 end
        if value == 1 then worst = 1 end
        if value ~= 0 and value ~= 1 then incomplete = true end
    end
    if incomplete and worst == 0 then return nil end
    return worst
end

local function healer()
    if not C_Secrets then return nil end
    local found
    for i = 1, 4 do
        local unit = "party" .. i
        local exists = public(UnitExists, unit)
        if exists == nil then return nil end
        if exists then
            if public(C_Secrets.ShouldUnitIdentityBeSecret, unit) ~= false then return nil end
            local role = public(UnitGroupRolesAssigned, unit)
            if not role then return nil end
            if role == "HEALER" then
                if found then return nil end
                found = unit
            end
        end
    end
    return found
end

local function mana(unit)
    local kind = Enum and Enum.PowerType and Enum.PowerType.Mana
    if not kind or public(UnitAffectingCombat, unit) ~= false then return nil end
    if public(C_Secrets.ShouldUnitPowerBeSecret, unit, kind) ~= false
        or public(C_Secrets.ShouldUnitPowerMaxBeSecret, unit, kind) ~= false then return nil end
    local maximum = public(UnitPowerMax, unit, kind)
    if type(maximum) ~= "number" or maximum <= 0 then return nil end
    local current = public(UnitPower, unit, kind)
    if type(current) ~= "number" or current < 0 or current > maximum then return nil end
    return math.floor(current * 100 / maximum)
end

local checks = {"shield", "stance", "repair", "life", "mana"}
for _, key in ipairs(checks) do
    if type(cfg[key]) ~= "boolean" then cfg[key] = true end
end
if type(cfg.threshold) ~= "number" or not (cfg.threshold >= 10 and cfg.threshold <= 90) then
    cfg.threshold = 30
end
cfg.threshold = math.floor(cfg.threshold / 5 + 0.5) * 5
local title = text("Перед пулом", "Before pull")
local page = CreateFrame("Frame", "TankToolsForeverReadyPage", UIParent)
page:SetSize(440, 520)
page:Hide()
local hud = CreateFrame("Frame", "TankToolsForeverReadyHUD", UIParent, "BackdropTemplate")
hud:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Buttons\\WHITE8X8", edgeSize=1})
hud:SetBackdropColor(0.065, 0.078, 0.102, 0.96)
hud:SetBackdropBorderColor(0.55, 0.41, 0.26, 1)
hud:SetFrameStrata("MEDIUM")
hud:SetClampedToScreen(true)
hud:SetMovable(true)
hud:EnableMouse(true)
hud:RegisterForDrag("LeftButton")
hud:Hide()
local function position()
    hud:ClearAllPoints()
    if type(cfg.x) == "number" and math.abs(cfg.x) < 10000 and
       type(cfg.y) == "number" and math.abs(cfg.y) < 10000 then
        hud:SetPoint("CENTER", UIParent, "CENTER", cfg.x, cfg.y)
    else
        hud:SetPoint("TOP", UIParent, "TOP", 0, -135)
    end
end
hud:SetSize(270, 60)
position()
hud:SetScript("OnDragStart", function(self) self:StartMoving() end)
hud:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local x, y = self:GetCenter()
    local cx, cy = UIParent:GetCenter()
    if x and y and cx and cy then cfg.x, cfg.y = x - cx, y - cy end
end)
hud:SetScript("OnHide", function(self) self:StopMovingOrSizing() end)

local function label(parent, x, y, value, font)
    local line = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    line:SetPoint("TOPLEFT", x, -y)
    line:SetText(value)
    return line
end
label(hud, 12, 10, title, "GameFontNormal")
local lines = {}
for i = 1, #checks do lines[i] = label(hud, 12, 14 + i * 19, "") end
local colors = {good={0.45,0.96,0.77}, warn={1,0.60,0.30}, unknown={0.74,0.78,0.84}}
local count
local function row(state, message)
    if cfg.warnings == true and state ~= "warn" then return end
    count = count + 1
    local line = lines[count]
    line:SetTextColor(unpack(colors[state]))
    line:SetText(message)
    line:Show()
end
local function status(value, yes, no, unknown)
    if value == true then row("good", yes)
    elseif value == false then row("warn", no)
    else row("unknown", unknown) end
end

local function partyRows()
    local unit = healer()
    if not unit then
        row("unknown", text("Лекарь не определён", "Healer not identified"))
        return
    end
    local online = public(UnitIsConnected, unit)
    if online ~= true then
        if not cfg.life then row("unknown", text("Мана недоступна", "Healer mana unavailable"))
        elseif online == false then row("warn", text("Лекарь не в сети", "Healer offline"))
        else row("unknown", text("Связь неизвестна", "Connection unknown")) end
        return
    end
    local dead = public(UnitIsDeadOrGhost, unit)
    if cfg.life then
        if dead == true then row("warn", text("Лекарь мёртв", "Healer dead")); return end
        if dead ~= false then row("unknown", text("Состояние неизвестно", "Healer status unknown")); return end
        row("good", text("Лекарь жив", "Healer alive"))
    elseif dead ~= false then
        row("unknown", text("Мана недоступна", "Healer mana unavailable"))
        return
    end
    if cfg.mana then
        local percent = mana(unit)
        if percent then
            local low = percent < cfg.threshold
            local prefix = low and text("Мало маны", "Low healer mana") or text("Мана лекаря", "Healer mana")
            row(low and "warn" or "good", prefix .. "  " .. percent .. "%")
        else
            row("unknown", text("Мана недоступна", "Healer mana unavailable"))
        end
    end
end

local summary = label(page, 20, 457, "", "GameFontNormal")
local ticker, loggedIn, combat
local function stop()
    if ticker then ticker:Cancel(); ticker = nil end
    hud:Hide()
end
local function refresh()
    if db.paused or cfg.enabled ~= true then
        stop()
        summary:SetText(db.paused and text("Аддон на паузе", "Addon paused") or text("Панель выключена", "Panel off"))
        return
    end
    if not loggedIn or combat or public(InCombatLockdown) ~= false
        or public(UnitAffectingCombat, "player") ~= false then
        stop()
        summary:SetText(text("Проверки приостановлены", "Checks paused"))
        return
    end
    local party = public(IsInGroup) == true and public(IsInRaid) == false
    local tank = cfg.shield or cfg.stance or cfg.repair
    local checkParty = party and (cfg.life or cfg.mana)
    if not tank and not checkParty then
        stop()
        summary:SetText((cfg.life or cfg.mana) and text("Только в группе из 2–5 игроков", "Party of 2–5 only")
            or text("Выбери хотя бы одну проверку", "Select at least one check"))
        return
    end
    count = 0
    if cfg.shield then
        status(public(C_PaperDollInfo and C_PaperDollInfo.OffhandHasShield),
            text("Щит надет", "Shield equipped"), text("Нет щита", "No shield"), text("Щит — нет данных", "Shield unknown"))
    end
    if cfg.stance then
        status(stance(), text("Защитная стойка", "Defensive Stance"),
            text("Не в защитной стойке", "Not in Defensive Stance"), text("Стойка недоступна", "Stance unavailable"))
    end
    if cfg.repair then
        local level = durability()
        if level == 2 then row("warn", text("Есть поломка", "Broken equipment"))
        elseif level == 1 then row("warn", text("Низкая прочность", "Low durability"))
        elseif level == 0 then row("good", text("Нет сигналов о поломке", "No durability alerts"))
        else row("unknown", text("Прочность неизвестна", "Durability unknown")) end
    end
    if checkParty then partyRows() end
    for i = count + 1, #lines do lines[i]:Hide() end
    if count > 0 then
        hud:SetHeight(36 + count * 19)
        hud:Show()
        summary:SetText(text("Панель активна", "Panel active"))
    else
        hud:Hide()
        summary:SetText(text("Нет видимых предупреждений", "No visible warnings"))
    end
    if not ticker then ticker = C_Timer.NewTicker(2, refresh) end
end

label(page, 20, 16, title, "GameFontNormalLarge")
Style.Block(page, 6, 46, 424, 76)
Style.Block(page, 6, 132, 424, 110)
Style.Block(page, 6, 252, 424, 152)
local function toggle(key, y, caption)
    local box = CreateFrame("CheckButton", "TankToolsForeverReady_" .. key, page, "UICheckButtonTemplate")
    box:SetPoint("TOPLEFT", 14, -y)
    Style.Check(box)
    Style.SetSwitch(box, cfg[key] == true)
    label(page, 58, y + 8, caption)
    box:SetScript("OnClick", function(self)
        cfg[key] = self:GetChecked() == true
        self.paintSwitch(cfg[key])
        refresh()
    end)
end
toggle("enabled", 52, text("Включить панель вне боя", "Enable out-of-combat panel"))
toggle("warnings", 85, text("Только предупреждения", "Warnings only"))
toggle("shield", 138, text("Щит в левой руке", "Off-hand shield"))
toggle("stance", 171, text("Защитная стойка", "Defensive Stance"))
toggle("repair", 204, text("Прочность экипировки", "Durability alerts"))
toggle("life", 258, text("Состояние лекаря в группе", "Party healer status"))
toggle("mana", 291, text("Мана лекаря в группе", "Party healer mana"))
local slider = CreateFrame("Slider", "TankToolsForeverReadyThreshold", page, "OptionsSliderTemplate")
slider:SetPoint("TOPLEFT", 24, -360)
slider:SetWidth(380)
slider:SetMinMaxValues(10, 90)
slider:SetValueStep(5)
slider:SetObeyStepOnDrag(true)
slider.Low:SetText("10%")
slider.High:SetText("90%")
slider:SetScript("OnValueChanged", function(self, value)
    cfg.threshold = math.floor(value / 5 + 0.5) * 5
    self.Text:SetText(text("Предупреждать ниже ", "Warn below ") .. cfg.threshold .. "%")
    refresh()
end)
slider:SetValue(cfg.threshold)
local reset = CreateFrame("Button", "TankToolsForeverReadyReset", page, "UIPanelButtonTemplate")
reset:SetPoint("TOPLEFT", 16, -416)
reset:SetSize(204, 26)
Style.Button(reset)
reset:SetText(text("Вернуть панель на место", "Reset panel position"))
reset:SetScript("OnClick", function() cfg.x, cfg.y = nil, nil; position() end)
label(page, 20, 482, text("Перетащи панель левой кнопкой мыши.\nЛекарь определяется по роли в группе из 2–5 игроков.",
    "Drag the panel with the left mouse button.\nHealer requires an assigned role in a party of 2–5."), "GameFontDisableSmall")
local events = CreateFrame("Frame", "TankToolsForeverReadyEvents")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then loggedIn = true end
    if event == "PLAYER_REGEN_DISABLED" then combat = true end
    if event == "PLAYER_REGEN_ENABLED" then combat = false end
    refresh()
end)
TankToolsForeverReady = {page=page, title=title, refresh=refresh}
refresh()
end)
