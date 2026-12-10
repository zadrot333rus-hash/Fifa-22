@echo off
setlocal EnableExtensions
cd /d "%~dp0"
echo ==========================================
echo FIFA 22 Career Assistant - Windows builder
echo ==========================================

where py >nul 2>&1
if errorlevel 1 (
  echo ERROR: Python launcher not found. Install Python 3.11 x64 from python.org.
  pause
  exit /b 1
)
py -3.11 --version
if errorlevel 1 (
  echo ERROR: Python 3.11 is required.
  pause
  exit /b 1
)

if not exist ".venv\Scripts\python.exe" (
  echo [1/4] Creating virtual environment...
  py -3.11 -m venv .venv
  if errorlevel 1 goto failed
)
call ".venv\Scripts\activate.bat"
echo [2/4] Updating pip and installing requirements...
python -m pip install --upgrade pip setuptools wheel
if errorlevel 1 goto failed
python -m pip install --upgrade -r requirements.txt
if errorlevel 1 goto failed

echo [3/4] Running unit tests...
python -m pytest -q
if errorlevel 1 (
  echo ERROR: Tests failed. Build stopped.
  goto failed
)

echo [4/4] Building executable...
python -m PyInstaller --noconfirm --clean --windowed --onedir ^
  --name Fifa22CareerAssistant ^
  --collect-all PySide6 ^
  --collect-all pyautogui ^
  --collect-all pygetwindow ^
  --collect-all pymem ^
  --hidden-import pynput.keyboard._win32 ^
  main.py
if errorlevel 1 goto failed

if not exist "dist\Fifa22CareerAssistant\Fifa22CareerAssistant.exe" (
  echo ERROR: PyInstaller finished but executable was not found.
  goto failed
)
echo.
echo BUILD SUCCESSFUL
echo dist\Fifa22CareerAssistant\Fifa22CareerAssistant.exe
echo Copy the entire dist\Fifa22CareerAssistant folder to the target PC.
pause
exit /b 0

:failed
echo.
echo BUILD FAILED. Review the first error above.
pause
exit /b 1
