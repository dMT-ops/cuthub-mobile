@echo off
chcp 65001 >nul
rem Liga o Supabase local do site (o mesmo banco que o app usa). Nao altera nada.
cd /d "%~dp0..\cuthub"
echo Ligando o Supabase local do CutHub (o Docker precisa estar aberto)...
call npx --yes supabase start > "%~dp0supabase-start.txt" 2>&1
call npx --yes supabase status >> "%~dp0supabase-start.txt" 2>&1
echo Pronto. Pode fechar esta janela.
pause
