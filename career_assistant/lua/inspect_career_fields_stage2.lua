-- FIFA 22 Career Assistant - SAFE STAGE 2: inspect selected table columns only.
-- Does NOT call ReloadDB, GetDBTableRows, io.open, or any database write function.
-- Run only after a Manager Career save is loaded:
-- F11 -> Lua Engine -> execute this file.
--
-- Output markers:
-- FIFA22CA_SCHEMA_STAGE2_BEGIN
-- FIFA22CA_SCHEMA_FIELDS|<table>|<field>
-- FIFA22CA_SCHEMA_STAGE2_DONE|<tables_ok>|<fields_total>

local function log_line(value)
    pcall(Log, tostring(value))
end

log_line("FIFA22CA_SCHEMA_STAGE2_BEGIN")

local ok_cm, in_career = pcall(IsInCM)
if not ok_cm or not in_career then
    log_line("FIFA22CA_SCHEMA_ERROR|Career Mode check failed or no career is loaded")
    pcall(MessageBox, "FIFA 22 schema inspector", "Load a Manager Career save and run this script again.")
    return
end

if type(GetDBTableFields) ~= "function" then
    log_line("FIFA22CA_SCHEMA_ERROR|GetDBTableFields is unavailable")
    pcall(MessageBox, "FIFA 22 schema inspector", "GetDBTableFields is unavailable in this Live Editor session.")
    return
end

-- Keep this list deliberately small and focused on career, squad and youth data.
local target_tables = {
    "career_users",
    "career_scouts",
    "career_scoutmission",
    "career_youthplayers",
    "career_youthplayerattributes",
    "career_youthplayerhistory",
    "teamplayerlinks",
    "teamsheets",
    "default_teamsheets",
    "trainingteamplayerlinks",
    "trainingteamplayers"
}

local tables_ok = 0
local fields_total = 0

for _, table_name in ipairs(target_tables) do
    log_line("FIFA22CA_SCHEMA_FIELDS_BEGIN|" .. table_name)

    local ok_fields, fields = pcall(GetDBTableFields, table_name)
    if not ok_fields then
        log_line("FIFA22CA_SCHEMA_FIELDS_ERROR|" .. table_name .. "|" .. tostring(fields))
    elseif type(fields) ~= "table" then
        log_line("FIFA22CA_SCHEMA_FIELDS_ERROR|" .. table_name .. "|unexpected type " .. type(fields))
    else
        local found = 0
        for key, value in pairs(fields) do
            local field_name = nil
            if type(value) == "string" then
                field_name = value
            elseif type(key) == "string" then
                field_name = key
            end

            if field_name then
                log_line("FIFA22CA_SCHEMA_FIELDS|" .. table_name .. "|" .. field_name)
                found = found + 1
                fields_total = fields_total + 1
            else
                log_line("FIFA22CA_SCHEMA_FIELD_RAW|" .. table_name .. "|" .. tostring(key) .. "|" .. type(value))
            end
        end

        log_line("FIFA22CA_SCHEMA_FIELDS_COUNT|" .. table_name .. "|" .. tostring(found))
        tables_ok = tables_ok + 1
    end
end

log_line("FIFA22CA_SCHEMA_STAGE2_DONE|" .. tostring(tables_ok) .. "|" .. tostring(fields_total))
pcall(MessageBox, "FIFA 22 schema inspector",
    "Stage 2 finished. Only column metadata was requested; no table rows were read and no database changes were made.\n" ..
    "Send me the newest Live Editor log.")
