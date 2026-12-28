-- Original styling inspired by dark, bronze-accented EllesmereUI Forever.
-- Uses only stock game textures and fonts.
if TankToolsForeverStyle then return end
TankToolsForeverStyle = {}
local Style = TankToolsForeverStyle
local r, g, b = 0.86, 0.65, 0.50
local backdrop = {bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1}

function Style.Button(frame)
    for _, key in ipairs({"Left", "Middle", "Right"}) do
        if frame[key] then frame[key]:Hide() end
    end
    local normal = frame:GetNormalTexture()
    if normal then normal:Hide() end
    local pushed = frame:GetPushedTexture()
    if pushed then pushed:Hide() end
    local background = frame:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.145, 0.17, 0.21, 1)
    local accent = frame:CreateTexture(nil, "BORDER")
    accent:SetPoint("BOTTOMLEFT")
    accent:SetPoint("BOTTOMRIGHT")
    accent:SetHeight(1)
    accent:SetColorTexture(0.34, 0.38, 0.43, 1)
    frame:SetScript("OnEnter", function()
        background:SetColorTexture(0.31, 0.225, 0.15, 1)
    end)
    frame:SetScript("OnLeave", function()
        background:SetColorTexture(0.145, 0.17, 0.21, 1)
    end)
end
function Style.Panel(frame)
    local name = frame:GetName()
    if name == "TankAlertsForeverPanel" or name == "TankAlertsForeverShoutOptions" or name == "TankAlertsForeverMacros" then return end
    frame:SetBackdrop(backdrop)
    frame:SetBackdropColor(0.065, 0.078, 0.102, 1)
    frame:SetBackdropBorderColor(0.55, 0.41, 0.26, 1)
    local stripe = frame:CreateTexture(nil, "ARTWORK")
    stripe:SetPoint("TOPLEFT", 1, -1)
    stripe:SetPoint("TOPRIGHT", -1, -1)
    stripe:SetHeight(2)
    stripe:SetColorTexture(r, g, b, 1)
    local close = CreateFrame("Button", nil, frame)
    close:SetSize(24, 24)
    close:SetPoint("TOPRIGHT", -8, -8)
    local text = close:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    text:SetPoint("CENTER")
    text:SetText("×")
    Style.Button(close)
    close:SetScript("OnClick", function() frame:Hide() end)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
end

function Style.Block(parent, x, y, width, height, red, green, blue)
    local fill = parent:CreateTexture(nil, "BACKGROUND")
    fill:SetPoint("TOPLEFT", x, -y)
    fill:SetSize(width, height)
    fill:SetColorTexture(red or 0.094, green or 0.114, blue or 0.145, 1)
    return fill
end

function Style.Icon(parent, path, x, y, size)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(size, size)
    icon:SetPoint("TOPLEFT", x, -y)
    icon:SetTexture("Interface\\Icons\\" .. path)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
end

-- Keep the native CheckButton responsible for clicks and checked state.
function Style.Check(frame)
    frame:SetSize(36, 30)
    for _, texture in ipairs({"Normal", "Pushed", "Checked", "DisabledChecked", "Highlight"}) do
        local get = frame["Get" .. texture .. "Texture"]
        local region = get and get(frame)
        if region then region:SetAlpha(0) end
    end
    local rail = Style.Block(frame, 2, 7, 32, 16)
    local thumb = frame:CreateTexture(nil, "ARTWORK")
    thumb:SetSize(12, 12)
    frame.paintSwitch = function(on)
        thumb:ClearAllPoints()
        if on then
            rail:SetColorTexture(0.12, 0.38, 0.34, 1)
            thumb:SetColorTexture(0.45, 0.96, 0.77, 1)
            thumb:SetPoint("RIGHT", -4, 0)
        else
            rail:SetColorTexture(0.21, 0.24, 0.29, 1)
            thumb:SetColorTexture(0.66, 0.70, 0.76, 1)
            thumb:SetPoint("LEFT", 4, 0)
        end
    end
    frame.paintSwitch(false)
end

function Style.SetSwitch(frame, on)
    frame:SetChecked(on)
    frame.paintSwitch(on)
end

function Style.Examples(panel, spells)
    local L = TankToolsForeverText
    -- Local examples never call the chat or spell APIs.
    local preview = panel:CreateFontString("TankToolsForeverExample", "OVERLAY", "GameFontHighlight")
    preview:SetPoint("TOP", -4, -246)
    local message
    local lines = {}
    local function selectExample(name)
        for spell, line in pairs(lines) do
            if spell == name then line:Show() else line:Hide() end
        end
        message = "[" .. L("Тест") .. "] " .. name .. L(" — применено")
        preview:SetText(message)
    end
    local artwork = {"Spell_Holy_AshesToAshes", "Ability_Warrior_ShieldWall", "Ability_Warrior_Challange"}
    for i, id in ipairs({12975, 871, 20230}) do
        local name = spells[id]
        local card = CreateFrame("Button", "TankToolsForeverExample" .. i, panel, "UIPanelButtonTemplate")
        card:SetSize(128, 72)
        card:SetPoint("TOPLEFT", 16 + (i - 1) * 136, -164)
        Style.Button(card)
        Style.Icon(card, artwork[i], 47, 8, 34)
        local line = card:CreateTexture(nil, "OVERLAY")
        line:SetPoint("BOTTOMLEFT")
        line:SetPoint("BOTTOMRIGHT")
        line:SetHeight(2)
        line:SetColorTexture(1, 0.68, 0.32, 1)
        lines[name] = line
        local caption = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        caption:SetPoint("BOTTOM", 0, 9)
        caption:SetText(name)
        card:SetScript("OnClick", function() selectExample(name) end)
    end
    selectExample(spells[12975])
    return function() return message end
end
