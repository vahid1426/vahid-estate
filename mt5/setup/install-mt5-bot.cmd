@echo off
chcp 65001 >nul
title نصب بات VahidTradeBot در متاتریدر ۵
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install-mt5-bot.ps1"
