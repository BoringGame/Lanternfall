@echo off
setlocal
set GODOT=C:\PF\Godot\Godot_v4.7.2-stable_win64_console.exe
set PROJ=%~dp0..
set LOG=%PROJ%\.gdbox\tmp\build.log
echo === Lanternfall Windows build === > "%LOG%"

echo [1/3] rasterise icon >> "%LOG%"
"%GODOT%" --headless --path "%PROJ%" --script "res://tools/render_icon.gd" >> "%LOG%" 2>&1
if errorlevel 1 goto fail

echo [2/3] import project >> "%LOG%"
"%GODOT%" --headless --path "%PROJ%" --import >> "%LOG%" 2>&1
if errorlevel 1 goto fail

echo [3/3] export release >> "%LOG%"
if not exist "%PROJ%\build\windows" mkdir "%PROJ%\build\windows"
"%GODOT%" --headless --path "%PROJ%" --export-release "Windows Desktop" "%PROJ%\build\windows\Lanternfall.exe" >> "%LOG%" 2>&1
if errorlevel 1 goto fail

echo BUILD_OK >> "%LOG%"
echo BUILD_OK
exit /b 0

:fail
echo BUILD_FAILED %errorlevel% >> "%LOG%"
echo BUILD_FAILED %errorlevel%
exit /b 1
