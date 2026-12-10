# FIFA 22 Career Assistant

The desktop career assistant is maintained in [`career_assistant/`](career_assistant/).

- Windows setup and build: [career_assistant/README.md](career_assistant/README.md)
- Live Editor read-only exporters and diagnostics: [career_assistant/lua/](career_assistant/lua/)
- Guarded lineup command bridge: [career_assistant/live_bridge.py](career_assistant/live_bridge.py)
- F8 youth-academy macro: [career_assistant/youth_automation.py](career_assistant/youth_automation.py)

Run `career_assistant/build.bat` on Windows with Python 3.11 x64. The build script runs tests and packages the desktop application.

**Safety boundary:** Live Editor DB mappings must be confirmed against the current career's actual table schema before applying a lineup patch. Fitness values are never inferred from the player's base Stamina attribute. Unknown injury, suspension, youth-scout or teamsheet structures are not written blindly.
