param(
    [Parameter(Mandatory=$true)]
    [ValidateSet('divox','ghost')]
    [string]$Theme,

    [string]$Source = (Split-Path -Parent $MyInvocation.MyCommand.Path),
    [switch]$Sync
)

$themeDir = Join-Path $Source "themes\$Theme"
if (-not (Test-Path $themeDir)) {
    Write-Error "Theme folder not found: $themeDir"
    exit 1
}

$files = Get-ChildItem -Path $themeDir -File
if ($files.Count -eq 0) {
    Write-Error "No theme files found in $themeDir"
    exit 1
}

foreach ($file in $files) {
    $dest = Join-Path $Source $file.Name
    Copy-Item -Path $file.FullName -Destination $dest -Force
    Write-Output "Applied $($file.Name)"
}

Write-Output "Theme switched to: $Theme"

if ($Sync) {
    $syncScript = Join-Path $Source "sync-to-daoc.ps1"
    if (Test-Path $syncScript) {
        Write-Output "Running sync-to-daoc.ps1 ..."
        & $syncScript
    } else {
        Write-Warning "sync-to-daoc.ps1 not found at $syncScript"
    }
}

Write-Output "Reload UI in game with /loadui to see the change."
