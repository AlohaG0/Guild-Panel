TankToolsForeverRegisterModule(function()
local L = TankToolsForeverText
local spells = {
    [12975] = L("Ни шагу назад"),
    [871] = L("Глухая оборона"),
    [20230] = L("Возмездие"),
}
local kicks = {
    [6552] = L("Зуботычина"), [6554] = L("Зуботычина"),
    [72] = L("Удар щитом"), [1671] = L("Удар щитом"),
    [1672] = L("Удар щитом"), [29704] = L("Удар щитом"),
}
local alert = CreateFrame("Frame", "TankAlertsForeverAlert", UIParent, "BackdropTemplate")
alert:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1})
alert:SetBackdropColor(0.055, 0.055, 0.065, 0.95)
alert:SetBackdropBorderColor(0.86, 0.65, 0.50, 0.8)
alert:SetSize(420, 42)
alert:SetPoint("CENTER", UIParent, "CENTER", 0, 155)
alert:SetFrameStrata("HIGH")
local alertText = alert:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
alertText:SetPoint("CENTER")
alert:Hide()

local hideTimer
local function showScreenAlert(message, testing)
    alert:SetFrameStrata(testing and "FULLSCREEN_DIALOG" or "HIGH")
    if hideTimer then
        hideTimer:Cancel()
    end
    alertText:SetText(message)
    alert:Show()
    hideTimer = C_Timer.NewTimer(2.5, function()
        alert:Hide()
        hideTimer = nil
    end)
end

local C = TankToolsForeverChat
local testStatus
local function sendGroupAlert(message, source, spell)
    return C.Send(message, source or "TEST", spell)
end

local function showAlert(message, groupMessage, defensive, spell)
    if defensive and TankAlertsForeverDB.screenDefensives == true then
        showScreenAlert(message)
    end
    local result = sendGroupAlert(groupMessage, (defensive or spell) and "ABILITY" or "INTERRUPT", spell)
    if testStatus then testStatus:SetText(result) end
end

local panel = CreateFrame("Frame", "TankAlertsForeverPanel", UIParent, "BackdropTemplate")
TankToolsForeverStyle.Panel(panel)
panel:SetSize(440, 508)
panel:SetPoint("CENTER")
panel:SetFrameStrata("DIALOG")
panel:EnableMouse(true)
local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 20, -18)
title:SetTextColor(0.86, 0.65, 0.50)
title:SetText(L("Оповещения в группу"))
local Style = TankToolsForeverStyle
Style.Block(panel, 6, 46, 424, 109)
Style.Block(panel, 6, 270, 424, 76)
Style.Block(panel, 6, 414, 424, 80)
Style.Block(panel, 6, 353, 424, 54)
panel:Hide()
table.insert(UISpecialFrames, panel:GetName())

local experimental = CreateFrame("Frame", "TankToolsForeverExperimental", UIParent)
experimental:SetSize(440, 440)
experimental:Hide()
Style.Block(experimental, 6, 108, 424, 180)
local experimentalTitle = experimental:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
experimentalTitle:SetPoint("TOPLEFT", 20, -18)
experimentalTitle:SetText(L("Экспериментальные функции"))
local experimentalHint = experimental:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
experimentalHint:SetPoint("TOPLEFT", 20, -55)
experimentalHint:SetWidth(400)
experimentalHint:SetJustifyH("LEFT")
experimentalHint:SetText(L("Работа прерываний не подтверждена. Промахи недоступны. Объявления прерываний идут только в выбранный чат при включённой отправке."))
local experimentalStatus = experimental:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
experimentalStatus:SetPoint("TOPLEFT", 20, -305)
experimentalStatus:SetWidth(400)
experimentalStatus:SetJustifyH("LEFT")
local function option(label, offset, key, parent)
    local checkbox = CreateFrame("CheckButton", key and ("TankToolsForeverOption_" .. key) or nil, parent or panel, "UICheckButtonTemplate")
    checkbox:SetPoint("TOPLEFT", 14, offset - 20)
    TankToolsForeverStyle.Check(checkbox)
    local caption = checkbox:CreateFontString(nil, "OVERLAY", key and "GameFontHighlight" or "GameFontDisable")
    caption:SetPoint("LEFT", checkbox, "RIGHT", 2, 0)
    caption:SetText(label)
    if key then
        checkbox:SetScript("OnClick", function(self)
            TankAlertsForeverDB[key] = self:GetChecked() == true
            self.paintSwitch(self:GetChecked())
            if key == "screenDefensives" and not TankAlertsForeverDB[key] then alert:Hide() end
        end)
    else
        checkbox:Disable()
    end
    return checkbox
end

local defensives = option(L("Защитные способности и Возмездие"), -31, "defensives")
local interrupts = option(L("Успешное прерывание цели"), -100, "interrupts", experimental)
local groupChat = option(L("Сообщать в чат группы или рейда"), -65, "groupChat")
option(L("Мои промахи"), -180, nil, experimental)
option(L("Провал Провокации"), -220, nil, experimental)
local abilityUsed = option(L("Сообщать применение вместо результата"), -140, "abilityUsed", experimental)
local screenDefensives = option(L("Показывать сейвы по центру экрана"), -100, "screenDefensives")
local selectedExample = Style.Examples(panel, spells)

testStatus = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
testStatus:SetPoint("TOPLEFT", 16, -355)
testStatus:SetWidth(400)
testStatus:SetHeight(50)
C.OnStatus = function(text) testStatus:SetText(text); experimentalStatus:SetText(text) end
testStatus:SetJustifyH("LEFT")
testStatus:SetText(L("Прерывания и недоступные функции перенесены во вкладку Эксперименты."))

local screenTest = CreateFrame("Button", "TankAlertsForeverScreenTest", panel, "UIPanelButtonTemplate")
screenTest:SetSize(195, 24)
screenTest:SetPoint("TOPLEFT", 16, -315)
TankToolsForeverStyle.Button(screenTest)
screenTest:SetText(L("Тест на экране"))
screenTest:SetScript("OnClick", function()
    if TankAlertsForeverDB.paused then
        testStatus:SetText(TankAlertsForeverDB.language == "en" and "Alerts paused" or "Оповещения на паузе")
        return
    end
    showScreenAlert(selectedExample(), true)
    testStatus:SetText(L("Показано тестовое уведомление."))
end)

local chatTest = CreateFrame("Button", "TankAlertsForeverChatTest", panel, "UIPanelButtonTemplate")
chatTest:SetSize(195, 24)
chatTest:SetPoint("LEFT", screenTest, "RIGHT", 10, 0)
TankToolsForeverStyle.Button(chatTest)
chatTest:SetText(L("Тест в чат"))
chatTest:SetScript("OnClick", function()
    if TankAlertsForeverDB.paused then
        testStatus:SetText(TankAlertsForeverDB.language == "en" and "Alerts paused" or "Оповещения на паузе")
        return
    end
    testStatus:SetText(sendGroupAlert(L("[Тест] Tank Alerts Forever")))
end)

local macroPanel = CreateFrame("Frame", "TankAlertsForeverMacros", UIParent, "BackdropTemplate")
TankToolsForeverStyle.Panel(macroPanel)
macroPanel:SetSize(440, 280)
TankToolsForeverStyle.Block(macroPanel, 8, 110, 416, 108)
macroPanel:SetPoint("CENTER")
macroPanel:SetFrameStrata("DIALOG")
macroPanel:EnableMouse(true)
macroPanel:Hide()
table.insert(UISpecialFrames, "TankAlertsForeverMacros")
local macroTitle = macroPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
macroTitle:SetPoint("TOPLEFT", 20, -18)
macroTitle:SetText(L("Анонс по нажатию способности"))
macroTitle:SetTextColor(0.86, 0.65, 0.50)
local macroText = CreateFrame("EditBox", "TankAlertsForeverMacroText", macroPanel)
macroText:SetPoint("TOPLEFT", 22, -115)
macroText:SetSize(390, 95)
macroText:SetMultiLine(true)
macroText:SetAutoFocus(false)
macroText:SetFontObject("ChatFontNormal")
macroText:SetMaxLetters(255)
macroText:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
local macroSpell, macroRaid = L("Ни шагу назад"), false
local channelButton
local function refreshMacro()
    if channelButton then channelButton:SetText(C.Label()) end
    local channel = C.Resolve() or (TankAlertsForeverDB.chatChannel ~= "AUTO" and TankAlertsForeverDB.chatChannel) or "PARTY"
    local command = ({PARTY = "p", RAID = "ra", INSTANCE_CHAT = "i", RAID_WARNING = "rw"})[channel] or "p"
    macroText:SetText("#showtooltip " .. macroSpell .. "\n/cast " .. macroSpell
        .. "\n/stopmacro [nogroup]\n/" .. command .. L(" Использую: ") .. macroSpell)
    macroText:HighlightText()
end
for i, name in ipairs({L("Ни шагу назад"), L("Глухая оборона"), L("Возмездие")}) do
    local choose = CreateFrame("Button", nil, macroPanel, "UIPanelButtonTemplate")
    choose:SetSize(126, 24)
    choose:SetPoint("TOPLEFT", 20 + (i - 1) * 132, -55)
    TankToolsForeverStyle.Button(choose)
    choose:SetText(name)
    choose:SetScript("OnClick", function() macroSpell = name; refreshMacro() end)
end
channelButton = CreateFrame("Button", nil, macroPanel, "UIPanelButtonTemplate")
channelButton:SetSize(390, 24)
channelButton:SetPoint("TOPLEFT", 20, -85)
TankToolsForeverStyle.Button(channelButton)
channelButton:SetText(L("Канал: группа"))
channelButton:SetText(C.Label())
channelButton:SetScript("OnClick", function(self)
    C.Cycle()
    self:SetText(C.Label())
    refreshMacro()
end)
local macroHint = macroPanel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
macroHint:SetPoint("BOTTOMLEFT", 20, 20)
macroHint:SetText(L("Скопируй в /macro и вынеси на панель. Отключи автоанонс.\nСообщение означает нажатие, успех применения не проверяется."))
C.Attach(panel)
TankToolsForeverRefreshExperimental = function()
    TankToolsForeverStyle.SetSwitch(interrupts, TankAlertsForeverDB.interrupts ~= false)
    TankToolsForeverStyle.SetSwitch(abilityUsed, TankAlertsForeverDB.abilityUsed == true)
end
local function togglePanel()
    if panel:IsShown() then
        panel:Hide()
        return
    end
    TankToolsForeverStyle.SetSwitch(screenDefensives, TankAlertsForeverDB.screenDefensives == true)
    TankToolsForeverStyle.SetSwitch(defensives, TankAlertsForeverDB.defensives ~= false)
    TankToolsForeverStyle.SetSwitch(interrupts, TankAlertsForeverDB.interrupts ~= false)
    TankToolsForeverStyle.SetSwitch(groupChat, TankAlertsForeverDB.groupChat ~= false)
    TankToolsForeverStyle.SetSwitch(abilityUsed, TankAlertsForeverDB.abilityUsed == true)

    -- Preserve the last send result when the user opens settings.
    panel:Show()
end

TankAlertsForeverTogglePanel = togglePanel
TankToolsForeverRefreshMacro = refreshMacro

local events = CreateFrame("Frame", "TankAlertsForeverEvents")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("ADDON_ACTION_BLOCKED")
events:RegisterEvent("ADDON_ACTION_FORBIDDEN")
events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
events:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "target", "focus")
events:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "target", "focus")
events:SetScript("OnEvent", function(self, event, unit, castOrFunction, spellID, interruptedBy)
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        C.Block(unit, castOrFunction)
        return
    end
    if event == "ADDON_LOADED" then
        if unit == "TankAlertsForever" then
            if type(TankAlertsForeverDB) ~= "table" then
                TankAlertsForeverDB = {}
            end
            self:UnregisterEvent("ADDON_LOADED")
        end
        return
    end

    local settings = TankAlertsForeverDB
    if settings and settings.paused then return end
    if not settings or not issecretvalue or issecretvalue(unit) then
        return
    end
    if event == "UNIT_SPELLCAST_SUCCEEDED" and unit == "player" then
        if issecretvalue(spellID) then
            C.Record(C.New("ABILITY"), "HIDDEN_ID")
            return
        end
        if (spells[spellID] and settings.defensives == false)
            or (kicks[spellID] and (settings.interrupts == false or not settings.abilityUsed)) then
            C.Record(C.New("ABILITY", spellID), "FILTERED")
        end
        local kick = kicks[spellID]
        if kick then
            if settings.interrupts ~= false and settings.abilityUsed then
                showAlert(L("Применено: ") .. kick, L("Применил: ") .. kick, false, spellID)
            end
        end
        if settings.defensives ~= false and not issecretvalue(spellID) then
            local name = spells[spellID]
            if name then
                showAlert(name .. L(" — применено"), L("Применил: ") .. name, true, spellID)
            end
        end
    elseif (event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_CHANNEL_STOP")
        and (unit == "target" or unit == "focus") then
        if issecretvalue(interruptedBy) then
            return
        end
        if type(interruptedBy) ~= "string" then
            return
        end
        local playerGUID = UnitGUID("player")
        if not issecretvalue(playerGUID) and interruptedBy == playerGUID then
            if settings.interrupts ~= false and not settings.abilityUsed then
                showAlert(L("Каст прерван"), L("Прервал каст!"))
            end
        end
    end
end)

end)
