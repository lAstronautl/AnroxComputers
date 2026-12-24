# Возвращает прежний вид и убирает всё, что поставил install.cmd
$root = "$env:LOCALAPPDATA\ANROX OS"; $themes = "$env:LOCALAPPDATA\Microsoft\Windows\Themes"; $dwm = 'HKCU:\Software\Microsoft\Windows\DWM'
Get-Process AnroxFX -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$root\AnroxFX.exe" } | Stop-Process -Force
$back = "$themes\Before ANROX OS.theme"
if (-not (Test-Path -LiteralPath $back)) { Write-Host 'Снимок прежнего вида не найден: сначала выберите другую тему в Параметрах.'; return }
if (Test-Path "$root\lock.ps1") { try { & "$root\lock.ps1" -Undo } catch { Write-Host "Экран блокировки не вернулся: $($_.Exception.Message)" } }
if (Test-Path "$root\icons.ps1") { & "$root\icons.ps1" -Undo }
if (Test-Path "$env:ProgramData\ANROX OS\before.json") { & "$root\folders.ps1" -Undo }
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
if (Test-Path "$env:PUBLIC\AccountPictures\$sid\anrox-before.json") { powershell -NoProfile -ExecutionPolicy Bypass -File "$root\avatar.ps1" -Undo }
Start-Process $back      # файлы темы можно убирать только после того, как Windows перешла на прежнюю: на слабом компьютере это долго
for ($i = 0; $i -lt 90; $i++) { Start-Sleep 1; if ((Get-ItemProperty 'HKCU:\Control Panel\Cursors').Arrow -notlike '*\ANROX OS\*' -and (Get-ItemProperty 'HKCU:\Control Panel\Desktop').WallPaper -notlike '*\ANROX OS\*') { break } }
if ($i -ge 90) { Write-Host 'Windows не включила прежнюю тему. Выберите её сами: Параметры - Персонализация - Темы, и запустите удаление ещё раз.'; return }
Start-Sleep 3
if (Test-Path "$root\before.json") {
    $b = Get-Content "$root\before.json" -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($n in 'ColorPrevalence', 'AccentColorInactive') {
        if ($null -eq $b.$n) { Remove-ItemProperty $dwm -Name $n -ErrorAction SilentlyContinue } else { Set-ItemProperty $dwm -Name $n -Value $b.$n }
    }
}
Remove-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'ANROX OS' -ErrorAction SilentlyContinue
Remove-Item 'HKCU:\Console\ANROX OS', 'HKCU:\Software\ANROX OS' -Recurse -ErrorAction SilentlyContinue
Remove-Item "$([Environment]::GetFolderPath('Programs'))\ANROX OS", $root -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item "$themes\ANROX OS.theme", "$themes\ANROX OS Terminal.theme" -ErrorAction SilentlyContinue
Write-Host 'ANROX OS удалена, прежний вид возвращён. Он остался в списке тем под именем "До ANROX OS".'
