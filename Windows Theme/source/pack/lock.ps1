# Экран блокировки ANROX OS для текущего пользователя. lock.ps1 - поставить, lock.ps1 -Undo - вернуть прежний.
param([switch]$Undo, [string]$Picture, [string]$Root = "$env:LOCALAPPDATA\ANROX OS")
$ErrorActionPreference = 'Stop'
$log = "$Root\lock-before.json"; $saved = "$Root\lock-before.img"
$cdm = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
$off = 'RotatingLockScreenEnabled', 'RotatingLockScreenOverlayEnabled', 'SubscribedContent-338387Enabled'      # «Windows: интересное», советы и реклама

Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.System.UserProfile.LockScreen, Windows.System.UserProfile, ContentType = WindowsRuntime]
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$ext = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 }
function Wait-Op($op, $type) {
    if ($type) { $m = ($ext | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0].MakeGenericMethod($type) }
    else { $m = ($ext | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncAction' })[0] }
    $t = $m.Invoke($null, @($op)); if (-not $t.Wait(20000)) { throw 'Windows не ответила' }; if ($type) { $t.Result }
}
function Set-Lock($file) { Wait-Op ([Windows.System.UserProfile.LockScreen]::SetImageFileAsync((Wait-Op ([Windows.Storage.StorageFile]::GetFileFromPathAsync($file)) ([Windows.Storage.StorageFile])))) }

if ($Undo) {
    if (-not (Test-Path -LiteralPath $log)) { return }
    $b = Get-Content -LiteralPath $log -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($b.File -and (Test-Path -LiteralPath $b.File)) { Set-Lock $b.File } elseif (Test-Path -LiteralPath $saved) { Set-Lock $saved }
    foreach ($n in $off) { if ($null -eq $b.$n) { Remove-ItemProperty $cdm $n -ErrorAction SilentlyContinue } else { Set-ItemProperty $cdm $n ([int]$b.$n) } }
    Remove-Item -LiteralPath $log, $saved -ErrorAction SilentlyContinue; Write-Host 'Прежний экран блокировки возвращён.'; return
}

if (-not (Test-Path -LiteralPath $log)) {
    $b = @{ File = $null }; $k = Get-Item $cdm -ErrorAction SilentlyContinue
    foreach ($n in $off) { $b[$n] = if ($k) { $k.GetValue($n) } }
    try { $u = [Windows.System.UserProfile.LockScreen]::OriginalImageFile; if ($u -and $u.IsFile) { $b.File = $u.LocalPath } } catch { }
    try {       # копия самой картинки: исходный файл мог быть удалён
        $in = [System.IO.WindowsRuntimeStreamExtensions]::AsStreamForRead([Windows.System.UserProfile.LockScreen]::GetImageStream())
        $out = [IO.File]::Create($saved); $in.CopyTo($out); $out.Close(); $in.Close()
    } catch { if ($out) { $out.Close() }; Remove-Item -LiteralPath $saved -ErrorAction SilentlyContinue }
    $b | ConvertTo-Json | Set-Content -LiteralPath $log -Encoding UTF8
}
if (-not $Picture) {
    $v = Get-CimInstance Win32_VideoController | Where-Object CurrentHorizontalResolution | Select-Object -First 1
    $Picture = "$Root\wallpapers\lock-$($v.CurrentHorizontalResolution)x$($v.CurrentVerticalResolution).png"
    if (-not (Test-Path -LiteralPath $Picture)) { $Picture = "$Root\wallpapers\lock-3840x2160.png" }
}
if (-not (Test-Path $cdm)) { New-Item $cdm -Force | Out-Null }
foreach ($n in $off) { New-ItemProperty $cdm -Name $n -Value 0 -PropertyType DWord -Force | Out-Null }
Set-Lock $Picture
Write-Host "Экран блокировки: $(Split-Path $Picture -Leaf)"
