-- FIFA 22 Career Assistant: best-effort status export from DB fields.
-- Only fields that actually exist in the installed save's accessible DB are emitted.
if not IsInCM() then MessageBox("FIFA22CA","Load Manager Career first."); return end
ReloadDB()
local tables=GetDBTablesNames()
local wanted={"playerinjuries","career_playercontract","player_stats","players"}
local user_team=GetUserTeamID()
local user_players={}
for _,link in ipairs(GetDBTableRows("teamplayerlinks")) do
 local tid=tonumber(link.teamid.value)
 local pid=tonumber(link.playerid.value)
 if tid==user_team and pid then user_players[pid]=true end
end
local id_fields={"playerid","player_id"}
local terms={"fitness","stamina","injury","injured","suspension","suspended","yellow","red","ban","morale","sharpness","form"}
local function contains(t,x) for _,v in ipairs(t) do if v==x then return true end end return false end
local function getv(row,key) local x=row[key]; if type(x)=="table" then return x.value end return x end
for _,tn in ipairs(tables) do
 local use=contains(wanted,tn) or string.find(tn,"injur") or string.find(tn,"contract") or string.find(tn,"player_stat")
 if use then
  local fields=GetDBTableFields(tn);local selected={}
  for _,f in ipairs(fields) do
   local low=string.lower(f.name)
   for _,term in ipairs(terms) do if string.find(low,term) then selected[#selected+1]=f.name;break end end
  end
  local rows=GetDBTableRows(tn)
  for _,row in ipairs(rows) do
   local pid=nil
   for _,key in ipairs(id_fields) do if row[key] then pid=getv(row,key);break end end
   if pid and user_players[tonumber(pid)] and #selected>0 then
    local vals={}
    for _,key in ipairs(selected) do vals[#vals+1]=key.."="..tostring(getv(row,key)) end
    Log("FIFA22CA_STATUS|"..tn.."|playerid="..tostring(pid).."|"..table.concat(vals,";"))
   end
  end
 end
end
Log("FIFA22CA_STATUS_DONE")
MessageBox("FIFA22 Career Assistant","Best-effort status scan complete. Missing values are not inferred.")
