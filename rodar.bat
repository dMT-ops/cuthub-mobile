@echo off
chcp 65001 >nul
cd /d "%~dp0"
set LOG=rodar-log.txt
if exist "%~dp0..\flutter-sdk\bin\flutter.bat" set PATH=%~dp0..\flutter-sdk\bin;%PATH%

echo ==== inicio %date% %time% ==== > %LOG%
if not exist web (
  echo Adicionando suporte ao Chrome ^(so na primeira vez^)...
  echo ==== flutter create web ==== >> %LOG%
  call flutter create --project-name cuthub_mobile --org br.com.cuthub --platforms web . >> %LOG% 2>&1
)
echo Validando o codigo ^(analyze + testes^)...
echo ==== flutter analyze ==== >> %LOG%
call flutter analyze >> %LOG% 2>&1
echo ==== flutter test ==== >> %LOG%
call flutter test >> %LOG% 2>&1
echo ==== fim validacao %date% %time% ==== >> %LOG%

echo.
echo App no ar em http://localhost:5555 (abra no Chrome). O Supabase local do site precisa estar ligado.
echo Para fechar o app, pressione q nesta janela.
call flutter run -d web-server --web-port 5555 --dart-define-from-file=env.local.json
pause
