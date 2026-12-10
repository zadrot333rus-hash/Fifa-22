-- FIFA 22 Career Assistant - Stage 3A
-- Minimal data probe: reads ONLY career_users, expected to contain the active career user record.
-- Does not read teamplayerlinks / teamsheets, does not reload DB, and does not write anything.
-- Important: GetDBTableRows returns the table's rows as a whole in this Live Editor API;
-- therefore this stage is intentionally limited to the small career_users table.

local function log_line(value)
    pcall(Log, tostring(value))
end

local function scalar(value)
    if value == nil then return "<nil>" end
    if type(value) == "string" or type(value) == "number" or type(value) == "boolean" then
        return tostring(value)
    end
    return "<" .. type(value) .. ">"
end

log_line("FIFA22CA_STAGE3A_BEGIN")

local ok_cm, in_career = pcall(IsInCM)
if not ok_cm or not in_career then
    log_line("FIFA22CA_STAGE3A_ERROR|Career Mode check failed")
    pcall(MessageBox, "FIFA 22 Career Assistant", "Load your Manager Career save first.")
    return
end

if type(GetDBTableRows) ~= "function" then
    log_line("FIFA22CA_STAGE3A_ERROR|GetDBTableRows unavailable")
    pcall(MessageBox, "FIFA 22 Career Assistant", "GetDBTableRows is unavailable.")
    return
end

log_line("FIFA22CA_STAGE3A_READ_BEGIN|career_users")
local ok_rows, rows = pcall(GetDBTableRows, "career_users")
if not ok_rows then
    log_line("FIFA22CA_STAGE3A_READ_ERROR|career_users|" .. scalar(rows))
    pcall(MessageBox, "FIFA 22 Career Assistant", "Could not read career_users. Send the Live Editor log.")
    return
end

if type(rows) ~= "table" then
    log_line("FIFA22CA_STAGE3A_BAD_TYPE|career_users|" .. type(rows))
    pcall(MessageBox, "FIFA 22 Career Assistant", "Unexpected result type. Send the Live Editor log.")
    return
end

local row_count = 0
for row_key, row in pairs(rows) do
    row_count = row_count + 1
    log_line("FIFA22CA_STAGE3A_ROW|" .. scalar(row_key) .. "|" .. type(row))

    if type(row) == "table" then
        for field, value in pairs(row) do
            -- Only log scalar values. Never recursively traverse nested objects.
            if type(value) == "string" or type(value) == "number" or type(value) == "boolean" then
                log_line("FIFA22CA_STAGE3A_VALUE|" .. scalar(row_key) .. "|" .. scalar(field) .. "|" .. scalar(value))
            else
                log_line("FIFA22CA_STAGE3A_NONSCALAR|" .. scalar(row_key) .. "|" .. scalar(field) .. "|" .. type(value))
            end
        end
    end
end

log_line("FIFA22CA_STAGE3A_DONE|" .. tostring(row_count))
pcall(MessageBox, "FIFA 22 Career Assistant",
    "Stage 3A finished. Only career_users was read; no database changes were made.\nSend the newest Live Editor log.")
