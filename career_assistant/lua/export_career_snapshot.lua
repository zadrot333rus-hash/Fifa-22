-- FIFA 22 Career Assistant snapshot exporter
-- Run in FIFA 22 Live Editor: F11 -> Lua Engine -> execute this file.
-- Read-only. Emits chunked JSON to the Live Editor log; it does not edit the save.
if not IsInCM() then
    MessageBox("FIFA22 Career Assistant", "Load a Manager Career save before running the exporter.")
    return
end

local function val(row, key)
    if row == nil then return nil end
    local ok, cell = pcall(function() return row[key] end)
    if not ok or cell == nil then return nil end
    if type(cell) == "table" then return cell.value end
    return cell
end

local function as_number(v)
    if v == nil then return nil end
    local n = tonumber(v)
    return n
end

local function json_escape(s)
    s = tostring(s or "")
    s = s:gsub("\\", "\\\\"):gsub('"', '\\"')
    s = s:gsub("\n", "\\n"):gsub("\r", "\\r"):gsub("\t", "\\t")
    return s
end

local function is_array(t)
    local count, max = 0, 0
    for k, _ in pairs(t) do
        if type(k) ~= "number" or k < 1 or k % 1 ~= 0 then return false end
        count = count + 1
        if k > max then max = k end
    end
    return count == max
end

local function encode(v)
    local typ = type(v)
    if typ == "nil" then return "null"
    elseif typ == "boolean" then return v and "true" or "false"
    elseif typ == "number" then return tostring(v)
    elseif typ == "string" then return '"' .. json_escape(v) .. '"'
    elseif typ == "table" then
        local parts = {}
        if is_array(v) then
            for i = 1, #v do parts[#parts+1] = encode(v[i]) end
            return "[" .. table.concat(parts, ",") .. "]"
        end
        for k, value in pairs(v) do
            parts[#parts+1] = '"' .. json_escape(k) .. '":' .. encode(value)
        end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    return "null"
end

local position_names = {
    [0]="GK", [1]="CB", [2]="RB", [3]="LB", [4]="RWB", [5]="LWB",
    [6]="CDM", [7]="CM", [8]="RM", [9]="LM", [10]="CAM",
    [11]="CF", [12]="RW", [13]="LW", [14]="ST"
}

local ok, result = pcall(function()
    ReloadDB()
    local team_id = GetUserTeamID()
    assert(team_id and team_id ~= 0, "Could not determine managed club ID")

    local player_rows = GetDBTableRows("players")
    local link_rows = GetDBTableRows("teamplayerlinks")
    local player_by_id = {}
    for _, row in ipairs(player_rows) do
        local id = as_number(val(row, "playerid"))
        if id then player_by_id[id] = row end
    end

    local players, seen = {}, {}
    for _, link in ipairs(link_rows) do
        local link_team = as_number(val(link, "teamid"))
        local player_id = as_number(val(link, "playerid"))
        if link_team == team_id and player_id and not seen[player_id] then
            local row = player_by_id[player_id]
            if row then
                local pos_code = as_number(val(row, "preferredposition1"))
                local p = {
                    playerid = player_id,
                    name = GetPlayerName(player_id),
                    position = position_names[pos_code] or "UNK",
                    position_code = pos_code,
                    ovr = as_number(val(row, "overallrating")),
                    potential = as_number(val(row, "potential")),
                    contract_years = nil,
                    contract_valid_until = as_number(val(row, "contractvaliduntil")),
                    birthdate_raw = val(row, "birthdate"),
                    pace = as_number(val(row, "sprintspeed")),
                    acceleration = as_number(val(row, "acceleration")),
                    stamina = as_number(val(row, "stamina")),
                    strength = as_number(val(row, "strength")),
                    jumping = as_number(val(row, "jumping")),
                    defending = as_number(val(row, "marking")),
                    standing_tackle = as_number(val(row, "standingtackle")),
                    sliding_tackle = as_number(val(row, "slidingtackle")),
                    passing = as_number(val(row, "shortpassing")),
                    vision = as_number(val(row, "vision")),
                    dribbling = as_number(val(row, "dribbling")),
                    shooting = as_number(val(row, "finishing")),
                    heading = as_number(val(row, "headingaccuracy")),
                    crossing = as_number(val(row, "crossing")),
                    agility = as_number(val(row, "agility")),
                    balance = as_number(val(row, "balance")),
                    reactions = as_number(val(row, "reactions")),
                    composure = as_number(val(row, "composure")),
                    height = as_number(val(row, "height"))
                }
                players[#players+1] = p
                seen[player_id] = true
            end
        end
    end

    local current_date = GetCurrentDate()
    local stats = {}
    local all_stats = GetPlayersStats()
    for _, s in ipairs(all_stats) do
        if as_number(s.teamid) == team_id then
            stats[#stats+1] = {
                playerid=s.playerid, competition_object_id=s.compobjid,
                appearances=s.app, goals=s.goals, assists=s.assists,
                yellow_cards=s.yellow, red_cards=s.red,
                average_rating=s.avg
            }
        end
    end

    return {
        schema_version=1,
        source="FIFA 22 Live Editor Lua API",
        club={name=GetTeamName(team_id), team_id=team_id, budget=GetTransferBudget()},
        current_date=current_date,
        players=players,
        season_stats=stats,
        export_notes={
            "Age, live fitness, morale, injuries and suspensions are not included in this verified DB export.",
            "Player attributes and potential are read from the players database table.",
            "Position mapping uses preferredposition1 numeric codes; verify if a mod changes database conventions."
        }
    }
end)

if not ok then
    Log("FIFA22CA_EXPORT_ERROR|" .. tostring(result))
    MessageBox("FIFA22 Career Assistant", "Export failed. Check Live Editor log: " .. tostring(result))
    return
end

local payload = encode(result)
local chunk_size, index, offset = 1800, 1, 1
Log("FIFA22CA_JSON_BEGIN|schema=1|parts_pending")
while offset <= #payload do
    local finish = math.min(offset + chunk_size - 1, #payload)
    -- Avoid splitting a UTF-8 code point between chunks.
    while finish < #payload do
        local b = string.byte(payload, finish + 1)
        if not b or (b & 0xC0) ~= 0x80 then break end
        finish = finish - 1
    end
    local chunk = string.sub(payload, offset, finish)
    Log(string.format("FIFA22CA_JSON_PART|%d|%s", index, chunk))
    offset = finish + 1
    index = index + 1
end
Log(string.format("FIFA22CA_JSON_END|parts=%d", index - 1))
MessageBox("FIFA22 Career Assistant", "Snapshot exported to Live Editor log. Save/copy the FIFA22CA_JSON_PART lines into a .log file and import it in the desktop app.")
