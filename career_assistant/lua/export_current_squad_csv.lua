-- FIFA 22 Career Assistant — экспорт текущего состава в CSV
-- Совместимость проверяется для Live Editor v22.1.1.9.
-- Запуск: загрузить карьеру -> F11 -> Lua Engine -> выполнить файл.
-- Скрипт только читает БД. CSV выводится в Live Editor Log.
-- Скопируй строки FIFA22_SQUAD_CSV| и убери этот префикс.
-- Разделитель CSV: точка с запятой.

local PREFIX = "FIFA22_SQUAD_CSV|"

local function emit(value)
    Log(PREFIX .. tostring(value or ""))
end

local function value_of(field)
    if type(field) == "table" then return field.value end
    return field
end

local function get(row, key)
    if type(row) ~= "table" then return nil end
    return value_of(row[key])
end

local function csv(value)
    if value == nil then return "" end
    local s = tostring(value)
    s = s:gsub('"', '""')
    if s:find('[;\r\n"]') then return '"' .. s .. '"' end
    return s
end

local COLUMNS = {
    "playerid", "name", "teamid", "club", "jerseynumber", "club_position",
    "overallrating", "potential",
    "preferredposition1", "preferredposition2", "preferredposition3", "preferredposition4",
    "preferredfoot", "weakfootabilitytypecode", "skillmoves",
    "attackingworkrate", "defensiveworkrate",
    "acceleration", "sprintspeed", "agility", "balance", "reactions",
    "ballcontrol", "dribbling", "composure", "stamina", "strength", "jumping",
    "crossing", "shortpassing", "longpassing", "vision", "curve", "freekickaccuracy",
    "finishing", "shotpower", "longshots", "volleys", "penalties", "positioning", "headingaccuracy",
    "interceptions", "marking", "standingtackle", "slidingtackle", "aggression",
    "gkdiving", "gkhandling", "gkkicking", "gkreflexes", "gkpositioning",
    "height", "weight", "birthdate", "form", "injury", "reds", "yellows"
}

local function emit_row(values)
    local out = {}
    for i, key in ipairs(COLUMNS) do out[i] = csv(values[key]) end
    emit(table.concat(out, ";"))
end

local function read_table(name)
    local ok, rows = pcall(GetDBTableRows, name)
    if not ok or type(rows) ~= "table" then
        error("Не удалось прочитать таблицу '" .. name .. "': " .. tostring(rows))
    end
    return rows
end

local function run()
    emit("BEGIN")
    if not IsInCM() then error("Карьера менеджера не обнаружена. Сначала загрузи сохранение.") end

    local team_id = tonumber(GetUserTeamID())
    if not team_id then error("GetUserTeamID() не вернул числовой ID клуба.") end

    local team_name = ""
    local ok_team, result_team = pcall(GetTeamName, team_id)
    if ok_team then team_name = result_team or "" end

    emit("META;teamid;" .. csv(team_id))
    emit("META;club;" .. csv(team_name))
    local ok_date, current_date = pcall(GetCurrentDate)
    if ok_date then emit("META;career_date;" .. csv(current_date)) end
    local ok_budget, budget = pcall(GetTransferBudget)
    if ok_budget then emit("META;transfer_budget;" .. csv(budget)) end

    -- Читаем таблицу игроков и индексируем по playerid.
    emit("STATUS;reading_players")
    local player_rows = read_table("players")
    local players_by_id, player_count = {}, 0
    for _, player in pairs(player_rows) do
        local id = tonumber(get(player, "playerid"))
        if id then
            players_by_id[id] = player
            player_count = player_count + 1
        end
    end
    player_rows = nil
    collectgarbage("collect")
    emit("META;players_table_rows;" .. tostring(player_count))

    -- В teamplayerlinks находятся игроки, зарегистрированные за клубом.
    emit("STATUS;reading_teamplayerlinks")
    local links = read_table("teamplayerlinks")
    local squad_by_id, linked_count = {}, 0
    for _, link in pairs(links) do
        local linked_team_id = tonumber(get(link, "teamid"))
        local player_id = tonumber(get(link, "playerid"))
        if linked_team_id == team_id and player_id and not squad_by_id[player_id] then
            local player = players_by_id[player_id]
            if player then
                squad_by_id[player_id] = {
                    player = player,
                    link = link,
                    playerid = player_id
                }
                linked_count = linked_count + 1
            end
        end
    end
    links = nil
    players_by_id = nil
    collectgarbage("collect")
    emit("META;club_players_found;" .. tostring(linked_count))

    -- Получаем только имена, которые нужны игрокам найденного клуба.
    local needed_names = {}
    for _, item in pairs(squad_by_id) do
        local p = item.player
        local first_id = tonumber(get(p, "firstnameid"))
        local last_id = tonumber(get(p, "lastnameid"))
        local common_id = tonumber(get(p, "commonnameid"))
        if first_id then needed_names[first_id] = true end
        if last_id then needed_names[last_id] = true end
        if common_id then needed_names[common_id] = true end
    end

    emit("STATUS;reading_playernames")
    local name_rows = read_table("playernames")
    local names = {}
    for _, name_row in pairs(name_rows) do
        local name_id = tonumber(get(name_row, "nameid"))
        if name_id and needed_names[name_id] then
            names[name_id] = get(name_row, "name")
        end
    end
    name_rows = nil
    collectgarbage("collect")

    -- Сортируем по фамилии, затем по ID для стабильного CSV.
    local ordered = {}
    for _, item in pairs(squad_by_id) do ordered[#ordered + 1] = item end
    table.sort(ordered, function(a, b)
        local an = tostring(names[tonumber(get(a.player, "lastnameid"))] or "")
        local bn = tostring(names[tonumber(get(b.player, "lastnameid"))] or "")
        if an == bn then return a.playerid < b.playerid end
        return an < bn
    end)

    emit("STATUS;writing_csv")
    local header = {}
    for i, key in ipairs(COLUMNS) do header[i] = key end
    emit(table.concat(header, ";"))

    for _, item in ipairs(ordered) do
        local p, link = item.player, item.link
        local first_id = tonumber(get(p, "firstnameid"))
        local last_id = tonumber(get(p, "lastnameid"))
        local common_id = tonumber(get(p, "commonnameid"))
        local first_name = names[first_id] or ""
        local last_name = names[last_id] or ""
        local full_name = names[common_id] or (tostring(first_name) .. " " .. tostring(last_name))
        full_name = tostring(full_name):gsub("^%s+", ""):gsub("%s+$", "")

        local values = {
            playerid = item.playerid,
            name = full_name,
            teamid = team_id,
            club = team_name,
            jerseynumber = get(link, "jerseynumber"),
            club_position = get(link, "position"),
            overallrating = get(p, "overallrating"),
            potential = get(p, "potential"),
            preferredposition1 = get(p, "preferredposition1"),
            preferredposition2 = get(p, "preferredposition2"),
            preferredposition3 = get(p, "preferredposition3"),
            preferredposition4 = get(p, "preferredposition4"),
            preferredfoot = get(p, "preferredfoot"),
            weakfootabilitytypecode = get(p, "weakfootabilitytypecode"),
            skillmoves = get(p, "skillmoves"),
            attackingworkrate = get(p, "attackingworkrate"),
            defensiveworkrate = get(p, "defensiveworkrate"),
            acceleration = get(p, "acceleration"),
            sprintspeed = get(p, "sprintspeed"),
            agility = get(p, "agility"),
            balance = get(p, "balance"),
            reactions = get(p, "reactions"),
            ballcontrol = get(p, "ballcontrol"),
            dribbling = get(p, "dribbling"),
            composure = get(p, "composure"),
            stamina = get(p, "stamina"),
            strength = get(p, "strength"),
            jumping = get(p, "jumping"),
            crossing = get(p, "crossing"),
            shortpassing = get(p, "shortpassing"),
            longpassing = get(p, "longpassing"),
            vision = get(p, "vision"),
            curve = get(p, "curve"),
            freekickaccuracy = get(p, "freekickaccuracy"),
            finishing = get(p, "finishing"),
            shotpower = get(p, "shotpower"),
            longshots = get(p, "longshots"),
            volleys = get(p, "volleys"),
            penalties = get(p, "penalties"),
            positioning = get(p, "positioning"),
            headingaccuracy = get(p, "headingaccuracy"),
            interceptions = get(p, "interceptions"),
            marking = get(p, "marking"),
            standingtackle = get(p, "standingtackle"),
            slidingtackle = get(p, "slidingtackle"),
            aggression = get(p, "aggression"),
            gkdiving = get(p, "gkdiving"),
            gkhandling = get(p, "gkhandling"),
            gkkicking = get(p, "gkkicking"),
            gkreflexes = get(p, "gkreflexes"),
            gkpositioning = get(p, "gkpositioning"),
            height = get(p, "height"),
            weight = get(p, "weight"),
            birthdate = get(p, "birthdate"),
            form = get(link, "form"),
            injury = get(link, "injury"),
            reds = get(link, "reds"),
            yellows = get(link, "yellows")
        }
        emit_row(values)
    end

    emit("END")
    emit("SUMMARY;exported_players;" .. tostring(#ordered))
    pcall(MessageBox, "FIFA 22 — экспорт состава",
        "Экспорт завершён. Игроков клуба: " .. tostring(#ordered) ..
        ".\nСкопируй строки FIFA22_SQUAD_CSV| из Live Editor Log и сохрани их как CSV.")
end

local ok, err = pcall(run)
if not ok then
    emit("ERROR;" .. tostring(err))
    pcall(MessageBox, "FIFA 22 — ошибка экспорта", tostring(err))
end
