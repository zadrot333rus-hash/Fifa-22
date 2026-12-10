# File bridge protocol

- Incoming snapshots: `bridge/inbox/*.json`
- Outgoing recommendations: `bridge/outbox/*.json`

This is a file transport only. It does not execute in-game actions. A Live Editor adapter must be implemented against the exact installed version and its verified Lua API. Guessed global functions and arbitrary memory offsets are intentionally excluded.
