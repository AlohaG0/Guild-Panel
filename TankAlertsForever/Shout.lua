TankToolsForeverRegisterModule(function()
local L = TankToolsForeverText
local ranks = {6673, 5242, 6192, 11549, 11550, 11551, 25289}
local defaults = {volume = 100, size = 64, x = 0, y = -140, sound = true, soundChoice = 1, iconChoice = 2, locked = false}
local settings
local nativeContainer
local legacyActive = false
local lastSoundResult = ""
local soundNames = {L("Голос: Крик"), L("Рейдовое предупреждение"), L("Готовность"), L("Сообщение")}
local function playAlertSound()
    if TankAlertsForeverDB.paused then return end
    local choice = settings.soundChoice
    local volume = settings.volume / 100
    if volume <= 0 then lastSoundResult = L("Звук выключен: громкость 0%"); return end
    if choice == 1 then
        local prefix = TankAlertsForeverDB.language == "en" and "shout_en" or "krik"
        local ok, result = pcall(PlaySoundFile, string.format("Interface\\AddOns\\TankAlertsForever\\Sounds\\%s_%03d.wav", prefix, settings.volume), "Master")
        local rejected = not ok or (not (issecretvalue and issecretvalue(result)) and result == false)
        lastSoundResult = rejected and L("Ошибка воспроизведения звука") or L("Вызвано воспроизведение звука")
    else
        local sounds = {8959, 8960, 3081}
        local ok, result = pcall(PlaySound, sounds[choice - 1], "Master", false, false, nil, volume)
        local rejected = not ok or (not (issecretvalue and issecretvalue(result)) and result == false)
        lastSoundResult = rejected and L("Ошибка воспроизведения звука") or L("Вызвано воспроизведение звука")
    end
end
local button = CreateFrame("Button", "TankAlertsForeverShoutIcon", UIParent, "BackdropTemplate")
local media = "Interface\\AddOns\\TankAlertsForever\\Media\\"
local iconPaths = {"Interface\\Icons\\Ability_Warrior_BattleShout", media .. "BattleShout.tga",
    media .. "BattleShoutVariant1.tga", media .. "BattleShoutVariant2.tga", media .. "BattleShoutVariant3.tga"}
local iconNames = {L("Стандартная"), L("Оригинал HD"), L("Вариант 1"), L("Вариант 2"), L("Вариант 3")}
TankToolsForeverStyle.portrait = iconPaths[2]
local iconImages = {}
local function applyIcon()
    local choice = settings and settings.iconChoice or 2
    for _, image in ipairs(iconImages) do
        image:SetTexture(iconPaths[choice])
        if choice == 1 then image:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        else image:SetTexCoord(0, 1, 0, 1) end
    end
end
local outline = button:CreateTexture(nil, "BORDER")
outline:SetAllPoints(button)
outline:SetTexture(media .. "RoundedFrame.tga")
local function roundIcon(frame, image)
    local mask = frame:CreateMaskTexture()
    mask:SetTexture(media .. "RoundedMask.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(image)
    image:AddMaskTexture(mask)
    return mask
end
button:SetClampedToScreen(true)
button:SetMovable(true)
button:RegisterForDrag("LeftButton")
button:RegisterForClicks("RightButtonUp")
local icon = button:CreateTexture(nil, "ARTWORK")
icon:SetPoint("TOPLEFT", 4, -4)
icon:SetPoint("BOTTOMRIGHT", -4, 4)
icon:SetTexture(media .. "BattleShout.tga")
icon:SetTexCoord(0, 1, 0, 1)
local iconMask = roundIcon(button, icon)
iconImages[#iconImages + 1] = icon
local timeText = button:CreateFontString("TankAlertsForeverShoutTime", "OVERLAY", "GameFontHighlightLarge")
timeText:SetPoint("CENTER")
timeText:SetShadowColor(0, 0, 0, 1)
timeText:SetShadowOffset(1, -1)
local panel = CreateFrame("Frame", "TankAlertsForeverShoutOptions", UIParent, "BackdropTemplate")
TankToolsForeverStyle.Panel(panel)
panel:SetSize(440, 514)
local Style = TankToolsForeverStyle
Style.Block(panel, 6, 46, 424, 165)
Style.Block(panel, 6, 220, 424, 160)
Style.Block(panel, 6, 390, 424, 54)
local sample = panel:CreateTexture(nil, "ARTWORK")
sample:SetPoint("CENTER", panel, "TOPLEFT", 354, -111)
roundIcon(panel, sample)
local sampleBorder = panel:CreateTexture(nil, "BORDER")
sampleBorder:SetPoint("TOPLEFT", sample, "TOPLEFT", -4, 4)
sampleBorder:SetPoint("BOTTOMRIGHT", sample, "BOTTOMRIGHT", 4, -4)
sampleBorder:SetTexture(media .. "RoundedFrame.tga")
sampleBorder:SetVertexColor(0.86, 0.65, 0.50, 1)
iconImages[#iconImages + 1] = sample
panel:SetPoint("CENTER")
panel:SetFrameStrata("DIALOG")
panel:EnableMouse(true)
panel:Hide()
table.insert(UISpecialFrames, "TankAlertsForeverShoutOptions")
local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 20, -18)
title:SetTextColor(0.86, 0.65, 0.50)
title:SetText(L("Боевой крик"))

local function applyLayout()
    button:SetSize(settings.size, settings.size)
    sample:SetSize(settings.size - 8, settings.size - 8)
    button:ClearAllPoints()
    button:SetPoint("CENTER", UIParent, "CENTER", settings.x, settings.y)
end

local function initializeNative()
    if nativeContainer or InCombatLockdown() then return end
    if not C_XMLUtil or not C_XMLUtil.GetTemplateInfo("CustomAuraContainerTemplate") then return end
    local included = {}
    for _, id in ipairs(ranks) do included[id] = true end
    local container = CreateFrame("AuraContainer", nil, button, "CustomAuraContainerTemplate")
    container:SetAllPoints(button)
    container:AddAuraSlot("battleShout", "HELPFUL", {
        candidateFilters = {includeSpellIDs = included},
        initializeFrame = function(frame)
            frame:SetAllPoints(container)
            frame:EnableMouse(false)
            local border = frame:CreateTexture(nil, "BACKGROUND")
            border:SetAllPoints(frame)
            border:SetTexture(media .. "RoundedFrame.tga")
            border:SetVertexColor(0.2, 1, 0.35, 1)
            local image = frame:CreateTexture(nil, "ARTWORK")
            image:SetPoint("TOPLEFT", 4, -4)
            image:SetPoint("BOTTOMRIGHT", -4, 4)
            image:SetTexCoord(0.07, 0.93, 0.07, 0.93)
            roundIcon(frame, image)
            frame:SetIcon(image)
            -- The engine owns the aura icon; the fixed artwork has no aura data.
            image:SetAlpha(0)
            local artwork = frame:CreateTexture(nil, "ARTWORK")
            artwork:SetPoint("TOPLEFT", 4, -4)
            artwork:SetPoint("BOTTOMRIGHT", -4, 4)
            artwork:SetTexture(media .. "BattleShout.tga")
            artwork:SetTexCoord(0, 1, 0, 1)
            roundIcon(frame, artwork)
            iconImages[#iconImages + 1] = artwork
            applyIcon()
            local countdown = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
            countdown:SetPoint("CENTER")
            countdown:SetShadowColor(0, 0, 0, 1)
            countdown:SetShadowOffset(1, -1)
            frame:SetDurationText(countdown)
        end,
    })
    container:SetUnit("player")
    nativeContainer = container
end

local function findAura()
    if not issecretvalue or not C_UnitAuras or not C_UnitAuras.GetPlayerAuraBySpellID
        or not C_Spell or not C_Spell.DoesSpellExist or not C_Secrets
        or not C_Secrets.ShouldSpellAuraBeSecret then
        return nil, true
    end
    local restricted = false
    for _, id in ipairs(ranks) do
        if C_Spell.DoesSpellExist(id) then
            if C_Secrets.ShouldSpellAuraBeSecret(id) then
                restricted = true
            else
                local aura = C_UnitAuras.GetPlayerAuraBySpellID(id)
                if issecretvalue(aura) then
                    restricted = true
                elseif aura then
                    return aura, false
                end
            end
        end
    end
    return nil, restricted
end

local previousState
local previousKnownState
local stateText = panel:CreateFontString("TankToolsForeverShoutState", "OVERLAY", "GameFontHighlightSmall")
stateText:SetPoint("TOPLEFT", 20, -340)
stateText:SetWidth(392)
stateText:SetJustifyH("LEFT")
local function update()
    if not settings or legacyActive or TankAlertsForeverDB.paused or (settings.hideIcon and not settings.sound) then return end
    local aura, restricted = findAura()
    local state = restricted and "unknown" or (aura and "present" or "missing")
    if state == "missing" and previousKnownState == "present" then
        if settings.sound then playAlertSound()
        else lastSoundResult = L("Звук выключен в настройках") end
    end
    -- Unknown is not missing and must not erase the last public observation.
    -- Alert only once we actually observe public absence, never on a guessed timer.
    if state ~= "unknown" then previousKnownState = state end
    previousState = state
    local labels = {present = L("Крик есть"), missing = L("Крика нет"), unknown = L("Данные крика недоступны")}
    if state == "present" then stateText:SetTextColor(0.45, 0.96, 0.77)
    elseif state == "missing" then stateText:SetTextColor(1, 0.68, 0.32)
    else stateText:SetTextColor(0.76, 0.79, 0.84) end
    stateText:SetText(labels[state] .. "\n" .. lastSoundResult)
    timeText:SetText("")
    if aura then
        local expires = aura.expirationTime
        if not issecretvalue(expires) and type(expires) == "number" and expires > 0 then
            timeText:SetText(tostring(math.max(0, math.ceil(expires - GetTime()))))
        end
    end
    icon:SetDesaturated(nativeContainer ~= nil or state ~= "present")
    if nativeContainer then
        timeText:SetText("")
        outline:SetVertexColor(1, 0.22, 0.15, 1)
    elseif state == "present" then
        outline:SetVertexColor(0.2, 1, 0.35, 1)
    elseif state == "unknown" then
        outline:SetVertexColor(1, 0.75, 0.2, 1)
    else
        outline:SetVertexColor(1, 0.22, 0.15, 1)
    end
    if not settings.hideIcon then button:Show() end
end

local function checkbox(label, y, key)
    local check = CreateFrame("CheckButton", "TankToolsForeverShout_" .. key, panel, "UICheckButtonTemplate")
    check:SetPoint("TOPLEFT", 15, y - 20)
    TankToolsForeverStyle.Check(check)
    check.Text:SetText(label)
    check:SetScript("OnClick", function(self)
        settings[key] = self:GetChecked() == true
        self.paintSwitch(settings[key])
        if key == "hideIcon" or key == "sound" then TankToolsForeverRefreshShout(); return end
        update()
    end)
    return check
end
local sound = checkbox(L("Звук, когда крик спал"), -35, "sound")
local locked = checkbox(L("Закрепить положение"), -65, "locked")
local hidden = checkbox(TankAlertsForeverDB.language == "en" and "Hide icon" or "Скрыть значок", -157, "hideIcon")
hidden:ClearAllPoints()
hidden:SetPoint("TOPLEFT", 188, -177)
local soundPicker = CreateFrame("Button", "TankAlertsForeverShoutSoundPicker", panel, "UIPanelButtonTemplate")
soundPicker:SetSize(300, 24)
soundPicker:SetPoint("TOPLEFT", 20, -232)
TankToolsForeverStyle.Button(soundPicker)
soundPicker:SetScript("OnClick", function(self)
    settings.soundChoice = settings.soundChoice % #soundNames + 1
    self:SetText(soundNames[settings.soundChoice])
    playAlertSound()
end)
local soundTest = CreateFrame("Button", "TankAlertsForeverShoutSoundTest", panel, "UIPanelButtonTemplate")
soundTest:SetSize(70, 22)
soundTest:SetPoint("TOPLEFT", 330, -232)
TankToolsForeverStyle.Button(soundTest)
soundTest:SetText(L("Тест"))
soundTest:SetScript("OnClick", playAlertSound)

local volumeSlider = CreateFrame("Slider", "TankAlertsForeverShoutVolume", panel, "OptionsSliderTemplate")
volumeSlider:SetPoint("TOPLEFT", 23, -292)
volumeSlider:SetWidth(375)
volumeSlider:SetMinMaxValues(0, 100)
volumeSlider:SetValueStep(10)
volumeSlider:SetObeyStepOnDrag(true)
volumeSlider.Low:SetText("0%")
volumeSlider.High:SetText("100%")
volumeSlider:SetScript("OnValueChanged", function(self, value)
    if not settings then return end
    settings.volume = math.floor(math.min(100, math.max(0, value)) / 10 + 0.5) * 10
    self.Text:SetText(L("Громкость крика: ") .. settings.volume .. "%")
end)

local size = CreateFrame("Slider", "TankAlertsForeverShoutSize", panel, "OptionsSliderTemplate")
size:SetPoint("TOPLEFT", 23, -140)
size:SetWidth(234)
size:SetMinMaxValues(36, 120)
size:SetValueStep(1)
size:SetObeyStepOnDrag(true)
size.Low:SetText("36")
size.High:SetText("120")
size:SetScript("OnValueChanged", function(self, value)
    if not settings then return end
    settings.size = math.floor(value + 0.5)
    self.Text:SetText(L("Размер иконки: ") .. settings.size)
    button:SetSize(settings.size, settings.size)
    sample:SetSize(settings.size - 8, settings.size - 8)
end)

local reset = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
reset:SetSize(160, 24)
reset:SetPoint("TOPLEFT", 20, -180)
reset:SetText(L("Вернуть в центр"))
TankToolsForeverStyle.Button(reset)
reset:SetScript("OnClick", function()
    settings.x, settings.y = defaults.x, defaults.y
    applyLayout()
end)
local hint = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
hint:SetPoint("BOTTOMLEFT", 20, 20)
hint:SetText(L("ЛКМ + перетаскивание — переместить\nПКМ — открыть настройки"))

local iconPicker = CreateFrame("Button", "TankToolsForeverShoutIconPicker", panel, "UIPanelButtonTemplate")
iconPicker:SetSize(390, 26)
iconPicker:SetPoint("TOPLEFT", 20, -405)
TankToolsForeverStyle.Button(iconPicker)
local function updateIconLabel()
    iconPicker:SetText(L("Иконка: ") .. iconNames[settings.iconChoice])
end
iconPicker:SetScript("OnClick", function()
    if not settings then return end
    settings.iconChoice = settings.iconChoice % #iconPaths + 1
    applyIcon()
    updateIconLabel()
end)
local function toggleOptions()
    if not settings then return end
    if legacyActive then
        print(L("TankAlertsForever: настройки крика перенесены. Отключи отдельный ShoutStatusForever и выполни /reload."))
        return
    end
    updateIconLabel()
    TankToolsForeverStyle.SetSwitch(sound, settings.sound)
    TankToolsForeverStyle.SetSwitch(locked, settings.locked)
    TankToolsForeverStyle.SetSwitch(hidden, settings.hideIcon == true)
    soundPicker:SetText(soundNames[settings.soundChoice])
    size:SetValue(settings.size)
    volumeSlider:SetValue(settings.volume)
    panel:Show()
    update()
end
panel:SetScript("OnHide", update)
button:SetScript("OnClick", function()
    if TankToolsForeverShowTab then TankToolsForeverShowTab("shout") else toggleOptions() end
end)
button:SetScript("OnDragStart", function(self)
    if settings and not settings.locked then self:StartMoving() end
end)
local function stopMoving(self)
    self:StopMovingOrSizing()
    if not settings then return end
    local x, y = self:GetCenter()
    local parentX, parentY = UIParent:GetCenter()
    if x and y and parentX and parentY then
        settings.x, settings.y = x - parentX, y - parentY
        applyLayout()
    end
end
button:SetScript("OnDragStop", stopMoving)
button:SetScript("OnHide", function(self) self:StopMovingOrSizing() end)
button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L("Боевой крик"))
    GameTooltip:AddLine(L("ЛКМ + перетаскивание — переместить"), 1, 1, 1)
    GameTooltip:AddLine(L("ПКМ — настройки"), 1, 1, 1)
    GameTooltip:Show()
end)
button:SetScript("OnLeave", function() GameTooltip:Hide() end)
button:Hide()
SLASH_SHOUTSTATUSFOREVER1 = "/shoutstatus"
SlashCmdList.SHOUTSTATUSFOREVER = function()
    if TankToolsForeverShowTab then TankToolsForeverShowTab("shout") else toggleOptions() end
end
TankAlertsForeverOpenShout = toggleOptions

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterUnitEvent("UNIT_AURA", "player")
local ticker
function TankToolsForeverRefreshShout()
    if not settings or legacyActive then return end
    if TankAlertsForeverDB.paused or (settings.hideIcon and not settings.sound) then
        if ticker then ticker:Cancel(); ticker = nil end
        previousState = nil
        previousKnownState = nil
        lastSoundResult = ""
        local english = TankAlertsForeverDB.language == "en"
        if TankAlertsForeverDB.paused then
            stateText:SetText(english and "Alerts paused" or "Оповещения на паузе")
        else
            stateText:SetText(english and "Icon and sound off" or "Значок и звук отключены")
        end
        button:Hide()
        return
    end
    if settings.hideIcon then
        button:Hide()
    else
        initializeNative()
        button:Show()
    end
    if not ticker then ticker = C_Timer.NewTicker(0.5, update) end
    update()
end
events:SetScript("OnEvent", function(self, event, name)
    if event == "PLAYER_LOGIN" then
        if type(TankAlertsForeverDB) ~= "table" then TankAlertsForeverDB = {} end
        if type(TankAlertsForeverDB.shout) ~= "table" then
            TankAlertsForeverDB.shout = {}
            if type(ShoutStatusForeverDB) == "table" then
                for key in pairs(defaults) do
                    TankAlertsForeverDB.shout[key] = ShoutStatusForeverDB[key]
                end
            end
        end
        settings = TankAlertsForeverDB.shout
        settings.hideIcon = settings.hideIcon == true
        legacyActive = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("ShoutStatusForever") or false
        for key, value in pairs(defaults) do
            if type(settings[key]) ~= type(value) then settings[key] = value end
        end
        if settings.size ~= settings.size then settings.size = defaults.size end
        settings.size = math.min(120, math.max(36, settings.size))
        if settings.volume ~= settings.volume then settings.volume = 100 end
        settings.volume = math.floor(math.min(100, math.max(0, settings.volume)) / 10 + 0.5) * 10
        if settings.soundChoice ~= math.floor(settings.soundChoice)
            or settings.soundChoice < 1 or settings.soundChoice > #soundNames then
            settings.soundChoice = 1
        end
        for _, key in ipairs({"x", "y"}) do
            if settings[key] ~= settings[key] or math.abs(settings[key]) > 10000 then
                settings[key] = defaults[key]
            end
        end
        if settings.iconChoice ~= settings.iconChoice or settings.iconChoice ~= math.floor(settings.iconChoice)
            or settings.iconChoice < 1 or settings.iconChoice > #iconPaths then settings.iconChoice = 2 end
        applyIcon()
        updateIconLabel()
        applyLayout()
        if legacyActive then
            print(L("TankAlertsForever: настройки крика перенесены. Отключи отдельный ShoutStatusForever и выполни /reload."))
        else
            TankToolsForeverRefreshShout()
        end
        self:UnregisterEvent("PLAYER_LOGIN")
        return
    end
    if TankAlertsForeverDB.paused then return end
    if event == "PLAYER_REGEN_ENABLED" and settings and not settings.hideIcon and not legacyActive then initializeNative() end
    update()
end)


end)
