-- Original RU/EN localization. Selection takes effect after a UI reload.
local english = {
    ["Стандартная"] = "Standard",
    ["Оригинал HD"] = "Original HD",
    ["Вариант 1"] = "Variant 1",
    ["Вариант 2"] = "Variant 2",
    ["Вариант 3"] = "Variant 3",
    ["Иконка: "] = "Icon: ",
    ["Звук выключен: громкость 0%"] = "Sound muted: volume 0%",
    ["Ошибка воспроизведения звука"] = "Sound playback failed",
    ["Вызвано воспроизведение звука"] = "Sound playback requested",
    ["Звук выключен в настройках"] = "Sound disabled in settings",
    ["Крик есть"] = "Battle Shout active",
    ["Крика нет"] = "Battle Shout missing",
    ["Данные крика недоступны"] = "Battle Shout data unavailable",
    ["Экспериментальные функции"] = "Experimental features",
    ["Эксперименты"] = "Experimental",
    ["Работа прерываний не подтверждена. Промахи недоступны. Объявления прерываний идут только в выбранный чат при включённой отправке."] = "Interrupt detection is unverified. Miss detection is unavailable. Interrupt announcements use the selected chat only when chat sending is enabled.",
    ["Прерывания и недоступные функции перенесены во вкладку Эксперименты."] = "Interrupts and unavailable features are on the Experimental tab.",
    ["Автоматически"] = "Automatic",
    ["Группа /p"] = "Party /p",
    ["Рейд /ra"] = "Raid /ra",
    ["Группа подземелья /i"] = "Instance group /i",
    ["Объявление рейду /rw"] = "Raid warning /rw",
    ["Событие способности получено"] = "Spell event received",
    ["Способность распознана"] = "Ability matched",
    ["Клиент скрыл ID способности; отправки не было"] = "Spell ID hidden by client; not sent",
    ["Отправка в чат выключена"] = "Chat sending disabled",
    ["Тип оповещения выключен"] = "Announcement type disabled",
    ["Нет группы"] = "No group",
    ["Нет рейда"] = "Not in a raid",
    ["Нет группы подземелья"] = "No instance group",
    ["Нет прав на объявление рейду"] = "No raid warning permission",
    ["Неверный канал"] = "Invalid channel",
    ["Повтор менее чем через 3 секунды"] = "Duplicate within 3 seconds",
    ["API чата недоступен"] = "Chat API unavailable",
    ["Вызван API; доставка не подтверждена"] = "API called; delivery unconfirmed",
    ["Ошибка API отправки"] = "Send API error",
    ["Клиент заблокировал отправку до /reload"] = "Client blocked sending until /reload",
    ["Собственное сообщение получено из чата"] = "Own message received from chat",
    ["Подтверждение не получено; доставка неизвестна"] = "No confirmation received; delivery unknown",
    ["Подтверждение недоступно: данные чата скрыты"] = "Confirmation unavailable: chat data hidden",
    ["Куда отправлять: "] = "Send to: ",
    ["Диагностика чата (последние 30 записей)"] = "Chat diagnostics (last 30 entries)",
    ["Ctrl+C - скопировать отчёт. Переписка не сохраняется."] = "Ctrl+C to copy. No conversation history stored.",
    ["Скопировать отчёт"] = "Copy report",
    ["Очистить отчёт"] = "Clear report",
    [" Использую: "] = " Using: ",
    [" — применено"] = " - used",
    ["API чата недоступен."] = "Chat API unavailable.",
    ["API чата отклонил отправку."] = "Chat API rejected the message.",
    ["Голос: Крик"] = "Voice: Battle Shout",
    ["TankAlertsForever: настройки крика перенесены. Отключи отдельный ShoutStatusForever и выполни /reload."] = "TankAlertsForever: shout settings migrated. Disable standalone ShoutStatusForever and /reload.",
    ["[Тест] Tank Alerts Forever"] = "[Test] Tank Tools Forever",
    ["[Тест] Ни шагу назад — применено"] = "[Test] Last Stand - used",
    ["Автоанонс заблокирован клиентом до /reload."] = "Announcements blocked by client until /reload.",
    ["Анонс по нажатию способности"] = "Announce on ability press",
    ["Боевой крик"] = "Battle Shout",
    ["Боевой крик - звук и громкость"] = "Battle Shout - sound and volume",
    ["Вернуть в центр"] = "Reset to center",
    ["Вернуть кнопку к миникарте"] = "Reset minimap button",
    ["Включи сообщения в чат в настройках."] = "Enable group chat in settings.",
    ["Возмездие"] = "Retaliation",
    ["Вызван API отправки в групповой чат."] = "Group chat send API called.",
    ["Глухая оборона"] = "Shield Wall",
    ["Готовность"] = "Ready check",
    ["Громкость крика: "] = "Shout volume: ",
    ["Для промахов нет подтверждённого источника данных."] = "No confirmed data source for misses.",
    ["Для теста чата вступи в группу или рейд."] = "Join a party or raid to test chat.",
    ["Закрепить положение"] = "Lock position",
    ["Защитные способности и Возмездие"] = "Defensive abilities and Retaliation",
    ["Звук, когда крик спал"] = "Sound when Battle Shout expires",
    ["Зуботычина"] = "Pummel",
    ["Игра заблокировала автоанонс."] = "Client blocked announcements.",
    ["Игра запретила автоматическую отправку. См. README."] = "Client blocked automatic sending. See README.",
    ["Канал: группа"] = "Channel: party",
    ["Канал: рейд"] = "Channel: raid",
    ["Каст прерван"] = "Cast interrupted",
    ["ЛКМ + перетаскивание — переместить"] = "Left drag - move",
    ["ЛКМ + перетаскивание — переместить\nПКМ — открыть настройки"] = "Left drag - move\nRight click - settings",
    ["Макросы"] = "Macros",
    ["Макросы для анонса по нажатию"] = "Ability announcement macros",
    ["Мои промахи"] = "My misses",
    ["Ни шагу назад"] = "Last Stand",
    ["Оповещения в группу"] = "Group announcements",
    ["Открыть настройки аддона"] = "Open addon settings",
    ["ПКМ — настройки"] = "Right click - settings",
    ["Повтори тест через несколько секунд."] = "Try again in a few seconds.",
    ["Показано тестовое уведомление."] = "Test notification shown.",
    ["Показывать сейвы по центру экрана"] = "Show defensive popups on screen",
    ["Прервал каст!"] = "Interrupted a cast!",
    ["Применено: "] = "Used: ",
    ["Применил: "] = "Used: ",
    ["Провал Провокации"] = "Taunt misses",
    ["Размер иконки: "] = "Icon size: ",
    ["Рейдовое предупреждение"] = "Raid warning",
    ["Скопируй в /macro и вынеси на панель. Отключи автоанонс.\nСообщение означает нажатие, успех применения не проверяется."] = "Copy into /macro and place on your bar. Disable auto announcements.\nReports a button press; success is not checked.",
    ["Сообщать в чат группы или рейда"] = "Announce in party or raid chat",
    ["Сообщать применение вместо результата"] = "Announce use instead of result",
    ["Сообщение"] = "Message",
    ["Тест"] = "Test",
    ["Тест в чат"] = "Test chat",
    ["Тест на экране"] = "Test on screen",
    ["Удар щитом"] = "Shield Bash",
    ["Успешное прерывание цели"] = "Confirmed target interrupts",
}
function TankToolsForeverText(text)
    if TankAlertsForeverDB and TankAlertsForeverDB.language == "en" then
        return english[text] or text
    end
    return text
end

-- SavedVariables are authoritative at our ADDON_LOADED event, not file execution.
local modules = {}
local initialized = false
function TankToolsForeverRegisterModule(initialize)
    if initialized then initialize() else modules[#modules + 1] = initialize end
end
function TankToolsForeverInitialize()
    if initialized then return end
    if type(TankAlertsForeverDB) ~= "table" then TankAlertsForeverDB = {} end
    initialized = true
    for _, initialize in ipairs(modules) do
        if geterrorhandler then
            xpcall(initialize, geterrorhandler())
        else
            initialize()
        end
    end
    modules = {}
end
local loader = CreateFrame("Frame", "TankToolsForeverLocaleLoader")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, name)
    if name ~= "TankAlertsForever" then return end
    self:UnregisterEvent("ADDON_LOADED")
    TankToolsForeverInitialize()
end)
