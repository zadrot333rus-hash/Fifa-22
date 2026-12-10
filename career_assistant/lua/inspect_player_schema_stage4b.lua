-- FIFA 22 Career Assistant - SAFE STAGE 4B: inspect player-name and player-attribute schemas.
-- Read-only schema inspection only. No table rows are read, no ReloadDB, no file I/O, no DB writes.

local function log_line(value)
    pcall(Log, tostring(value))
end

local function safe_value(value)
    if type(value) == "string" or type(value) == "number" or type(value) == "boolean" then
        return tostring(value)
    end
    return "<" .. type(value) .. ">"
end

log_line("FIFA22CA_STAGE4B_BEGIN")

local ok_cm, in_career = pcall(IsInCM)
if not ok_cm or not in_career then
    log_line("FIFA22CA_STAGE4B_ERROR|Career Mode check failed or no career is loaded")
    pcall(MessageBox, "FIFA 22 Career Assistant", "Load a Manager Career save and run this script again.")
    return
end

local targets = { "playernames", "players" }

for _, table_name in ipairs(targets) do
    log_line("FIFA22CA_STAGE4B_TABLE_BEGIN|" .. table_name)
    local ok_fields, fields = pcall(GetDBTableFields, table_name)

    if not ok_fields then
        log_line("FIFA22CA_STAGE4B_ERROR|" .. table_name .. "|" .. tostring(fields))
    elseif type(fields) ~= "table" then
        log_line("FIFA22CA_STAGE4B_ERROR|" .. table_name .. "|return_type|" .. type(fields))
    else
        local count = 0
        for outer_key, descriptor in pairs(fields) do
            count = count + 1
            if type(descriptor) == "table" then
                for inner_key, inner_value in pairs(descriptor) do
                    log_line("FIFA22CA_STAGE4B_FIELD|" .. table_name .. "|" ..
                        safe_value(outer_key) .. "|" .. safe_value(inner_key) .. "|" .. safe_value(inner_value))
                end
            else
                log_line("FIFA22CA_STAGE4B_FIELD_VALUE|" .. table_name .. "|" ..
                    safe_value(outer_key) .. "|" .. safe_value(descriptor))
            end
        end
        log_line("FIFA22CA_STAGE4B_FIELD_COUNT|" .. table_name .. "|" .. tostring(count))
    end
    log_line("FIFA22CA_STAGE4B_TABLE_END|" .. table_name)
end

log_line("FIFA22CA_STAGE4B_DONE")
pcall(MessageBox, "FIFA 22 Career Assistant",
    "Stage 4B completed. Only the playernames and players field schemas were inspected; no player rows were read and no database changes were made. Send the newest Live Editor log.")
