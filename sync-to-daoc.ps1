param(
    [string]$Source = (Split-Path -Parent $MyInvocation.MyCommand.Path),
    [string]$Target = "C:\Program Files (x86)\Electronic Arts\Dark Age of Camelot\ui\custom"
)

if (-not (Test-Path $Source)) {
    Write-Error "Source path does not exist: $Source"
    exit 1
}

if (-not (Test-Path $Target)) {
    Write-Error "Target path does not exist: $Target"
    exit 1
}

$probe = Join-Path $Target ".divox-ui-write-test"
try {
    New-Item -ItemType File -Path $probe -Force -ErrorAction Stop | Out-Null
    Remove-Item -Path $probe -Force -ErrorAction Stop
}
catch {
    Write-Error "No write access to target path: $Target. Run PowerShell as Administrator or copy manually."
    exit 1
}

robocopy $Source $Target /E /R:1 /W:1 /XD ".git" "themes" "textures" "tools" "Options" /NFL /NDL /NJH /NJS /NP
$code = $LASTEXITCODE

if ($code -ge 8) {
    Write-Error "Sync failed with robocopy exit code $code"
    exit $code
}

$texturesDir = Join-Path $Source "textures"
if (Test-Path $texturesDir) {
    robocopy $texturesDir $Target *.tga /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
    $tcode = $LASTEXITCODE
    if ($tcode -ge 8) {
        Write-Error "Texture sync failed with robocopy exit code $tcode"
        exit $tcode
    }
}

Write-Output "Sync complete. robocopy exit code: $code"
exit 0
