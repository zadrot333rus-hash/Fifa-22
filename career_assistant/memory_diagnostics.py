"""Conservative FIFA22 process diagnostics. No undocumented offsets are read/written."""
from __future__ import annotations
import json,platform
def inspect_process():
    result={"supported":False,"process":"FIFA22.exe","method":"documented Live Editor API + local rotation fallback",
            "fitness_address":None,"reason":"No verified public FIFA 22 fitness memory offset/signature is configured. Guessing one could corrupt or crash the game."}
    if platform.system()!="Windows":
        result["reason"]="Windows-only process inspection."
        return result
    try:
        import pymem
        pm=pymem.Pymem("FIFA22.exe")
        result.update({"process_found":True,"pid":pm.process_id,"supported":False,
                       "reason":"Process detected. No verified fitness offset is available; no memory address was read or written."})
        pm.close_process()
    except Exception as exc:
        result.update({"process_found":False,"reason":f"FIFA22.exe not found or access denied: {exc}"})
    return result
