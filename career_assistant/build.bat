@echo off
setlocal
cd /d "%~dp0"
echo [1/3] Checking Python...
py -3.11 --version >nul 2>&1
if errorlevel 1 (
  echo Python 3.11+ was not found. Install Python and enable the py launcher.
  pause
  exit /b 1
)
echo [2/3] Installing dependencies...
py -3.11 -m venv .venv
call .venv\Scripts\activate.bat
python -m pip install --upgrade pip
pip install -r requirements.txt
if errorlevel 1 goto failed
echo [3/3] Building executable...
pyinstaller --noconfirm --clean --windowed --name Fifa22CareerAssistant --collect-all PySide6 main.py
if errorlevel 1 goto failed
echo.
echo Build complete: dist\Fifa22CareerAssistant\Fifa22CareerAssistant.exe
pause
exit /b 0
:failed
echo Build failed. See the error above.
pause
exit /b 1
