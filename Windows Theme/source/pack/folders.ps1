# Общие значки: папка, программа, неизвестный файл, стрелка ярлыка, ярлыки встроенных программ в общем меню Пуск. Windows хранит их для всего компьютера, поэтому нужны права администратора.
param([switch]$Undo)
$me = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if (-not $me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $a = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSCommandPath`""; if ($Undo) { $a += ' -Undo' }
    try { $p = Start-Process powershell $a -Verb RunAs -Wait -PassThru; if ($p.ExitCode) { Write-Host "Ошибка: код $($p.ExitCode)" } else { Write-Host 'Готово. Новые папки появятся после выхода из Windows и входа.' } }
    catch { Write-Host 'Без прав администратора обычная папка остаётся прежней.' }
    return
}
$ErrorActionPreference = 'Stop'; trap { exit 1 }
$logon = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; $blur = 'DisableAcrylicBackgroundOnLogon'      # 1 = чёткий фон на вводе пароля, без размытия
$key = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons'; $dir = "$env:ProgramData\ANROX OS"; $log = "$dir\before.json"
$map = [ordered]@{ '0' = 'type-unknown'; '2' = 'program'; '3' = 'folder'; '4' = 'folder-open' }
. "$PSScriptRoot\names.ps1"
foreach ($i in 1..53) { $f = $drawn["shell32-$($i + 1)"]; if ($f -and $i -ne 28 -and -not $map.Contains("$i")) { $map["$i"] = $f } }     # 28 - накладка «общий доступ», она закрыла бы весь значок
if ($Undo) {
    if (-not (Test-Path $log)) { exit 0 }
    $b = Get-Content $log -Raw | ConvertFrom-Json
    foreach ($n in $map.Keys) { if ($b.Values.$n) { Set-ItemProperty $key $n $b.Values.$n } else { Remove-ItemProperty $key $n -ErrorAction SilentlyContinue } }
    if (-not $b.KeyExisted -and -not (Get-Item $key).ValueCount) { Remove-Item $key }
    if (Test-Path "$dir\links.json") { foreach ($l in @(Get-Content "$dir\links.json" -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ })) { try { [IO.File]::WriteAllBytes($l.File, [Convert]::FromBase64String($l.Data)) } catch { } } }
    if (Test-Path "$dir\logon.json") { $v = (Get-Content "$dir\logon.json" -Raw | ConvertFrom-Json).Value; if ($null -eq $v) { Remove-ItemProperty $logon $blur -ErrorAction SilentlyContinue } else { Set-ItemProperty $logon $blur $v } }
    Remove-Item $dir -Recurse -Force; exit 0
}
New-Item -ItemType Directory -Force $dir | Out-Null
if (-not (Test-Path $log)) {
    $v = @{}; $had = Test-Path $key; if ($had) { foreach ($n in $map.Keys) { $v[$n] = (Get-Item $key).GetValue($n) } }
    @{ KeyExisted = $had; Values = $v } | ConvertTo-Json | Set-Content $log
}
if (-not (Test-Path $key)) { New-Item $key | Out-Null }
if (-not (Test-Path "$dir\logon.json")) { @{ Value = (Get-ItemProperty $logon -ErrorAction SilentlyContinue).$blur } | ConvertTo-Json | Set-Content "$dir\logon.json" }
if (-not (Test-Path $logon)) { New-Item $logon -Force | Out-Null }
New-ItemProperty $logon -Name $blur -Value 1 -PropertyType DWord -Force | Out-Null
function Copy-Icon($f) { if ($f -notlike '*.ico') { $f = "system\$f.ico" }; Copy-Item -LiteralPath "$PSScriptRoot\icons\$f" $dir -Force; "$dir\$(Split-Path $f -Leaf)" }
foreach ($n in $map.Keys) { Set-ItemProperty $key $n (Copy-Icon $map[$n]) }
$links = @(Get-SystemLinks "$env:ProgramData\Microsoft\Windows\Start Menu", "$env:PUBLIC\Desktop")
if (-not (Test-Path "$dir\links.json")) {
    ConvertTo-Json @($links | ForEach-Object { @{ File = $_.File; Data = [Convert]::ToBase64String([IO.File]::ReadAllBytes($_.File)) } }) | Set-Content "$dir\links.json" -Encoding UTF8 }
foreach ($l in $links) { $f = Copy-Icon $l.Icon; try { Set-LinkIcon $l.File $f } catch { Write-Host "ярлык защищён Windows, пропущен: $($l.File)" } }
exit 0
