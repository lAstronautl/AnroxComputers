# Installs the ANCO console for this user only: no administrator rights needed.
$ErrorActionPreference = 'Stop'
$from = Join-Path $PSScriptRoot 'program'
$to = Join-Path $env:LOCALAPPDATA 'anrox-console'
$bin = Join-Path $env:USERPROFILE '.local\bin'

function Add-Folder([string]$list, [string]$folder) {
    # the list as it should be, or nothing when the folder is already there
    $known = $list -split ';' | ForEach-Object { [Environment]::ExpandEnvironmentVariables($_).TrimEnd('\') }
    if ($known -notcontains $folder.TrimEnd('\')) { (@($list.TrimEnd(';'), $folder) | Where-Object { $_ }) -join ';' }
}
if ($env:ANROX_TEST) { return }

try {
    if (-not (Test-Path "$from\anrox.mjs")) { throw 'Рядом нет папки program. Распакуйте архив целиком и запустите install.cmd снова.' }
    $node = Get-Command node -ErrorAction SilentlyContinue
    if (-not $node) { throw 'Не найден Node.js. Поставьте версию 22 или новее с https://nodejs.org и запустите install.cmd снова.' }
    $version = (& node --version).TrimStart('v')
    if ([int]$version.Split('.')[0] -lt 22) { throw "Стоит Node.js $version, а нужен 22 или новее: https://nodejs.org" }

    if (Test-Path $to) {
        try { Remove-Item $to -Recurse -Force } catch { throw 'Не удалось обновить программу: закройте открытую консоль anrox и запустите install.cmd снова.' }
    }
    Copy-Item $from $to -Recurse
    New-Item -ItemType Directory -Force $bin | Out-Null
    [IO.File]::WriteAllText("$bin\anrox.cmd", "@echo off`r`nnode `"%LOCALAPPDATA%\anrox-console\anrox.mjs`" %*`r`n")

    # written through the registry so that %VARIABLES% already in PATH stay as they are
    $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true)
    $path = Add-Folder ([string]$key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')) $bin
    if ($path) {
        $key.SetValue('Path', $path, 'ExpandString')
        # tells Windows that the variables have changed
        [Environment]::SetEnvironmentVariable('ANROX_REFRESH', $null, 'User')
    }
    $key.Close()
    Write-Host 'Готово. Откройте новое окно терминала и напишите: anrox' -ForegroundColor Red
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Yellow
    exit 1
}
