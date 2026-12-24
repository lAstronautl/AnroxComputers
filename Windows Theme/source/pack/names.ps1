# Какой нарисованный значок заменяет значок Windows. Общая часть icons.ps1 и folders.ps1.
$drawn = @{}
$j = Get-Content -LiteralPath "$PSScriptRoot\icons\names.json" -Raw -Encoding UTF8 | ConvertFrom-Json
foreach ($q in $j.PSObject.Properties) { $drawn[$q.Name] = $q.Value }

# "%SystemRoot%\system32\imageres.dll,-27" -> system\control-panel.ico; незнакомое и чужое -> $null
function Find-Drawn($ref) {
    if ($ref -notmatch '^\s*"?@?(?:.*\\)?([^\\,"]+)"?\s*(?:,\s*(-?\d+))?\s*$') { return $null }
    $file = $Matches[1].ToLower(); $n = [int]$Matches[2]
    if ($drawn["$file,$n"]) { return $drawn["$file,$n"] }
    if ($file -match '^(imageres|shell32|ddores)\.dll$') {
        $lib = $Matches[1]
        if ($n -ge 0) { if ($lib -ne 'shell32' -or $n -gt 53) { return $null }; $n = -($n + 1) }     # первые значки shell32 идут по порядку
        return $drawn["$lib$n"]
    }
    if ($n -eq 0) { return $drawn[$file] }
}

$byTarget = @{ 'compmgmt.msc' = 'compmgmtlauncher.exe'; 'eventvwr.msc' = 'eventvwr.exe'; 'perfmon.msc' = 'perfmon.exe'; 'secpol.msc' = 'secedit.exe'; 'taskschd.msc' = 'mschedexe.exe'
    'printmanagement.msc' = 'imageres-5363'; 'services.msc' = 'shell32-278'; 'comexp.msc' = 'msdtc.exe'; 'wf.msc' = 'imageres-195'; 'mdsched.exe' = 'mdres.exe'; 'osk.exe' = 'shell32-283' }
function Get-SystemLinks($dirs) {
    $sh = New-Object -ComObject WScript.Shell; $win = "$env:SystemRoot\*"
    foreach ($f in Get-ChildItem -LiteralPath @($dirs | Where-Object { Test-Path -LiteralPath $_ }) -Recurse -Force -Filter *.lnk -ErrorAction SilentlyContinue) {
        $s = $sh.CreateShortcut($f.FullName); $icon = Find-Drawn $s.IconLocation; $t = $s.TargetPath
        if (-not $icon -and ($t -like $win -or $t -match '\\(Internet Explorer|Windows Media Player|Accessories)\\')) {
            $n = (Split-Path $t -Leaf).ToLower(); if ($byTarget[$n]) { $n = $byTarget[$n] }; $icon = $drawn[$n] }
        if ($icon) { [pscustomobject]@{ File = $f.FullName; Icon = $icon } }
    }
}
function Set-LinkIcon($file, $icon) { $s = (New-Object -ComObject WScript.Shell).CreateShortcut($file); $s.IconLocation = "$icon,0"; $s.Save() }
