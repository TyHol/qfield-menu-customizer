# Builds an installable QField plugin zip in dist/
# QField strips the "-v<version>" suffix when installing, so the plugin folder stays "qfield-menu-customizer".
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$version = (Select-String -Path "$root/metadata.txt" -Pattern '^version=(.+)$').Matches[0].Groups[1].Value.Trim()
$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Force -Path $dist | Out-Null
$zip = Join-Path $dist "qfield-menu-customizer-v$version.zip"
Compress-Archive -Path "$root/main.qml", "$root/metadata.txt", "$root/icon.svg" -DestinationPath $zip -Force
Write-Output "Created $zip"
