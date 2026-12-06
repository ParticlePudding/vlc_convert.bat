@echo off
rem ============================================================
rem  VLC を使ってメディアファイルを変換するバッチ（bat / ps1 分離版）
rem  使い方: このファイルに音声/動画ファイルをドラッグ＆ドロップ
rem         （複数ファイル・フォルダもまとめてドロップ可）
rem         ダブルクリックで実行すると、バッチと同じフォルダの
rem         メディアファイルを一覧表示し、すべて変換するか確認します
rem  本体は同じフォルダの vlc_convert.ps1 です。
rem  変換形式（プリセット）などの設定も vlc_convert.ps1 で編集します
rem  ※ このバッチは & や ! を含まないパスのフォルダに置いてください
rem ============================================================
title VLC 変換
rem 遅延展開が既定で有効な環境でも ! が消えないよう、いったん無効にする
setlocal DisableDelayedExpansion
rem 【重要】次の行は外側を "" で囲まないこと。
rem   囲むと、半角スペースとアンパサンドを両方含むファイル名で引用符の対応がずれ、
rem   アンパサンドの後ろがコマンドとして実行されてしまう（コマンド注入）。
rem   （rem 行でもパーセント記号は展開されるので、ここには記号を書かない）
set ARGS=%*
set "BATPATH=%~f0"
set "BATNAME=%~nx0"
set "PS1PATH=%~dp0vlc_convert.ps1"
rem ファイル名の & などで引数が切れても、元のコマンドライン全体を PowerShell に渡す
rem （遅延展開なら & を含んでいても安全に読み出せる）
setlocal EnableDelayedExpansion
set "CMDL=!CMDCMDLINE!"
rem ドロップ／ダブルクリックで起動されたか（コマンドラインにバッチのパスが含まれるか）
set "DROPMODE="
if /i not "!CMDL:%~nx0=!"=="!CMDL!" set "DROPMODE=1"
if not exist "!PS1PATH!" (
    echo [エラー] vlc_convert.ps1 が見つかりません。
    echo このバッチと同じフォルダに vlc_convert.ps1 を置いてください。
    pause
    if defined DROPMODE exit
    exit /b 1
)
rem powershell はフルパスで呼ぶ（同じフォルダの powershell.bat 等が実行されるのを防ぐ）
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "!PS1PATH!"
pause
rem ドロップ起動時は exit（& の後ろの切れ端が別コマンドとして実行されるのを防ぐ）
rem コンソールから実行したときは exit /b（そのウィンドウを閉じない）
if defined DROPMODE exit
exit /b
