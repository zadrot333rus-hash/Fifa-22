-- FIFA 22 Career Assistant — Stage 3B
-- Inspect the nested value wrappers returned by GetDBTableRows("career_users").
-- Read-only. Does not reload DB, write DB fields, or read any other table.

local PREFIX = "FIFA22CA_STAGE3B_"
local MAX_DEPTH = 4
local MAX_NODES_PER_FIELD = 80

local function safe_tostring(value)
    local ok, result = pcall(tostring, value)
    if ok then return result end
    return "<tostring_error>"
end

local function log_value(path, value)
    Log(PREFIX .. "VALUE|" .. path .. "|" .. type(value) .. "|" .. safe_tostring(value))
end

local function inspect_nested(path, value, depth, seen, budget)
    if type(value) ~= "table" then
        log_value(path, value)
        return
    end

    if seen[value] then
        Log(PREFIX .. "CYCLE|" .. path)
        return
    end
    seen[value] = true

    if depth >= MAX_DEPTH then
        Log(PREFIX .. "DEPTH_LIMIT|" .. path)
        return
    end

    local count = 0
    for key, child in pairs(value) do
        count = count + 1
        budget.count = budget.count + 1
        if budget.count > MAX_NODES_PER_FIELD then
            Log(PREFIX .. "NODE_LIMIT|" .. path)
            break
        end

        local child_path = path .. "." .. safe_tostring(key)
        Log(PREFIX .. "NODE|" .. child_path .. "|" .. type(child))
        inspect_nested(child_path, child, depth + 1, seen, budget)
    end

    if count == 0 then
        Log(PREFIX .. "EMPTY_TABLE|" .. path)
    end
end

Log(PREFIX .. "BEGIN")

if not IsInCM() then
    Log(PREFIX .. "ERROR|NOT_IN_CAREER_MODE")
    return
end

Log(PREFIX .. "READ_BEGIN|career_users")
local ok, rows = pcall(GetDBTableRows, "career_users")
if not ok then
    Log(PREFIX .. "ERROR|GET_ROWS_FAILED|" .. safe_tostring(rows))
    return
end

if type(rows) ~= "table" then
    Log(PREFIX .. "ERROR|ROWS_NOT_TABLE|" .. type(rows))
    return
end

local row_count = 0
for row_index, row in pairs(rows) do
    row_count = row_count + 1
    Log(PREFIX .. "ROW|" .. safe_tostring(row_index) .. "|" .. type(row))

    if type(row) == "table" then
        for field, value in pairs(row) do
            local field_path = safe_tostring(row_index) .. "." .. safe_tostring(field)
            Log(PREFIX .. "FIELD|" .. field_path .. "|" .. type(value))
            inspect_nested(field_path, value, 0, {}, {count = 0})
        end
    end
end

Log(PREFIX .. "DONE|" .. tostring(row_count))
