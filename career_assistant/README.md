# FIFA 22 Career Assistant

Windows desktop companion for FIFA 22 Career Mode. It imports career snapshots, analyses the squad, recommends lineups, ranks transfer/youth targets, and generates guarded Live Editor Lua commands.

**No UI automation:** the project does not use screen coordinates, mouse-click macros, keyboard injection, or resolution-dependent youth-academy automation. Youth scouting and signing are not yet modified until the actual career-save schema is confirmed.

## Windows build
1. Install **64-bit Python 3.11** and enable the Python launcher.
2. Open this folder and run `build.bat`.
3. The script creates `.venv`, installs requirements, runs tests, and builds:
   `dist\\Fifa22CareerAssistant\\Fifa22CareerAssistant.exe`.
4. Copy the complete `dist\\Fifa22CareerAssistant` folder, not only the EXE, if moving to another PC.

## First in-game test checklist

### A. Prepare safely
- Make a manual backup of your FIFA 22 career save in another slot.
- Use the FIFA 22-compatible Live Editor release for your game build. The public FIFA 22 Live Editor repository is archived.
- Start FIFA 22, load your Manager Career save, then attach/start the matching Live Editor.
- Open the Live Editor Lua Engine with **F11**.

### B. Export the real save schema
- Copy `lua\\dump_full_schema.lua` into the Live Editor `lua\\scripts` folder (or execute it from the Lua Engine file picker).
- Run `dump_full_schema.lua` while the Manager Career save is loaded.
- The current `dump_full_schema.lua` is **Stage 1 only**: it calls only the documented `IsInCM()` and `GetDBTablesNames()` APIs, then writes table names to the Live Editor log using `Log()`. It deliberately does not call `ReloadDB`, `GetDBTableFields`, `GetDBTableRows`, `io.open`, or any database write function.
- Open the newest log in the Live Editor installation's `Logs` folder and send it back. Search for `FIFA22CA_SCHEMA_STAGE1_DONE` and `FIFA22CA_SCHEMA_TABLE|`.
- Once Stage 1 is confirmed stable, a separate Stage 2 script will inspect one table at a time and log its columns. Stage 3 will read a few sample rows only from confirmed small tables. This staged approach avoids bulk-reading large player/team tables and isolates any incompatible API call.

### C. Existing lineup / status tools
- `diagnose_career_tables.lua` and `export_player_status.lua` are exploratory/read-only helpers. Do not treat `teamplayerlinks` as proof of the active tactical lineup.
- The lineup writer remains gated behind an explicit, save-specific schema configuration. It must not be used until an active career teamsheet table and its team/player/slot fields are verified from the dump and a controlled in-game test.
- The documented Live Editor database edit function is `EditDBTableField(field)`; the API does not document a `SetDBFieldValue` function.
- `SetPlayerFitness(playerid, new_fitness)` and `SetPlayerSharpness(playerid, new_sharpness)` are documented setters, not getters. The assistant does not infer live fitness from the base player `stamina` attribute.
- The memory diagnostic only checks whether `FIFA22.exe` can be opened by pymem. It does not read or write unverified offsets.

## Importing the MASTER career diagnostic

The desktop app accepts the read-only `FIFA22CA_MASTER_` Live Editor log directly:
1. Save all lines beginning with `FIFA22CA_MASTER_` into a `.log` or `.txt` file.
2. In the app, choose **Импортировать карьеру** and select that file.
3. The dashboard imports the 21 senior squad players and the nine academy records from the current Milan report.

The importer joins first/last names through `playernames`, reads OVR/potential and base attributes, retains contract and season-stat data where present, and keeps academy prospects separate from the senior roster. It deliberately does not invent current Fitness, player age, a transfer budget, or position names when the diagnostic does not establish them. Position values are shown as raw IDs until a verified mapping is available. The current report returned an unusable date object and a zero budget, so those values remain unknown.

## Research findings and current limits

- Live Editor Lua is Lua 5.3.4; scripts run from **F11 → Lua Engine**.
- Documented DB discovery/editing API: `GetDBTablesNames`, `GetDBTableFields`, `GetDBTableRows`, `InsertDBTableRow`, `DeleteDBTableRow`, and `EditDBTableField`.
- Database changes are persistent only when the relevant table belongs to the career/squad save group. The Live Editor wiki recommends checking `fifa_ng_db-meta.xml` or the save in RDBM, and making backups.
- xAranaktu's FIFA 22 Career Mode Cheat Table changelog confirms that the community tool has a Youth Academy feature (hire scouts, send scouts to countries, generate reports), but this is not evidence that the named youth tables or their fields are exposed through Live Editor's public DB API. The cheat table may use memory hooks/addresses instead.
- The community FIFA 22 CM Cheat Table wiki documents these public table columns: `career_users` includes `clubteamid`; `teamplayerlinks` includes `playerid`, `teamid`, `injury`, `form`, `reds`, and `yellows`; `default_mentalities` includes `teamid`, `sourceformationid`, `playerid0`–`playerid10`, and `position0`–`position10`; `default_teamsheets` includes `teamid`, `playerid0`–`playerid51`, captain and set-piece taker IDs. These are documented database schemas, but the default tables are not proof of the live career tactical selection.
- The public Youth Academy wiki confirms the cheat table can hire scouts, redirect scout countries, generate reports and reveal OVR/potential. It does not publish the career-save table/field schema used by those features. No `career_youthscouts` / `career_youthplayers` schema has been confirmed from primary public documentation.
- No exact career youth-scout/report/academy table schema, active career teamsheet schema, or public fitness/injury getter has been assumed in this project. The next step is to inspect the actual dump from your save.

## Implemented components and boundaries
- **Lineup:** formation recommendation and guarded Lua command generation; actual active teamsheet schema still needs proof.
- **Fitness/status:** available DB field discovery, status import, process-open diagnostic, and local minutes-based rotation fallback. No undocumented memory offsets.
- **Youth academy:** no clicker, macro, screen coordinates, F8 hotkey, or keyboard/mouse automation. Programmatic scouting/report/signing work is intentionally pending exact save schema and a safe write test.
- **Schema inspector:** read-only table-name/schema inspection and the MASTER diagnostic exporter. The desktop app can parse MASTER logs into the career model.
- **Build:** Windows PyInstaller build and pytest run; GitHub Actions workflow builds on Windows.

Never run database edits against your only career save. Back it up first and verify changes in a separate save slot.
