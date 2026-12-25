@echo off
rem Builds dist\AntFr.exe and dist\AntFr.rbxmx. Needs Go and Python.
cd /d "%~dp0"
set "PATH=%PATH%;C:\Program Files\Go\bin"
set /p VERSION=<plugin\Version.txt
go build -trimpath -ldflags="-s -w -X main.Version=%VERSION% -X main.CompatiblePluginVersion=%VERSION%" -o dist\AntFr.exe .\cmd\assetreuploader || goto failed
python tools\build_plugin.py || goto failed
echo.
echo Done: AntFr %VERSION% is in the dist folder.
pause
exit /b 0

:failed
echo.
echo Build failed. The error is above.
pause
exit /b 1
