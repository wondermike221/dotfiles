# revsearch.ps1 - reverse image search for a local file.
#
#   revsearch.ps1 <engine> <image-path> [-NoAuto]
#   revsearch.ps1 list
#
# Engines: tineye and google are built in. Others come from a local file (see below).
#
# Auto mode (default, for engines marked Auto): writes a small temp HTML page that holds
# the image and POSTs it to the engine's upload form, then opens that page in the default
# browser. No manual upload.
# Fallback (engine has no upload form, file too big, or -NoAuto): opens the engine's home
# page and puts the IMAGE on the clipboard, so Ctrl+V on the page works.
# Run with `pwsh -STA` (the clipboard needs a single-threaded apartment).
#
# To change what works: edit the $Engines table below (Auto = $false turns auto off).

param(
    [Parameter(Position = 0)][string]$Engine = 'tineye',
    [Parameter(Position = 1)][string]$Path,
    [switch]$NoAuto
)

$ErrorActionPreference = 'Stop'
$MaxAutoBytes = 15MB

# Built-in engines. Menu = the key shown in the Yazi menu.
$Engines = [ordered]@{
    tineye = @{ Name = 'TinEye';      Menu = 't'; Home = 'https://tineye.com';      Auto = $false }  # site has no plain upload form (POST gives 405, bot check)
    google = @{ Name = 'Google Lens'; Menu = 'g'; Home = 'https://lens.google.com'; Auto = $true; Action = 'https://lens.google.com/v3/upload'; Field = 'encoded_image' }
}

# More engines live in a LOCAL file that is not in the dotfiles repo:
#   ~/.config/revsearch/engines.local.psd1
# It is a PowerShell data file holding one hashtable. Each key is an engine id.
# An id that matches a built-in engine replaces it. Format (example.com is a placeholder):
#   @{
#       example = @{
#           Name   = 'Example'                    # label in the menu
#           Menu   = 'e'                          # menu key
#           Home   = 'https://example.com'        # page to open in fallback mode
#           Auto   = $true                        # $false = always use open + clipboard
#           Action = 'https://example.com/upload' # upload form URL (Auto only)
#           Field  = 'file'                       # file field name (Auto only)
#       }
#   }
$localFile = Join-Path $HOME '.config/revsearch/engines.local.psd1'
if (Test-Path -LiteralPath $localFile) {
    try {
        $extra = Import-PowerShellDataFile -LiteralPath $localFile
        foreach ($k in $extra.Keys) { $Engines[$k.ToLower()] = $extra[$k] }
    }
    catch {
        Write-Output "revsearch: could not read $localFile ($($_.Exception.Message))"
    }
}

$Mime = @{
    '.jpg' = 'image/jpeg'; '.jpeg' = 'image/jpeg'; '.jfif' = 'image/jpeg'; '.png' = 'image/png'
    '.gif' = 'image/gif'; '.bmp' = 'image/bmp'; '.webp' = 'image/webp'; '.avif' = 'image/avif'
    '.tif' = 'image/tiff'; '.tiff' = 'image/tiff'; '.heic' = 'image/heic'
}
# System.Drawing can load these for the clipboard. Others go through ffmpeg -> png.
$ClipNative = '.jpg', '.jpeg', '.jfif', '.png', '.gif', '.bmp', '.tif', '.tiff'

if ($Engine -eq 'list') {
    foreach ($k in $Engines.Keys) {
        $e = $Engines[$k]
        '{0,-9} {1,-12} {2}' -f $k, $e.Name, $(if ($e.Auto) { 'auto-upload' } else { 'open + clipboard' })
    }
    exit 0
}
if ($Engine -eq 'menu-list') {   # for the Yazi plugin: menu-key|id|label
    foreach ($k in $Engines.Keys) {
        $e = $Engines[$k]
        if ($e.Menu) { '{0}|{1}|{2}' -f $e.Menu, $k, $e.Name }
    }
    exit 0
}

$key = $Engine.ToLower()
if (-not $Engines.Contains($key)) {
    Write-Output "revsearch: unknown engine '$Engine'. Try: $($Engines.Keys -join ', ')"
    exit 1
}
$eng = $Engines[$key]

if (-not $Path -or -not (Test-Path -LiteralPath $Path -PathType Leaf)) {
    Write-Output "revsearch: file not found: $Path"
    exit 1
}
$Path = (Resolve-Path -LiteralPath $Path).ProviderPath
$ext = [IO.Path]::GetExtension($Path).ToLower()
if (-not $Mime.ContainsKey($ext)) {
    Write-Output "revsearch: '$ext' is not an image type I know (jpg png gif bmp webp avif tif heic)."
    exit 1
}

# Clean up old temp pages (they hold a copy of the image).
Get-ChildItem -Path $env:TEMP -Filter 'revsearch-*.html' -ErrorAction SilentlyContinue |
    Where-Object { $_.LastWriteTime -lt (Get-Date).AddHours(-1) } |
    Remove-Item -Force -ErrorAction SilentlyContinue

function Copy-ImageToClipboard([string]$file) {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $src = $file
    $tmp = $null
    if ($ClipNative -notcontains [IO.Path]::GetExtension($file).ToLower()) {
        $tmp = Join-Path $env:TEMP ("revsearch-clip-{0}.png" -f [guid]::NewGuid().ToString('N'))
        & ffmpeg -loglevel error -y -i $file -frames:v 1 $tmp 2>$null
        if (-not (Test-Path $tmp)) { throw 'ffmpeg could not convert the image.' }
        $src = $tmp
    }
    try {
        $img = [System.Drawing.Image]::FromFile($src)
        try {
            # Plain SetImage puts a 32-bit no-alpha bitmap on the clipboard. Browsers misread it
            # (vertical purple stripes). Give them a PNG stream plus a 24-bit bitmap instead.
            $bmp = New-Object System.Drawing.Bitmap($img.Width, $img.Height, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
            $g = [System.Drawing.Graphics]::FromImage($bmp)
            $g.Clear([System.Drawing.Color]::White)   # flatten transparency onto white
            $g.DrawImage($img, 0, 0, $img.Width, $img.Height)
            $g.Dispose()
            $ms = New-Object System.IO.MemoryStream
            $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
            $data = New-Object System.Windows.Forms.DataObject
            $data.SetData('PNG', $ms)
            $data.SetImage($bmp)
            [System.Windows.Forms.Clipboard]::SetDataObject($data, $true)
        }
        finally { $img.Dispose() }
    }
    finally {
        if ($tmp) { Remove-Item $tmp -Force -ErrorAction SilentlyContinue }
    }
}

$size = (Get-Item -LiteralPath $Path).Length
$useAuto = $eng.Auto -and -not $NoAuto -and $size -le $MaxAutoBytes

if ($useAuto) {
    $b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($Path))
    $action = $eng.Action -replace '&', '&amp;'
    $html = @"
<!doctype html>
<meta charset="utf-8">
<title>Uploading to $($eng.Name)</title>
<body style="font:16px system-ui,sans-serif;padding:2em">
<p>Uploading the image to <b>$($eng.Name)</b>...</p>
<form id="f" method="post" enctype="multipart/form-data" action="$action"><input type="file" name="$($eng.Field)" id="i"></form>
<script>
var b = atob("$b64"), u = new Uint8Array(b.length);
for (var k = 0; k < b.length; k++) u[k] = b.charCodeAt(k);
var d = new DataTransfer();
d.items.add(new File([u], "image$ext", { type: "$($Mime[$ext])" }));
document.getElementById("i").files = d.files;
document.getElementById("f").submit();
</script>
"@
    $page = Join-Path $env:TEMP ("revsearch-{0}.html" -f [guid]::NewGuid().ToString('N'))
    [IO.File]::WriteAllText($page, $html, (New-Object Text.UTF8Encoding($false)))
    Start-Process $page
    Write-Output "$($eng.Name): uploading '$([IO.Path]::GetFileName($Path))' in your browser."
    exit 0
}

# Fallback: open the site, image on the clipboard.
$why = if (-not $eng.Auto) { 'no upload form' } elseif ($NoAuto) { 'auto off' } else { 'file over 15 MB' }
Start-Process $eng.Home
try {
    Copy-ImageToClipboard $Path
    Write-Output "$($eng.Name): opened ($why). Image is on the clipboard: Ctrl+V on the page."
}
catch {
    Set-Clipboard -Value $Path
    Write-Output "$($eng.Name): opened ($why). Image copy failed ($($_.Exception.Message)); the file PATH is on the clipboard."
}
