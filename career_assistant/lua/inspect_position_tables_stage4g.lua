-- FIFA 22 Career Assistant - Stage 4G
-- Read-only inspection of position lookup tables and related table names.
-- Run in Live Editor F11 Lua Engine while the career is loaded.

local PREFIX = "FIFA22CA_STAGE4G_"

local function safeLog(value)
    Log(PREFIX .. tostring(value))
end

local function scalar(v)
    if type(v) == "table" then
        if v.value ~= nil then return v.value end
        return nil
    end
    return v
end

local function field(row, name)
    if type(row) ~= "table" then return nil end
    return scalar(row[name])
end

local function tableRows(name)
    local ok, rows = pcall(GetDBTableRows, name)
    if not ok then
        safeLog("READ_ERROR|" .. name .. "|" .. tostring(rows))
        return nil
    end
    return rows
end

safeLog("BEGIN")
if not IsInCM() then
    safeLog("NOT_IN_CAREER")
    return
end

local okNames, names = pcall(GetDBTablesNames)
if okNames and type(names) == "table" then
    for _, item in pairs(names) do
        local n = tostring(scalar(item) or "")
        local low = string.lower(n)
        if string.find(low, "pos", 1, true)
            or string.find(low, "formation", 1, true)
            or string.find(low, "role", 1, true) then
            safeLog("RELATED_TABLE|" .. n)
        end
    end
else
    safeLog("TABLE_NAMES_ERROR|" .. tostring(names))
end

local targets = {
    "attributeprefpositionformula",
    "createplayerpositiontemplates",
    "fieldpositionboundingboxes",
    "playerpositionzones",
    "positionbonus"
}

for _, name in ipairs(targets) do
    local rows = tableRows(name)
    if type(rows) == "table" then
        local count = 0
        for _, row in pairs(rows) do
            count = count + 1
            if name == "attributeprefpositionformula" then
                safeLog("ROW|" .. name .. "|" .. tostring(field(row, "attribute")) .. "|" .. tostring(field(row, "percentage")) .. "|" .. tostring(field(row, "position")))
            elseif name == "createplayerpositiontemplates" then
                safeLog("ROW|" .. name .. "|" .. tostring(field(row, "positionid")) .. "|" .. tostring(field(row, "attributeid")) .. "|" .. tostring(field(row, "attributevalue")))
            elseif name == "fieldpositionboundingboxes" or name == "playerpositionzones" then
                safeLog("ROW|" .. name .. "|" .. tostring(field(row, "positionid")))
            elseif name == "positionbonus" then
                safeLog("ROW|" .. name .. "|" .. tostring(field(row, "artificialkey")) .. "|" .. tostring(field(row, "att")) .. "|" .. tostring(field(row, "mid")) .. "|" .. tostring(field(row, "def")) .. "|" .. tostring(field(row, "gk")))
            end
        end
        safeLog("ROW_COUNT|" .. name .. "|" .. tostring(count))
    end
end

safeLog("DONE")
