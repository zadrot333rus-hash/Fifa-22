-- FIFA 22 Career Assistant - SAFE STAGE 2B: inspect field descriptor structure.
-- GetDBTableFields returns nested descriptor tables in this Live Editor build.
-- This script logs only shallow metadata (keys and scalar values), never table rows.
-- No ReloadDB, GetDBTableRows, file I/O, or database writes.

local function log_line(value)
    pcall(Log, tostring(value))
end

local function safe_value(value)
    if type(value) == "string" or type(value) == "number" or type(value) == "boolean" then
        return tostring(value)
    end
    return "<" .. type(value) .. ">"
end

log_line("FIFA22CA_SCHEMA_STAGE2B_BEGIN")

local ok_cm, in_career = pcall(IsInCM)
if not ok_cm or not in_career then
    log_line("FIFA22CA_SCHEMA_ERROR|Career Mode check failed or no career is loaded")
    pcall(MessageBox, "FIFA 22 schema inspector", "Load a Manager Career save and run this script again.")
    return
end

local targets = {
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

local ok_count, descriptor_count = 0, 0

for _, table_name in ipairs(targets) do
    log_line("FIFA22CA_SCHEMA_DESC_BEGIN|" .. table_name)
    local ok_fields, fields = pcall(GetDBTableFields, table_name)

    if not ok_fields then
        log_line("FIFA22CA_SCHEMA_DESC_ERROR|" .. table_name .. "|" .. tostring(fields))
    elseif type(fields) ~= "table" then
        log_line("FIFA22CA_SCHEMA_DESC_ERROR|" .. table_name .. "|return_type|" .. type(fields))
    else
        local entries = 0
        for outer_key, descriptor in pairs(fields) do
            entries = entries + 1
            descriptor_count = descriptor_count + 1
            log_line("FIFA22CA_SCHEMA_DESC_ENTRY|" .. table_name .. "|" .. safe_value(outer_key) .. "|" .. type(descriptor))

            if type(descriptor) == "table" then
                local nested = 0
                for inner_key, inner_value in pairs(descriptor) do
                    nested = nested + 1
                    log_line("FIFA22CA_SCHEMA_DESC_PROP|" .. table_name .. "|" ..
                        safe_value(outer_key) .. "|" .. safe_value(inner_key) .. "|" .. safe_value(inner_value))
                end
                log_line("FIFA22CA_SCHEMA_DESC_PROP_COUNT|" .. table_name .. "|" .. safe_value(outer_key) .. "|" .. tostring(nested))
            else
                log_line("FIFA22CA_SCHEMA_DESC_VALUE|" .. table_name .. "|" .. safe_value(outer_key) .. "|" .. safe_value(descriptor))
            end
        end
        log_line("FIFA22CA_SCHEMA_DESC_COUNT|" .. table_name .. "|" .. tostring(entries))
        ok_count = ok_count + 1
    end
end

log_line("FIFA22CA_SCHEMA_STAGE2B_DONE|" .. tostring(ok_count) .. "|" .. tostring(descriptor_count))
pcall(MessageBox, "FIFA 22 schema inspector",
    "Stage 2B finished. Only shallow field metadata was inspected; no table rows were read and no database changes were made.\nSend the newest Live Editor log.")
