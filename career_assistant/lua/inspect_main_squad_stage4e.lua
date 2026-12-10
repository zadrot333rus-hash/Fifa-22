-- FIFA 22 Career Assistant — Stage 4E
-- Corrected read-only main-squad export using field names confirmed in Stage 4D.
-- Reads players and playernames, filters locally to the 21 Milan IDs from Stage 4A.
-- No database writes, ReloadDB, file I/O, or UI automation.

local P = "FIFA22CA_STAGE4E_"

local TARGET_IDS = {
    [215698] = true, [228881] = true, [232756] = true, [232656] = true,
    [230938] = true, [241721] = true, [41236] = true, [226754] = true,
    [236723] = true, [201325] = true, [242664] = true, [255611] = true,
    [179645] = true, [266293] = true, [140293] = true, [252042] = true,
    [247827] = true, [212622] = true, [246875] = true, [264453] = true,
    [251566] = true
}

local function value_of(field)
    if type(field) == "table" then return field.value end
    return field
end

local function get(row, key)
    if type(row) ~= "table" then return nil end
    return value_of(row[key])
end

local function emit(label, value)
    Log(P .. label .. "|" .. tostring(value))
end

Log(P .. "BEGIN")
if not IsInCM() then
    emit("ERROR", "NOT_IN_CAREER_MODE")
    return
end

emit("READ_BEGIN", "players")
local ok_players, players = pcall(GetDBTableRows, "players")
if not ok_players or type(players) ~= "table" then
    emit("ERROR", "PLAYERS_READ_FAILED|" .. tostring(players))
    return
end

local selected = {}
local found, scanned_players = 0, 0

for _, row in pairs(players) do
    scanned_players = scanned_players + 1
    local id = tonumber(get(row, "playerid"))
    if id and TARGET_IDS[id] then
        selected[id] = {
            playerid = id,
            firstnameid = tonumber(get(row, "firstnameid")),
            lastnameid = tonumber(get(row, "lastnameid")),
            overallrating = get(row, "overallrating"),
            potential = get(row, "potential"),
            birthdate = get(row, "birthdate"),
            preferredposition1 = get(row, "preferredposition1"),
            preferredposition2 = get(row, "preferredposition2"),
            preferredposition3 = get(row, "preferredposition3"),
            preferredposition4 = get(row, "preferredposition4"),
            acceleration = get(row, "acceleration"),
            sprintspeed = get(row, "sprintspeed"),
            positioning = get(row, "positioning"),
            attackingworkrate = get(row, "attackingworkrate"),
            defensiveworkrate = get(row, "defensiveworkrate"),
            stamina = get(row, "stamina"),
            strength = get(row, "strength"),
            agility = get(row, "agility"),
            balance = get(row, "balance"),
            reactions = get(row, "reactions"),
            ballcontrol = get(row, "ballcontrol"),
            dribbling = get(row, "dribbling"),
            crossing = get(row, "crossing"),
            shortpassing = get(row, "shortpassing"),
            longpassing = get(row, "longpassing"),
            vision = get(row, "vision"),
            finishing = get(row, "finishing"),
            shotpower = get(row, "shotpower"),
            interceptions = get(row, "interceptions"),
            marking = get(row, "marking"),
            standingtackle = get(row, "standingtackle"),
            slidingtackle = get(row, "slidingtackle"),
            headingaccuracy = get(row, "headingaccuracy"),
            jumping = get(row, "jumping"),
            composure = get(row, "composure"),
            gkdiving = get(row, "gkdiving"),
            gkhandling = get(row, "gkhandling"),
            gkkicking = get(row, "gkkicking"),
            gkreflexes = get(row, "gkreflexes"),
            gkpositioning = get(row, "gkpositioning")
        }
        found = found + 1
    end
end

players = nil
collectgarbage("collect")
emit("PLAYERS_SCANNED", scanned_players)
emit("PLAYERS_FOUND", found)

local needed_names = {}
for _, player in pairs(selected) do
    if player.firstnameid then needed_names[player.firstnameid] = true end
    if player.lastnameid then needed_names[player.lastnameid] = true end
end

emit("READ_BEGIN", "playernames")
local ok_names, names = pcall(GetDBTableRows, "playernames")
if not ok_names or type(names) ~= "table" then
    emit("ERROR", "PLAYERNAMES_READ_FAILED|" .. tostring(names))
    return
end

local name_map, scanned_names = {}, 0
for _, row in pairs(names) do
    scanned_names = scanned_names + 1
    local name_id = tonumber(get(row, "nameid"))
    if name_id and needed_names[name_id] then
        name_map[name_id] = get(row, "name")
    end
end
names = nil
collectgarbage("collect")
emit("NAMES_SCANNED", scanned_names)

local output_count = 0
for id, player in pairs(selected) do
    output_count = output_count + 1
    emit("PLAYER_BEGIN", id)
    emit("NAME", tostring(name_map[player.firstnameid] or "?") .. " " .. tostring(name_map[player.lastnameid] or "?"))
    emit("PLAYERID", player.playerid)
    emit("OVERALL", player.overallrating)
    emit("POTENTIAL", player.potential)
    emit("BIRTHDATE_RAW", player.birthdate)
    emit("PREFERREDPOSITION1", player.preferredposition1)
    emit("PREFERREDPOSITION2", player.preferredposition2)
    emit("PREFERREDPOSITION3", player.preferredposition3)
    emit("PREFERREDPOSITION4", player.preferredposition4)
    emit("ACCELERATION", player.acceleration)
    emit("SPRINTSPEED", player.sprintspeed)
    emit("POSITIONING", player.positioning)
    emit("ATTACKINGWORKRATE", player.attackingworkrate)
    emit("DEFENSIVEWORKRATE", player.defensiveworkrate)
    emit("STAMINA", player.stamina)
    emit("STRENGTH", player.strength)
    emit("AGILITY", player.agility)
    emit("BALANCE", player.balance)
    emit("REACTIONS", player.reactions)
    emit("BALLCONTROL", player.ballcontrol)
    emit("DRIBBLING", player.dribbling)
    emit("CROSSING", player.crossing)
    emit("SHORTPASSING", player.shortpassing)
    emit("LONGPASSING", player.longpassing)
    emit("VISION", player.vision)
    emit("FINISHING", player.finishing)
    emit("SHOTPOWER", player.shotpower)
    emit("INTERCEPTIONS", player.interceptions)
    emit("MARKING", player.marking)
    emit("STANDINGTACKLE", player.standingtackle)
    emit("SLIDINGTACKLE", player.slidingtackle)
    emit("HEADINGACCURACY", player.headingaccuracy)
    emit("JUMPING", player.jumping)
    emit("COMPOSURE", player.composure)
    emit("GKDiving", player.gkdiving)
    emit("GKHandling", player.gkhandling)
    emit("GKKicking", player.gkkicking)
    emit("GKReflexes", player.gkreflexes)
    emit("GKPositioning", player.gkpositioning)
    emit("PLAYER_END", id)
end

emit("OUTPUT_COUNT", output_count)
emit("DONE")
