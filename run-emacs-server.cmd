@echo off
powershell.exe -NoProfile -NonInteractive -File "%~dp0run-emacs-server.ps1"
exit /b %errorlevel%
