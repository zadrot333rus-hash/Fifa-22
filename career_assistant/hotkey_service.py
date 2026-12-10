"""F8 global hotkey service; callback is marshalled into Qt by caller."""
from pynput import keyboard
class HotkeyService:
    def __init__(self,callback,key="F8"):
        self.callback=callback
        self.listener=keyboard.GlobalHotKeys({f"<{key.lower()}>":self.callback})
    def start(self): self.listener.start()
    def stop(self):
        if self.listener: self.listener.stop()
