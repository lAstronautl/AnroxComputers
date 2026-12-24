# Значки ANROX OS для папок, дисков и типов файлов. Только для текущего пользователя.
# icons.ps1 - поставить, icons.ps1 -Undo - вернуть всё как было по журналу.
param([switch]$Undo, [string]$Root = "$env:LOCALAPPDATA\ANROX OS")
$ErrorActionPreference = 'Stop'
$log = "$Root\icons-before.json"; $ico = "$Root\icons\system"; $classes = 'Software\Classes'
$hkcu = [Microsoft.Win32.Registry]::CurrentUser; $hkcr = [Microsoft.Win32.Registry]::ClassesRoot
Add-Type @'
using System; using System.Text; using System.Runtime.InteropServices;
public class AnroxShell {
  [DllImport("shell32.dll")] public static extern void SHChangeNotify(int e, uint f, IntPtr a, IntPtr b);
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] public static extern bool WritePrivateProfileString(string s, string k, string v, string f);
  [DllImport("shlwapi.dll", CharSet = CharSet.Unicode)] static extern int AssocQueryString(int f, int s, string a, string e, StringBuilder o, ref int n);
  static string Ask(int what, string ext) { var b = new StringBuilder(600); int n = 600; return AssocQueryString(0, what, ext, null, b, ref n) == 0 ? b.ToString() : ""; }
  public static string Icon(string ext) { return Ask(15, ext); }
  public static string Id(string ext) { return Ask(20, ext); }
}
'@
$before = @(); if (Test-Path -LiteralPath $log) { $before = @((Get-Content -LiteralPath $log -Raw -Encoding UTF8 | ConvertFrom-Json) | ForEach-Object { $_ }) }
$seen = @{}; foreach ($b in $before) { $seen[$b.Path] = 1 }
function Save-Log { ConvertTo-Json @($script:before) -Depth 4 | Set-Content -LiteralPath $log -Encoding UTF8 }

# Старые картинки папок лежат в кэше миниатюр. Это временные файлы, Windows создаёт их заново; занятые пропускаются.
function Update-Shell {
    Get-ChildItem "$env:LOCALAPPDATA\Microsoft\Windows\Explorer\thumbcache_*.db" -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
    [AnroxShell]::SHChangeNotify(0x08000000, 0, [IntPtr]::Zero, [IntPtr]::Zero)
    foreach ($l in $links) { $s = [Runtime.InteropServices.Marshal]::StringToHGlobalUni($l.File); [AnroxShell]::SHChangeNotify(0x2000, 0x1005, $s, [IntPtr]::Zero); [Runtime.InteropServices.Marshal]::FreeHGlobal($s) }     # панель задач
}

if ($Undo) {
    foreach ($b in $before) {
        try {
            if ($b.Type -eq 'file') {
                if (Test-Path -LiteralPath $b.Path) { [IO.File]::SetAttributes($b.Path, 'Normal') }
                [IO.File]::WriteAllBytes($b.Path, [Convert]::FromBase64String($b.Data)); [IO.File]::SetAttributes($b.Path, [IO.FileAttributes][int]$b.Kind)
            } elseif ($b.Type -eq 'logo') {
                $k = $hkcu.CreateSubKey($b.Path); if ($b.Existed) { $k.SetValue('Logo', $b.Data) } else { $k.DeleteValue('Logo', $false) }; $k.Close()
            } elseif ($b.Existed) { $k = $hkcu.CreateSubKey($b.Path); $k.SetValue('', $b.Data, [Microsoft.Win32.RegistryValueKind]$b.Kind); $k.Close() }
            else {
                $k = $hkcu.OpenSubKey($b.Path, $true); if ($k) { $k.DeleteValue('', $false); $k.Close() }
                $p = $b.Path        # убираем и пустые ключи, но только те, что создал этот скрипт
                while ($p.Length -gt $b.Keep.Length) { $k = $hkcu.OpenSubKey($p); if ($k) { $n = $k.SubKeyCount + $k.ValueCount; $k.Close(); if ($n) { break }; $hkcu.DeleteSubKey($p) }; $p = Split-Path $p }
            }
        } catch { Write-Host "не вернулось: $($b.Path): $($_.Exception.Message)" }
    }
    Remove-Item -LiteralPath $log -ErrorAction SilentlyContinue
    Update-Shell; Write-Host 'Прежние значки возвращены.'; return
}

$plan = [ordered]@{}
function Set-Icon($path, $name) { if (-not $plan.Contains($path)) { $plan[$path] = $name } }
foreach ($e in @{ Directory = 'folder'; Folder = 'folder'; Drive = 'drive'; Unknown = 'type-unknown' }.GetEnumerator()) { Set-Icon "$classes\$($e.Key)\DefaultIcon" $e.Value }

$types = [ordered]@{
    text = 'txt log md nfo'; config = 'ini cfg conf inf json yml yaml toml'; document = 'doc docx rtf odt'; sheet = 'csv xls xlsx ods'; slides = 'ppt pptx odp'; pdf = 'pdf'
    web = 'html htm url svg mhtml'; image = 'png jpg jpeg jfif gif bmp webp tif tiff dds psd heic'; sprite = 'aseprite ase'; audio = 'mp3 wav ogg flac m4a wma aac mid'
    video = 'mp4 mkv avi mov webm wmv m4v'; archive = 'zip rar 7z tar gz bz2 xz cab jar'; disc = 'iso img vhd vhdx'; library = 'dll sys ocx drv'; script = 'bat cmd ps1 vbs sh'
    code = 'js ts py cs cpp c h hpp java lua css xml qml php go rs'; font = 'ttf otf ttc fon'; registry = 'reg'; torrent = 'torrent'; model = 'blend obj fbx stl 3mf glb'
    database = 'db sql sqlite'; installer = 'msi msix appx'; theme = 'theme themepack deskthemepack' }
foreach ($t in $types.Keys) { foreach ($ext in $types[$t].Split()) {
    $ids = @((Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.$ext\UserChoice" -ErrorAction SilentlyContinue).ProgId, [AnroxShell]::Id(".$ext"))
    $k = $hkcr.OpenSubKey(".$ext")
    if ($k) {
        $ids += $k.GetValue(''); $o = $k.OpenSubKey('OpenWithProgids')
        if ($o) { $n = @($o.GetValueNames() | Where-Object { $_ }); $ids += $n | Where-Object { $_ -like 'VSCode.*' }; if ($n.Count -eq 1) { $ids += $n } }
    }
    foreach ($id in $ids) { if ($id) { Set-Icon "$classes\$id\DefaultIcon" "type-$t" } }
    Set-Icon "$classes\.$ext\DefaultIcon" "type-$t"; Set-Icon "$classes\SystemFileAssociations\.$ext\DefaultIcon" "type-$t"
} }

# диски: у каждого свой значок по типу
foreach ($d in [IO.DriveInfo]::GetDrives()) {
    $l = $d.Name.Substring(0, 1); $n = switch ($d.DriveType) { 'Removable' { 'drive-usb' } 'Network' { 'drive-net' } 'CDRom' { 'drive-cd' } default { 'drive' } }
    if ($d.Name -eq "$env:SystemDrive\") { $n = 'drive-system' }
    Set-Icon "$classes\Applications\Explorer.exe\Drives\$l\DefaultIcon" $n
}
# разделы проводника
foreach ($e in @{ '{679F85CB-0220-4080-B29B-5540CC05AAB6}' = 'quick-access'; '{26EE0668-A00A-44D7-9371-BEB064C98683}' = 'control-panel'; '{5399E694-6CE5-4D6C-8FCE-1D8870FDCBA0}' = 'control-panel'
    '{21EC2020-3AEA-1069-A2DD-08002B30309D}' = 'control-panel'; '{031E4825-7B94-4DC3-B131-E946B44C8DD5}' = 'libraries'; '{018D5C66-4533-4307-9B53-224DE2ED1FE6}' = 'cloud'
    '{088E3905-0323-4B02-9826-5D99428E115F}' = 'folder-download'; '{B4BFCC3A-DB2C-424C-B029-7FE99A87C641}' = 'user-desktop'; '{D3162B92-9365-467A-956B-92703ACA08AF}' = 'folder-documents'
    '{24AD3AD4-A569-4530-98E1-AB02F9417AA8}' = 'folder-pictures'; '{3DFDF296-DBEC-4FB4-81D1-6A3438BCF4DE}' = 'folder-music'; '{F86FA3AB-70D2-4FC7-9C99-FCBF05467F3A}' = 'folder-videos'
    '{0DB7E03F-FC29-4DC6-9020-FF41B59E513A}' = 'folder-3d' }.GetEnumerator()) { Set-Icon "$classes\CLSID\$($e.Key)\DefaultIcon" $e.Value }

# Всё остальное, что Windows берёт из своих файлов: разделы панели управления, встроенные типы файлов.
. "$PSScriptRoot\names.ps1"
foreach ($parent in '', 'CLSID', 'SystemFileAssociations') {
    $hive = if ($parent) { $hkcr.OpenSubKey($parent) } else { $hkcr }
    foreach ($n in $hive.GetSubKeyNames()) {
        $p = if ($parent) { "$parent\$n" } else { $n }
        if ($plan.Contains("$classes\$p\DefaultIcon")) { continue }
        $k = $hkcr.OpenSubKey("$p\DefaultIcon"); if (-not $k) { continue }
        $f = Find-Drawn ([string]$k.GetValue('', '', 'DoNotExpandEnvironmentNames')); $k.Close()
        if ($f) { Set-Icon "$classes\$p\DefaultIcon" ("..\$f" -replace '\.ico$') }
    }
}

$fail = 0
foreach ($p in $plan.Keys) {
    try {
        if (-not $seen[$p]) {
            $k = $hkcu.OpenSubKey($p); $old = $null; $kind = 1
            if ($k) { $old = $k.GetValue('', $null, 'DoNotExpandEnvironmentNames'); if ($null -ne $old) { $kind = [int]$k.GetValueKind('') }; $k.Close() }
            $keep = $p; while (-not ($k = $hkcu.OpenSubKey($keep))) { $keep = Split-Path $keep }; $k.Close()
            $before += [pscustomobject]@{ Type = 'reg'; Path = $p; Existed = ($null -ne $old); Kind = $kind; Data = $old; Keep = $keep }; $seen[$p] = 1
        }
    } catch { $fail++; $plan[$p] = $null; Write-Host "пропущено: $p" }
}
$known = @{ Recent = '..\windows\imageres-117'; '{374DE290-123F-4565-9164-39C4925E467B}' = 'folder-download'; Desktop = 'user-desktop'; Personal = 'folder-documents'; 'My Music' = 'folder-music'; 'My Pictures' = 'folder-pictures'; 'My Video' = 'folder-videos'
    '{31C0DD25-9439-4F12-BF41-7FF4EDA38722}' = 'folder-3d'; '{4C5C32FF-BB9D-43B0-B5B4-2D72E54EAAA4}' = 'folder-games'; Favorites = 'folder-favorites'; '{56784854-C6CB-462B-8169-88E350ACB882}' = 'folder-contacts'
    '{BFB9D5E0-C6A9-404C-B2B2-AE6DB6AF4968}' = 'folder-links'; '{7D1D3A04-DEBB-4115-95CF-2F29DA2920DA}' = 'folder-search' }
$shellFolders = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders'
$plain = @{ '{31C0DD25-9439-4F12-BF41-7FF4EDA38722}' = '3D Objects'; '{4C5C32FF-BB9D-43B0-B5B4-2D72E54EAAA4}' = 'Saved Games'; '{56784854-C6CB-462B-8169-88E350ACB882}' = 'Contacts'
    '{BFB9D5E0-C6A9-404C-B2B2-AE6DB6AF4968}' = 'Links'; '{7D1D3A04-DEBB-4115-95CF-2F29DA2920DA}' = 'Searches' }
$inis = @{}
foreach ($n in $known.Keys) {
    $dir = $shellFolders.$n; if (-not $dir) { $dir = "$env:USERPROFILE\$($plain[$n])"; if (-not $plain[$n]) { continue } }
    $f = Join-Path ([Environment]::ExpandEnvironmentVariables($dir)) 'desktop.ini'
    if (-not (Test-Path -LiteralPath $f)) { continue }          # без desktop.ini папка обычная, её меняет общий значок
    if (-not $seen[$f]) { $before += [pscustomobject]@{ Type = 'file'; Path = $f; Existed = $true; Kind = [int][IO.File]::GetAttributes($f); Data = [Convert]::ToBase64String([IO.File]::ReadAllBytes($f)); Keep = '' }; $seen[$f] = 1 }
    $inis[$f] = $known[$n]
}
# На средних и крупных значках Windows рисует жёлтую папку с миниатюрами содержимого. Без неё виден наш значок.
$bag = "$classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell"
if (-not $seen[$bag]) {
    $k = $hkcu.OpenSubKey($bag); $old = $null; if ($k) { $old = $k.GetValue('Logo'); $k.Close() }
    $before += [pscustomobject]@{ Type = 'logo'; Path = $bag; Existed = ($null -ne $old); Kind = 1; Data = $old; Keep = '' }; $seen[$bag] = 1
}
# Ярлыки встроенных программ у этого пользователя: меню Пуск, панель задач, рабочий стол
$links = @(Get-SystemLinks "$env:APPDATA\Microsoft\Windows\Start Menu", "$env:APPDATA\Microsoft\Internet Explorer\Quick Launch", ([Environment]::GetFolderPath('Desktop')))
# сетевые папки в «Этом компьютере»: значок хранит target.lnk внутри каждой
$links += @(Get-ChildItem "$env:APPDATA\Microsoft\Windows\Network Shortcuts\*\target.lnk" -Force -ErrorAction SilentlyContinue | ForEach-Object { [pscustomobject]@{ File = $_.FullName; Icon = 'windows\imageres-143.ico' } })
foreach ($l in $links) { $f = $l.File
    if (-not $seen[$f]) { $before += [pscustomobject]@{ Type = 'file'; Path = $f; Existed = $true; Kind = [int][IO.File]::GetAttributes($f); Data = [Convert]::ToBase64String([IO.File]::ReadAllBytes($f)); Keep = '' }; $seen[$f] = 1 } }
Save-Log       # журнал пишется раньше, чем меняется первый значок
foreach ($p in $plan.Keys) { if ($plan[$p]) { try { $k = $hkcu.CreateSubKey($p); $k.SetValue('', [IO.Path]::GetFullPath("$ico\$($plan[$p]).ico")); $k.Close() } catch { $fail++; Write-Host "нет доступа: $p" } } }
$k = $hkcu.CreateSubKey($bag); $k.SetValue('Logo', 'none'); $k.Close()
foreach ($f in $inis.Keys) {
    $a = [IO.File]::GetAttributes($f); [IO.File]::SetAttributes($f, 'Normal')
    [AnroxShell]::WritePrivateProfileString('.ShellClassInfo', 'IconResource', "$([IO.Path]::GetFullPath("$ico\$($inis[$f]).ico")),0", $f) | Out-Null
    [IO.File]::SetAttributes($f, $a)
}
foreach ($l in $links) { try { Set-LinkIcon $l.File "$Root\icons\$($l.Icon)" } catch { $fail++; Write-Host "ярлык пропущен: $($l.File)" } }
Update-Shell
$other = @($types.Values | ForEach-Object { $_.Split() } | Where-Object { [AnroxShell]::Icon(".$_") -notlike "$ico*" })
Write-Host "Значков назначено: $($plan.Count + $inis.Count + $links.Count), ошибок: $fail. Остались прежними: $($other -join ' ')"
