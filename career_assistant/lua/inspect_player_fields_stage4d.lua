-- FIFA 22 Career Assistant - SAFE STAGE 4D: locate age/pace/position-related player fields.
-- Read-only schema inspection only. Does not read table rows or modify the database.

local function log_line(value)
    pcall(Log, tostring(value))
end

local function scalar(value)
    if type(value) == "table" then
        if value.value ~= nil then return tostring(value.value) end
        return "<table>"
    end
    if value == nil then return "nil" end
    return tostring(value)
end

log_line("FIFA22CA_STAGE4D_BEGIN")

local ok_cm, in_career = pcall(IsInCM)
if not ok_cm or not in_career then
    log_line("FIFA22CA_STAGE4D_ERROR|Career Mode check failed or no career is loaded")
    pcall(MessageBox, "FIFA 22 Career Assistant", "Load a Manager Career save and run this script again.")
    return
end

local ok_fields, fields = pcall(GetDBTableFields, "players")
if not ok_fields then
    log_line("FIFA22CA_STAGE4D_ERROR|GetDBTableFields|players|" .. tostring(fields))
    return
end
if type(fields) ~= "table" then
    log_line("FIFA22CA_STAGE4D_ERROR|players|return_type|" .. type(fields))
    return
end

local terms = { "age", "birth", "pace", "speed", "position", "attack", "workrate", "accel", "sprint" }
local count = 0

for outer_key, descriptor in pairs(fields) do
    if type(descriptor) == "table" then
        local field_name = nil
        local short_name = nil
        for key, value in pairs(descriptor) do
            local key_text = tostring(key):lower()
            if key_text == "name" then field_name = scalar(value) end
            if key_text == "shortname" then short_name = scalar(value) end
        end

        local normalized = tostring(field_name or ""):lower()
        local matched = false
        for _, term in ipairs(terms) do
            if string.find(normalized, term, 1, true) then
                matched = true
                break
            end
        end

        if matched then
            count = count + 1
            log_line("FIFA22CA_STAGE4D_MATCH|" .. scalar(outer_key) .. "|" ..
                tostring(field_name) .. "|" .. tostring(short_name))
        end
    end
end

log_line("FIFA22CA_STAGE4D_MATCH_COUNT|" .. tostring(count))
log_line("FIFA22CA_STAGE4D_DONE")
pcall(MessageBox, "FIFA 22 Career Assistant",
    "Stage 4D completed. Only matching players-table field descriptors were inspected. No rows were read and no database changes were made. Send the newest Live Editor log.")
