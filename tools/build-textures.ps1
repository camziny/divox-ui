param(
    [string]$OutDir = (Join-Path (Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)) 'textures')
)

Add-Type -AssemblyName System.Drawing

if (-not (Test-Path $OutDir)) {
    New-Item -ItemType Directory -Path $OutDir | Out-Null
}

function Write-Tga32 {
    param(
        [string]$Path,
        [System.Drawing.Bitmap]$Bitmap
    )
    $w = $Bitmap.Width
    $h = $Bitmap.Height
    $rect = New-Object System.Drawing.Rectangle(0, 0, $w, $h)
    $data = $Bitmap.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $pixels = New-Object byte[] ($w * $h * 4)
    [System.Runtime.InteropServices.Marshal]::Copy($data.Scan0, $pixels, 0, $pixels.Length)
    $Bitmap.UnlockBits($data)

    $rowBytes = $w * 4
    $flipped = New-Object byte[] $pixels.Length
    for ($y = 0; $y -lt $h; $y++) {
        $src = ($h - 1 - $y) * $rowBytes
        $dst = $y * $rowBytes
        [Array]::Copy($pixels, $src, $flipped, $dst, $rowBytes)
    }

    $header = New-Object byte[] 18
    $header[2]  = 2
    $header[12] = [byte]($w -band 0xFF)
    $header[13] = [byte](($w -shr 8) -band 0xFF)
    $header[14] = [byte]($h -band 0xFF)
    $header[15] = [byte](($h -shr 8) -band 0xFF)
    $header[16] = 32
    $header[17] = 8

    $fs = [System.IO.File]::Open($Path, [System.IO.FileMode]::Create)
    $fs.Write($header, 0, $header.Length)
    $fs.Write($flipped, 0, $flipped.Length)
    $fs.Close()
}

function Fill-Row {
    param(
        $Graphics,
        [int]$X,
        [int]$Y,
        [int]$Width,
        [int]$Height,
        [System.Drawing.Color]$Color
    )
    $brush = New-Object System.Drawing.SolidBrush($Color)
    $Graphics.FillRectangle($brush, $X, $Y, $Width, $Height)
    $brush.Dispose()
}

function New-Container {
    param(
        $Graphics,
        [int]$X,
        [int]$Y,
        [int]$Width,
        [int]$Height
    )
    Fill-Row $Graphics $X $Y $Width $Height ([System.Drawing.Color]::FromArgb(255, 55, 60, 80))
    Fill-Row $Graphics $X $Y $Width 1 ([System.Drawing.Color]::FromArgb(255, 30, 34, 48))
    if ($Height -gt 3) {
        Fill-Row $Graphics $X ($Y + 1) $Width 1 ([System.Drawing.Color]::FromArgb(180, 36, 40, 56))
    }
    Fill-Row $Graphics $X ($Y + $Height - 1) $Width 1 ([System.Drawing.Color]::FromArgb(255, 90, 100, 140))
}

function New-BarFill {
    param(
        $Graphics,
        [int]$X,
        [int]$Y,
        [int]$Width,
        [int]$Height,
        [System.Drawing.Color]$Base,
        [bool]$Gloss = $true
    )
    Fill-Row $Graphics $X $Y $Width $Height $Base

    if ($Gloss) {
        $sheenHeight = [int]([Math]::Max(1, [Math]::Floor($Height / 3)))
        $sheen = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(60, 255, 255, 255))
        $Graphics.FillRectangle($sheen, $X, $Y, $Width, $sheenHeight)
        $sheen.Dispose()

        $bottomShadeHeight = 1
        $bottomShade = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(90, 0, 0, 0))
        $Graphics.FillRectangle($bottomShade, $X, ($Y + $Height - $bottomShadeHeight), $Width, $bottomShadeHeight)
        $bottomShade.Dispose()
    }
}

$size = 256
$bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
$g.Clear([System.Drawing.Color]::FromArgb(0, 0, 0, 0))

$stripX = 8
$stripW = 202

$red    = [System.Drawing.Color]::FromArgb(255, 185, 55,  55)
$green  = [System.Drawing.Color]::FromArgb(255, 65,  155, 70)
$yellow = [System.Drawing.Color]::FromArgb(255, 200, 165, 50)

New-Container $g $stripX 8  $stripW 20
New-BarFill   $g $stripX 32 $stripW 18 $red    $true
New-BarFill   $g $stripX 56 $stripW 6  $green  $true
New-BarFill   $g $stripX 68 $stripW 6  $yellow $true
New-Container $g $stripX 80 $stripW 8

$g.Dispose()
$outPath = Join-Path $OutDir 'g_divox_ui.tga'
Write-Tga32 -Path $outPath -Bitmap $bmp
$bmp.Dispose()

Write-Output ("Wrote atlas: " + $outPath)
