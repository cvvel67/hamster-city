@echo off
rem Uruchamia gre Hamster City (wymaga Godota 4.8: winget install GodotEngine.GodotEngine)
set "GODOT="
for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_*") do for %%G in ("%%~D\Godot_v4*_win64.exe") do set "GODOT=%%~G"
if not defined GODOT for %%G in (godot.exe) do set "GODOT=%%~$PATH:G"
if not defined GODOT goto brak
rem ostatnia spakowana, sprawdzona wersja; bez niej gra rusza prosto z plikow projektu
set "PACZKA=%~dp0build\graj\hamster_city.pck"
if exist "%PACZKA%" goto paczka
start "" "%GODOT%" --path "%~dp0." %*
exit /b 0
:paczka
start "" "%GODOT%" --main-pack "%PACZKA%" %*
exit /b 0
:brak
echo Nie znaleziono Godota 4.8. Zainstaluj go poleceniem: winget install GodotEngine.GodotEngine
pause
exit /b 1
