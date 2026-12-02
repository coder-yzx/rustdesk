$ErrorActionPreference = 'Stop'
$driverDir = Join-Path $env:RUNNER_TEMP 'rustdesk-drivers'
New-Item -ItemType Directory -Force $driverDir | Out-Null

$displayZip = Join-Path $driverDir 'usbmmidd_v2.zip'
Invoke-WebRequest 'https://github.com/rustdesk-org/rdev/releases/download/usbmmidd_v2/usbmmidd_v2.zip' -OutFile $displayZip
Expand-Archive $displayZip -DestinationPath $driverDir
$displaySrc = Join-Path $driverDir 'usbmmidd_v2'
$displayOut = New-Item -ItemType Directory -Force './rustdesk/usbmmidd_v2'
Get-ChildItem -LiteralPath $displaySrc | Where-Object {
    $_.Name -notin @('Win32', 'deviceinstaller64.exe', 'deviceinstaller.exe', 'usbmmidd.bat')
} | Copy-Item -Destination $displayOut -Recurse

$release = 'https://github.com/rustdesk/hbb_common/releases/download/driver'
$checksumPath = Join-Path $driverDir 'sha256sums'
Invoke-WebRequest "$release/sha256sums" -OutFile $checksumPath
$checksums = Get-Content -LiteralPath $checksumPath
foreach ($filename in 'rustdesk_printer_driver_v4-1.4.zip', 'printer_driver_adapter.zip') {
    $localPath = Join-Path $driverDir $filename
    $pattern = '^([a-fA-F0-9]{64})\s+\*?' + [regex]::Escape($filename) + '$'
    $entry = $checksums | Select-String $pattern
    Invoke-WebRequest "$release/$filename" -OutFile $localPath
    if (!$entry -or $entry.Matches[0].Groups[1].Value -ne (Get-FileHash $localPath -Algorithm SHA256).Hash) {
        throw "Checksum mismatch for $filename"
    }
    Expand-Archive $localPath -DestinationPath $driverDir
}
$driverOut = New-Item -ItemType Directory -Force './rustdesk/drivers'
Copy-Item -Recurse -LiteralPath (Join-Path $driverDir 'rustdesk_printer_driver_v4-1.4') -Destination (Join-Path $driverOut 'RustDeskPrinterDriver')
Copy-Item -LiteralPath (Join-Path $driverDir 'printer_driver_adapter.dll') -Destination './rustdesk'
