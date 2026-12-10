-- Example: documented player-state setters only; not a teamsheet writer.
-- Create an explicit allowlisted Lua file per action after reviewing player IDs.
if not IsInCM() then error("Load Manager Career first") end
-- Supported documented calls include SetPlayerFitness(playerid, value),
-- SetPlayerSharpness(playerid, value), SetPlayerMorale(playerid, value).
-- This template is intentionally inert; the app generates a separate action file
-- only after the user selects explicit player IDs and values.
Log("FIFA22CA_PLAYER_SETTINGS_TEMPLATE|ready")
