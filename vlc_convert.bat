@echo off
rem ============================================================
rem  VLC を使ってメディアファイルを変換するバッチ
rem  使い方: このファイルに音声/動画ファイルをドラッグ＆ドロップ
rem         （複数ファイル・フォルダもまとめてドロップ可）
rem         ダブルクリックで実行すると、バッチと同じフォルダの
rem         メディアファイルを一覧表示し、すべて変換するか確認します
rem  出力先: 元ファイルと同じフォルダに「元の名前_<接尾辞>.<拡張子>」
rem          同名ファイルがあれば「元の名前_<接尾辞> (2).<拡張子>」
rem  変換形式（プリセット）は下の #PSSTART 以降で編集できます
rem  ※ 編集後は Shift-JIS（ANSI）のまま保存すること。
rem    UTF-8 で保存すると日本語が文字化けします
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
rem ファイル名の & などで引数が切れても、元のコマンドライン全体を PowerShell に渡す
rem （遅延展開なら & を含んでいても安全に読み出せる）
setlocal EnableDelayedExpansion
set "CMDL=!CMDCMDLINE!"
rem ドロップ／ダブルクリックで起動されたか（コマンドラインにバッチのパスが含まれるか）
set "DROPMODE="
if /i not "!CMDL:%~nx0=!"=="!CMDL!" set "DROPMODE=1"
rem powershell はフルパスで呼ぶ（同じフォルダの powershell.bat 等が実行されるのを防ぐ）
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText($env:BATPATH,[Text.Encoding]::GetEncoding(932)); iex $s.Substring($s.LastIndexOf('#PSSTART'))"
pause
rem ドロップ起動時は exit（& の後ろの切れ端が別コマンドとして実行されるのを防ぐ）
rem コンソールから実行したときは exit /b（そのウィンドウを閉じない）
if defined DROPMODE exit
exit /b
#PSSTART
# ============================================================
#  設定
# ============================================================

# $true  : ドロップするたびにプリセットを選ぶ（Enter だけで $DefaultPreset）
# $false : 毎回 $DefaultPreset で変換する
$AskEachTime   = $true
$DefaultPreset = "mp3_64k"

# vlc.exe の場所。空なら自動で探す（見つからないときはここに書く）
#   例: $VlcPath = "D:\Apps\VLC\vlc.exe"
$VlcPath = ""

# $true にすると VLC の個人設定（vlcrc）を無視して変換する
#   「開始時に一時停止」などの設定で変換が止まるのを防ぐ。
#   ※ 実機未確認。すべての変換が失敗する場合は $false にしてください
$IgnoreVlcConfig = $true

# 変換対象にする拡張子（フォルダのドロップ・ダブルクリック実行・ファイルのドロップ共通）
$MediaExts = @("mp3","wav","m4a","aac","flac","ogg","opus","wma","mp4","m4v","mkv","avi","mov","wmv","webm","ts","mts","m2ts","flv","mpg","mpeg")

# ---- プリセット一覧 ----
#  追加・変更はここをコピーして書き換えてください。
#   Desc   : メニューに出す説明
#   Ext    : 出力ファイルの拡張子
#   Suffix : 出力ファイル名の末尾に付ける文字（元ファイルの上書き防止）
#   Mux    : 入れ物の形式  mp4 / ogg / mkv / ts / wav / raw(mp3,flac など音声単体)
#   Video  : 映像のエンコード設定。"" なら映像を出力しない（音声のみ）
#            vcodec : h264 / hevc / mp4v / VP80 / theo など
#            vb     : 映像ビットレート(kbps)
#            maxwidth / maxheight : 最大サイズ(px)。これを超えるときだけ縦横比を保って縮小
#                     （width / height は小さい動画も拡大するので注意）
#            fps    : フレームレート
#   Audio  : 音声のエンコード設定
#            acodec : mp3 / mp4a(AAC) / vorb(Vorbis) / opus / flac / s16l(WAV)
#            ab     : 音声ビットレート(kbps)
#            channels : 2=ステレオ 1=モノラル / samplerate : サンプリング周波数
$Presets = [ordered]@{
    "mp3_64k" = @{
        Desc = "MP3 64kbps（音声のみ）"; Ext = "mp3"; Suffix = "64k"; Mux = "raw"
        Video = ""; Audio = "acodec=mp3,ab=64,channels=2,samplerate=44100"
    }
    "mp3_128k" = @{
        Desc = "MP3 128kbps（音声のみ）"; Ext = "mp3"; Suffix = "128k"; Mux = "raw"
        Video = ""; Audio = "acodec=mp3,ab=128,channels=2,samplerate=44100"
    }
    "m4a_aac" = @{
        Desc = "M4A AAC 128kbps（音声のみ）"; Ext = "m4a"; Suffix = "aac"; Mux = "mp4"
        Video = ""; Audio = "acodec=mp4a,ab=128,channels=2,samplerate=44100"
    }
    "ogg" = @{
        Desc = "OGG Vorbis 128kbps（音声のみ）"; Ext = "ogg"; Suffix = "vorbis"; Mux = "ogg"
        Video = ""; Audio = "acodec=vorb,ab=128,channels=2,samplerate=44100"
    }
    "flac" = @{
        Desc = "FLAC 可逆圧縮（音声のみ）"; Ext = "flac"; Suffix = "flac"; Mux = "raw"
        Video = ""; Audio = "acodec=flac"
    }
    "wav" = @{
        Desc = "WAV 16bit 非圧縮（音声のみ）"; Ext = "wav"; Suffix = "wav"; Mux = "wav"
        Video = ""; Audio = "acodec=s16l,channels=2,samplerate=44100"
    }
    "mp4_h264" = @{
        Desc = "MP4 H.264 2Mbps + AAC 128kbps（元サイズ）"; Ext = "mp4"; Suffix = "h264"; Mux = "mp4"
        Video = "vcodec=h264,vb=2000"; Audio = "acodec=mp4a,ab=128,channels=2,samplerate=44100"
    }
    "mp4_h264_720p" = @{
        Desc = "MP4 H.264 1.5Mbps 最大1280x720 + AAC 128kbps"; Ext = "mp4"; Suffix = "720p"; Mux = "mp4"
        Video = "vcodec=h264,vb=1500,maxwidth=1280,maxheight=720"; Audio = "acodec=mp4a,ab=128,channels=2,samplerate=44100"
    }
}

# ============================================================
#  ここから下は通常は変更不要
#  （関数の定義が続き、最後の「メイン処理」で順に呼び出します）
# ============================================================

# ------------------------------------------------------------
#  VLC の場所を探す
#  $VlcPath → レジストリ → Program Files の順。見つからなければ $null
# ------------------------------------------------------------
function Find-Vlc {
    $candidates = @($VlcPath)

    foreach ($key in @("HKLM:\SOFTWARE\VideoLAN\VLC", "HKLM:\SOFTWARE\WOW6432Node\VideoLAN\VLC")) {
        try {
            $reg = Get-ItemProperty -LiteralPath $key -ErrorAction Stop
            $candidates += $reg.'(default)'
            if ($reg.InstallDir) { $candidates += (Join-Path $reg.InstallDir "vlc.exe") }
        } catch {}
    }

    $candidates += "$env:ProgramW6432\VideoLAN\VLC\vlc.exe"
    $candidates += "$env:ProgramFiles\VideoLAN\VLC\vlc.exe"
    $candidates += "${env:ProgramFiles(x86)}\VideoLAN\VLC\vlc.exe"

    # 環境変数が空だと "\VideoLAN\..." になるので除く
    $candidates |
        Where-Object { $_ -and ($_ -notmatch '^\\VideoLAN') -and (Test-Path -LiteralPath $_ -PathType Leaf) } |
        Select-Object -First 1
}

# ------------------------------------------------------------
#  ドロップされたパスを取り出す
#
#  エクスプローラーは半角スペースを含むパスだけ "" で囲むため、
#  & を含むパスは cmd に切られ、全角スペースを含むパスは引数が分割される。
#  そこで、バッチが渡してくる元のコマンドライン（環境変数 CMDL）
#    cmd.exe /c ""<バッチのパス>" 引数..."
#  から、バッチのパスより後ろを取り出し、半角スペースと "" だけで区切る。
#  元のコマンドラインにバッチのパスが見つからないとき（コンソールから
#  実行したときなど）は、バッチの %* （環境変数 ARGS）を使う。
# ------------------------------------------------------------
function Get-ArgumentText {
    $cmdLine = "$env:CMDL"

    $index  = $cmdLine.IndexOf("$env:BATPATH", [StringComparison]::OrdinalIgnoreCase)
    $length = "$env:BATPATH".Length
    if ($index -lt 0) {
        # 短い名前(8.3形式)などでフルパスが一致しないときは、ファイル名で探す
        $index  = $cmdLine.IndexOf("\$env:BATNAME", [StringComparison]::OrdinalIgnoreCase)
        $length = "$env:BATNAME".Length + 1
    }
    if ($index -lt 0) { return "$env:ARGS" }

    $rest = $cmdLine.Substring($index + $length)

    # バッチのパスを閉じる " を除く（パスの直後に来る " は必ずそれ。ファイル名に " は使えない）
    $rest = $rest -replace '^"', ''

    # cmd /c ""..." 引数" の外側を閉じる " は、" の数が奇数のときだけ除く
    $quoteCount = ($rest.ToCharArray() | Where-Object { $_ -eq '"' } | Measure-Object).Count
    if ($quoteCount % 2 -eq 1) {
        $rest = $rest -replace '"\s*$', ''
    }
    return $rest
}

function Get-DroppedPaths {
    $text = Get-ArgumentText
    # @( ) で囲むと、1件も無いときに $null ではなく空の配列になる
    $paths = @(foreach ($m in [regex]::Matches($text, '"([^"]+)"|([^ "]+)')) {
        if ($m.Groups[1].Success) { $m.Groups[1].Value } else { $m.Groups[2].Value }
    })
    return $paths
}

# ------------------------------------------------------------
#  ファイルの判定
# ------------------------------------------------------------

# 変換対象の拡張子か
function Test-MediaFile([string]$Name) {
    $ext = [IO.Path]::GetExtension($Name).TrimStart('.').ToLower()
    return ($MediaExts -contains $ext)
}

# このバッチが過去に出力したファイルか
#   名前_<接尾辞>.<拡張子> / 名前_<接尾辞> (2).<拡張子>
#   ※ フォルダ単位で集めるときだけ除外する（ファイルを直接ドロップした場合は変換する）
function Test-ConvertedFile([string]$Name) {
    foreach ($preset in $Presets.Values) {
        $pattern = '_' + [regex]::Escape($preset.Suffix) + '( \(\d+\))?\.' + [regex]::Escape($preset.Ext) + '$'
        if ($Name -match $pattern) { return $true }
    }
    return $false
}

# フォルダ内の変換対象ファイル（フルパス）を名前順で返す
function Get-MediaFilesIn([string]$Folder, [switch]$Recurse) {
    # 1本のパイプラインで書く（途中で変数に入れると、0件のとき $null が1件扱いになることがある）
    return @(Get-ChildItem -LiteralPath $Folder -File -Recurse:$Recurse -ErrorAction SilentlyContinue |
        Where-Object { (Test-MediaFile $_.Name) -and -not (Test-ConvertedFile $_.Name) } |
        Sort-Object FullName |
        ForEach-Object { $_.FullName })
}

# ------------------------------------------------------------
#  変換するファイルを決める
# ------------------------------------------------------------

# ドロップなしで実行されたとき：バッチと同じフォルダのファイルを一覧表示して確認する
# 変換しないときは空の配列を返す
function Confirm-FilesInBatchFolder {
    $batDir = [IO.Path]::GetDirectoryName("$env:BATPATH")
    $files = Get-MediaFilesIn $batDir

    if ($files.Count -eq 0) {
        Write-Host "このフォルダに変換できるファイルがありません。"
        Write-Host "  $batDir"
        Write-Host "ファイルやフォルダをこのバッチにドラッグ＆ドロップしても変換できます。"
        return @()
    }

    Write-Host "このフォルダのファイル（$($files.Count) 件）:"
    Write-Host "  $batDir"
    foreach ($f in $files) { Write-Host ("  - " + [IO.Path]::GetFileName($f)) }
    Write-Host ""

    $answer = Read-Host "すべて変換しますか？ (y/N)"
    if ($answer -notmatch '^[yY]') {
        Write-Host "中止しました。"
        return @()
    }
    return $files
}

# ドロップされたパスを、変換するファイルの一覧にする
#   フォルダ → 中の変換対象ファイル（サブフォルダ含む）に展開
#   対象外の拡張子 → スキップ
#   ※ 変換前に一覧を確定させるので、変換で増えたファイルは対象にならない
function Resolve-TargetFiles([string[]]$Paths) {
    $files = New-Object System.Collections.Generic.List[string]

    foreach ($path in $Paths) {
        # 相対パスを絶対パスに（- で始まる名前が VLC のオプション扱いされるのも防ぐ）
        try { $path = [IO.Path]::GetFullPath($path) } catch {}

        if (Test-Path -LiteralPath $path -PathType Container) {
            $found = Get-MediaFilesIn $path -Recurse
            Write-Host ("フォルダ: {0}（{1} 件）" -f $path, $found.Count)
            foreach ($f in $found) { $files.Add($f) }
        } elseif (Test-MediaFile $path) {
            $files.Add($path)
        } else {
            Write-Host ("スキップ（対象外の拡張子）: " + [IO.Path]::GetFileName($path))
        }
    }
    return ,$files
}

# ------------------------------------------------------------
#  プリセットを選ぶ。中止したときは $null
# ------------------------------------------------------------
function Select-Preset([int]$FileCount) {
    $name = $DefaultPreset

    if ($AskEachTime) {
        $names = @($Presets.Keys)
        Write-Host ""
        Write-Host ("{0} 件のファイルを変換します。" -f $FileCount)
        Write-Host "変換形式を選んでください（Enter のみで $DefaultPreset）"
        for ($i = 0; $i -lt $names.Count; $i++) {
            Write-Host ("  {0}) {1,-15} {2}" -f ($i + 1), $names[$i], $Presets[$names[$i]].Desc)
        }

        $answer = Read-Host "番号"
        if ($answer -match '^\d+$' -and [int]$answer -ge 1 -and [int]$answer -le $names.Count) {
            $name = $names[[int]$answer - 1]
        } elseif ($answer -ne "") {
            Write-Host "番号が正しくないため中止しました。"
            return $null
        }
    }

    if (-not $Presets.Contains($name)) {
        Write-Host "[エラー] プリセット '$name' がありません。"
        return $null
    }
    return $name
}

# ------------------------------------------------------------
#  VLC に渡す指定を作る
# ------------------------------------------------------------

# 共通のオプション
#   --no-one-instance : 「1つのインスタンスのみ許可」設定でも、起動中の VLC に横取りされない
#   --no-sout-all     : 音声トラックが複数ある動画でも、選択中のトラックだけを出力（mp3 等が壊れるのを防ぐ）
#   --no-sout-video   : 音声のみのプリセットでは映像を出力しない
function New-VlcOptions($Preset) {
    $options = @("-I", "dummy", "--dummy-quiet", "--no-one-instance", "--no-repeat", "--no-loop",
                 "--no-sout-spu", "--no-sout-all")
    if ($IgnoreVlcConfig) { $options += "--ignore-config" }
    if (-not $Preset.Video) { $options += "--no-sout-video" }
    return $options
}

# --sout の値（変換方法と出力先）
function New-SoutChain($Preset, [string]$Destination) {
    $codecs = @($Preset.Video, $Preset.Audio) | Where-Object { $_ }
    $transcode = "#transcode{" + ($codecs -join ",") + "}"
    return $transcode + ":std{access=file,mux=$($Preset.Mux),dst='$Destination'}"
}

# ------------------------------------------------------------
#  出力ファイルのパスを決める
#  元のフォルダに「名前_<接尾辞>.<拡張子>」。同名があれば (2), (3)... を付ける
# ------------------------------------------------------------
function Get-OutputPath([string]$Source, $Preset) {
    $dir  = [IO.Path]::GetDirectoryName($Source)
    $base = [IO.Path]::GetFileNameWithoutExtension($Source)

    $path = [IO.Path]::Combine($dir, ("{0}_{1}.{2}" -f $base, $Preset.Suffix, $Preset.Ext))
    $k = 2
    while ([IO.File]::Exists($path) -or [IO.Directory]::Exists($path)) {
        $path = [IO.Path]::Combine($dir, ("{0}_{1} ({2}).{3}" -f $base, $Preset.Suffix, $k, $Preset.Ext))
        $k++
    }
    return $path
}

# ------------------------------------------------------------
#  1ファイルを変換する。成功なら $true
#
#  VLC の出力先指定 dst='...' は、パスに ' があると壊れるため、
#  記号のない作業フォルダに書き出してから元のフォルダへ移す。
#  入力は元の場所から直接読む。
# ------------------------------------------------------------
function Convert-MediaFile([string]$Source, $Preset, [string]$Vlc, [string]$WorkDir) {
    if (-not (Test-Path -LiteralPath $Source -PathType Leaf)) {
        Write-Host "  → [失敗] ファイルが見つかりません: $Source"
        return $false
    }

    $outPath = Get-OutputPath $Source $Preset
    $tmpOut  = [IO.Path]::Combine($WorkDir, "out." + $Preset.Ext)
    if ([IO.File]::Exists($tmpOut)) { [IO.File]::Delete($tmpOut) }

    try {
        $options = New-VlcOptions $Preset
        $sout    = New-SoutChain $Preset $tmpOut
        # | Out-Null を付けると、VLC（GUI アプリ）の終了を待つ
        & $Vlc @options $Source "--sout=$sout" vlc://quit | Out-Null

        if (-not ([IO.File]::Exists($tmpOut) -and (New-Object IO.FileInfo $tmpOut).Length -gt 0)) {
            Write-Host "  → [失敗] VLC で変換できませんでした（対応していない形式・壊れたファイルの可能性）"
            return $false
        }

        # .NET の Move はワイルドカード解釈をしないので [ ] 入りの名前でも安全
        [IO.File]::Move($tmpOut, $outPath)
        Write-Host ("  → 出力: " + [IO.Path]::GetFileName($outPath))
        return $true
    } catch {
        Write-Host "  → [失敗] $($_.Exception.Message)"
        return $false
    }
}

# ------------------------------------------------------------
#  メイン処理
# ------------------------------------------------------------
function Invoke-Main {
    # 1. VLC を探す
    $vlc = Find-Vlc
    if (-not $vlc) {
        Write-Host "[エラー] vlc.exe が見つかりません。"
        Write-Host "設定の `$VlcPath に vlc.exe のパスを書いてください。"
        return
    }

    # 2. 変換するファイルを決める（ドロップなしならバッチのフォルダから選ぶ）
    $paths = Get-DroppedPaths
    if ($paths.Count -eq 0) {
        $paths = Confirm-FilesInBatchFolder
        if ($paths.Count -eq 0) { return }
    }
    $files = Resolve-TargetFiles $paths
    if ($files.Count -eq 0) {
        Write-Host "変換できるファイルが見つかりませんでした。"
        return
    }

    # 3. 変換形式を選ぶ
    $presetName = Select-Preset $files.Count
    if (-not $presetName) { return }
    $preset = $Presets[$presetName]
    Write-Host ""
    Write-Host ("形式: {0} - {1}" -f $presetName, $preset.Desc)

    # 4. 1ファイルずつ変換する
    $workDir = Join-Path $env:TEMP ("vlcconv_" + [guid]::NewGuid().ToString("N").Substring(0, 8))
    New-Item -ItemType Directory -Path $workDir | Out-Null

    $ok = 0; $ng = 0
    try {
        for ($i = 0; $i -lt $files.Count; $i++) {
            Write-Host ""
            Write-Host ("[{0}/{1}] 変換中: {2}" -f ($i + 1), $files.Count, [IO.Path]::GetFileName($files[$i]))
            if (Convert-MediaFile $files[$i] $preset $vlc $workDir) { $ok++ } else { $ng++ }
        }
    } finally {
        Remove-Item -LiteralPath $workDir -Recurse -Force -ErrorAction SilentlyContinue
    }

    Write-Host ""
    Write-Host "完了: 成功 $ok 件 / 失敗 $ng 件"
}

Invoke-Main
