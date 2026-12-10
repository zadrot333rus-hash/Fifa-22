-- FIFA 22 Career Assistant — Stage 4A
-- Read-only inspection of teamplayerlinks for the active user's club.
-- GetDBTableRows returns the full table; this script reads only this one table
-- and emits only rows whose teamid matches GetUserTeamID() / career_users.clubteamid.
-- No DB writes, no ReloadDB, no file access.

local P = "FIFA22CA_STAGE4A_"

local function value_of(field)
    if type(field) == "table" then
        return field.value
    end
    return field
end

local function log_scalar(label, field)
    local v = value_of(field)
    Log(P .. label .. "|" .. tostring(v) .. "|" .. type(v))
end

Log(P .. "BEGIN")
if not IsInCM() then
    Log(P .. "ERROR|NOT_IN_CAREER_MODE")
    return
end

local team_id = nil
local ok_user, user_team = pcall(GetUserTeamID)
if ok_user then
    team_id = tonumber(user_team)
    Log(P .. "GET_USER_TEAM_ID|" .. tostring(user_team) .. "|" .. type(user_team))
else
    Log(P .. "GET_USER_TEAM_ID_ERROR|" .. tostring(user_team))
end

local ok_users, users = pcall(GetDBTableRows, "career_users")
if not ok_users or type(users) ~= "table" then
    Log(P .. "ERROR|CAREER_USERS_READ_FAILED|" .. tostring(users))
    return
end

for _, row in pairs(users) do
    if type(row) == "table" then
        local career_team = tonumber(value_of(row.clubteamid))
        Log(P .. "CAREER_CLUBTEAMID|" .. tostring(career_team))
        if not team_id then team_id = career_team end
        break
    end
end

if not team_id then
    Log(P .. "ERROR|TEAM_ID_NOT_FOUND")
    return
end

Log(P .. "TEAM_FILTER|" .. tostring(team_id))
Log(P .. "READ_BEGIN|teamplayerlinks")
local ok_links, links = pcall(GetDBTableRows, "teamplayerlinks")
if not ok_links or type(links) ~= "table" then
    Log(P .. "ERROR|TEAMPLAYERLINKS_READ_FAILED|" .. tostring(links))
    return
end

local matched = 0
local scanned = 0
for _, row in pairs(links) do
    scanned = scanned + 1
    if type(row) == "table" and tonumber(value_of(row.teamid)) == team_id then
        matched = matched + 1
        Log(P .. "PLAYER_ROW_BEGIN|" .. tostring(matched))
        log_scalar("TEAMID", row.teamid)
        log_scalar("PLAYERID", row.playerid)
        log_scalar("JERSEYNUMBER", row.jerseynumber)
        log_scalar("POSITION", row.position)
        log_scalar("FORM", row.form)
        log_scalar("INJURY", row.injury)
        log_scalar("LEAGUEAPPEARANCES", row.leagueappearances)
        log_scalar("LEAGUEGOALS", row.leaguegoals)
        log_scalar("YELLOWS", row.yellows)
        log_scalar("REDS", row.reds)
        Log(P .. "PLAYER_ROW_END|" .. tostring(matched))
    end
end

Log(P .. "SCANNED_ROWS|" .. tostring(scanned))
Log(P .. "MATCHED_ROWS|" .. tostring(matched))
Log(P .. "DONE")
