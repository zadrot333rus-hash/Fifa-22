-- FIFA 22 Career Assistant - Stage 4I
-- Read-only: inspect formation rows and their position slots.
-- Run in Live Editor F11 while career is loaded.

local P = "FIFA22CA_STAGE4I_"
local function out(v) Log(P .. tostring(v)) end
local function scalar(v)
    if type(v) == "table" then return v.value end
    return v
end
local function get(row, key)
    if type(row) ~= "table" then return nil end
    return scalar(row[key])
end
local function read(name)
    local ok, rows = pcall(GetDBTableRows, name)
    if not ok then out("READ_ERROR|" .. name .. "|" .. tostring(rows)); return nil end
    return rows
end

out("BEGIN")
if not IsInCM() then out("NOT_IN_CAREER"); return end

for _, name in ipairs({"formations", "customformations", "ssfformations"}) do
    local rows = read(name)
    if type(rows) == "table" then
        local count = 0
        for _, row in pairs(rows) do
            count = count + 1
            if count <= 250 then
                local parts = {"ROW", name,
                    tostring(get(row, "formationid") or ""),
                    tostring(get(row, "formationname") or ""),
                    tostring(get(row, "formationfullnameid") or ""),
                    tostring(get(row, "relativeformationid") or ""),
                    tostring(get(row, "teamid") or ""),
                    tostring(get(row, "squadtype") or "")}
                for i = 0, 10 do
                    local v = get(row, "position" .. i)
                    if v ~= nil then parts[#parts+1] = "p" .. i .. "=" .. tostring(v) end
                end
                for i = 0, 4 do
                    local v = get(row, "pitchposition" .. i)
                    if v ~= nil then parts[#parts+1] = "pp" .. i .. "=" .. tostring(v) end
                end
                out(table.concat(parts, "|"))
            end
        end
        out("ROW_COUNT|" .. name .. "|" .. tostring(count))
        if count > 250 then out("TRUNCATED|" .. name .. "|250") end
    end
end

out("DONE")
