-- FIFA 22 Career Assistant: full accessible DB schema dump.
-- READ ONLY. Uses documented FIFA 22 Live Editor Lua API only.
-- Run in Manager Career: F11 -> Lua Engine -> execute this file.
-- Output in Live Editor process working directory:
--   dump_full_schema.json
--   dump_full_schema.txt
-- GetDBTablesNames() returns tables exposed by this Live Editor/save build,
-- not every internal runtime structure in FIFA.

if not IsInCM() then
    MessageBox("FIFA 22 schema dump", "Load a Manager Career save before running this script.")
    return
end

local function safe_call(fn, ...)
    local ok, value = pcall(fn, ...)
    if ok then return value, nil end
    return nil, tostring(value)
end

local function json_escape(value)
    local s = tostring(value or "")
    s = s:gsub("\\", "\\\\"):gsub('"', '\\"')
         :gsub("\b", "\\b"):gsub("\f", "\\f")
         :gsub("\n", "\\n"):gsub("\r", "\\r"):gsub("\t", "\\t")
    return (s:gsub("[%z\1-\31]", function(c)
        return string.format("\\u%04x", string.byte(c))
    end))
end

local function is_array(value)
    if type(value) ~= "table" then return false end
    local count, maximum = 0, 0
    for key in pairs(value) do
        if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then return false end
        count = count + 1
        if key > maximum then maximum = key end
    end
    return count == maximum
end

local function encode_json(value, depth, seen)
    depth, seen = depth or 0, seen or {}
    local kind = type(value)
    if kind == "nil" then return "null" end
    if kind == "boolean" then return value and "true" or "false" end
    if kind == "number" then
        if value ~= value or value == math.huge or value == -math.huge then return "null" end
        return tostring(value)
    end
    if kind == "string" then return '"' .. json_escape(value) .. '"' end
    if kind ~= "table" then return '"' .. json_escape(tostring(value)) .. '"' end
    if depth >= 5 then return '"<max-depth>"' end
    if seen[value] then return '"<cycle>"' end
    seen[value] = true
    local parts = {}
    if is_array(value) then
        for index = 1, #value do
            parts[#parts + 1] = encode_json(value[index], depth + 1, seen)
        end
        seen[value] = nil
        return "[" .. table.concat(parts, ",") .. "]"
    end
    for key, item in pairs(value) do
        parts[#parts + 1] = '"' .. json_escape(key) .. '":' ..
            encode_json(item, depth + 1, seen)
    end
    seen[value] = nil
    return "{" .. table.concat(parts, ",") .. "}"
end

local function cell_value(row, field_name)
    local ok, cell = pcall(function() return row[field_name] end)
    if not ok or cell == nil then return nil end
    if type(cell) == "table" then
        local value_ok, value = pcall(function() return cell.value end)
        if value_ok then return value end
    end
    return cell
end

local TERMS = {"youth", "scout", "team", "sheet", "player", "career", "fitness", "injury"}

local function matching_terms(table_name)
    local lower, matches = string.lower(tostring(table_name or "")), {}
    for _, term in ipairs(TERMS) do
        if string.find(lower, term, 1, true) then matches[#matches + 1] = term end
    end
    return matches
end

local function dump_table(table_name)
    local fields, fields_error = safe_call(GetDBTableFields, table_name)
    if type(fields) ~= "table" then
        return nil, "GetDBTableFields failed: " .. tostring(fields_error or "no field list")
    end
    local rows, rows_error = safe_call(GetDBTableRows, table_name)
    if type(rows) ~= "table" then
        return nil, "GetDBTableRows failed: " .. tostring(rows_error or "no row list")
    end

    local columns, column_names = {}, {}
    for _, field in ipairs(fields) do
        local name = tostring(field.name or "")
        if name ~= "" then
            local description = {name = name}
            for _, key in ipairs({"description", "type", "db_type", "is_primary_key"}) do
                local ok, value = pcall(function() return field[key] end)
                if ok and value ~= nil then description[key] = value end
            end
            columns[#columns + 1] = description
            column_names[#column_names + 1] = name
        end
    end

    local samples = {}
    for row_index = 1, math.min(3, #rows) do
        local sample = {}
        for _, name in ipairs(column_names) do
            sample[name] = cell_value(rows[row_index], name)
        end
        samples[#samples + 1] = sample
    end

    return {
        table_name = table_name,
        row_count = #rows,
        column_count = #columns,
        columns = columns,
        sample_rows = samples
    }, nil
end

local function write_file(filename, content)
    local file, err = io.open(filename, "wb")
    if not file then return false, tostring(err) end
    local ok, write_error = file:write(content)
    file:close()
    if not ok then return false, tostring(write_error) end
    return true, nil
end

ReloadDB()
local all_names, names_error = safe_call(GetDBTablesNames)
if type(all_names) ~= "table" then
    local message = "GetDBTablesNames failed: " .. tostring(names_error or "empty result")
    Log("FIFA22CA_SCHEMA_ERROR|" .. message)
    MessageBox("FIFA 22 schema dump", message)
    return
end

local all_table_names, matched_tables, errors = {}, {}, {}
for _, raw_name in ipairs(all_names) do
    local table_name = tostring(raw_name)
    all_table_names[#all_table_names + 1] = table_name
    local terms = matching_terms(table_name)
    if #terms > 0 then
        Log("FIFA22CA_SCHEMA_TABLE|" .. table_name)
        local result, err = dump_table(table_name)
        if result then
            result.match_terms = terms
            matched_tables[#matched_tables + 1] = result
            Log("FIFA22CA_SCHEMA_OK|" .. table_name ..
                "|rows=" .. tostring(result.row_count) ..
                "|columns=" .. tostring(result.column_count))
        else
            errors[#errors + 1] = {table_name = table_name, error = err}
            Log("FIFA22CA_SCHEMA_TABLE_ERROR|" .. table_name .. "|" .. tostring(err))
        end
    end
end

local payload = {
    format_version = 1,
    game = "FIFA 22",
    generated_at_utc = os.date("!%Y-%m-%dT%H:%M:%SZ"),
    managed_team_id = GetUserTeamID(),
    accessible_table_count = #all_table_names,
    matched_table_count = #matched_tables,
    all_accessible_tables = all_table_names,
    match_terms = TERMS,
    matched_tables = matched_tables,
    errors = errors,
    notes = {
        "Read-only dump; no database rows or process memory are modified.",
        "The table list is exactly the list returned by documented GetDBTablesNames().",
        "Only table names containing one or more requested terms are expanded.",
        "At most the first three rows returned by GetDBTableRows() are included per matched table.",
        "Tables not exposed by Live Editor cannot be inspected by this script."
    }
}

local json_text = encode_json(payload)
local lines = {
    "FIFA 22 LIVE EDITOR FULL ACCESSIBLE DB SCHEMA",
    "Generated UTC: " .. tostring(payload.generated_at_utc),
    "Managed team ID: " .. tostring(payload.managed_team_id),
    "Accessible tables: " .. tostring(payload.accessible_table_count),
    "Matched tables: " .. tostring(payload.matched_table_count),
    ""
}
for _, item in ipairs(matched_tables) do
    lines[#lines + 1] = string.rep("=", 78)
    lines[#lines + 1] = "TABLE: " .. item.table_name
    lines[#lines + 1] = "ROWS: " .. tostring(item.row_count)
    lines[#lines + 1] = "COLUMNS (" .. tostring(item.column_count) .. "):"
    for _, column in ipairs(item.columns) do
        lines[#lines + 1] = "  - " .. tostring(column.name) ..
            (column.description and (" | " .. tostring(column.description)) or "")
    end
    lines[#lines + 1] = "SAMPLE ROWS:"
    for index, row in ipairs(item.sample_rows) do
        lines[#lines + 1] = "  [" .. tostring(index) .. "] " .. encode_json(row)
    end
    lines[#lines + 1] = ""
end
if #errors > 0 then
    lines[#lines + 1] = "ERRORS:"
    for _, item in ipairs(errors) do
        lines[#lines + 1] = item.table_name .. ": " .. item.error
    end
end

local json_ok, json_error = write_file("dump_full_schema.json", json_text)
local txt_ok, txt_error = write_file("dump_full_schema.txt", table.concat(lines, "\r\n"))
Log("FIFA22CA_SCHEMA_DUMP_DONE|tables=" .. tostring(#all_table_names) ..
    "|matched=" .. tostring(#matched_tables) ..
    "|json=" .. tostring(json_ok) .. "|txt=" .. tostring(txt_ok))

if json_ok and txt_ok then
    MessageBox("FIFA 22 schema dump complete",
        "Created dump_full_schema.json and dump_full_schema.txt in the Live Editor process working directory.\n" ..
        "Send dump_full_schema.json back in chat.\nMatched tables: " ..
        tostring(#matched_tables) .. " / accessible tables: " .. tostring(#all_table_names))
else
    local message = "Could not write output files.\nJSON: " .. tostring(json_error) ..
        "\nTXT: " .. tostring(txt_error) ..
        "\nSee Live Editor log lines FIFA22CA_SCHEMA_TABLE and FIFA22CA_SCHEMA_WRITE_ERROR."
    Log("FIFA22CA_SCHEMA_WRITE_ERROR|" .. message)
    MessageBox("FIFA 22 schema dump: file error", message)
end
