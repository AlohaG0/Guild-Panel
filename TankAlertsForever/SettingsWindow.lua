TankToolsForeverRegisterModule(function()
local L = TankToolsForeverText
-- One settings window for every entry point; child panels keep their controls.
local host = CreateFrame("Frame", "TankToolsForeverSettingsWindow", UIParent, "BackdropTemplate")
TankToolsForeverStyle.Panel(host)
local Style = TankToolsForeverStyle
host:SetSize(706, 600)
Style.Block(host, 1, 54, 234, 545, 0.078, 0.094, 0.122)
Style.Block(host, 235, 54, 1, 545, 0.23, 0.25, 0.28)
Style.Block(host, 1, 53, 704, 1, 0.35, 0.29, 0.22)
Style.Icon(host, "Ability_Warrior_ShieldWall", 15, 12, 30)
if Style.portrait then
    local portrait = host:CreateTexture(nil, "ARTWORK")
    portrait:SetSize(184, 184)
    portrait:SetPoint("BOTTOMLEFT", 26, 48)
    portrait:SetVertexColor(0.78, 0.8, 0.84, 1)
    portrait:SetTexture(Style.portrait)
end
local footer = host:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
footer:SetPoint("BOTTOMLEFT", 20, 20)
footer:SetText("/tanktools")
local minimap = CreateFrame("Button", "TankToolsForeverMinimapToggle", host, "UIPanelButtonTemplate")
minimap:SetSize(124, 24)
minimap:SetPoint("BOTTOMLEFT", 100, 12)
Style.Button(minimap)
local function launcherLabel()
    local db = TankAlertsForeverDB or {}
    if db.language == "en" then
        minimap:SetText(db.hideLauncher and "Show button" or "Hide button")
    else
        minimap:SetText(db.hideLauncher and "Показать кнопку" or "Скрыть кнопку")
    end
end
minimap:SetScript("OnClick", function()
    TankAlertsForeverDB.hideLauncher = not TankAlertsForeverDB.hideLauncher
    TankToolsForeverPositionLauncher()
    launcherLabel()
end)
host:SetScript("OnShow", launcherLabel)
launcherLabel()
host:SetPoint("CENTER")
host:SetFrameStrata("DIALOG")
host:EnableMouse(true)
host:Hide()
table.insert(UISpecialFrames, "TankToolsForeverSettingsWindow")
local title = host:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 56, -18)
title:SetText("Tank Tools Forever")
local language = CreateFrame("Button", "TankToolsForeverLanguage", host, "UIPanelButtonTemplate")
language:SetSize(150, 22)
language:SetPoint("TOPRIGHT", -44, -14)
TankToolsForeverStyle.Button(language)
language:SetText(TankAlertsForeverDB and TankAlertsForeverDB.language == "en" and "English > Russian" or "Русский > English")
language:SetScript("OnClick", function()
    TankAlertsForeverDB = TankAlertsForeverDB or {}
    TankAlertsForeverDB.language = TankAlertsForeverDB.language == "en" and "ru" or "en"
    ReloadUI()
end)
local ready = TankToolsForeverReady
local pause = CreateFrame("Button", "TankToolsForeverPause", host, "UIPanelButtonTemplate")
pause:SetPoint("TOPRIGHT", -206, -14)
pause:SetSize(164, 22)
Style.Button(pause)
local function updatePause()
    local english = TankAlertsForeverDB and TankAlertsForeverDB.language == "en"
    if TankAlertsForeverDB and TankAlertsForeverDB.paused then
        pause:SetText(english and "Resume alerts" or "Снять с паузы")
    else
        pause:SetText(english and "Pause all alerts" or "Пауза для всех")
    end
end
pause:SetScript("OnClick", function()
    TankAlertsForeverDB.paused = not TankAlertsForeverDB.paused
    updatePause()
    if TankAlertsForeverAlert then TankAlertsForeverAlert:Hide() end
    if TankToolsForeverRefreshShout then TankToolsForeverRefreshShout() end
    if ready then ready.refresh() end
end)
updatePause()
local pages = {
    ready = ready and ready.page,
    group = TankAlertsForeverPanel,
    shout = TankAlertsForeverShoutOptions,
    macros = TankAlertsForeverMacros,
    experimental = TankToolsForeverExperimental,
}
-- Escape closes the whole window, not just its current page.
for i = #UISpecialFrames, 1, -1 do
    local name = UISpecialFrames[i]
    if name == "TankAlertsForeverPanel" or name == "TankAlertsForeverShoutOptions" or name == "TankAlertsForeverMacros" then
        table.remove(UISpecialFrames, i)
    end
end
for _, page in pairs(pages) do
    page:SetParent(host)
    page:ClearAllPoints()
    page:SetPoint("TOP", host, "TOP", 118, -58)
    page:SetMovable(false)
    page:Hide()
end
local refreshGroup = TankAlertsForeverTogglePanel
local refreshShout = TankAlertsForeverOpenShout
local markers = {}
local current
function TankToolsForeverShowTab(key)
    if not pages[key] then key = "group" end
    local selected = pages[key]
    -- Shout can decline to open before login or with the legacy addon enabled.
    if selected == pages.shout then
        refreshShout()
        if not selected:IsShown() then
            if current and host:IsShown() then return end
            key, selected = "group", pages.group
        end
    end
    for _, page in pairs(pages) do
        if page ~= selected or selected == pages.group then page:Hide() end
    end
    if selected == pages.ready then ready.refresh(); selected:Show()
    elseif selected == pages.group then refreshGroup()
    elseif selected == pages.macros then TankToolsForeverRefreshMacro(); selected:Show()
    elseif selected == pages.experimental then TankToolsForeverRefreshExperimental(); selected:Show() end
    current = key
    for name, marker in pairs(markers) do
        if name == key then marker:Show() else marker:Hide() end
    end
    host:Show()
end
local icons = {"Ability_Warrior_ShieldWall", "Ability_Warrior_BattleShout",
    "INV_Scroll_03", "INV_Potion_76", "INV_Shield_06"}
for i, item in ipairs({
    {"group", L("Оповещения в группу")},
    {"shout", L("Боевой крик")},
    {"macros", L("Макросы")},
    {"experimental", L("Эксперименты")},
    ready and {"ready", ready.title},
}) do
    local key = item[1]
    local tab = CreateFrame("Button", "TankToolsForeverTab" .. i, host, "UIPanelButtonTemplate")
    tab:SetSize(214, 48)
    tab:SetPoint("TOPLEFT", 11, -70 - (i - 1) * 56)
    TankToolsForeverStyle.Button(tab)
    tab:SetText(item[2])
    local label = tab:GetFontString()
    if label then
        label:ClearAllPoints()
        label:SetPoint("LEFT", 44, 0)
        label:SetWidth(166)
        label:SetJustifyH("LEFT")
    end
    Style.Icon(tab, icons[i], 10, 11, 26)
    local marker = tab:CreateTexture(nil, "OVERLAY")
    marker:SetPoint("TOPLEFT")
    marker:SetPoint("BOTTOMLEFT")
    marker:SetWidth(3)
    marker:SetColorTexture(1, 0.68, 0.32, 1)
    marker:Hide()
    markers[key] = marker
    tab:SetScript("OnClick", function() TankToolsForeverShowTab(key) end)
end
TankAlertsForeverTogglePanel = function()
    TankToolsForeverShowTab(current or "group")
end
TankAlertsForeverOpenShout = function() TankToolsForeverShowTab("shout") end

end)
