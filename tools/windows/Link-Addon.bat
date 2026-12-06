@echo off
setlocal EnableExtensions
title Hall of Legends - link the addon into WoW: Forever

rem Hall of Legends: puts the addon from this GitHub Desktop copy into the game. Run it once.
rem Double-click it. It finds your game's _forever_ folder, then makes
rem   _forever_\Interface\AddOns\HallOfLegends
rem point at the HallOfLegends folder of this copy, wherever you cloned it.
rem It downloads nothing and doesn't run on a schedule. To update later: GitHub Desktop,
rem Fetch origin, Pull origin, then /reload in game.

echo.
echo   Hall of Legends: putting the addon into WoW: Forever
echo.

rem --- the addon in this copy (this file lives in tools\windows)
for %%I in ("%~dp0..\..") do set "REPO=%%~fI"
set "SRC=%REPO%\HallOfLegends"
if exist "%SRC%\HallOfLegends_Forever.toc" goto :onedrive
echo   Can't find the addon next to this file:
echo     %SRC%
echo   In GitHub Desktop, pull the newest version, then run this again.
goto :end

rem --- a copy in OneDrive can be "online only", where the game can't read it
:onedrive
echo "%REPO%" | findstr /i "OneDrive" >nul
if errorlevel 1 goto :findgame
echo   Note: this copy is in a OneDrive folder. If OneDrive keeps its files "online only",
echo   the game can't read them: right-click the folder in Explorer and choose
echo   "Always keep on this device".
echo.

rem --- the game's _forever_ folder
:findgame
set "WOW="
call :try "%ProgramFiles(x86)%\World of Warcraft\_forever_"
call :try "%ProgramFiles%\World of Warcraft\_forever_"
call :try "C:\World of Warcraft\_forever_"
call :try "C:\Games\World of Warcraft\_forever_"
call :try "C:\Program Files (x86)\Battle.net\World of Warcraft\_forever_"
call :try "D:\World of Warcraft\_forever_"
call :try "D:\Games\World of Warcraft\_forever_"
call :try "D:\Program Files (x86)\World of Warcraft\_forever_"
call :try "D:\Program Files\World of Warcraft\_forever_"
call :try "E:\World of Warcraft\_forever_"
call :try "E:\Games\World of Warcraft\_forever_"
if not defined WOW call :registry
if defined WOW goto :found

echo   I couldn't find the game by myself.
echo   Paste the path of your _forever_ folder and press Enter, for example:
echo     C:\Program Files (x86)\World of Warcraft\_forever_
echo.
set /p "WOW=  _forever_ folder: "
if not defined WOW goto :end
set "WOW=%WOW:"=%"
if "%WOW:~-1%"=="\" set "WOW=%WOW:~0,-1%"
if exist "%WOW%\Interface\AddOns\" goto :found
if exist "%WOW%\_forever_\Interface\AddOns\" set "WOW=%WOW%\_forever_"
if exist "%WOW%\Interface\AddOns\" goto :found
echo.
echo   There's no Interface\AddOns folder in:
echo     %WOW%
echo   Pick the _forever_ folder inside your World of Warcraft folder.
goto :end

:found
set "ADDONS=%WOW%\Interface\AddOns"
set "DST=%ADDONS%\HallOfLegends"
echo   Game:  %WOW%
echo   Addon: %SRC%
echo.

rem --- this copy is itself inside AddOns: the addon is one folder too deep
if /i "%DST%"=="%REPO%" goto :inside

rem --- something already called HallOfLegends in AddOns: an old link (even one pointing at a
rem     folder that doesn't exist) is replaced; a real folder is moved aside
dir /AL /B "%ADDONS%" 2>nul | findstr /i /x /c:"HallOfLegends" >nul
if errorlevel 1 goto :notlink
rmdir "%DST%"
echo   Replaced an old link.
goto :link

:notlink
if not exist "%DST%" goto :link
goto :realfolder

:realfolder
if exist "%ADDONS%\HallOfLegends.old" goto :oldexists
move "%DST%" "%ADDONS%\HallOfLegends.old" >nul
if errorlevel 1 goto :cantmove
echo   Moved the copy that was there to AddOns\HallOfLegends.old
echo   (delete it once everything works).
goto :link

:link
mklink /J "%DST%" "%SRC%" >nul
if exist "%DST%\HallOfLegends_Forever.toc" goto :done
echo   Couldn't make the link in:
echo     %ADDONS%
echo   Close the game and try again. If it still fails, right-click this file and
echo   choose "Run as administrator".
goto :end

:done
echo   Done! AddOns\HallOfLegends now points at your GitHub Desktop copy.
echo   Start the game (or restart it completely) and look for the crown button
echo   on your minimap. Hall of Legends should also be ticked in the AddOns list.
goto :end

:inside
echo   This copy of the repository is inside your AddOns folder, so the game finds
echo   AddOns\HallOfLegends\HallOfLegends and not the addon.
echo   Fix: in GitHub Desktop choose Repository, Remove, then File, Clone repository,
echo   Roselaine1/HallOfLegends, with Local path %%LOCALAPPDATA%%\HallOfLegends
echo   and run this file again from that copy (tools\windows).
goto :end

:oldexists
echo   There's already a folder called HallOfLegends.old in AddOns.
echo   Delete AddOns\HallOfLegends.old (and close the game), then run this again.
goto :end

:cantmove
echo   Couldn't move the folder that's already at:
echo     %DST%
echo   Close the game, then run this again.
goto :end

rem --- helpers
:try
if defined WOW exit /b 0
if exist "%~1\Interface\AddOns\" set "WOW=%~1"
exit /b 0

:registry
set "IP="
for /f "tokens=2,*" %%A in ('reg query "HKLM\SOFTWARE\WOW6432Node\Blizzard Entertainment\World of Warcraft" /v InstallPath 2^>nul ^| findstr /i "InstallPath"') do set "IP=%%B"
if not defined IP exit /b 0
if "%IP:~-1%"=="\" set "IP=%IP:~0,-1%"
for %%D in ("%IP%\..") do call :try "%%~fD\_forever_"
call :try "%IP%\_forever_"
exit /b 0

:end
echo.
pause
endlocal
