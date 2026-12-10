-- FIFA 22 Career Assistant - SAFE STAGE 1: enumerate accessible DB tables.
-- This deliberately does NOT call ReloadDB, GetDBTableFields, GetDBTableRows,
-- io.open, or any database write function.
-- Run only after a Manager Career save is loaded:
-- F11 -> Lua Engine -> execute this file.
--
-- Output: Live Editor log file, in the Live Editor installation's Logs folder.
-- Search the newest log for lines beginning FIFA22CA_SCHEMA_TABLE|.

local function log_line(value)
    pcall(Log, tostring(value))
end

log_line("FIFA22CA_SCHEMA_STAGE1_BEGIN")

local ok_cm, in_career = pcall(IsInCM)
if not ok_cm then
    log_line("FIFA22CA_SCHEMA_ERROR|IsInCM call failed: " .. tostring(in_career))
    return
end

if not in_career then
    log_line("FIFA22CA_SCHEMA_ERROR|Career Mode save is not loaded")
    pcall(MessageBox, "FIFA 22 schema inspector", "Load a Manager Career save, then run this script again.")
    return
end

log_line("FIFA22CA_SCHEMA_CAREER_OK")

-- GetDBTablesNames is documented by the FIFA 22 Live Editor Lua API.
-- Do not expand any tables in this first diagnostic pass.
local ok_tables, tables = pcall(GetDBTablesNames)
if not ok_tables then
    log_line("FIFA22CA_SCHEMA_ERROR|GetDBTablesNames failed: " .. tostring(tables))
    pcall(MessageBox, "FIFA 22 schema inspector", "GetDBTablesNames failed. Check the newest Live Editor log.")
    return
end

if type(tables) ~= "table" then
    log_line("FIFA22CA_SCHEMA_ERROR|GetDBTablesNames returned type " .. type(tables))
    pcall(MessageBox, "FIFA 22 schema inspector", "The API did not return a table list. Check the newest Live Editor log.")
    return
end

local count = #tables
log_line("FIFA22CA_SCHEMA_TABLE_COUNT|" .. tostring(count))

for index = 1, count do
    local name = tables[index]
    if type(name) == "string" then
        log_line("FIFA22CA_SCHEMA_TABLE|" .. name)
    else
        log_line("FIFA22CA_SCHEMA_NONSTRING_TABLE|" .. tostring(index) .. "|" .. type(name))
    end
end

log_line("FIFA22CA_SCHEMA_STAGE1_DONE|" .. tostring(count))
pcall(MessageBox, "FIFA 22 schema inspector",
    "Stage 1 finished. No table rows were read and no database changes were made.\n" ..
    "Open the Live Editor Logs folder and send me the newest log file.")
