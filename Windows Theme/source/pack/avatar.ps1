# Ставит avatar.png, лежащий рядом с avatar.cmd, аватаркой пользователя Windows. -Picture файл.png - другая картинка, -Undo - вернуть прежнюю.
param([string]$Picture, [switch]$Undo, [string]$Sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$key = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AccountPicture\Users\$Sid"
$dir = "$env:PUBLIC\AccountPictures\$Sid"; $log = "$dir\anrox-before.json"
$sizes = 32, 40, 48, 64, 96, 192, 208, 240, 424, 448, 1080

if (-not $Undo) {
    if (-not $Picture) { $Picture = Join-Path (Split-Path $PSScriptRoot) 'avatar.png' }
    if (-not (Test-Path -LiteralPath $Picture -PathType Leaf)) { Write-Host "Не найдено: $Picture"; exit 1 }
    $Picture = (Resolve-Path -LiteralPath $Picture).ProviderPath
    try { $src = New-Object Drawing.Bitmap $Picture } catch { Write-Host 'Это не картинка или файл повреждён.'; exit 1 }
}

# Windows хранит аватарки в общей части реестра, поэтому нужны права администратора
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $a = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSCommandPath`" -Sid $Sid"; if ($Undo) { $a += ' -Undo' } else { $a += " -Picture `"$Picture`""; $src.Dispose() }
    try { $p = Start-Process powershell $a -Verb RunAs -Wait -PassThru } catch { Write-Host 'Без прав администратора аватарку не поменять.'; exit 1 }
    if ($p.ExitCode) { Write-Host "Не получилось: код $($p.ExitCode)"; exit 1 }
    Write-Host 'Готово. Если видна старая аватарка, выйдите из Windows и войдите снова.'; exit 0
}
trap { Write-Host $_; exit 2 }

if ($Undo) {
    if (-not (Test-Path -LiteralPath $log)) { Write-Host 'Прежняя аватарка не сохранена, возвращать нечего.'; exit 0 }
    $b = Get-Content -LiteralPath $log -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($s in $sizes) { $n = "Image$s"; if ($b.$n) { Set-ItemProperty $key $n $b.$n } else { Remove-ItemProperty $key $n -ErrorAction SilentlyContinue } }
    Remove-Item "$dir\anrox-*" -Force; Write-Host 'Прежняя аватарка возвращена.'; exit 0
}

if (-not (Test-Path $key)) { New-Item $key -Force | Out-Null }
New-Item -ItemType Directory -Force $dir | Out-Null
if (-not (Test-Path -LiteralPath $log)) {
    $b = @{}; $k = Get-Item $key; foreach ($s in $sizes) { $b["Image$s"] = $k.GetValue("Image$s") }
    $b | ConvertTo-Json | Set-Content -LiteralPath $log -Encoding UTF8
}
# Из середины вырезается квадрат. Маленькие пиксельные картинки увеличиваются без размытия.
$side = [Math]::Min($src.Width, $src.Height); $from = New-Object Drawing.Rectangle ([int](($src.Width - $side) / 2)), ([int](($src.Height - $side) / 2)), $side, $side
$tag = [Guid]::NewGuid().ToString('N').Substring(0, 8)       # новое имя, иначе Windows покажет старую картинку из памяти
foreach ($s in $sizes) {
    $img = New-Object Drawing.Bitmap $s, $s; $g = [Drawing.Graphics]::FromImage($img); $g.Clear([Drawing.Color]::FromArgb(5, 0, 0)); $g.PixelOffsetMode = 'Half'
    $g.InterpolationMode = if ($side -le 128 -and $s -ge $side) { 'NearestNeighbor' } else { 'HighQualityBicubic' }
    $w = New-Object Drawing.Imaging.ImageAttributes; $w.SetWrapMode('TileFlipXY')
    $g.DrawImage($src, (New-Object Drawing.Rectangle 0, 0, $s, $s), $from.X, $from.Y, $side, $side, 'Pixel', $w); $g.Dispose()
    $img.Save("$dir\anrox-$tag-$s.png", [Drawing.Imaging.ImageFormat]::Png); $img.Dispose()
    Set-ItemProperty $key "Image$s" "$dir\anrox-$tag-$s.png"
}
$src.Dispose()
Get-ChildItem "$dir\anrox-*.png" | Where-Object { $_.Name -notlike "anrox-$tag-*" } | Remove-Item -Force -ErrorAction SilentlyContinue
Write-Host 'Готово. Если видна старая аватарка, выйдите из Windows и войдите снова.'
exit 0
