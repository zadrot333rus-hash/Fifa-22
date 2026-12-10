"""User-confirmed FIFA 22 youth-academy UI macro helper.

Coordinates are intentionally user-calibrated. Every action is previewed and confirmed;
there is no blind background clicking or automatic signing based on OCR guesses.
"""
from __future__ import annotations
import json,platform,time
from pathlib import Path
ROOT=Path(__file__).resolve().parent
CONFIG=ROOT/"bridge"/"youth_macro_config.json"
DEFAULT={"window_title":"FIFA 22","hotkey":"F8","clicks":{},
         "instructions":"Calibrate each coordinate in your game resolution before enabling macros."}
class YouthMacro:
    def __init__(self):
        if platform.system()!="Windows": raise RuntimeError("Youth UI macros require Windows.")
        try:
            import pyautogui,pygetwindow
        except ImportError as e: raise RuntimeError("Install pyautogui and pygetwindow first.") from e
        self.pg=pyautogui;self.gw=pygetwindow
        if not CONFIG.exists():
            CONFIG.parent.mkdir(parents=True,exist_ok=True);CONFIG.write_text(json.dumps(DEFAULT,indent=2),encoding="utf-8")
        self.config=json.loads(CONFIG.read_text(encoding="utf-8"))
    def active_game(self):
        title=self.config.get("window_title","FIFA 22")
        wins=[w for w in self.gw.getAllWindows() if title.lower() in (w.title or "").lower()]
        return next((w for w in wins if w.isActive),None)
    def run_action(self,action,confirm):
        window=self.active_game()
        if not window: raise RuntimeError("FIFA 22 is not the active foreground window. Focus the game first.")
        points=self.config.get("clicks",{}).get(action,[])
        if not points: raise RuntimeError(f"No calibrated click sequence for '{action}'. Edit {CONFIG}.")
        for index,point in enumerate(points,1):
            if not isinstance(point,list) or len(point)!=2: raise ValueError("Each click must be [x,y].")
            if not confirm(f"{action}: step {index}/{len(points)} at {point}. Is the expected FIFA menu visible?"):
                return False
            window=self.active_game()
            if not window: raise RuntimeError("FIFA 22 lost foreground focus; macro stopped.")
            if window.isMinimized: window.restore()
            try: window.activate()
            except Exception: pass
            time.sleep(0.35)
            if not self.active_game(): raise RuntimeError("Could not return focus to FIFA 22; macro stopped.")
            self.pg.click(int(point[0]),int(point[1]));time.sleep(float(self.config.get("delay_seconds",0.6)))
        return True
