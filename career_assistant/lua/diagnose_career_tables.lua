-- FIFA 22 Career Assistant: discover actual table/field availability.
-- This script is read-only. It deliberately does not assume youth/injury/teamsheet table names.
if not IsInCM() then MessageBox("FIFA22CA","Load a Manager Career save first."); return end
ReloadDB()
local names=GetDBTablesNames()
local candidates={"teamplayerlinks","default_teamsheets","teamsheets","teamsheet","career_playercontract",
 "playerinjuries","career_youthscouts","career_youthplayers","career_youth_scouts","career_youth_players",
 "players","player_stats"}
local found={}
local function has(list,name) for _,v in ipairs(list) do if v==name then return true end end return false end
for _,name in ipairs(names) do
 if has(candidates,name) or string.find(name,"youth") or string.find(name,"injur") or string.find(name,"sheet") or string.find(name,"contract") then
  local fields=GetDBTableFields(name)
  local field_names={}
  for _,f in ipairs(fields) do field_names[#field_names+1]=f.name end
  local rows=GetDBTableRows(name)
  Log("FIFA22CA_TABLE|"..name.."|rows="..tostring(#rows).."|fields="..table.concat(field_names,","))
  found[#found+1]=name
 end
end
Log("FIFA22CA_DIAG_DONE|team="..tostring(GetUserTeamID()).."|tables="..table.concat(found,","))
MessageBox("FIFA22 Career Assistant","Table diagnostics completed. Copy FIFA22CA_TABLE lines from Live Editor log to bridge/schema_report.txt.")
