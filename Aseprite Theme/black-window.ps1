# Тема АнКо для Aseprite: красный значок программы и чёрный заголовок окна.
# Меняет Aseprite.exe на вашем компьютере, рядом остаётся копия Aseprite.original.exe. -Undo возвращает как было.
param([string]$Path, [switch]$Undo)
$ErrorActionPreference = 'Stop'
$reg = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
$old = 'AppsUseLightTheme'; $own = 'AnroxUseDarkTheme'      # одинаковая длина: так имя можно заменить прямо в программе
$latin = [Text.Encoding]::GetEncoding(28591)

if ($Path -and (Test-Path -LiteralPath $Path -PathType Container)) { $Path = Join-Path $Path 'Aseprite.exe' }
if (-not $Path) {
    $steam = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
    $Path = @("$steam\steamapps\common\Aseprite\Aseprite.exe", "$env:ProgramFiles\Aseprite\Aseprite.exe", "${env:ProgramFiles(x86)}\Aseprite\Aseprite.exe") | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
}
if (-not $Path) {
    Add-Type -AssemblyName System.Windows.Forms
    $d = New-Object Windows.Forms.OpenFileDialog -Property @{ Title = 'Где лежит Aseprite.exe?'; Filter = 'Aseprite.exe|Aseprite.exe' }
    if ($d.ShowDialog() -ne 'OK') { Write-Host 'Программа не выбрана, ничего не изменено.'; exit 1 }
    $Path = $d.FileName
}
if (-not (Test-Path -LiteralPath $Path)) { Write-Host "Не найдено: $Path"; exit 1 }
$Path = (Resolve-Path -LiteralPath $Path).ProviderPath; $dir = Split-Path $Path; $backup = Join-Path $dir 'Aseprite.original.exe'; $icon = Join-Path $dir 'aseprite-anrox.ico'
if (Get-Process Aseprite -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $Path }) { Write-Host 'Закройте Aseprite и запустите ещё раз.'; exit 1 }

# В Program Files без прав администратора писать нельзя
try { $probe = Join-Path $dir 'anrox-test.tmp'; [IO.File]::WriteAllText($probe, ''); [IO.File]::Delete($probe) }
catch {
    if (([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw }
    $a = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Path `"$Path`""; if ($Undo) { $a += ' -Undo' }
    try { $p = Start-Process powershell $a -Verb RunAs -Wait -PassThru } catch { Write-Host 'Без прав администратора в эту папку не записать.'; exit 1 }
    if ($p.ExitCode) { Write-Host 'Не получилось, программа не изменена.'; exit 1 }
    # значение нужно тому, кто запустил скрипт, а не администратору
    if ($Undo) { Remove-ItemProperty $reg $own -ErrorAction SilentlyContinue } else { New-ItemProperty $reg -Name $own -Value 0 -PropertyType DWord -Force | Out-Null }
    Write-Host 'Готово.'; exit 0
}

function Update-Icons { Add-Type 'using System;using System.Runtime.InteropServices;public class AnroxNotify{[DllImport("shell32.dll")]public static extern void SHChangeNotify(int e,uint f,IntPtr a,IntPtr b);}'; [AnroxNotify]::SHChangeNotify(0x08000000, 0, [IntPtr]::Zero, [IntPtr]::Zero) }

if ($Undo) {
    if (-not (Test-Path -LiteralPath $backup)) { Write-Host 'Копии Aseprite.original.exe нет, возвращать нечего.'; exit 1 }
    Copy-Item -LiteralPath $backup $Path -Force; Remove-Item -LiteralPath $backup; Remove-Item -LiteralPath $icon -ErrorAction SilentlyContinue
    Remove-ItemProperty $reg $own -ErrorAction SilentlyContinue
    Update-Icons; Write-Host 'Прежний Aseprite возвращён.'; exit 0
}

$exe = [IO.File]::ReadAllBytes($Path); $text = $latin.GetString($exe); $changed = @()
function Find-One($what) { $i = $text.IndexOf($what, [StringComparison]::Ordinal); if ($i -ge 0 -and $text.IndexOf($what, $i + 1, [StringComparison]::Ordinal) -ge 0) { return -2 }; $i }

# 1. Значок. Образец берётся из самой программы (data\icons\ase.ico), меняются только цвета в палитре.
$colors = @{ 'ffffff' = 0x0d, 0x02, 0x02; '655561' = 0xff, 0x3b, 0x3b; '7d929e' = 0x9e, 0x00, 0x00 }
$icoFile = Join-Path $dir 'data\icons\ase.ico'; $icons = 0; $ready = 0; $total = 0
if (Test-Path -LiteralPath $icoFile) {
    $ico = [IO.File]::ReadAllBytes($icoFile); $total = [BitConverter]::ToUInt16($ico, 4)
    for ($n = 0; $n -lt $total; $n++) {
        $size = [BitConverter]::ToInt32($ico, 14 + 16 * $n); $off = [BitConverter]::ToInt32($ico, 18 + 16 * $n)
        $new = New-Object byte[] $size; [Array]::Copy($ico, $off, $new, 0, $size); $was = $latin.GetString($new); $hits = 0
        for ($k = 40; $k -lt 104; $k += 4) {
            $c = $colors[('{0:x2}{1:x2}{2:x2}' -f $new[$k + 2], $new[$k + 1], $new[$k])]
            if ($c) { $new[$k] = $c[2]; $new[$k + 1] = $c[1]; $new[$k + 2] = $c[0]; $hits++ }
        }
        if ($hits -lt 3) { continue }
        [Array]::Copy($new, 0, $ico, $off, $size)
        $at = Find-One $was
        if ($at -ge 0) { [Array]::Copy($new, 0, $exe, $at, $size); $icons++ } elseif ((Find-One $latin.GetString($new)) -ge 0) { $ready++ }
    }
}
if ($icons -and $icons + $ready -eq $total) { $changed += 'красный значок' }
elseif ($total -and $ready -eq $total) { Write-Host 'Значок уже красный.' }
else { Write-Host 'Значок не тронут: в этой версии Aseprite он устроен иначе.'; $exe = [IO.File]::ReadAllBytes($Path) }

# Тот же значок отдельным файлом: для ярлыков
if ($total -and $icons + $ready -eq $total) { [IO.File]::WriteAllBytes($icon, $ico) }

# 2. Чёрный заголовок. Aseprite смотрит на общий тёмный режим Windows; пусть смотрит на своё значение, тогда другие программы не меняются.
$at = Find-One $old
if ($at -ge 0) { [Array]::Copy($latin.GetBytes($own), 0, $exe, $at, $own.Length); $changed += 'чёрный заголовок окна' }
elseif ((Find-One $own) -ge 0) { Write-Host 'Заголовок уже чёрный.' }
else { Write-Host 'Заголовок не тронут: в этой версии Aseprite он устроен иначе.' }
if ($at -ge 0 -or (Find-One $own) -ge 0) { New-ItemProperty $reg -Name $own -Value 0 -PropertyType DWord -Force | Out-Null }
if (-not $changed) { Write-Host 'Менять нечего.'; exit 0 }

# 3. Цифровая подпись после любой правки недействительна, поэтому она снимается, а не остаётся сломанной
$pe = [BitConverter]::ToInt32($exe, 60); $entry = $pe + 24 + 32 + $(if ([BitConverter]::ToUInt16($exe, $pe + 24) -eq 0x20b) { 112 } else { 96 })
$sig = [BitConverter]::ToInt32($exe, $entry); $len = [BitConverter]::ToInt32($exe, $entry + 4)
if ($sig -gt 0 -and $sig + $len -eq $exe.Length) { [Array]::Clear($exe, $entry, 8); [Array]::Resize([ref]$exe, $sig) }

# копия нужна от нетронутой программы: после обновления Aseprite она делается заново
if ($sig -gt 0 -or -not (Test-Path -LiteralPath $backup)) { Copy-Item -LiteralPath $Path $backup -Force }
$tmp = "$Path.new"; [IO.File]::WriteAllBytes($tmp, $exe); Move-Item -LiteralPath $tmp $Path -Force
Update-Icons
Write-Host "Готово: $($changed -join ', '). Прежняя программа лежит рядом: Aseprite.original.exe"
exit 0
