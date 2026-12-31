@echo off
setlocal
set "engine="
for %%G in (godot.exe godot4.exe) do if not "%%~$PATH:G"=="" set "engine=%%~$PATH:G"
for %%G in ("%USERPROFILE%\Desktop\Godot_v4.8-stable_mono_win64\Godot_v4.8-stable_mono_win64.exe") do if exist "%%~G" set "engine=%%~G"
if not defined engine (
  echo Install Godot 4.8 and open project.godot in the editor.
  pause
  exit /b 1
)
if not exist "%~dp0.godot\global_script_class_cache.cfg" "%engine%" --headless --path "%~dp0." --import
start "Starfall" "%engine%" --path "%~dp0."
