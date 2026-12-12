-- FIFA 22 Career Assistant — экспорт текущего состава в CSV
-- Путь: career_assistant/lua/export_current_squad_csv.lua
-- Запуск: FIFA 22 -> загрузить карьеру -> F11 -> Lua Engine -> выполнить файл.
-- Только чтение. Скрипт не изменяет сохранение и не редактирует базу данных.
--
-- ВАЖНО:
-- Live Editor Lua API в текущем проекте подтверждён для чтения таблиц и Log(),
-- но прямой файловый вывод в этой среде не подтверждён. Поэтому CSV-строки
-- выводятся в лог с префиксом FIFA22_SQUAD_CSV|. Скопируй содержимое после
-- префикса в обычный .csv файл. Разделитель — точка с запятой.

local PREFIX = "FIFA22_SQUAD_CSV|"

local function log(value)
    pcall(Log, PREFIX .. tostring(value or ""))
end

local function scalar(value)
    if type(value) == "table" then
        return value.value
    end
    return value
end

local function get(row, key)
    if type(row) ~= "table" then return nil end
    local ok, value = pcall(function() return row[key] end)
    if not ok then return nil end
    return scalar(value)
end

local function number(value)
    if value == nil then return nil end
    return tonumber(value)
end

local function csv(value)
    if value == nil then return "" end
    local s = tostring(value)
    s = s:gsub('"', '""')
    if s:find('[;\r\n"]') then
        return '"' .. s .. '"'
    end
    return s
end

local CSV_COLUMN_COUNT = 55
local function row(values)
    local out = {}
    -- Не используем ipairs: nil в необязательном поле не должен обрезать строку.
    for i = 1, CSV_COLUMN_COUNT do
        out[i] = csv(values[i])
    end
    log(table.concat(out, ";"))
end

local POSITIONS = {
    [0] = "GK", [1] = "CB", [2] = "RB", [3] = "LB",
    [4] = "RWB", [5] = "LWB", [6] = "CDM", [7] = "CM",
    [8] = "RM", [9] = "LM", [10] = "CAM", [11] = "CF",
    [12] = "RW", [13] = "LW", [14] = "ST"
}

local function position(code)
    local n = tonumber(code)
    if n == nil then return "" end
    return POSITIONS[n] or ("CODE_" .. tostring(n))
end

local function safe_rows(table_name)
    local ok, result = pcall(GetDBTableRows, table_name)
    if not ok or type(result) ~= "table" then
        error("Не удалось прочитать таблицу " .. table_name .. ": " .. tostring(result))
    end
    return result
end

local function run_export()
    if not IsInCM() then
        pcall(MessageBox, "FIFA 22 — экспорт состава",
            "Сначала загрузи сохранение карьеры менеджера, затем запусти экспорт.")
        return
    end

    local team_id = number(GetUserTeamID())
    if not team_id or team_id == 0 then
        error("Live Editor не смог определить ID клуба пользователя.")
    end

    local team_name = GetTeamName(team_id) or "UNKNOWN"
    local current_date = GetCurrentDate() or ""
    local budget = GetTransferBudget()

    log("BEGIN")
    log("META;club;" .. csv(team_name))
    log("META;team_id;" .. csv(team_id))
    log("META;date;" .. csv(current_date))
    log("META;budget;" .. csv(budget))

    -- Загружаем игроков клуба по связям teamplayerlinks, а не по вручную
    -- заданному списку ID: поэтому экспорт работает после смены клуба.
    local player_rows = safe_rows("players")
    local link_rows = safe_rows("teamplayerlinks")

    local player_by_id = {}
    for _, player in pairs(player_rows) do
        local id = number(get(player, "playerid"))
        if id then player_by_id[id] = player end
    end

    local squad, seen, needed_names = {}, {}, {}
    for _, link in pairs(link_rows) do
        local linked_team = number(get(link, "teamid"))
        local player_id = number(get(link, "playerid"))
        if linked_team == team_id and player_id and not seen[player_id] then
            local player = player_by_id[player_id]
            if player then
                local item = {
                    id = player_id,
                    player = player,
                    injury = get(link, "injury"),
                    form = get(link, "form"),
                    reds = get(link, "reds"),
                    yellows = get(link, "yellows")
                }
                squad[#squad + 1] = item
                seen[player_id] = true

                local first_id = number(get(player, "firstnameid"))
                local last_id = number(get(player, "lastnameid"))
                if first_id then needed_names[first_id] = true end
                if last_id then needed_names[last_id] = true end
            end
        end
    end

    -- Получаем имена из playernames по подтверждённым полям nameid/name.
    local name_map = {}
    local ok_names, name_rows = pcall(GetDBTableRows, "playernames")
    if ok_names and type(name_rows) == "table" then
        for _, name_row in pairs(name_rows) do
            local name_id = number(get(name_row, "nameid"))
            if name_id and needed_names[name_id] then
                name_map[name_id] = get(name_row, "name")
            end
        end
    end

    -- Стабильный порядок строк: по фамилии, затем по ID.
    table.sort(squad, function(a, b)
        local pa, pb = a.player, b.player
        local la = tostring(name_map[number(get(pa, "lastnameid"))] or "")
        local lb = tostring(name_map[number(get(pb, "lastnameid"))] or "")
        if la == lb then return a.id < b.id end
        return la < lb
    end)

    local headers = {
        "playerid", "name", "club", "teamid",
        "overallrating", "potential", "preferredposition1", "position1",
        "preferredposition2", "position2", "preferredposition3", "position3",
        "preferredposition4", "position4",
        "attackingworkrate", "defensiveworkrate",
        "acceleration", "sprintspeed", "agility", "balance", "reactions",
        "ballcontrol", "dribbling", "composure", "stamina", "strength",
        "jumping", "height", "weight",
        "crossing", "shortpassing", "longpassing", "vision", "curve",
        "fkaccuracy",
        "finishing", "shotpower", "longshots", "volleys", "penalties",
        "positioning", "headingaccuracy",
        "interceptions", "marking", "standingtackle", "slidingtackle",
        "gkdiving", "gkhandling", "gkkicking", "gkreflexes", "gkpositioning",
        "injury", "form", "reds", "yellows"
    }
    row(headers)

    for _, item in ipairs(squad) do
        local p = item.player
        local first_id = number(get(p, "firstnameid"))
        local last_id = number(get(p, "lastnameid"))
        local first_name = name_map[first_id] or ""
        local last_name = name_map[last_id] or ""
        local full_name = (tostring(first_name) .. " " .. tostring(last_name)):gsub("^%s+", ""):gsub("%s+$", "")

        local pos1 = get(p, "preferredposition1")
        local pos2 = get(p, "preferredposition2")
        local pos3 = get(p, "preferredposition3")
        local pos4 = get(p, "preferredposition4")

        row({
            item.id, full_name, team_name, team_id,
            get(p, "overallrating"), get(p, "potential"),
            pos1, position(pos1), pos2, position(pos2),
            pos3, position(pos3), pos4, position(pos4),
            get(p, "attackingworkrate"), get(p, "defensiveworkrate"),
            get(p, "acceleration"), get(p, "sprintspeed"),
            get(p, "agility"), get(p, "balance"), get(p, "reactions"),
            get(p, "ballcontrol"), get(p, "dribbling"), get(p, "composure"),
            get(p, "stamina"), get(p, "strength"), get(p, "jumping"),
            get(p, "height"), get(p, "weight"),
            get(p, "crossing"), get(p, "shortpassing"), get(p, "longpassing"),
            get(p, "vision"), get(p, "curve"), get(p, "fkaccuracy"),
            get(p, "finishing"), get(p, "shotpower"), get(p, "longshots"),
            get(p, "volleys"), get(p, "penalties"), get(p, "positioning"),
            get(p, "headingaccuracy"),
            get(p, "interceptions"), get(p, "marking"),
            get(p, "standingtackle"), get(p, "slidingtackle"),
            get(p, "gkdiving"), get(p, "gkhandling"), get(p, "gkkicking"),
            get(p, "gkreflexes"), get(p, "gkpositioning"),
            item.injury, item.form, item.reds, item.yellows
        })
    end

    log("END")
    log("SUMMARY;players_exported;" .. tostring(#squad))
    pcall(MessageBox, "FIFA 22 — экспорт состава",
        "Готово: " .. tostring(#squad) .. " игроков выведено в Live Editor Log.\n" ..
        "Скопируй строки FIFA22_SQUAD_CSV| в файл squad.csv.\n" ..
        "В CSV оставляй текст после первого символа |.")
end

local ok, err = pcall(run_export)
if not ok then
    log("ERROR;" .. tostring(err))
    pcall(MessageBox, "FIFA 22 — ошибка экспорта", tostring(err) .. "\nПроверь Live Editor Log.")
end
