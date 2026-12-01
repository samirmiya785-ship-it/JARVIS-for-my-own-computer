param (
    [switch]$Remove
)

$StartupFolder = Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs\Startup"
$ShortcutPath = Join-Path $StartupFolder "Nirfaa.lnk"

if ($Remove) {
    if (Test-Path $ShortcutPath) {
        Remove-Item -LiteralPath $ShortcutPath
        Write-Output "Removed Nirfaa from Windows startup."
    }
    else {
        Write-Output "Nirfaa is not installed in Windows startup."
    }
    exit 0
}

$LauncherPath = Join-Path $PSScriptRoot "start_nirfaa.vbs"
if (-not (Test-Path -LiteralPath $LauncherPath)) {
    throw "Nirfaa launcher not found: $LauncherPath"
}

$Shell = New-Object -ComObject WScript.Shell
$Shortcut = $Shell.CreateShortcut($ShortcutPath)
$Shortcut.TargetPath = Join-Path $env:WINDIR "System32\wscript.exe"
$Shortcut.Arguments = "`"$LauncherPath`""
$Shortcut.WorkingDirectory = Split-Path -Parent $PSScriptRoot
$Shortcut.Description = "Start Nirfaa when you sign in to Windows."
$Shortcut.Save()

Write-Output "Nirfaa will start listening when you sign in to Windows."
