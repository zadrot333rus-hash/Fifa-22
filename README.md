# FIFA 22 Career Assistant

The desktop career assistant is maintained in [`career_assistant/`](career_assistant/).

- Windows setup and build: [career_assistant/README.md](career_assistant/README.md)
- Live Editor read-only exporters and diagnostics: [career_assistant/lua/](career_assistant/lua/)
- Guarded lineup command bridge: [career_assistant/live_bridge.py](career_assistant/live_bridge.py)
- Read-only full database schema inspector: [dump_full_schema.lua](career_assistant/lua/dump_full_schema.lua)

Run `career_assistant/build.bat` on Windows with Python 3.11 x64. The build script runs tests and packages the desktop application.

**No UI macros or click automation.** The project uses only documented Live Editor APIs. Youth-academy and active-teamsheet writes remain disabled until the actual save schema is inspected and verified. Fitness values are never inferred from the player's base Stamina attribute.
