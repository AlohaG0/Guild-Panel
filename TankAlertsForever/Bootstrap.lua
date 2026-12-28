TankToolsForeverRegisterModule(function()
local L = TankToolsForeverText
-- Keep settings access available even if a later module fails to load.
local function openTools()
    TankAlertsForeverDB = TankAlertsForeverDB or {}
    if TankAlertsForeverTogglePanel then
        TankAlertsForeverTogglePanel()
    else
        print("Tank Tools Forever: settings module did not load. Enable Lua errors with /console scriptErrors 1, then /reload.")
    end
end
SLASH_TANKALERTSFOREVER1 = "/tankalerts"
SLASH_TANKALERTSFOREVER2 = "/tanktools"
SlashCmdList.TANKALERTSFOREVER = function(message)
    local key = (message or ""):match("^%s*(%a+)")
    if key and TankToolsForeverShowTab then
        TankToolsForeverShowTab(key:lower())
    else
        openTools()
    end
end

local launcher = CreateFrame("Button", "TankAlertsForeverLauncher", Minimap)
launcher:SetSize(30, 30)
launcher:SetFrameStrata("HIGH")
launcher:SetFrameLevel(100)
launcher:SetClampedToScreen(true)
launcher:EnableMouse(true)
launcher:RegisterForClicks("LeftButtonUp")
launcher:RegisterForDrag("RightButton")
launcher:SetNormalTexture("Interface\\Icons\\Ability_Warrior_ShieldWall")
launcher:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")
launcher:SetScript("OnClick", openTools)
local function position()
    -- Minimap collectors reparent and position this button in their flyout.
    -- Do not pull it out of that layout or show it while the flyout is closed.
    local parent = launcher:GetParent()
    if parent and parent ~= Minimap then return end
    if TankAlertsForeverDB and TankAlertsForeverDB.hideLauncher then launcher:Hide(); return end
    local angle = TankAlertsForeverDB and TankAlertsForeverDB.launcherAngle
    if type(angle) ~= "number" or not (math.abs(angle) <= math.pi) then angle = -math.pi / 4 end
    launcher:ClearAllPoints()
    launcher:SetPoint("CENTER", Minimap, "CENTER",
        math.cos(angle) * (Minimap:GetWidth() / 2 + 10),
        math.sin(angle) * (Minimap:GetHeight() / 2 + 10))
    launcher:Show()
end
TankToolsForeverPositionLauncher = position
SLASH_TANKTOOLSRESETBUTTON1 = "/tankbutton"
SlashCmdList.TANKTOOLSRESETBUTTON = function()
    TankAlertsForeverDB = TankAlertsForeverDB or {}
    TankAlertsForeverDB.hideLauncher = false
    TankAlertsForeverDB.launcherAngle = -math.pi / 4
    launcher:SetParent(Minimap)
    position()
end
local function drag()
    local cx, cy = Minimap:GetCenter()
    if not cx or not cy then return end
    local x, y = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    x, y = x / scale - cx, y / scale - cy
    if x == 0 and y == 0 then return end
    TankAlertsForeverDB = TankAlertsForeverDB or {}
    TankAlertsForeverDB.launcherAngle = math.atan2(y, x)
    position()
end
launcher:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", drag) end)
launcher:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil); drag() end)
launcher:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
launcher:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("Tank Tools Forever")
    GameTooltip:AddLine("Left click: settings. Right drag: move.", 1, 1, 1)
    GameTooltip:Show()
end)
launcher:SetScript("OnLeave", function() GameTooltip:Hide() end)

local settingsPanel = CreateFrame("Frame", "TankToolsForeverGameSettings", UIParent)
settingsPanel.name = "Tank Tools Forever"
settingsPanel:Hide()
local title = settingsPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 16, -16)
title:SetText("Tank Tools Forever")
local open = CreateFrame("Button", nil, settingsPanel, "UIPanelButtonTemplate")
open:SetSize(260, 28)
open:SetPoint("TOPLEFT", 16, -60)
open:SetText(L("Открыть настройки аддона"))
open:SetScript("OnClick", openTools)
local reset = CreateFrame("Button", nil, settingsPanel, "UIPanelButtonTemplate")
reset:SetSize(260, 28)
reset:SetPoint("TOPLEFT", 16, -100)
reset:SetText(L("Вернуть кнопку к миникарте"))
reset:SetScript("OnClick", SlashCmdList.TANKTOOLSRESETBUTTON)
local registered = false
local function registerSettings()
    if registered then return end
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category = Settings.RegisterCanvasLayoutCategory(settingsPanel, settingsPanel.name)
        Settings.RegisterAddOnCategory(category)
        registered = true
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(settingsPanel)
        registered = true
    end
end
local events = CreateFrame("Frame", "TankToolsForeverBootstrapEvents")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, event)
    registerSettings()
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then position() end
end)

end)
