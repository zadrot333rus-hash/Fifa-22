# FIFA 22 Career Assistant

A Windows desktop companion for FIFA 22 Career Mode. It imports career snapshots, evaluates squad depth and available player data, recommends lineups, ranks transfer targets, and highlights youth prospects.

## Quick start
1. Install 64-bit Python 3.11 or newer.
2. Run `build.bat` to create an isolated environment, install dependencies, and build the executable.
3. Launch `dist\\Fifa22CareerAssistant\\Fifa22CareerAssistant.exe`.
4. Use **Import data** and select a JSON, CSV, or Live Editor log snapshot. A sample is provided in `data/sample_career.json`.

For development:
```bat
py -3.11 -m venv .venv
.venv\\Scripts\\activate
pip install -r requirements.txt
python main.py
```

## Live Editor snapshot workflow
1. In FIFA 22, load the Manager Career save and open Live Editor (F11).
2. Open Lua Engine and execute `lua/export_career_snapshot.lua`.
3. Copy every `FIFA22CA_JSON_PART|number|data` line from the Live Editor log into a UTF-8 `.log` file. Keep all numbered parts.
4. Import that `.log` file in the desktop app. The importer checks that no numbered chunks are missing.

The exporter uses documented functions from the [FIFA 22 Live Editor Lua API](https://github.com/xAranaktu/FIFA-22-Live-Editor/wiki/LUA-API): `IsInCM`, `ReloadDB`, `GetUserTeamID`, `GetDBTableRows`, `GetPlayerName`, `GetPlayersStats`, and `GetTransferBudget`. It exports the managed club's linked players, OVR, potential, player attributes, contract end year, current in-game date, budget and season statistics.

The documented API does not expose all requested live values through this read-only exporter: exact age, match fitness, morale, injuries, suspensions, scout assignment and next-opponent tactics are not fabricated. Missing fitness data is treated as unavailable, so those players are not selected in a fitness-safe starting XI. OVR and potential come from the documented `overallrating` and `potential` database fields.

## Safety and scope
The Lua exporter is read-only. It does not edit the career, write arbitrary process memory, or claim that a JSON/log export itself changes FIFA. The assistant does not silently sign youth players, send scouts, or change the in-game lineup; it generates recommendations and an exportable action plan for confirmation inside FIFA.

FIFA 22 Live Editor's public repository was archived in October 2022. Use the script with the matching FIFA 22 Live Editor build and keep a separate career-save backup before experimenting with any third-party script.

## Data contract
The app accepts UTF-8 JSON with a `club` object, `players` array, optional `opponent`, `transfer_pool`, and `youth_reports`. See `data/sample_career.json` for a complete example. CSV imports are supported for player lists. Live Editor log imports require the numbered `FIFA22CA_JSON_PART` records.

## Features
- Dashboard: squad overview, average OVR and available fitness metrics.
- Pre-match: opponent profile notes and lineup recommendation with availability/fitness filters.
- Transfers: position-gap analysis and ranked targets within the supplied budget.
- Youth: future vacancy planning and youth-report ranking.
- Logs: timestamped import and analysis events.
- Settings: bridge folders and recommendation-plan export.

Transfer and youth target lists must be supplied in the imported JSON/CSV data. Automatic scouting, youth signing, and in-game lineup writes are not part of this release because no verified, safe end-to-end command protocol is included.
