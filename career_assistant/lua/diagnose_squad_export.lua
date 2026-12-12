-- FIFA 22 Career Assistant — диагностика API для экспорта состава
-- Запуск: загрузить карьеру -> F11 -> Lua Engine -> выполнить файл.
-- Скрипт ничего не меняет. Он только проверяет доступные функции и имена таблиц.

local PREFIX = "FIFA22CA_SQUAD_DIAG|"

local function emit(tag, value)
    local line = PREFIX .. tostring(tag) .. "|" .. tostring(value or "")
    local ok = pcall(Log, line)
    if not ok then
        -- Если Log недоступен, ошибка будет видна в стандартном Lua output.
        print(line)
    end
end

emit("BEGIN", "script_started")

local api_names = {
    "IsInCM", "GetDBTableRows", "GetDBTableFields", "GetDBTablesNames",
    "GetUserTeamID", "GetTeamName", "GetCurrentDate", "GetTransferBudget",
    "GetUserTeam", "GetCareerTeamID", "GetTeamID"
}

for _, name in ipairs(api_names) do
    emit("API", name .. "=" .. type(_G[name]))
end

local ok_cm, in_cm = pcall(IsInCM)
emit("CAREER_MODE", tostring(ok_cm) .. ":" .. tostring(in_cm))
if not ok_cm or not in_cm then
    emit("STOP", "career_mode_not_detected")
    return
end

local ok_tables, tables = pcall(GetDBTablesNames)
emit("TABLES_CALL", tostring(ok_tables) .. ":" .. type(tables))
if ok_tables and type(tables) == "table" then
    local count = 0
    for _, item in pairs(tables) do
        local name = item
        if type(item) == "table" then
            name = item.value or item.name or item.tableName or item.tablename
        end
        name = tostring(name or "")
        local low = string.lower(name)
        if low:find("team", 1, true)
            or low:find("player", 1, true)
            or low:find("career", 1, true)
            or low:find("squad", 1, true)
            or low:find("roster", 1, true) then
            count = count + 1
            emit("RELATED_TABLE", name)
        end
    end
    emit("RELATED_TABLE_COUNT", count)
else
    emit("TABLES_ERROR", tostring(tables))
end

-- Проверяем чтение только небольших/ключевых таблиц, не выгружая все строки.
local candidates = {
    "teamplayerlinks", "players", "playernames", "teams",
    "careerteamplayerlinks", "career_teamplayerlinks",
    "careerteamplayers", "career_team_players"
}

for _, table_name in ipairs(candidates) do
    local ok, result = pcall(GetDBTableFields, table_name)
    if ok and type(result) == "table" then
        local fields = {}
        for key, descriptor in pairs(result) do
            local field_name = nil
            if type(descriptor) == "table" then
                field_name = descriptor.name or descriptor.shortname
            end
            fields[#fields + 1] = tostring(field_name or key)
        end
        emit("TABLE_FIELDS", table_name .. "|" .. table.concat(fields, ","))
    else
        emit("TABLE_FIELDS_ERROR", table_name .. "|" .. tostring(result))
    end
end

emit("DONE", "diagnostic_finished")
pcall(MessageBox, "FIFA 22 — диагностика экспорта",
    "Диагностика завершена. Найди в Live Editor Log строки FIFA22CA_SQUAD_DIAG| и пришли их сюда.")
