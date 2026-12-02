@echo off
chcp 65001 >nul
cd /d "%~dp0"
set LOG=validar-log.txt
if exist "%~dp0..\flutter-sdk\bin\flutter.bat" set PATH=%~dp0..\flutter-sdk\bin;%PATH%
echo Validando o projeto. Aguarde...
echo ==== inicio %date% %time% ==== > %LOG%
echo ==== flutter analyze ==== >> %LOG%
call flutter analyze >> %LOG% 2>&1
echo ==== flutter test ==== >> %LOG%
call flutter test >> %LOG% 2>&1
echo ==== fim %date% %time% ==== >> %LOG%
echo Pronto. Pode fechar esta janela e avisar o Claude.
pause
