@echo off
chcp 65001 >nul
cd /d "%~dp0"
set LOG=atualizar-log.txt
if exist "%~dp0..\flutter-sdk\bin\flutter.bat" set PATH=%~dp0..\flutter-sdk\bin;%PATH%
echo ==== inicio %date% %time% ==== > %LOG%
echo Validando e compilando o app. Aguarde...
echo ==== flutter analyze ==== >> %LOG%
call flutter analyze >> %LOG% 2>&1
echo ==== flutter test ==== >> %LOG%
call flutter test >> %LOG% 2>&1
echo ==== flutter build web ==== >> %LOG%
call flutter build web --dart-define-from-file=env.local.json >> %LOG% 2>&1
echo ==== servidor ==== >> %LOG%
echo.
echo App no ar em http://localhost:5556 (nao feche esta janela)
python -m http.server 5556 -d build\web >> %LOG% 2>&1
pause
