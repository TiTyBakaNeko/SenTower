@echo off
setlocal EnableExtensions EnableDelayedExpansion
cd /d "%~dp0"
if errorlevel 1 (
  "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -Command "$m=[char]0x65E0+[char]0x6CD5+' '+[char]0x8FDB+[char]0x5165+' '+[char]0x9879+[char]0x76EE+' '+[char]0x6839+[char]0x76EE+[char]0x5F55; Write-Output $m"
  endlocal & exit /b 1
)
set "PROJECT_ROOT=!CD!"
set "GODOT_EXE="
if defined GODOT_BIN if exist "!GODOT_BIN!" set "GODOT_EXE=!GODOT_BIN!"
if not defined GODOT_EXE for /f "delims=" %%G in ('where godot.exe 2^>nul') do if not defined GODOT_EXE if exist "%%G" set "GODOT_EXE=%%G"
if not defined GODOT_EXE for /f "delims=" %%G in ('where godot 2^>nul') do if not defined GODOT_EXE if exist "%%G" set "GODOT_EXE=%%G"
if not defined GODOT_EXE if exist "%ProgramFiles%\Godot\Godot_v4.8-stable_win64.exe" set "GODOT_EXE=%ProgramFiles%\Godot\Godot_v4.8-stable_win64.exe"
if not defined GODOT_EXE if defined LOCALAPPDATA if exist "%LOCALAPPDATA%\Programs\Godot\Godot_v4.8-stable_win64.exe" set "GODOT_EXE=%LOCALAPPDATA%\Programs\Godot\Godot_v4.8-stable_win64.exe"
if not defined GODOT_EXE (
  "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -Command "$m=[char]0x672A+[char]0x627E+' Godot, '+[char]0x8BF7+[char]0x8BBE+[char]0x7F6E+' GODOT_BIN '+[char]0x6216+[char]0x5C06+' godot.exe '+[char]0x52A0+[char]0x5165+' PATH'; Write-Output $m"
  endlocal & exit /b 1
)
if /i "!GODOT_EXE:~-4!"==".cmd" (
  start "" /d "!PROJECT_ROOT!" "%ComSpec%" /d /c call "!GODOT_EXE!" --editor --path "!PROJECT_ROOT!"
) else (
  start "" /d "!PROJECT_ROOT!" "!GODOT_EXE!" --editor --path "!PROJECT_ROOT!"
)
set "LAUNCH_ERROR=!ERRORLEVEL!"
if not "!LAUNCH_ERROR!"=="0" (
  "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -Command "$m=[char]0x542F+[char]0x52A8+' Godot '+[char]0x5931+[char]0x8D25+' ('+ '!LAUNCH_ERROR!' +')'; Write-Output $m"
  endlocal & exit /b !LAUNCH_ERROR!
)
endlocal & exit /b 0