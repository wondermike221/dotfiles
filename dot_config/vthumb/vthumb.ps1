<#
.SYNOPSIS
  Inspect and change video thumbnails (cover art) for Yazi / Explorer.

.DESCRIPTION
  vthumb info  <file>                 container, streams, attached picture, tool checks
  vthumb cover <file>                 show embedded cover (no temp image file left behind)
  vthumb frame <file> [t1,t2,...]     brightness report at timestamps (find black frames);
                                      -Show opens each frame in mpv
  vthumb set   <file> <time>          set cover from a timestamp (-Out path | -Replace)
  vthumb pick  <file>                 open mpv, scrub, press q -> set cover (-Replace optional)

  Time: seconds (12.5) or [hh:]mm:ss(.ms). Default output: <name>.thumb.<ext> beside the
  original. -Replace overwrites the original (temp file + verify + swap; asks first
  unless -Force).
  MP4/M4V/MOV: attached_pic stream.  MKV/WebM: cover.jpg attachment
  (mkvpropedit on a copy if installed, otherwise ffmpeg remux).
#>
param(
    [Parameter(Position = 0)][string]$Command,
    [Parameter(Position = 1)][string]$Path,
    [Parameter(Position = 2)][string[]]$Time,
    [string]$Out,
    [switch]$Replace,
    [switch]$Force,
    [switch]$Show,
    [switch]$Pause     # wait for Enter at the end (used by Yazi's blocking shell)
)
$ErrorActionPreference = 'Stop'
$MovExt = '.mp4', '.m4v', '.mov'
$MkvExt = '.mkv', '.mka', '.webm'

function Fail($m) {
    Write-Host "vthumb: $m" -ForegroundColor Red
    if ($Pause) { Read-Host 'Press Enter' | Out-Null }
    exit 1
}
function Need($name, $hint) {
    if (-not (Get-Command $name -ErrorAction SilentlyContinue)) { Fail "'$name' not found on PATH. $hint" }
}
function Parse-Time([string]$t) {
    $t = $t.Trim()
    if ($t -match '^\d+(\.\d+)?$') { return [double]$t }
    if ($t -match '^(?:(\d+):)?(\d+):(\d+(?:\.\d+)?)$') {
        $h = if ($Matches[1]) { [double]$Matches[1] } else { 0 }
        return $h * 3600 + [double]$Matches[2] * 60 + [double]$Matches[3]
    }
    Fail "bad time '$t' (use seconds or [hh:]mm:ss)"
}
function Find-Mkvpropedit {
    # winget's MKVToolNix does not add itself to PATH.
    $c = Get-Command mkvpropedit -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    foreach ($d in $env:ProgramFiles, ${env:ProgramFiles(x86)}) {
        $f = Join-Path $d 'MKVToolNix\mkvpropedit.exe'
        if ($d -and (Test-Path $f)) { return $f }
    }
    $null
}
function Probe([string]$file) {
    $json = & ffprobe -v error -show_entries 'format=duration,format_name:stream=index,codec_name,codec_type,width,height:stream_disposition=attached_pic' -of json -- $file
    if ($LASTEXITCODE -ne 0) { Fail "ffprobe could not read '$file'" }
    $json | ConvertFrom-Json
}
function Resolve-Video {
    if (-not $Path) { Fail 'no file given. Usage: vthumb <info|cover|frame|set|pick> <file> ...' }
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { Fail "file not found: $Path" }
    (Resolve-Path -LiteralPath $Path).ProviderPath
}
function Kind([string]$file) {
    $e = [IO.Path]::GetExtension($file).ToLower()
    if ($e -in $MovExt) { 'mov' } elseif ($e -in $MkvExt) { 'mkv' } else { 'unsupported' }
}
function Pic-Streams($probe) { @($probe.streams | Where-Object { $_.disposition.attached_pic -eq 1 }) }
function Real-Video($probe) { @($probe.streams | Where-Object { $_.codec_type -eq 'video' -and $_.disposition.attached_pic -ne 1 }) }

function Do-Info($file) {
    Need ffprobe 'Install: winget install Gyan.FFmpeg'
    $p = Probe $file
    $pics = Pic-Streams $p
    Write-Host "File      : $file"
    Write-Host "Container : $($p.format.format_name)   ($(Kind $file))"
    Write-Host ('Duration  : {0:N1}s' -f [double]$p.format.duration)
    Write-Host 'Streams   :'
    foreach ($s in $p.streams) {
        $flag = if ($s.disposition.attached_pic -eq 1) { '  <-- attached_pic' } else { '' }
        $dim = if ($s.width) { "$($s.width)x$($s.height)" } else { '' }
        Write-Host ('  #{0} {1,-9} {2} {3}{4}' -f $s.index, $s.codec_type, $s.codec_name, $dim, $flag)
    }
    if ($pics.Count) { Write-Host "Cover     : yes (stream #$($pics[0].index)). Yazi will show it." -ForegroundColor Green }
    else { Write-Host 'Cover     : none. Yazi will use a keyframe ~5% in.' -ForegroundColor Yellow }
    Write-Host 'Tools     :'
    foreach ($t in 'ffmpeg', 'ffprobe', 'mpv', 'mkvpropedit', 'magick') {
        $c = if ($t -eq 'mkvpropedit') { Find-Mkvpropedit } else { Get-Command $t -ErrorAction SilentlyContinue }
        $note = switch ($t) { 'mkvpropedit' { 'optional, fast MKV edits' } 'magick' { 'optional, cover fallback viewer' } default { 'required' } }
        $state = if ($c) { 'ok' } else { 'MISSING' }
        Write-Host ('  {0,-12} {1}  ({2})' -f $t, $state, $note)
    }
    $yc = if ($env:YAZI_CONFIG_HOME) { $env:YAZI_CONFIG_HOME } else { Join-Path $env:APPDATA 'yazi\config' }
    $yt = Join-Path $yc 'yazi.toml'
    if (-not (Test-Path $yt)) { Write-Host "Yazi      : no yazi.toml at $yc (defaults in use; built-in video previewer ok)" }
    elseif ((Get-Content $yt -Raw) -match 'run\s*=\s*"video"') { Write-Host "Yazi      : video previewer configured ($yt)" }
    else { Write-Host "Yazi      : yazi.toml has no video previewer entry; thumbnails may not show ($yt)" -ForegroundColor Yellow }
}

function Do-Cover($file) {
    Need ffmpeg 'Install: winget install Gyan.FFmpeg'
    Need ffprobe 'Install: winget install Gyan.FFmpeg'
    $pics = Pic-Streams (Probe $file)
    if (-not $pics.Count) { Fail 'no attached picture in this file (nothing to show). Yazi falls back to a frame ~5% in; try: vthumb frame' }
    $idx = $pics[0].index
    if (Get-Command mpv -ErrorAction SilentlyContinue) { $viewer = 'mpv --force-window=yes --keep-open=yes --title=vthumb-cover -' }
    elseif (Get-Command magick -ErrorAction SilentlyContinue) { $viewer = 'magick display png:-' }
    else { Fail 'need mpv or ImageMagick (magick) to display the cover' }
    # cmd pipes raw bytes regardless of PowerShell version; nothing is written to disk.
    cmd /c "ffmpeg -v error -i `"$file`" -map 0:$idx -frames:v 1 -f image2pipe -vcodec png - | $viewer"
}

function Do-Frame($file, $times) {
    Need ffmpeg 'Install: winget install Gyan.FFmpeg'
    Need ffprobe 'Install: winget install Gyan.FFmpeg'
    $p = Probe $file
    $dur = [double]$p.format.duration
    if ($times) {
        $list = @($times | ForEach-Object { $_ -split ',' } | Where-Object { $_ } |
                ForEach-Object { [pscustomobject]@{ Label = $_; Sec = (Parse-Time $_) } })
    }
    else {
        $list = @(0, 1, 5, 10, 25, 50, 75, 95 | ForEach-Object {
                [pscustomobject]@{ Label = "$_%"; Sec = [math]::Floor($dur * $_ / 100) } })
        $list[0].Label = 'first'
        $list[2].Label = '5% (Yazi)'
    }
    Write-Host ('{0,-12} {1,9}  {2,6}  {3}' -f 'where', 'seconds', 'YAVG', 'verdict (0-255 luma)')
    foreach ($e in $list) {
        $log = & ffmpeg -hide_banner -v info -ss $e.Sec -i $file -frames:v 1 -an -vf 'signalstats,metadata=print:key=lavfi.signalstats.YAVG' -f null - 2>&1 | Out-String
        $avg = if ($log -match 'YAVG=([\d.]+)') { [double]$Matches[1] } else { $null }
        $v = if ($null -eq $avg) { 'no frame decoded' } elseif ($avg -lt 20) { 'BLACK' } elseif ($avg -lt 45) { 'very dark' } else { 'ok' }
        $avgText = if ($null -ne $avg) { '{0:N1}' -f $avg } else { '-' }
        Write-Host ('{0,-12} {1,9:N2}  {2,6}  {3}' -f $e.Label, $e.Sec, $avgText, $v)
        if ($Show) {
            $tmp = Join-Path $env:TEMP ('vthumb-{0}.png' -f [guid]::NewGuid().ToString('N'))
            & ffmpeg -v error -y -ss $e.Sec -i $file -frames:v 1 $tmp
            if (Test-Path $tmp) { & mpv --force-window=yes --keep-open=yes --title="vthumb $($e.Label)" $tmp; Remove-Item $tmp -Force }
        }
    }
}

function Do-Set($file, [double]$sec) {
    Need ffmpeg 'Install: winget install Gyan.FFmpeg'
    Need ffprobe 'Install: winget install Gyan.FFmpeg'
    $kind = Kind $file
    if ($kind -eq 'unsupported') { Fail "unsupported container '$([IO.Path]::GetExtension($file))'. Supported: $(($MovExt + $MkvExt) -join ' ')" }
    $p = Probe $file
    $dur = [double]$p.format.duration
    if ($sec -lt 0 -or $sec -gt $dur) { Fail ('time {0:N2}s outside video (0..{1:N2}s)' -f $sec, $dur) }
    $nv = (Real-Video $p).Count
    if (-not $nv) { Fail 'file has no video stream' }

    $dir = Split-Path $file -Parent
    $ext = [IO.Path]::GetExtension($file)
    $base = [IO.Path]::GetFileNameWithoutExtension($file)
    if ($Replace -and $Out) { Fail 'use either -Replace or -Out, not both' }
    $final = if ($Out) { $Out } elseif ($Replace) { $file } else { Join-Path $dir "$base.thumb$ext" }
    if (-not $Replace -and (Test-Path -LiteralPath $final)) { Fail "output exists: $final (pick -Out or delete it)" }
    if ($Replace -and -not $Force) {
        $a = Read-Host "Replace ORIGINAL '$file'? [y/N]"
        if ($a -notmatch '^[yY]') { Fail 'cancelled' }
    }

    $stamp = [guid]::NewGuid().ToString('N').Substring(0, 8)
    $jpgDir = Join-Path $env:TEMP "vthumb-$stamp"
    New-Item -ItemType Directory -Path $jpgDir | Out-Null
    $jpg = Join-Path $jpgDir 'cover.jpg'          # Matroska wants the attachment named cover.jpg
    $tmpOut = Join-Path $dir ".vthumb-$stamp$ext"
    try {
        & ffmpeg -v error -y -ss $sec -i $file -frames:v 1 -q:v 2 $jpg
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path $jpg)) { Fail 'ffmpeg could not extract a frame at that time' }

        $mkvedit = Find-Mkvpropedit
        if ($kind -eq 'mkv' -and $mkvedit) {
            Copy-Item -LiteralPath $file -Destination $tmpOut
            $mk = @($tmpOut)
            if ((Pic-Streams $p).Count -gt 0) { $mk += '--delete-attachment', 'name:cover.jpg' }
            $mk += '--attachment-name', 'cover.jpg', '--attachment-mime-type', 'image/jpeg', '--add-attachment', $jpg
            & $mkvedit @mk | Out-Null
            if ($LASTEXITCODE -gt 1) { Fail 'mkvpropedit failed; original untouched' }
        }
        else {
            if ($kind -eq 'mkv') { Write-Host 'mkvpropedit not found; remuxing with ffmpeg (slower). Install: winget install MoritzBunkus.MKVToolNix' -ForegroundColor Yellow }
            $ff = @('-v', 'error', '-y', '-i', $file, '-i', $jpg, '-map', '0')
            foreach ($old in (Pic-Streams $p)) { $ff += '-map', "-0:$($old.index)" }   # drop old cover(s)
            if ($kind -eq 'mkv') {
                # Matroska: cover is an attachment named cover.jpg (muxer ignores the attached_pic flag).
                $na = @($p.streams | Where-Object { $_.codec_type -eq 'attachment' }).Count   # keep font etc. metadata intact
                $ff += '-c', 'copy', '-map_metadata', '0', '-attach', $jpg, "-metadata:s:t:$na", 'mimetype=image/jpeg', "-metadata:s:t:$na", 'filename=cover.jpg'
            }
            else {
                $ff += '-map', '1', '-c', 'copy', '-map_metadata', '0', "-disposition:v:$nv", 'attached_pic'
            }
            $ff += $tmpOut
            & ffmpeg @ff
            if ($LASTEXITCODE -ne 0) { Fail 'ffmpeg remux failed; original untouched' }
        }

        # verify before touching anything
        $q = Probe $tmpOut
        if ((Pic-Streams $q).Count -lt 1) { Fail 'verification failed: result has no attached picture; original untouched' }
        if ([math]::Abs([double]$q.format.duration - $dur) -gt 1) { Fail 'verification failed: duration changed; original untouched' }

        Move-Item -LiteralPath $tmpOut -Destination $final -Force
        Write-Host ('Cover set from {0:N2}s -> {1}' -f $sec, $final) -ForegroundColor Green
    }
    finally {
        if (Test-Path -LiteralPath $tmpOut) { Remove-Item -LiteralPath $tmpOut -Force }
        Remove-Item -LiteralPath $jpgDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function Do-Pick($file) {
    Need mpv 'Install: winget install mpv'
    $lua = Join-Path $PSScriptRoot 'pick.lua'
    if (-not (Test-Path $lua)) { Fail "missing $lua" }
    $res = Join-Path $env:TEMP ('vthumb-pick-{0}.txt' -f [guid]::NewGuid().ToString('N'))
    try {
        & mpv "--script=$lua" "--script-opts=vthumb-out=$res" --pause --keep-open=yes --hr-seek=yes --no-resume-playback --save-position-on-quit=no '--title=vthumb: scrub, q = pick, Q = cancel' -- $file
        if (-not (Test-Path $res)) { Fail 'cancelled (no timestamp captured)' }
        $sec = [double](Get-Content $res -Raw).Trim()
    }
    finally { Remove-Item $res -Force -ErrorAction SilentlyContinue }
    Write-Host ('Picked {0:N3}s' -f $sec)
    Do-Set $file $sec
}

switch ($Command) {
    'info' { Do-Info (Resolve-Video) }
    'cover' { Do-Cover (Resolve-Video) }
    'frame' { Do-Frame (Resolve-Video) $Time }
    'set' { if (-not $Time) { Fail 'usage: vthumb set <file> <time>' }; Do-Set (Resolve-Video) (Parse-Time $Time[0]) }
    'pick' { Do-Pick (Resolve-Video) }
    default {
        if ($Command) { Write-Host "vthumb: unknown command '$Command'" -ForegroundColor Red }
        Get-Help $PSCommandPath | Out-String | Write-Host
        if ($Command) { exit 1 }
    }
}
if ($Pause) { Read-Host 'Press Enter' | Out-Null }
