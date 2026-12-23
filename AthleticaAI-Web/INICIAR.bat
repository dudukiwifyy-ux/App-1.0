@echo off
chcp 65001 >nul
title Athletica AI - Versao Web (Teste)
cd /d "%~dp0"

echo ==========================================
echo   Athletica AI - Versao Web (Windows)
echo ==========================================
echo.

where node >nul 2>nul
if errorlevel 1 (
  echo [ERRO] Node.js nao foi encontrado.
  echo Instale o Node.js LTS em: https://nodejs.org/
  echo Depois execute este arquivo novamente.
  echo.
  pause
  exit /b 1
)

if not exist node_modules (
  echo Instalando dependencias...
  call npm install
  if errorlevel 1 (
    echo.
    echo [ERRO] Falha ao instalar dependencias.
    pause
    exit /b 1
  )
)

echo.
echo Iniciando o servidor local...
echo O navegador sera aberto automaticamente.
echo Para encerrar, feche esta janela ou pressione Ctrl+C.
echo.
call npm run dev
pause
