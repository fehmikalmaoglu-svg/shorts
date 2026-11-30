@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo Kurulum (2. tur) baslatiliyor...
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0kur2.ps1" 2> "%~dp0kur2-hata.txt"
echo.
echo Kurulum penceresi kapandi.
pause
