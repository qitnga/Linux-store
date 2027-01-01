$ErrorActionPreference = "Stop"
$sourceDir = $PSScriptRoot
$outputDir = Join-Path $sourceDir "apps"
$outputFile = Join-Path $outputDir "linux-store_1.2.0_all.deb"
$archOutputFile = Join-Path $outputDir "linux-store-1.2.0-1-any.pkg.tar.gz"

function Set-TarField {
    param(
        [byte[]]$Block,
        [int]$Offset,
        [int]$Length,
        [string]$Value
    )
    $bytes = [System.Text.Encoding]::ASCII.GetBytes($Value)
    $copyLength = [Math]::Min($bytes.Length, $Length)
    [Array]::Copy($bytes, 0, $Block, $Offset, $copyLength)
}

function New-TarEntry {
    param(
        [string]$Name,
        [int]$Mode,
        [byte[]]$Data
    )
    $block = New-Object byte[] 512
    Set-TarField $block 0 100 $Name
    Set-TarField $block 100 8 (([Convert]::ToString($Mode, 8).PadLeft(7, "0") + [char]0))
    Set-TarField $block 108 8 ("0000000" + [char]0)
    Set-TarField $block 116 8 ("0000000" + [char]0)
    $sizeOctal = [Convert]::ToString($Data.Length, 8).PadLeft(11, "0")
    Set-TarField $block 124 12 ($sizeOctal + [char]0)
    Set-TarField $block 136 12 ("00000000000" + [char]0)
    for ($i = 148; $i -lt 156; $i++) { $block[$i] = 32 }
    $block[156] = [byte][char]"0"
    Set-TarField $block 257 6 "ustar"
    $block[262] = 0
    Set-TarField $block 263 2 "00"
    Set-TarField $block 265 32 "root"
    Set-TarField $block 297 32 "root"

    $checksum = 0
    foreach ($byte in $block) { $checksum += $byte }
    $checksumText = [Convert]::ToString($checksum, 8).PadLeft(6, "0") + [char]0 + " "
    Set-TarField $block 148 8 $checksumText

    $paddingLength = (512 - ($Data.Length % 512)) % 512
    $padding = New-Object byte[] $paddingLength
    return [byte[]]$block + $Data + $padding
}

function New-TarGz {
    param([System.Collections.IEnumerable]$Entries)
    $parts = New-Object System.Collections.Generic.List[byte[]]
    foreach ($entry in $Entries) {
        $parts.Add((New-TarEntry $entry.Name $entry.Mode $entry.Data))
    }
    $parts.Add((New-Object byte[] 1024))
    $tarSize = ($parts | Measure-Object -Property Length -Sum).Sum
    $tar = New-Object byte[] $tarSize
    $offset = 0
    foreach ($part in $parts) {
        [Array]::Copy($part, 0, $tar, $offset, $part.Length)
        $offset += $part.Length
    }

    $compressed = New-Object System.IO.MemoryStream
    $gzip = New-Object System.IO.Compression.GZipStream(
        $compressed,
        [System.IO.Compression.CompressionLevel]::Optimal,
        $true
    )
    $gzip.Write($tar, 0, $tar.Length)
    $gzip.Dispose()
    return $compressed.ToArray()
}

function New-ArMember {
    param(
        [string]$Name,
        [byte[]]$Data,
        [string]$Mode = "100644"
    )
    $nameField = $Name.PadRight(16)
    $headerText = $nameField +
                  "0".PadRight(12) +
                  "0".PadRight(6) +
                  "0".PadRight(6) +
                  $Mode.PadRight(8) +
                  $Data.Length.ToString().PadRight(10) +
                  "``" + "`n"
    $header = [System.Text.Encoding]::ASCII.GetBytes($headerText)
    if ($Data.Length % 2 -eq 1) {
        return $header + $Data + [byte[]][byte]10
    }
    return $header + $Data
}

$control = [System.Text.Encoding]::UTF8.GetBytes(
@"
Package: linux-store
Version: 1.2.0
Section: utils
Priority: optional
Architecture: all
Depends: bash, apt, curl, x-terminal-emulator, python3 (>= 3.6), python3-gi, gir1.2-gtk-3.0 (>= 3.12), librsvg2-common
Maintainer: Linux Store
Description: Linux desktop app store
 Native GTK interface for installing applications from system repositories, Flathub, and Ollama.
"@
)

$postinst = [System.Text.Encoding]::UTF8.GetBytes(
@'
#!/bin/sh
set -e
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f -t /usr/share/icons/hicolor >/dev/null 2>&1 || true
fi
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
fi
exit 0
'@
)

$linuxStore = [System.IO.File]::ReadAllBytes((Join-Path $sourceDir "linux-store"))
$desktop = [System.IO.File]::ReadAllBytes((Join-Path $sourceDir "linux-store.desktop"))
$icon = [System.IO.File]::ReadAllBytes((Join-Path $sourceDir "linux-store.svg"))
$apps = [System.IO.File]::ReadAllBytes((Join-Path $sourceDir "assets\apps.json"))
$installCommands = [System.IO.File]::ReadAllBytes((Join-Path $sourceDir "assets\install-commands.txt"))
$appIcons = Get-ChildItem -LiteralPath (Join-Path $sourceDir "assets\icons") -File

$controlTar = New-TarGz @(
    @{ Name = "control"; Mode = 493; Data = $control },
    @{ Name = "postinst"; Mode = 493; Data = $postinst }
)
$dataEntries = New-Object System.Collections.Generic.List[object]
$dataEntries.Add(@{ Name = "usr/bin/linux-store"; Mode = 493; Data = $linuxStore })
$dataEntries.Add(@{ Name = "usr/share/applications/linux-store.desktop"; Mode = 420; Data = $desktop })
$dataEntries.Add(@{ Name = "usr/share/icons/hicolor/scalable/apps/linux-store.svg"; Mode = 420; Data = $icon })
$dataEntries.Add(@{ Name = "usr/share/linux-store/apps.json"; Mode = 420; Data = $apps })
$dataEntries.Add(@{ Name = "usr/share/linux-store/install-commands.txt"; Mode = 420; Data = $installCommands })
foreach ($appIcon in $appIcons) {
    $dataEntries.Add(@{
        Name = "usr/share/linux-store/icons/$($appIcon.Name)"
        Mode = 420
        Data = [System.IO.File]::ReadAllBytes($appIcon.FullName)
    })
}
$dataTar = New-TarGz $dataEntries

$deb = [System.Text.Encoding]::ASCII.GetBytes("!<arch>`n")
$deb = $deb + (New-ArMember "debian-binary" ([System.Text.Encoding]::ASCII.GetBytes("2.0`n")))
$deb = $deb + (New-ArMember "control.tar.gz" $controlTar)
$deb = $deb + (New-ArMember "data.tar.gz" $dataTar)

New-Item -ItemType Directory -Path $outputDir -Force | Out-Null
[System.IO.File]::WriteAllBytes($outputFile, $deb)

$packageBytes = $deb.Length
$installedBytes = $linuxStore.Length + $desktop.Length + $icon.Length + $apps.Length + $installCommands.Length
foreach ($appIcon in $appIcons) { $installedBytes += $appIcon.Length }

if ($packageBytes -gt (20 * 1024 * 1024)) { throw "安装包超过 20 MB" }
if ($installedBytes -gt (200 * 1024 * 1024)) { throw "本地占用超过 200 MB" }

$packageInfoText = @"
pkgname = linux-store
pkgbase = linux-store
pkgver = 1.2.0-1
pkgdesc = Linux desktop app store
url = https://github.com/qitnga/Linux-store
builddate = $([DateTimeOffset]::UtcNow.ToUnixTimeSeconds())
packager = Linux Store
size = $installedBytes
arch = any
license = custom
depend = bash
depend = curl
depend = python
depend = python-gobject
depend = gtk3>=3.12
depend = librsvg
depend = xterm
"@
$packageInfo = [System.Text.Encoding]::UTF8.GetBytes($packageInfoText + "`n")
$archEntries = New-Object System.Collections.Generic.List[object]
$archEntries.Add(@{ Name = ".PKGINFO"; Mode = 420; Data = $packageInfo })
foreach ($entry in $dataEntries) { $archEntries.Add($entry) }
$archPackage = New-TarGz $archEntries
if ($archPackage.Length -gt (20 * 1024 * 1024)) { throw "Manjaro 安装包超过 20 MB" }
[System.IO.File]::WriteAllBytes($archOutputFile, $archPackage)

Write-Output "Package: $outputFile"
Write-Output ("Package size: {0:N1} KB" -f ($packageBytes / 1024))
Write-Output ("Installed size: {0:N1} KB" -f ($installedBytes / 1024))
Write-Output "Manjaro package: $archOutputFile"
Write-Output ("Manjaro package size: {0:N1} KB" -f ($archPackage.Length / 1024))
