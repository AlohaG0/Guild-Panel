TankToolsForeverRegisterModule(function()
local L = TankToolsForeverText
local C = {rows = {}, pending = {}, sequence = 0, blocked = false}
TankToolsForeverChat = C
local function secret(v) return issecretvalue and issecretvalue(v) end
local labels = {AUTO = L("Автоматически"), PARTY = L("Группа /p"), RAID = L("Рейд /ra"),
    INSTANCE_CHAT = L("Группа подземелья /i"), RAID_WARNING = L("Объявление рейду /rw")}
C.channels = {"AUTO", "PARTY", "RAID", "INSTANCE_CHAT", "RAID_WARNING"}
function C.Label() return labels[TankAlertsForeverDB.chatChannel] or labels.AUTO end
function C.Resolve()
    local chosen = TankAlertsForeverDB.chatChannel or "AUTO"
    if chosen == "AUTO" then
        if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
        if IsInRaid() then return "RAID" end
        if IsInGroup() then return "PARTY" end
        return nil, "NO_GROUP"
    elseif chosen == "PARTY" then
        if IsInGroup() then return chosen end
        return nil, "NO_GROUP"
    elseif chosen == "INSTANCE_CHAT" then
        if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return chosen end
        return nil, "NO_INSTANCE_GROUP"
    elseif chosen == "RAID" or chosen == "RAID_WARNING" then
        if not IsInRaid() then return nil, "NO_RAID" end
        if chosen == "RAID_WARNING" then
            local allowed = (UnitIsGroupLeader and UnitIsGroupLeader("player"))
                or (UnitIsGroupAssistant and UnitIsGroupAssistant("player"))
            if secret(allowed) or not allowed then return nil, "NO_PERMISSION" end
        end
        return chosen
    end
    return nil, "INVALID_CHANNEL"
end
local messages = {
    EVENT = L("Событие способности получено"), MATCH = L("Способность распознана"),
    HIDDEN_ID = L("Клиент скрыл ID способности; отправки не было"),
    DISABLED = L("Отправка в чат выключена"), FILTERED = L("Тип оповещения выключен"),
    NO_GROUP = L("Нет группы"), NO_RAID = L("Нет рейда"), NO_INSTANCE_GROUP = L("Нет группы подземелья"),
    NO_PERMISSION = L("Нет прав на объявление рейду"), INVALID_CHANNEL = L("Неверный канал"),
    THROTTLED = L("Повтор менее чем через 3 секунды"), NO_API = L("API чата недоступен"),
    CALL = L("Вызван API; доставка не подтверждена"), ERROR = L("Ошибка API отправки"),
    BLOCKED = L("Клиент заблокировал отправку до /reload"),
    ECHO = L("Собственное сообщение получено из чата"),
    NO_ECHO = L("Подтверждение не получено; доставка неизвестна"),
    ECHO_HIDDEN = L("Подтверждение недоступно: данные чата скрыты"),
}
function C.New(source, spell)
    C.sequence = C.sequence + 1
    local id = {number = C.sequence, source = source or "TEST", spell = spell or 0, channel = "-"}
    return id
end
function C.Record(id, code)
    local names = {[12975] = L("Ни шагу назад"), [871] = L("Глухая оборона"), [20230] = L("Возмездие"),
        [6552] = L("Зуботычина"), [6554] = L("Зуботычина"), [72] = L("Удар щитом"),
        [1671] = L("Удар щитом"), [1672] = L("Удар щитом"), [29704] = L("Удар щитом")}
    local text = string.format("%.1f #%d %s spell=%d %s %s: %s", GetTime(), id.number,
        id.source, id.spell, names[id.spell] or "-", id.channel, messages[code] or code)
    C.lastStatus = text
    if C.OnStatus then C.OnStatus(text) end
    if TankAlertsForeverDB.diagnostics then
        C.rows[#C.rows + 1] = text
        if #C.rows > 30 then table.remove(C.rows, 1) end
    end
    return text
end
function C.Clear()
    C.rows = {}; C.pending = {}
end
function C.Report()
    return "Tank Tools Forever 1.1.6\n" .. table.concat(C.rows, "\n")
end
local sent = {}
function C.Send(text, source, spell)
    local id = C.New(source, spell)
    if source == "ABILITY" then C.Record(id, "EVENT"); C.Record(id, "MATCH") end
    local channel, reason = C.Resolve()
    id.channel = channel or (TankAlertsForeverDB.chatChannel or "AUTO")
    if TankAlertsForeverDB.paused or TankAlertsForeverDB.groupChat == false then return C.Record(id, "DISABLED") end
    if not channel then return C.Record(id, reason) end
    if C.blocked then return C.Record(id, "BLOCKED") end
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    if not send then return C.Record(id, "NO_API") end
    local now = GetTime()
    local key = channel .. "\n" .. text
    if sent[key] and now - sent[key] < 3 then return C.Record(id, "THROTTLED") end
    -- Pending entries contain only our generated text; never store incoming chat.
    local entry
    if TankAlertsForeverDB.diagnostics then
        entry = {id = id, text = text, channel = channel, expires = now + 10}
        C.pending[#C.pending + 1] = entry
        if #C.pending > 30 then table.remove(C.pending, 1) end
    end
    C.active = id
    C.lastAttempt = id
    C.Record(id, "CALL")
    local ok = pcall(send, text, channel)
    C.active = nil
    if not ok then C.blocked = true end
    if not ok or C.blocked then
        if entry then entry.failed = true end
        return C.Record(id, ok and "BLOCKED" or "ERROR")
    end
    sent[key] = now
    return C.lastStatus
end
function C.Block(addon, api)
    if secret(addon) or secret(api) or addon ~= "TankAlertsForever" then return end
    if api == nil or api == "SendChatMessage" or api == "C_ChatInfo.SendChatMessage"
        or api == "SendChatMessage()" or api == "C_ChatInfo.SendChatMessage()" then
        C.blocked = true
        local id = C.active or C.lastAttempt or C.New("CLIENT")
        for _, entry in ipairs(C.pending) do if entry.id == id then entry.failed = true end end
        C.Record(id, "BLOCKED")
    end
end
local eventChannels = {CHAT_MSG_PARTY = "PARTY", CHAT_MSG_PARTY_LEADER = "PARTY",
    CHAT_MSG_RAID = "RAID", CHAT_MSG_RAID_LEADER = "RAID", CHAT_MSG_RAID_WARNING = "RAID_WARNING",
    CHAT_MSG_INSTANCE_CHAT = "INSTANCE_CHAT", CHAT_MSG_INSTANCE_CHAT_LEADER = "INSTANCE_CHAT"}
local events = CreateFrame("Frame", "TankToolsForeverChatEvents")
for event in pairs(eventChannels) do events:RegisterEvent(event) end
events:SetScript("OnEvent", function(_, event, ...)
    if TankAlertsForeverDB.paused or not TankAlertsForeverDB.diagnostics or #C.pending == 0 then return end
    local text, guid = select(1, ...), select(12, ...)
    if (C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown())
        or secret(text) or secret(guid) then
        -- Do not associate opaque incoming data with any attempted message.
        if not C.hiddenNoted then C.hiddenNoted = true; C.Record(C.New("CHAT"), "ECHO_HIDDEN") end
        return
    end
    if type(text) ~= "string" or type(guid) ~= "string" or not UnitGUID then return end
    local own = UnitGUID("player")
    if secret(own) or guid ~= own then return end
    local now = GetTime()
    for i = #C.pending, 1, -1 do
        local p = C.pending[i]
        if not p.failed and now <= p.expires and p.channel == eventChannels[event] and p.text == text then
            table.remove(C.pending, i)
            C.Record(p.id, "ECHO")
            break
        end
    end
end)
local elapsed = 0
function C.Cycle()
    local index = 1
    for i, value in ipairs(C.channels) do if value == TankAlertsForeverDB.chatChannel then index = i end end
    TankAlertsForeverDB.chatChannel = C.channels[index % #C.channels + 1]
    if C.RefreshControls then C.RefreshControls() end
end
function C.Attach(panel)
    local destination = CreateFrame("Button", "TankToolsForeverChatChannel", panel, "UIPanelButtonTemplate")
    destination:SetSize(400, 26)
    destination:SetPoint("TOPLEFT", 16, -280)
    TankToolsForeverStyle.Button(destination)
    C.RefreshControls = function() destination:SetText(L("Куда отправлять: ") .. C.Label()) end
    C.RefreshControls()
    destination:SetScript("OnClick", C.Cycle)
    local diagnostic = CreateFrame("CheckButton", "TankToolsForeverDiagnosticsToggle", panel, "UICheckButtonTemplate")
    diagnostic:SetPoint("TOPLEFT", 14, -420)
    TankToolsForeverStyle.Check(diagnostic)
    local caption = diagnostic:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    caption:SetPoint("LEFT", diagnostic, "RIGHT", 2, 0)
    caption:SetText(L("Диагностика чата (последние 30 записей)"))
    TankToolsForeverStyle.SetSwitch(diagnostic, TankAlertsForeverDB.diagnostics == true)
    diagnostic:SetScript("OnClick", function(self)
        TankAlertsForeverDB.diagnostics = self:GetChecked() == true
        self.paintSwitch(self:GetChecked())
        if not TankAlertsForeverDB.diagnostics then C.Clear() end
        C.hiddenNoted = false
    end)
    local report = CreateFrame("Frame", "TankToolsForeverChatReport", panel, "BackdropTemplate")
    TankToolsForeverStyle.Panel(report)
    report:SetSize(420, 450)
    report:SetPoint("TOPLEFT", 0, 0)
    report:SetFrameStrata("FULLSCREEN_DIALOG")
    report:EnableMouse(true)
    report:Hide()
    local hint = report:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    hint:SetPoint("TOPLEFT", 12, -35)
    hint:SetText(L("Ctrl+C - скопировать отчёт. Переписка не сохраняется."))
    local scroll = CreateFrame("ScrollFrame", nil, report, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 12, -65)
    scroll:SetPoint("BOTTOMRIGHT", -32, 12)
    local edit = CreateFrame("EditBox", "TankToolsForeverChatReportText", scroll)
    edit:SetWidth(365)
    edit:SetHeight(1500)
    edit:SetFontObject("ChatFontNormal")
    edit:SetMultiLine(true)
    edit:SetMaxLetters(20000)
    edit:SetAutoFocus(false)
    edit:SetScript("OnEscapePressed", function() report:Hide() end)
    scroll:SetScrollChild(edit)
    local copy = CreateFrame("Button", "TankToolsForeverCopyChatReport", panel, "UIPanelButtonTemplate")
    copy:SetPoint("TOPLEFT", 16, -455)
    copy:SetSize(195, 26)
    TankToolsForeverStyle.Button(copy)
    copy:SetText(L("Скопировать отчёт"))
    copy:SetScript("OnClick", function()
        edit:SetText(C.Report()); report:Show(); edit:SetFocus(); edit:HighlightText()
    end)
    local clear = CreateFrame("Button", "TankToolsForeverClearChatReport", panel, "UIPanelButtonTemplate")
    clear:SetPoint("LEFT", copy, "RIGHT", 10, 0)
    clear:SetSize(195, 26)
    TankToolsForeverStyle.Button(clear)
    clear:SetText(L("Очистить отчёт"))
    clear:SetScript("OnClick", function() C.Clear(); edit:SetText(C.Report()) end)
end
events:SetScript("OnUpdate", function(_, dt)
    if TankAlertsForeverDB.paused or not TankAlertsForeverDB.diagnostics then return end
    elapsed = elapsed + dt
    if elapsed < 1 then return end
    elapsed = 0
    for i = #C.pending, 1, -1 do
        local p = C.pending[i]
        if p.failed or GetTime() > p.expires then
            table.remove(C.pending, i)
            if not p.failed then C.Record(p.id, "NO_ECHO") end
        end
    end
end)
end)
