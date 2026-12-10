-- FIFA 22 Career Assistant - MASTER DIAGNOSTIC
-- Single read-only export for implementation planning.
-- Run only in a loaded Manager Career: F11 -> Lua Engine.
-- Does NOT call ReloadDB, edit DB fields, insert/delete rows, or use file I/O.
-- Logs are prefixed FIFA22CA_MASTER_ so the report can be extracted from Live Editor log.

local P = "FIFA22CA_MASTER_"
local function log(tag, ...)
    local parts = {P .. tag}
    for i = 1, select("#", ...) do
        parts[#parts+1] = tostring(select(i, ...) == nil and "nil" or select(i, ...))
    end
    Log(table.concat(parts, "|"))
end

local function val(v)
    if type(v) == "table" then return v.value end
    return v
end

local function get(row, key)
    if type(row) ~= "table" then return nil end
    local ok, v = pcall(function() return row[key] end)
    if not ok then return nil end
    return val(v)
end

local function safeRows(name)
    local ok, rows = pcall(GetDBTableRows, name)
    if not ok or type(rows) ~= "table" then
        log("READ_ERROR", name, rows)
        return nil
    end
    return rows
end

local function safeFields(name)
    local ok, fields = pcall(GetDBTableFields, name)
    if not ok or type(fields) ~= "table" then
        log("SCHEMA_ERROR", name, fields)
        return nil
    end
    return fields
end

local function fieldNames(fields)
    local out = {}
    for _, f in pairs(fields or {}) do
        if type(f) == "table" then
            out[#out+1] = tostring(f.name or f.shortname or "")
        else
            out[#out+1] = tostring(f)
        end
    end
    table.sort(out)
    return out
end

local function hasAny(s, terms)
    s = string.lower(tostring(s or ""))
    for _, term in ipairs(terms) do
        if string.find(s, term, 1, true) then return true end
    end
    return false
end

local function sortedKeys(set)
    local out = {}
    for k in pairs(set) do out[#out+1] = k end
    table.sort(out, function(a,b) return tostring(a)<tostring(b) end)
    return out
end

log("BEGIN", "version=1")
if not IsInCM() then
    log("FATAL", "NOT_IN_MANAGER_CAREER")
    return
end

local teamId = tonumber(GetUserTeamID())
log("CAREER", "teamid", teamId, "teamname", (teamId and GetTeamName(teamId)) or "unknown")
local okDate, currentDate = pcall(GetCurrentDate)
if okDate then log("CAREER_DATE", currentDate) end
local okBudget, budget = pcall(GetTransferBudget)
if okBudget then log("TRANSFER_BUDGET", budget) end

-- Discover all tables and schemas that can affect squad, contracts, tactics or academy.
local okTables, tableList = pcall(GetDBTablesNames)
if not okTables or type(tableList) ~= "table" then
    log("FATAL", "GET_TABLE_NAMES_FAILED", tableList)
    return
end

local tableNames, tableSet = {}, {}
for _, item in pairs(tableList) do
    local name = tostring(val(item) or "")
    if name ~= "" then tableNames[#tableNames+1] = name; tableSet[name] = true end
end
table.sort(tableNames)
log("TABLE_TOTAL", #tableNames)

local schemaTerms = {
    "career_user", "teamplayer", "player", "youth", "scout", "academy",
    "formation", "teamsheet", "mentalit", "position", "contract", "injur",
    "suspension", "transfer", "manager", "teamstyle"
}
local schemas = {}
for _, name in ipairs(tableNames) do
    if hasAny(name, schemaTerms) then
        local fields = safeFields(name)
        if fields then
            local names = fieldNames(fields)
            schemas[name] = names
            log("SCHEMA_BEGIN", name, #names)
            for _, fname in ipairs(names) do log("SCHEMA_FIELD", name, fname) end
            log("SCHEMA_END", name)
        end
    end
end

-- Identify managed-club senior squad.
local playerIds, seniorIds, youthIds = {}, {}, {}
local links = safeRows("teamplayerlinks")
if links then
    local count, matched = 0, 0
    for _, row in pairs(links) do
        count = count + 1
        if tonumber(get(row, "teamid")) == teamId then
            local pid = tonumber(get(row, "playerid"))
            if pid then
                playerIds[pid] = true
                seniorIds[pid] = true
                matched = matched + 1
                log("SQUAD_LINK", pid,
                    "shirt", get(row,"jerseynumber"),
                    "position", get(row,"position"),
                    "form", get(row,"form"),
                    "injury", get(row,"injury"),
                    "apps", get(row,"leagueappearances"),
                    "goals", get(row,"leaguegoals"),
                    "yellow", get(row,"yellows"),
                    "red", get(row,"reds"))
            end
        end
    end
    log("SQUAD_LINK_COUNTS", count, matched)
else
    log("WARNING", "TEAMPLAYERLINKS_UNAVAILABLE")
end

-- Read youth-related tables only after discovering their actual existence.
local youthTableNames = {}
for _, name in ipairs(tableNames) do
    if hasAny(name, {"youth", "scout", "academy"}) then
        youthTableNames[#youthTableNames+1] = name
    end
end
for _, name in ipairs(youthTableNames) do
    local rows = safeRows(name)
    if rows then
        local count, emitted = 0, 0
        for _, row in pairs(rows) do
            count = count + 1
            local pid = tonumber(get(row, "playerid") or get(row, "player_id"))
            local belongs = (pid and (playerIds[pid] or hasAny(name, {"youth"})))
            if belongs and emitted < 500 then
                emitted = emitted + 1
                if pid then youthIds[pid] = true; playerIds[pid] = true end
                local names = schemas[name] or {}
                local parts = {"ROW", name}
                for _, fname in ipairs(names) do
                    local v = get(row, fname)
                    if v ~= nil then parts[#parts+1] = fname .. "=" .. tostring(v) end
                end
                log(table.unpack(parts))
            end
        end
        log("ROW_COUNTS", name, count, emitted)
        if count > emitted then log("ROW_TRUNCATED", name, emitted, count) end
    end
end

-- Read every accessible player field for only our squad and discovered youth players.
local selectedPlayers = {}
local playerRows = safeRows("players")
if playerRows then
    local scanned, found = 0, 0
    for _, row in pairs(playerRows) do
        scanned = scanned + 1
        local pid = tonumber(get(row, "playerid"))
        if pid and playerIds[pid] then
            found = found + 1
            local record = {}
            for _, fname in ipairs(schemas["players"] or {}) do
                local v = get(row, fname)
                if v ~= nil then record[fname] = tostring(v) end
            end
            selectedPlayers[pid] = record
            log("PLAYER_BEGIN", pid)
            for _, fname in ipairs(sortedKeys(record)) do log("PLAYER_FIELD", pid, fname, record[fname]) end
            log("PLAYER_END", pid)
        end
    end
    log("PLAYER_COUNTS", scanned, found, #sortedKeys(playerIds))
else
    log("WARNING", "PLAYERS_TABLE_UNAVAILABLE")
end

-- Resolve names for all selected players using the confirmed playernames table shape.
local wantedNameIds = {}
for _, record in pairs(selectedPlayers) do
    local first = tonumber(record.firstnameid)
    local last = tonumber(record.lastnameid)
    if first then wantedNameIds[first] = true end
    if last then wantedNameIds[last] = true end
end
if tableSet.playernames then
    local rows = safeRows("playernames")
    if rows then
        local count, found = 0, 0
        for _, row in pairs(rows) do
            count = count + 1
            local nid = tonumber(get(row, "nameid"))
            if nid and wantedNameIds[nid] then
                found = found + 1
                log("NAME", nid, get(row, "name"))
            end
        end
        log("NAME_COUNTS", count, found)
    end
end

-- Relevant table rows: formation definitions, default tactics and position dictionaries.
local exactRows = {
    "formations", "customformations", "temp_formations", "formationoffsets",
    "ssfformations", "teamformationteamstylelinks", "default_teamsheets",
    "default_mentalities", "attributeprefpositionformula",
    "createplayerpositiontemplates", "fieldpositionboundingboxes",
    "playerpositionzones", "positionbonus"
}
for _, name in ipairs(exactRows) do
    if tableSet[name] then
        local rows = safeRows(name)
        if rows then
            local names = schemas[name] or {}
            local count, emitted = 0, 0
            for _, row in pairs(rows) do
                count = count + 1
                local team = tonumber(get(row, "teamid"))
                local relevant = (team == nil or team == teamId)
                if name == "default_teamsheets" or name == "default_mentalities" then
                    relevant = (team == teamId)
                end
                if relevant and emitted < 300 then
                    emitted = emitted + 1
                    local parts = {"ROW", name}
                    for _, fname in ipairs(names) do
                        local v = get(row, fname)
                        if v ~= nil then parts[#parts+1] = fname .. "=" .. tostring(v) end
                    end
                    log(table.unpack(parts))
                end
            end
            log("ROW_COUNTS", name, count, emitted)
            if count > emitted then log("ROW_TRUNCATED", name, emitted, count) end
        end
    end
end

-- Scan contract/injury/status-like tables by player ID, without assuming field names.
for _, name in ipairs(tableNames) do
    if hasAny(name, {"contract", "injur", "suspension", "playerstatus", "player_stat"}) then
        if not (name == "players") then
            local rows = safeRows(name)
            if rows then
                local fields = schemas[name] or {}
                local hasPlayerKey = false
                for _, fname in ipairs(fields) do
                    if fname == "playerid" or fname == "player_id" then hasPlayerKey = true end
                end
                if hasPlayerKey then
                    local count, emitted = 0, 0
                    for _, row in pairs(rows) do
                        count = count + 1
                        local pid = tonumber(get(row, "playerid") or get(row, "player_id"))
                        if pid and playerIds[pid] and emitted < 500 then
                            emitted = emitted + 1
                            local parts = {"ROW", name, "playerid=" .. tostring(pid)}
                            for _, fname in ipairs(fields) do
                                local v = get(row, fname)
                                if v ~= nil then parts[#parts+1] = fname .. "=" .. tostring(v) end
                            end
                            log(table.unpack(parts))
                        end
                    end
                    log("ROW_COUNTS", name, count, emitted)
                end
            end
        end
    end
end

-- Season stats if API is available; preserve only managed club entries.
local okStats, stats = pcall(GetPlayersStats)
if okStats and type(stats) == "table" then
    local count = 0
    for _, s in pairs(stats) do
        if tonumber(s.teamid) == teamId then
            count = count + 1
            log("SEASON_STAT", s.playerid, s.compobjid, s.app, s.goals, s.assists,
                s.yellow, s.red, s.avg)
        end
    end
    log("SEASON_STATS_COUNT", count)
else
    log("SEASON_STATS_UNAVAILABLE", stats)
end

log("SUMMARY", "senior", #sortedKeys(seniorIds), "youth", #sortedKeys(youthIds),
    "selected_players", #sortedKeys(selectedPlayers))
log("DONE")
MessageBox("FIFA 22 Career Assistant", "Master diagnostic finished. Read-only report is in the Live Editor log. Save all FIFA22CA_MASTER_ lines to career_assistant/log_10-12-2026_MASTER in your GitHub repository.")
