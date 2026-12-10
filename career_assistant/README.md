# FIFA 22 Career Assistant

A Windows desktop companion for FIFA 22 Career Mode. It imports career snapshots, evaluates squad depth and player fitness, recommends lineups, ranks transfer targets, and highlights youth prospects.

## Quick start
1. Install 64-bit Python 3.11 or newer.
2. Run `build.bat` to create an isolated environment, install dependencies, and build the executable.
3. Launch `dist\\Fifa22CareerAssistant\\Fifa22CareerAssistant.exe`.
4. Use **Import data** and select a JSON snapshot. A sample is provided in `data/sample_career.json`.

For development:
```bat
py -3.11 -m venv .venv
.venv\\Scripts\\activate
pip install -r requirements.txt
python main.py
```

## Data contract
The application accepts UTF-8 JSON with a `club` object, `players` array, optional `opponent`, `transfer_pool`, and `youth_reports`. See `data/sample_career.json` for a complete example. CSV imports are supported for player lists.

## Live Editor integration\n1. In FIFA 22, load the Manager Career save and open Live Editor (F11).\n2. Open Lua Engine and execute `lua/export_career_snapshot.lua`.\n3. Copy the `FIFA22CA_JSON_PART|...` lines from the Live Editor log into a UTF-8 `.log` file. Keep every numbered part.\n4. Import that `.log` file in the desktop app. The importer validates that no chunks are missing.\n\nThe exporter uses documented FIFA 22 Live Editor functions (`IsInCM`, `ReloadDB`, `GetUserTeamID`, `GetDBTableRows`, `GetPlayerName`, `GetPlayersStats`, `GetTransferBudget`). It exports the managed club's linked players, player attributes, potential, contract end year, current date and season statistics. FIFA 22's documented API does not expose all requested live values through this script: Exact age, match fitness, morale, injuries, suspensions, scout assignment and next-opponent tactics are not fabricated. OVR and potential are read from the documented `overallrating` and `potential` fields.\n\n## Live Editor integration and safety
The Lua exporter is read-only and uses documented FIFA 22 Live Editor functions. It does not write arbitrary process memory or modify the career. The exported snapshot intentionally omits live values not available through the verified documented API. The assistant does not silently sign youth players, send scouts, or change the in-game lineup; it generates recommendations and an exportable action plan for confirmation inside FIFA.

The assistant does not silently sign youth players, send scouts, or change the in-game lineup. It produces recommendations and an exportable action plan; the user confirms actions inside FIFA.

## Features
- Dashboard: squad overview, average OVR, fitness, injury/suspension flags.
- Pre-match: opponent profile and fitness-safe lineup recommendation.
- Transfers: position-gap analysis and ranked targets within budget.
- Youth: future vacancy planning and youth-report ranking.
- Logs: timestamped import/analysis events.
- Settings: data folder and bridge locations.

Potential, contracts, morale, scout assignments and opponent tactical data are available only when present in the imported snapshot.