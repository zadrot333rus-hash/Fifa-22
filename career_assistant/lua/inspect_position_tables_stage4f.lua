-- FIFA 22 Career Assistant — Stage 4F
-- Read-only discovery of database tables and fields related to position/work rate.
-- Does NOT read table rows, modify DB, reload DB, or perform UI automation.

local P = "FIFA22CA_STAGE4F_"
local function emit(label, value)
    Log(P .. label .. "|" .. tostring(value))
end

Log(P .. "BEGIN")
if not IsInCM() then
    emit("ERROR", "NOT_IN_CAREER_MODE")
    return
end

local ok, tables = pcall(GetDBTablesNames)
if not ok or type(tables) ~= "table" then
    emit("ERROR", "TABLE_LIST_FAILED|" .. tostring(tables))
    return
end

local matched = 0
for key, item in pairs(tables) do
    local name = item
    if type(item) == "table" then
        name = item.name or item.table_name or item.value
    end
    name = tostring(name or "")
    local lower = string.lower(name)
    if string.find(lower, "position", 1, true)
        or string.find(lower, "workrate", 1, true)
        or string.find(lower, "work_rate", 1, true) then
        matched = matched + 1
        emit("TABLE", name)
        local fields_ok, fields = pcall(GetDBTableFields, name)
        if fields_ok and type(fields) == "table" then
            for index, field in pairs(fields) do
                local field_name = ""
                if type(field) == "table" then
                    field_name = tostring(field.name or field.shortname or field.short_name or "")
                else
                    field_name = tostring(field)
                end
                emit("FIELD", name .. "|" .. tostring(index) .. "|" .. field_name)
            end
        else
            emit("FIELDS_ERROR", name .. "|" .. tostring(fields))
        end
    end
end

emit("MATCHED_TABLES", matched)
emit("DONE")
