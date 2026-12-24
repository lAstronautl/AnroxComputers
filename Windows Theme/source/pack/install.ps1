# ANROX OS для Windows 10/11. Всё ставится только для текущего пользователя, права администратора не нужны.
param([switch]$NoApply, [switch]$NoFolders, [string]$Root = "$env:LOCALAPPDATA\ANROX OS", [string]$Themes = "$env:LOCALAPPDATA\Microsoft\Windows\Themes")
$ErrorActionPreference = 'Stop'
$src = Split-Path -Parent $MyInvocation.MyCommand.Path
$cv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion'

function Get-Reg($path, $name) { try { (Get-Item -LiteralPath $path -ErrorAction Stop).GetValue($name, $null, 'DoNotExpandEnvironmentNames') } catch { $null } }
function Write-Theme($file, $lines) { [IO.File]::WriteAllLines($file, [string[]]$lines, [Text.Encoding]::Unicode) }

$cursorNames = 'Arrow', 'Help', 'AppStarting', 'Wait', 'NWPen', 'No', 'SizeNS', 'SizeWE', 'Crosshair', 'IBeam', 'SizeNWSE', 'SizeNESW', 'SizeAll', 'UpArrow', 'Hand'
$desktopIcons = [ordered]@{ '{20D04FE0-3AEA-1069-A2D8-08002B30309D}' = 'computer'; '{59031A47-3F72-44A7-89C5-5595FE6B30EE}' = 'home'; '{F02C1A0D-BE21-4350-88B0-7367FC96EF3C}' = 'network' }
$bin = '{645FF040-5081-101B-9F08-00AA002F954E}'
$iconDefault = @{ computer = -109; home = -123; network = -25 }

New-Item -ItemType Directory -Force $Root, $Themes | Out-Null

# 1. Снимок нынешнего вида. Делается один раз, чтобы повторная установка его не затёрла.
$backup = "$Themes\Before ANROX OS.theme"
if (-not (Test-Path -LiteralPath $backup)) {
    $dwm = 'HKCU:\Software\Microsoft\Windows\DWM'; $p = "$cv\Themes\Personalize"
    $t = @('[Theme]', 'DisplayName=До ANROX OS', 'SetLogonBackground=0', '')
    foreach ($id in $desktopIcons.Keys) {
        $v = Get-Reg "$cv\Explorer\CLSID\$id\DefaultIcon" ''
        if (-not $v) { $v = "%SystemRoot%\System32\imageres.dll,$($iconDefault[$desktopIcons[$id]])" }
        $t += "[CLSID\$id\DefaultIcon]", "DefaultValue=$v", ''
    }
    $full = Get-Reg "$cv\Explorer\CLSID\$bin\DefaultIcon" 'Full'; $empty = Get-Reg "$cv\Explorer\CLSID\$bin\DefaultIcon" 'Empty'
    if (-not $full) { $full = '%SystemRoot%\System32\imageres.dll,-54' }
    if (-not $empty) { $empty = '%SystemRoot%\System32\imageres.dll,-55' }
    $t += "[CLSID\$bin\DefaultIcon]", "Full=$full", "Empty=$empty", '', '[Control Panel\Cursors]'
    foreach ($n in $cursorNames) { $t += "$n=$(Get-Reg 'HKCU:\Control Panel\Cursors' $n)" }
    $t += "DefaultValue=$(Get-Reg 'HKCU:\Control Panel\Cursors' '')", '', '[Control Panel\Colors]'
    foreach ($n in (Get-Item 'HKCU:\Control Panel\Colors').GetValueNames()) { if ($n) { $t += "$n=$(Get-Reg 'HKCU:\Control Panel\Colors' $n)" } }
    $wall = Get-Reg 'HKCU:\Control Panel\Desktop' 'WallPaper'
    $t += '', '[Control Panel\Desktop]', "Wallpaper=$wall", "TileWallpaper=$(Get-Reg 'HKCU:\Control Panel\Desktop' 'TileWallpaper')", "WallpaperStyle=$(Get-Reg 'HKCU:\Control Panel\Desktop' 'WallpaperStyle')", ''
    $modes = @{ $true = 'Light'; $false = 'Dark' }
    $color = Get-Reg $dwm 'ColorizationColor'; if ($null -eq $color) { $color = 0xC40078D7 }
    $auto = Get-Reg 'HKCU:\Control Panel\Desktop' 'AutoColorization'
    $t += '[VisualStyles]', 'Path=%SystemRoot%\resources\themes\Aero\Aero.msstyles', 'ColorStyle=NormalColor', 'Size=NormalSize', "AutoColorization=$([int]$auto)",
        ('ColorizationColor=0X{0:X8}' -f ([int64]$color -band 0xFFFFFFFFL)), "SystemMode=$($modes[(Get-Reg $p 'SystemUsesLightTheme') -ne 0])", "AppMode=$($modes[(Get-Reg $p 'AppsUseLightTheme') -ne 0])", ''
    foreach ($app in Get-ChildItem 'HKCU:\AppEvents\Schemes\Apps') { foreach ($ev in Get-ChildItem -LiteralPath $app.PSPath) {
        $v = Get-Reg "$($ev.PSPath)\.Current" ''
        if ($null -ne $v) { $t += "[AppEvents\Schemes\Apps\$($app.PSChildName)\$($ev.PSChildName)\.Current]", "DefaultValue=$v", '' }
    } }
    $t += '[MasterThemeSelector]', 'MTSM=RJSPBS'
    Write-Theme $backup $t
}
if (-not (Test-Path -LiteralPath "$Root\before.json")) {
    $dwm = 'HKCU:\Software\Microsoft\Windows\DWM'
    @{ ColorPrevalence = Get-Reg $dwm 'ColorPrevalence'; AccentColorInactive = Get-Reg $dwm 'AccentColorInactive' } | ConvertTo-Json | Set-Content "$Root\before.json" -Encoding UTF8
}

# 2. Файлы
$exe = "$Root\AnroxFX.exe"
Get-Process AnroxFX -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe } | ForEach-Object { $_.Kill(); $_.WaitForExit() }
Copy-Item "$src\*" $Root -Recurse -Force
Get-ChildItem $Root -Recurse -File | Unblock-File
$v = Get-CimInstance Win32_VideoController | Where-Object CurrentHorizontalResolution | Select-Object -First 1
$wall = "$Root\wallpapers\$($v.CurrentHorizontalResolution)x$($v.CurrentVerticalResolution).png"
if (Test-Path -LiteralPath $wall) { Copy-Item -LiteralPath $wall "$Root\wallpaper.png" -Force }

# 3. Темы
$cur = @{ Arrow = 'arrow'; Help = 'help'; AppStarting = 'working'; Wait = 'wait'; NWPen = 'pen'; No = 'no'; SizeNS = 'ns'; SizeWE = 'we'; Crosshair = 'cross'; IBeam = 'text'
    SizeNWSE = 'nwse'; SizeNESW = 'nesw'; SizeAll = 'move'; UpArrow = 'up'; Hand = 'hand' }
$sounds = [ordered]@{ '.Default' = 'notify'; SystemHand = 'error'; SystemExclamation = 'notify'; SystemAsterisk = 'notify'; SystemQuestion = 'notify'; SystemNotification = 'notify'
    'Notification.Default' = 'notify'; 'Notification.IM' = 'notify'; 'Notification.Mail' = 'notify'; 'Notification.Reminder' = 'notify'; WindowsUAC = 'error'; AppGPFault = 'error'
    Open = 'open'; Close = 'close'; Minimize = 'close'; RestoreUp = 'open'; Maximize = 'open'; RestoreDown = 'close'; MenuPopup = 'menu'
    DeviceConnect = 'disk'; DeviceDisconnect = 'close'; DeviceFail = 'error'; LowBatteryAlarm = 'error'; CriticalBatteryAlarm = 'error' }
function New-Theme($name, $colors, $style) {
    $t = @('[Theme]', "DisplayName=$name", 'SetLogonBackground=0', '')
    foreach ($id in $desktopIcons.Keys) { $t += "[CLSID\$id\DefaultIcon]", "DefaultValue=$Root\icons\$($desktopIcons[$id]).ico,0", '' }
    $t += "[CLSID\$bin\DefaultIcon]", "Full=$Root\icons\bin-full.ico,0", "Empty=$Root\icons\bin-empty.ico,0", '', '[Control Panel\Cursors]'
    foreach ($n in $cursorNames) { $t += "$n=$Root\cursors\$($cur[$n]).cur" }
    $t += 'DefaultValue=ANROX OS', '', '[Control Panel\Colors]'
    foreach ($n in $colors.Keys) { $t += "$n=$($colors[$n])" }
    $t += '', '[Control Panel\Desktop]', "Wallpaper=$Root\wallpaper.png", 'TileWallpaper=0', 'WallpaperStyle=10', 'Pattern=', '', '[VisualStyles]' + "`r`n" + ($style -join "`r`n"), ''
    foreach ($n in $sounds.Keys) {
        $app = '.Default'
        $t += "[AppEvents\Schemes\Apps\$app\$n\.Current]", "DefaultValue=$Root\sounds\$($sounds[$n]).wav", ''
    }
    $t + '[Sounds]' + 'SchemeName=ANROX OS' + '' + '[MasterThemeSelector]' + 'MTSM=RJSPBS'
}
$normal = [ordered]@{ Background = '5 0 0'; Hilight = '158 0 0'; HilightText = '255 255 255'; HotTrackingColor = '210 30 30'; MenuHilight = '158 0 0' }
$hc = [ordered]@{ ActiveTitle = '98 5 5'; Background = '5 0 0'; ButtonFace = '13 13 13'; ButtonText = '255 107 107'; GrayText = '150 70 70'; Hilight = '158 0 0'; HilightText = '255 255 255'
    HotTrackingColor = '255 176 0'; InactiveTitle = '13 13 13'; InactiveTitleText = '180 90 90'; TitleText = '255 241 241'; Window = '5 0 0'; WindowText = '255 107 107'; Scrollbar = '13 13 13'
    Menu = '5 0 0'; WindowFrame = '158 0 0'; MenuText = '255 107 107'; ActiveBorder = '158 0 0'; InactiveBorder = '58 20 20'; AppWorkspace = '5 0 0'; ButtonShadow = '98 5 5'; ButtonHilight = '158 0 0'
    ButtonDkShadow = '36 6 6'; ButtonLight = '158 0 0'; InfoText = '255 241 241'; InfoWindow = '26 5 5'; ButtonAlternateFace = '26 5 5'; GradientActiveTitle = '98 5 5'; GradientInactiveTitle = '13 13 13'
    MenuHilight = '158 0 0'; MenuBar = '13 13 13' }
Write-Theme "$Themes\ANROX OS.theme" (New-Theme 'ANROX OS' $normal @('Path=%SystemRoot%\resources\themes\Aero\Aero.msstyles', 'ColorStyle=NormalColor', 'Size=NormalSize', 'AutoColorization=0', 'ColorizationColor=0XC49E0000', 'SystemMode=Dark', 'AppMode=Dark'))
Write-Theme "$Themes\ANROX OS Terminal.theme" (New-Theme 'ANROX OS Terminal' $hc @('Path=%SystemRoot%\resources\themes\Aero\AeroLite.msstyles', 'ColorStyle=NormalColor', 'Size=NormalSize', 'HighContrast=3'))
if ($NoApply) { Write-Host 'Файлы подготовлены, вид не изменён.'; return }

# 4. Цвета терминала, ярлык, автозапуск
$con = 'HKCU:\Console\ANROX OS'; New-Item $con -Force | Out-Null
foreach ($e in @{ ColorTable00 = 0x000005; ColorTable12 = 0x6B6BFF; ColorTable04 = 0x1E1ED2; ColorTable07 = 0x6B6BFF; ColorTable15 = 0xF1F1FF; ScreenColors = 0x0C; FontSize = 0x00120000; FontWeight = 400; FontFamily = 54; CursorSize = 100 }.GetEnumerator()) {
    New-ItemProperty $con -Name $e.Key -Value $e.Value -PropertyType DWord -Force | Out-Null }
New-ItemProperty $con -Name FaceName -Value 'Consolas' -Force | Out-Null
$menu = "$([Environment]::GetFolderPath('Programs'))\ANROX OS"; New-Item -ItemType Directory -Force $menu | Out-Null
$sh = New-Object -ComObject WScript.Shell
foreach ($l in @(@('ANROX OS', $exe, ''), @('ANROX Терминал', "$Root\terminal.cmd", ''))) {
    $s = $sh.CreateShortcut("$menu\$($l[0]).lnk"); $s.TargetPath = $l[1]; $s.WorkingDirectory = $Root; $s.IconLocation = "$Root\icons\anrox.ico,0"; if ($l[1] -like '*.cmd') { $s.WindowStyle = 7 }; $s.Save() }
New-ItemProperty "$cv\Run" -Name 'ANROX OS' -Value "`"$exe`" --login" -Force | Out-Null

# 5. Значки папок, дисков и файлов
& "$Root\icons.ps1"
if (-not $NoFolders) {
    Write-Host 'Сейчас Windows спросит разрешение: оно нужно для значков папки, стрелки ярлыка и ярлыков в меню Пуск. Можно отказаться.'
    & "$Root\folders.ps1"
}

# 6. Экран блокировки
try { & "$Root\lock.ps1" } catch { Write-Host "Экран блокировки остался прежним: $($_.Exception.Message)" }

# 7. Включить
Start-Process "$Themes\ANROX OS.theme"; Start-Sleep 4
New-ItemProperty 'HKCU:\Software\Microsoft\Windows\DWM' -Name ColorPrevalence -Value 1 -PropertyType DWord -Force | Out-Null
New-ItemProperty 'HKCU:\Software\Microsoft\Windows\DWM' -Name AccentColorInactive -Value 0x0D0D0D -PropertyType DWord -Force | Out-Null
Start-Process $exe '--login'
Write-Host ''
Write-Host 'ANROX OS установлена. Эффекты и гул настраиваются через значок возле часов.' -ForegroundColor Red
Write-Host 'Полностью красно-чёрный вариант: Параметры - Персонализация - Темы - "ANROX OS Terminal".'
