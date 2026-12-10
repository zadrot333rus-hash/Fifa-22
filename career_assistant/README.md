# FIFA 22 Career Assistant

Windows desktop companion for FIFA 22 Career Mode. It imports career snapshots, analyses the squad, recommends fitness-safe lineups, ranks transfer/youth targets, generates guarded Live Editor Lua commands, and offers user-confirmed youth UI macros.

## Windows build
1. Install **64-bit Python 3.11** and enable the Python launcher.
2. Open this folder and run `build.bat`.
3. The script creates `.venv`, installs requirements, runs tests, and builds:
   `dist\\Fifa22CareerAssistant\\Fifa22CareerAssistant.exe`.
4. Copy the complete `dist\\Fifa22CareerAssistant` folder, not only the EXE, if moving to another PC.

## First in-game test checklist

### A. Prepare safely
- Make a manual backup of your FIFA 22 career save.
- Use the FIFA 22-compatible Live Editor release for your game build. The public FIFA 22 Live Editor repository is archived; do not assume newer FIFA versions are compatible.
- Start FIFA 22, load your Manager Career save, then attach/start the matching Live Editor.
- Open the Live Editor Lua Engine with **F11**.

### B. Install and run the Lua scripts
- Copy the repository's `lua\\*.lua` files into the Live Editor installation's `lua\\scripts` folder (create the subfolder if your distribution uses that layout). If your build has a Lua Engine file picker, you can execute the scripts directly from the repository instead.
- Run `diagnose_career_tables.lua` first. It is read-only. Copy all `FIFA22CA_TABLE|` and `FIFA22CA_DIAG_DONE|` lines from the Live Editor log into `bridge\\schema_report.txt`.
- Run `export_career_snapshot.lua`. Copy every numbered `FIFA22CA_JSON_PART|n|...` log line into a UTF-8 `.log` file.
- Run `export_player_status.lua` in the same session and append all `FIFA22CA_STATUS|` lines to that same log file. The desktop importer merges only status fields actually found by the DB scan.
- In the desktop app, click **Import data** and select that combined log. Unknown fields remain unknown; they are not guessed.

### C. Test lineup command generation
- Inspect `bridge\\schema_report.txt` and the actual rows in Live Editor's Database Editor.
- Only if you have positively identified an existing active career teamsheet table and its team/player/slot columns, copy `bridge\\live_editor_schema.example.json` to `bridge\\live_editor_schema.json` and replace every placeholder with the exact values from your save. Configure the 11 slot values and managed team ID.
- In the desktop app, calculate the starting XI, then click **Export Lua lineup command**. Python writes `bridge\\outbox\\lineup_command.json` with player IDs and slots, plus `apply_lineup.lua` which embeds the validated command for the Live Editor Lua Engine.
- Review `bridge\\outbox\\apply_lineup.lua` before executing it in Lua Engine. It edits only existing matching rows using documented `EditDBTableField`; it refuses to insert rows or continue when a slot is missing.
- Verify the formation in FIFA before advancing the career. If the diagnostics do not reveal an active career teamsheet table, do not configure this adapter: the standard DB tables may represent squadfile/default data rather than the live career tactical lineup.

### D. Test fitness and player status
- The status exporter scans accessible DB table names and columns for injury, fitness, stamina, morale, sharpness and card/suspension-like fields. It reports only fields that exist in the current save.
- FIFA 22 Live Editor's documented API includes setter functions such as `SetPlayerFitness`, `SetPlayerMorale` and `SetPlayerSharpness`; it does not document a general fitness getter or a stable public FIFA22.exe fitness memory offset.
- The **Check FIFA22.exe** button only checks whether the process can be opened. It intentionally does not scan/write guessed offsets. Where real fitness is missing, the assistant can maintain a clearly labelled local rotation estimate from imported `minutes_played` values. This estimate is not an in-game fitness reading and must not be treated as exact.

### E. Test youth academy macro
- Open **Settings → Create / open youth macro coordinate config**. This creates `bridge\\youth_macro_config.json`.
- Calibrate the screen coordinates for `send_scout` and `sign_youth_candidate` at your FIFA display resolution. The app cannot safely infer menu coordinates across resolutions, UI scales or game states.
- Enable the global **F8** hotkey. Bring FIFA 22 to the foreground and navigate to the correct youth-academy screen.
- Press F8. The macro checks that FIFA 22 is the active window and asks for confirmation before every configured click. Press **No** or switch away from FIFA to stop.
- Signing is never triggered from OCR or potential estimates alone. Select and verify the youth prospect in-game before confirming the macro.

## Data contract
JSON imports use a `club` object and `players` array, with optional `opponent`, `transfer_pool`, and `youth_reports`. See `data/sample_career.json`. CSV imports support player lists. Live Editor log imports require all numbered snapshot chunks; optional `FIFA22CA_STATUS|` records enrich players by ID.

## Implemented components and boundaries
- **Lineup:** formation recommendation plus generated Lua patch for a user-verified teamsheet schema. No guessed table/field names.
- **Fitness/status:** DB table/field discovery, status import, process-open diagnostic, and local minutes-based rotation fallback. No undocumented memory offsets.
- **Youth:** ranked prospects plus F8 foreground-window macro with calibrated coordinates and per-click confirmation. The UI macro is not a game-state-aware OCR bot.
- **Build:** Windows PyInstaller build and pytest run; GitHub Actions workflow builds on Windows.

## Important limitations
The Live Editor public repository documents `GetDBTablesNames`, `GetDBTableFields`, `GetDBTableRows` and `EditDBTableField`; it does not document the `SetDBFieldValue` function named in some community instructions. Accessible DB tables are not proof that they are the active career tactical or youth-save structures. The diagnostic-first workflow is intentional. Never run a generated DB patch against a real save without a backup and verified schema.
