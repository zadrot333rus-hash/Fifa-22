-- FIFA 22 Career Assistant - Stage 4H
-- Read-only schema inspection for formation/position-related tables.

local P = "FIFA22CA_STAGE4H_"
local function out(v) Log(P .. tostring(v)) end
local function scalar(v)
    if type(v) == "table" then return v.value end
    return v
end

out("BEGIN")
if not IsInCM() then out("NOT_IN_CAREER"); return end

local ok, names = pcall(GetDBTablesNames)
if ok and type(names) == "table" then
    for _, item in pairs(names) do
        local n = tostring(scalar(item) or "")
        local low = string.lower(n)
        if string.find(low, "pos", 1, true)
            or string.find(low, "formation", 1, true)
            or string.find(low, "role", 1, true) then
            out("TABLE|" .. n)
        end
    end
else
    out("TABLE_NAMES_ERROR|" .. tostring(names))
end

local targets = {
    "customformations",
    "formationoffsets",
    "formations",
    "ssfformations",
    "teamformationteamstylelinks",
    "temp_formations"
}

for _, name in ipairs(targets) do
    local okFields, fields = pcall(GetDBTableFields, name)
    if not okFields then
        out("FIELDS_ERROR|" .. name .. "|" .. tostring(fields))
    elseif type(fields) == "table" then
        out("SCHEMA|" .. name .. "|" .. tostring(#fields))
        for i, f in pairs(fields) do
            if type(f) == "table" then
                out("FIELD|" .. name .. "|" .. tostring(i) .. "|" .. tostring(f.name or f.shortname or ""))
            else
                out("FIELD|" .. name .. "|" .. tostring(i) .. "|" .. tostring(f))
            end
        end
    end
end

out("DONE")
